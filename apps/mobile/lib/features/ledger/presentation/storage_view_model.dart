import 'package:flutter/foundation.dart';

import '../../../app/storage_lifecycle.dart';
import '../../../platform/dataset_bootstrap.dart';
import '../../../platform/dataset_deletion.dart';
import '../data/migrations.dart';

/// What the shell is doing with the dataset right now.
enum StorageActivity { idle, opening, creating, resuming, recovering }

/// Which screen the shell shows. Only [open] may show ledger content;
/// [unavailable] and [deletionPending] never show balances or an empty
/// ledger.
enum StorageView {
  opening,
  creating,
  resuming,
  recovering,
  closed,
  welcome,
  open,
  unavailable,
  deletionPending,
}

/// Recovery actions the unavailable screen offers for a status.
final class RecoveryActions {
  const RecoveryActions({
    this.resumeSetup = false,
    this.resetDataset = false,
    this.resetOrphanKeys = false,
    this.needsAssistance = false,
  });

  final bool resumeSetup;
  final bool resetDataset;
  final bool resetOrphanKeys;

  /// No in-app reset is safe (identity unknown); files are kept.
  final bool needsAssistance;
}

/// A destructive recovery step that the user must confirm. Built from a
/// fresh non-decrypting inspection; holds only opaque tokens.
sealed class RecoveryPlan {
  const RecoveryPlan();
}

/// Removes the identified (unavailable or interrupted) dataset and its key.
final class ResetDatasetPlan extends RecoveryPlan {
  const ResetDatasetPlan(this.token);

  final DatasetDeletionToken token;
}

/// Finishes an interrupted confirmed deletion.
final class FinishDeletionPlan extends RecoveryPlan {
  const FinishDeletionPlan(this.token);

  final DatasetDeletionToken token;
}

/// Removes leftover app-owned keys when no dataset exists.
final class ResetOrphanKeysPlan extends RecoveryPlan {
  const ResetOrphanKeysPlan(this.token);

  final OrphanKeyToken token;

  int get keyCount => token.count;
}

/// The inspection found nothing that can be reset safely in the app.
final class NoSafeRecovery extends RecoveryPlan {
  const NoSafeRecovery(this.state);

  final DatasetInspectionState state;
}

/// View model of the startup and recovery shell over [StorageLifecycle].
///
/// Errors from the lifecycle are never logged or shown verbatim: the view
/// shows a generic localized notice and the lifecycle status.
class StorageViewModel extends ChangeNotifier {
  StorageViewModel(this._lifecycle) {
    _lifecycle.addListener(notifyListeners);
  }

  final StorageLifecycle _lifecycle;
  StorageActivity _activity = StorageActivity.idle;
  DeletionOutcome? _lastOutcome;
  bool _actionFailed = false;
  bool _disposed = false;

  StorageStatus get status => _lifecycle.status;
  StorageActivity get activity => _activity;
  bool get busy => _activity != StorageActivity.idle;

  /// Outcome of the last confirmed recovery step, for a status notice.
  DeletionOutcome? get lastOutcome => _lastOutcome;

  /// The last action threw; nothing about the error is retained.
  bool get actionFailed => _actionFailed;

  /// The open session (identity only): a new one means every view must be
  /// rebuilt from it.
  Object? get openSession => _lifecycle.session;

  /// True only while a ledger session is actually available.
  bool get isOpen =>
      _lifecycle.status.phase == StoragePhase.open &&
      _lifecycle.session != null;

  StorageView get view {
    switch (_activity) {
      case StorageActivity.opening:
        return StorageView.opening;
      case StorageActivity.creating:
        return StorageView.creating;
      case StorageActivity.resuming:
        return StorageView.resuming;
      case StorageActivity.recovering:
        return StorageView.recovering;
      case StorageActivity.idle:
        break;
    }
    return switch (status.phase) {
      StoragePhase.open => isOpen ? StorageView.open : StorageView.closed,
      StoragePhase.closed || StoragePhase.locked => StorageView.closed,
      StoragePhase.empty => StorageView.welcome,
      StoragePhase.unavailable => StorageView.unavailable,
      StoragePhase.deletionPending => StorageView.deletionPending,
    };
  }

