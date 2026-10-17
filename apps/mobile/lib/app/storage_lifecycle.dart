/// Storage lifecycle of the single local dataset: open, background/lock,
/// foreground, unavailable recovery and confirmed deletion.
///
/// It extends the spike's bootstrap state machine to the real ledger:
/// opening runs the encrypted schema checks and migrations, and a failure
/// there (like a missing, wrong or corrupt key, a corrupt database or an
/// I/O error) is an unavailable state that preserves every file. Nothing
/// here ever creates a replacement dataset implicitly; creation is the
/// explicit [StorageLifecycle.createDataset].
///
/// Backgrounding (wire to `PrivacyCover.onBackground`) first withdraws the
/// session so new submissions are refused, then lets the in-flight
/// transaction commit or roll back, closes the database and drops cached
/// financial views. This releases references; it is not a promise of heap
/// zeroization. Foregrounding (`PrivacyCover.onForeground`) re-checks the
/// key and reopens.
///
/// Reset of an unavailable dataset and orphan-key reset never open or
/// decrypt the database. Deletion and resets hold the bootstrap lock, so no
/// open can interleave with them.
///
/// A restore (005) replaces the dataset through [StorageLifecycle.replaceDataset]
/// under the same lock: backgrounding queued before it cancels it before
/// S0; backgrounding requested during it runs after the swap settled.
/// Restore resume and the launch sweep run inside the bootstrap before any
/// normal open.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../features/ledger/application/ports.dart';
import '../features/ledger/data/draft_repository.dart';
import '../features/ledger/data/ledger_database.dart';
import '../features/ledger/data/ledger_queries.dart';
import '../features/ledger/data/ledger_repository.dart';
import '../features/ledger/data/migrations.dart';
import '../features/recovery/application/restore_service.dart';
import '../platform/dataset_bootstrap.dart';
import '../platform/dataset_deletion.dart';

enum StoragePhase {
  /// Not started yet.
  closed,

  /// No dataset exists; creation is a separate explicit action.
  empty,

  /// The encrypted ledger is open and [StorageLifecycle.session] is set.
  open,

  /// Backgrounded or locked; reopened by [StorageLifecycle.foreground].
  locked,

  /// The dataset exists or may exist but cannot be read. Files preserved.
  unavailable,

  /// A confirmed deletion was interrupted; resume it before anything else.
  deletionPending,
}

/// Non-financial status for the UI. Safe to show or log as codes.
final class StorageStatus {
  const StorageStatus(this.phase, {this.reason, this.schema, this.identity});

  final StoragePhase phase;

  /// Why the bootstrap could not open the dataset.
  final DatasetUnavailableReason? reason;

  /// Why the encrypted schema could not be opened (migrations/integrity).
  final LedgerOpenOutcome? schema;
  final DatasetIdentity? identity;

  @override
  String toString() =>
      'StorageStatus(${phase.name}, ${reason?.name}, ${schema?.name})';
}