  RecoveryActions get recoveryActions {
    final s = status;
    if (s.phase != StoragePhase.unavailable) return const RecoveryActions();
    final schema = s.schema;
    if (schema != null) {
      // The encrypted file opened with its key, but the ledger checks
      // failed. A newer schema is fixed by updating the app, not by reset.
      return RecoveryActions(
        resetDataset: schema != LedgerOpenOutcome.schemaTooNew,
      );
    }
    return switch (s.reason) {
      DatasetUnavailableReason.interruptedInitialization =>
        const RecoveryActions(resumeSetup: true, resetDataset: true),
      DatasetUnavailableReason.keyAbsent ||
      DatasetUnavailableReason.keyCorrupt ||
      DatasetUnavailableReason.decryptionFailed ||
      DatasetUnavailableReason.databaseCorrupt ||
      DatasetUnavailableReason.databaseMissing => const RecoveryActions(
        resetDataset: true,
      ),
      DatasetUnavailableReason.orphanKey => const RecoveryActions(
        resetOrphanKeys: true,
      ),
      DatasetUnavailableReason.markerInvalid ||
      DatasetUnavailableReason.orphanDatabase => const RecoveryActions(
        needsAssistance: true,
      ),
      // Temporary or environmental: retry only, never offer deletion.
      DatasetUnavailableReason.keyLocked ||
      DatasetUnavailableReason.keyStoreFailure ||
      DatasetUnavailableReason.cipherUnavailable ||
      DatasetUnavailableReason.ioFailure ||
      DatasetUnavailableReason.alreadyOpen ||
      DatasetUnavailableReason.deletionPending ||
      null => const RecoveryActions(),
    };
  }

  /// Opens an existing dataset (never creates one).
  Future<void> start() => _run(StorageActivity.opening, _lifecycle.start);

  /// The user's explicit retry: also clears a failure found while the
  /// dataset was open (corruption or I/O), then reruns every open check.
  Future<void> retry() =>
      _run(StorageActivity.opening, _lifecycle.retryAfterFailure);

  /// Explicitly creates a new dataset; only offered when nothing exists.
  Future<void> createDataset() =>
      _run(StorageActivity.creating, _lifecycle.createDataset);

  Future<void> resumeSetup() =>
      _run(StorageActivity.resuming, _lifecycle.resumeInitialization);

  /// Deletes the current dataset after the user's explicit in-app
  /// confirmation (from settings). The database, its files and its key
  /// are removed and their absence verified; no replacement is created.
  Future<void> deleteDataset() async {
    final identity = status.identity;
    if (identity == null || busy) return;
    await _recover(
      () => _lifecycle.deleteDataset(DeletionConfirmation(identity)),
    );
  }

  /// Inspects the persisted state without opening or decrypting anything
  /// and returns the step the user would confirm.
  Future<RecoveryPlan> planRecovery() async {
    final DatasetInspection inspection;
    try {
      inspection = await _lifecycle.inspect();
    } on Object {
      return const NoSafeRecovery(DatasetInspectionState.storageUnavailable);
    }
    final token = inspection.token;
    final orphanKeys = inspection.orphanKeys;
    return switch (inspection.state) {
      DatasetInspectionState.identified when token != null => ResetDatasetPlan(
        token,
      ),
      DatasetInspectionState.deletionPending when token != null =>
        FinishDeletionPlan(token),
      DatasetInspectionState.orphanKeys when orphanKeys != null =>
        ResetOrphanKeysPlan(orphanKeys),
      _ => NoSafeRecovery(inspection.state),
    };
  }

  /// Runs [plan] after the user confirmed it in the UI.
  Future<void> confirmRecovery(RecoveryPlan plan) async {
    switch (plan) {
      case ResetDatasetPlan(:final token) || FinishDeletionPlan(:final token):
        await _recover(
          () => _lifecycle.resetUnavailable(
            token,
            DeletionConfirmation(token.identity),
          ),
        );
      case ResetOrphanKeysPlan(:final token):
        await _recover(
          () => _lifecycle.resetOrphanKeys(token, OrphanKeyConfirmation(token)),
        );
      case NoSafeRecovery():
        return;
    }
  }

  Future<void> _recover(Future<DeletionOutcome> Function() step) async {
    DeletionOutcome? outcome;
    await _run(StorageActivity.recovering, () async {
      outcome = await step();
    });
    _lastOutcome = outcome;
    _notify();
    // A reset that left the dataset closed but present reopens normally.
    if (_lifecycle.status.phase == StoragePhase.closed) await start();
  }

  Future<void> _run(
    StorageActivity activity,
    Future<void> Function() body,
  ) async {
    if (busy) return;
    _activity = activity;
    _actionFailed = false;
    if (activity != StorageActivity.recovering) _lastOutcome = null;
    _notify();
    try {
      await body();
    } on Object {
      // Never logged or shown verbatim: errors may carry content.
      _actionFailed = true;
    } finally {
      _activity = StorageActivity.idle;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle.removeListener(notifyListeners);
    super.dispose();
  }
}