class StorageLifecycle extends ChangeNotifier
    implements LedgerStoreAccess, DatasetReplacementHost {
  StorageLifecycle({
    required this._bootstrap,
    required this._deletion,
    required this._clock,
    this._plan = LedgerMigrationPlan.current,
    this._faultInjector,
  });

  final DatasetBootstrap _bootstrap;
  final DatasetDeletion _deletion;
  final Clock _clock;
  final LedgerMigrationPlan _plan;
  final FaultInjector? _faultInjector;

  LedgerSession? _session;
  LedgerDatabase? _db;
  DatasetIdentity? _openIdentity;

  /// Set when corruption or an I/O failure was found after open. It sticks
  /// across background/foreground until [retryAfterFailure] or a completed
  /// reset/deletion, so the app never silently reopens and reports `open`.
  StorageStatus? _fatal;
  StorageStatus _status = const StorageStatus(StoragePhase.closed);
  Future<void> _lock = Future<void>.value();

  @override
  LedgerSession? get session => _session;

  StorageStatus get status => _status;

  Future<T> _exclusive<T>(Future<T> Function() body) {
    final run = _lock.then((_) => body());
    _lock = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  /// Opens an existing dataset. Never creates one.
  Future<StorageStatus> start() => _exclusive(() async {
    if (_session != null) return _status;
    final fatal = _fatal;
    if (fatal != null) return _set(fatal);
    return _attach(await _bootstrap.open());
  });

  /// Explicit user retry after a failure found while the dataset was open:
  /// clears the sticky failure and opens again (all checks rerun).
  Future<StorageStatus> retryAfterFailure() => _exclusive(() async {
    _fatal = null;
    if (_session != null) return _status;
    return _attach(await _bootstrap.open());
  });

  /// Reopens after backgrounding: re-checks the key and the database.
  Future<StorageStatus> foreground() => start();

  /// Explicitly creates a new dataset when nothing exists.
  Future<StorageStatus> createDataset() => _exclusive(() async {
    if (_session != null) return _status;
    final fatal = _fatal;
    if (fatal != null) return _set(fatal);
    return _attach(await _bootstrap.createDataset());
  });

  /// Explicitly retries an interrupted creation.
  Future<StorageStatus> resumeInitialization() => _exclusive(() async {
    if (_session != null) return _status;
    final fatal = _fatal;
    if (fatal != null) return _set(fatal);
    return _attach(await _bootstrap.resumeInitialization());
  });

  /// Withdraws the session, settles the in-flight transaction, closes the
  /// database and clears cached financial views.
  Future<void> background() => _exclusive(() async {
    await _detach();
    _set(_fatal ?? const StorageStatus(StoragePhase.locked));
  });

  /// Non-financial inspection for the recovery screen; opens nothing.
  Future<DatasetInspection> inspect() => _deletion.inspect();

  /// Deletes the open (or closed) dataset after explicit confirmation.
  Future<DeletionOutcome> deleteDataset(DeletionConfirmation confirmation) =>
      _exclusive(() async {
        final outcome = await _deletion.deleteLocalDataset(
          confirmation,
          owner: _bootstrap,
          quiesce: _detach,
        );
        await _refresh();
        return outcome;
      });

  /// Resets an unavailable dataset without decrypting it.
  Future<DeletionOutcome> resetUnavailable(
    DatasetDeletionToken token,
    DeletionConfirmation confirmation,
  ) => _exclusive(() async {
    await _detach();
    final outcome = await _deletion.resetUnavailableDataset(
      token,
      confirmation,
      owner: _bootstrap,
    );
    await _refresh();
    return outcome;
  });

  /// Removes orphan dataset keys (no marker, no files) after confirmation.
  Future<DeletionOutcome> resetOrphanKeys(
    OrphanKeyToken token,
    OrphanKeyConfirmation confirmation,
  ) => _exclusive(() async {
    await _detach();
    final outcome = await _deletion.resetOrphanKeys(
      token,
      confirmation,
      owner: _bootstrap,
    );
    await _refresh();
    return outcome;
  });

  /// Runs a dataset replacement (restore) exclusively, then reopens the
  /// dataset when the replacement closed the session. A completed restore
  /// clears a sticky failure of the replaced dataset.
  @override
  Future<RestoreReplaceResult> replaceDataset(
    Future<RestoreReplaceResult> Function(ReplacementContext context) body,
  ) => _exclusive(() async {
    final result = await body(
      ReplacementContext(
        owner: _bootstrap,
        quiesce: _detach,
        datasetOpen: _session != null,
        datasetUnavailable: _status.phase == StoragePhase.unavailable,
      ),
    );
    if (result is RestoreCompleted) _fatal = null;
    if (_session == null && _status.phase != StoragePhase.locked) {
      final fatal = _fatal;
      if (fatal != null) {
        _set(fatal);
      } else {
        await _attach(await _bootstrap.open());
      }
    }
    return result;
  });

  Future<StorageStatus> _attach(DatasetState state) async {
    switch (state) {
      case DatasetEmpty():
        return _set(const StorageStatus(StoragePhase.empty));
      case DatasetUnavailable(:final reason, :final identity):
        return _set(
          StorageStatus(
            reason == DatasetUnavailableReason.deletionPending
                ? StoragePhase.deletionPending
                : StoragePhase.unavailable,
            reason: reason,
            identity: identity,
          ),
        );
      case DatasetOpen(:final identity, :final connection):
        final db = LedgerDatabase(
          connection.connection,
          identity: LedgerDatasetIdentity(
            identity.datasetId,
            identity.generation,
          ),
          clock: _clock.nowUtc,
          plan: _plan,
        );
        final outcome = await db.verifyOpen();
        if (outcome != LedgerOpenOutcome.ready) {
          await _closeQuietly(db);
          await _bootstrap.close();
          return _set(
            StorageStatus(
              StoragePhase.unavailable,
              schema: outcome,
              identity: identity,
            ),
          );
        }
        late final LedgerRepository repository;
        repository = LedgerRepository(
          db,
          faultInjector: _faultInjector,
          onFatal: (kind) => _onFatal(repository, kind),
        );
        _db = db;
        _openIdentity = identity;
        _session = LedgerSession(
          repository: repository,
          queries: LedgerQueries(repository),
          drafts: DraftRepository(repository),
          clock: _clock,
        );
        return _set(StorageStatus(StoragePhase.open, identity: identity));
    }
  }

  /// Withdraws and closes the session. Safe to call when nothing is open.
  Future<void> _detach() async {
    final session = _session;
    final db = _db;
    _session = null;
    _db = null;
    _openIdentity = null;
    if (session != null) notifyListeners();
    await session?.close();
    if (db != null) await _closeQuietly(db);
    await _bootstrap.close();
  }

  /// Re-reads the persisted state after a destructive step without
  /// creating anything.
  Future<void> _refresh() async {
    // A refused deletion (identity conflict, or storage failing before the
    // quiesce step) leaves the session open: keep reporting it as open.
    if (_session != null) {
      _set(StorageStatus(StoragePhase.open, identity: _openIdentity));
      return;
    }
    final inspection = await _deletion.inspect();
    switch (inspection.state) {
      case DatasetInspectionState.empty:
        _fatal = null; // The failed dataset is gone.
        _set(const StorageStatus(StoragePhase.empty));
      case DatasetInspectionState.deletionPending:
        // A confirmed deletion has started: that, not the old failure, is
        // what the user must resume.
        _fatal = null;
        _set(
          StorageStatus(
            StoragePhase.deletionPending,
            reason: DatasetUnavailableReason.deletionPending,
            identity: inspection.token?.identity,
          ),
        );
      case DatasetInspectionState.identified:
        // Still present (for example a refused deletion): closed, reopen
        // with start().
        _set(const StorageStatus(StoragePhase.closed));
      case DatasetInspectionState.orphanKeys:
        _set(
          const StorageStatus(
            StoragePhase.unavailable,
            reason: DatasetUnavailableReason.orphanKey,
          ),
        );
      case DatasetInspectionState.identityConflict:
        _set(
          const StorageStatus(
            StoragePhase.unavailable,
            reason: DatasetUnavailableReason.markerInvalid,
          ),
        );
      case DatasetInspectionState.storageUnavailable:
        _set(
          const StorageStatus(
            StoragePhase.unavailable,
            reason: DatasetUnavailableReason.ioFailure,
          ),
        );
    }
  }

  /// Corruption or an I/O failure found after open: withdraw the session and
  /// report the dataset unavailable. Never repairs or recreates anything.
  /// Scheduled, not awaited: the failing repository is still settling.
  void _onFatal(LedgerRepository failed, LedgerFailureKind kind) {
    unawaited(
      _exclusive(() async {
        if (_session?.repository != failed) return;
        final identity = _openIdentity;
        await _detach();
        _set(
          _fatal = StorageStatus(
            StoragePhase.unavailable,
            reason: kind == LedgerFailureKind.io
                ? DatasetUnavailableReason.ioFailure
                : DatasetUnavailableReason.databaseCorrupt,
            identity: identity,
          ),
        );
      }),
    );
  }

  static Future<void> _closeQuietly(LedgerDatabase db) async {
    try {
      await db.close();
    } on Object {
      // The connection is released by the bootstrap close that follows.
    }
  }

  StorageStatus _set(StorageStatus status) {
    _status = status;
    notifyListeners();
    return status;
  }
}
