/// Re-keyed restore preparation and the resumable, marker-journalled swap
/// (005 plan "Preparation" and "Swap"; data-model "Bootstrap marker format
/// 2").
///
/// Forward procedure, each step durable before the next:
///
/// | Step | Action |
/// |---|---|
/// | S0 | Marker gains `restore {restoreId, newDatasetId, phase: prepared}`. |
/// | P | New random 32-byte key under `(newId, 1)`; `restored.db` from the staged payload by the online backup API; identity rewritten, manifest dropped; migrated and verified through the production opener. |
/// | S1 | The live session is quiesced and closed. |
/// | — | Marker phase `swapping`. |
/// | S2 | `ledger.db` sidecars, then `ledger.db`, renamed to `staging/<id>/previous.db*`. |
/// | S3 | `staging/<id>/restored.db` renamed to `ledger.db`. |
/// | S4 | Marker `{newId, 1, ready, cleanup {retiredKeyAlias, restoreId}}`. |
/// | S5 | Retired key deleted, `staging/<id>/` deleted, marker without a journal. |
///
/// [RestoreSwap.resume] decides only from durable facts (marker phase and
/// which of `ledger.db`, `previous.db` and `restored.db` exist), per the
/// data-model resume table: before S3 it rolls back to exactly the old
/// dataset, from S3 it rolls forward to exactly the restored one after
/// checking that `ledger.db` opens with the new key. Any other combination
/// is reported as `markerInvalid` and nothing is touched. The live dataset
/// is never partially overwritten: files only move as whole files by
/// atomic rename inside the dataset directory.
///
/// Every path is fixed: the dataset directory plus a validated 32-hex
/// restore ID. Preparation records one `restore_provenance` row (schema v3)
/// in `restored.db` after any migration: the restore ID, the restore time,
/// and the backup's origin dataset, creation time, container and schema
/// versions. Rows from earlier restores travel with the backup.
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../../platform/dataset_bootstrap.dart';
import '../../../platform/key_store.dart';
import '../../ledger/data/encrypted_connection.dart';
import '../../ledger/data/ledger_database.dart';
import '../../ledger/data/migrations.dart';
import '../domain/backup_container.dart' show backupContainerVersion;
import '../domain/passphrase_policy.dart';
import '../domain/recovery_outcomes.dart';
import 'outbox_store.dart';
import 'restore_stager.dart';

/// Why a replace was refused before anything was journalled.
enum RestoreRefusal {
  /// The confirmation does not name this staged restore.
  notConfirmed,

  /// The dataset is unavailable: replacing it needs the 002 reset
  /// confirmation for its identity (FR-019).
  resetConfirmationRequired,

  /// The reset confirmation names another identity than the marker.
  identityConflict,

  /// There is no ready dataset with a live file to replace, or a restore
  /// or deletion is already pending.
  datasetNotReplaceable,

  /// The app was backgrounded or locked before S0.
  cancelled,
}

sealed class RestoreReplaceResult {
  const RestoreReplaceResult();
}

/// The restored dataset is live under [identity] and a fresh key.
final class RestoreCompleted extends RestoreReplaceResult {
  const RestoreCompleted(this.identity);

  final DatasetIdentity identity;

  @override
  String toString() => 'RestoreCompleted';
}

/// Nothing was changed.
final class RestoreRefused extends RestoreReplaceResult {
  const RestoreRefused(this.reason);

  final RestoreRefusal reason;

  @override
  String toString() => 'RestoreRefused(${reason.name})';
}

/// The restore did not complete; the old dataset is live, or (if even the
/// rollback could not finish) the journal resumes at the next launch.
final class RestoreFailed extends RestoreReplaceResult {
  const RestoreFailed(this.outcome, {this.beforeS0 = false});

  final RecoveryOutcome outcome;

  /// The failure came before S0 (no journal was written): the staged copy
  /// is still in place and the caller removes it. After S0 the journal owns
  /// staging, which may hold the previous dataset; never remove it then.
  final bool beforeS0;

  @override
  String toString() => 'RestoreFailed(${outcome.name})';
}

const String _previousName = 'previous.db';
const String _restoredName = 'restored.db';

/// Facts were not one of the resume table rows: touch nothing.
final class _Inconsistent implements Exception {
  const _Inconsistent();
}

/// An exception thrown by the test hook, carried past every handler so a
/// simulated process death leaves the persisted state exactly as it is.
final class _HookAbort implements Exception {
  const _HookAbort(this.error, this.stackTrace);

  final Object error;
  final StackTrace stackTrace;
}

class RestoreSwap implements DatasetMaintenance {
  RestoreSwap({
    required this._files,
    required this._keyStore,
    this._opener = const NativeEncryptedDatabaseOpener(),
    this._plan = LedgerMigrationPlan.current,
    DateTime Function()? clock,
    Random? random,
    @visibleForTesting this._onStep,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final DatasetFileSystem _files;
  final KeyStore _keyStore;
  final EncryptedDatabaseOpener _opener;
  final LedgerMigrationPlan _plan;

  /// Restore time recorded in `restore_provenance` (audit only).
  final DateTime Function() _clock;
  final Random _random;

  /// Test seam called after every durable step. An exception thrown here
  /// propagates unchanged and skips every handler, modelling process death.
  final Future<void> Function(String step)? _onStep;

  String get _directory => _files.directoryPath;

  String _staging(String restoreId) {
    if (!DatasetMarker.isValidDatasetId(restoreId)) {
      throw ArgumentError.value(restoreId, 'restoreId');
    }
    return p.join(
      _directory,
      IoDatasetFileSystem.stagingDirectoryName,
      restoreId,
    );
  }

  String _live([String suffix = '']) => '${_files.databasePath}$suffix';
  String _previous(String id, [String suffix = '']) =>
      p.join(_staging(id), '$_previousName$suffix');
  String _restored(String id, [String suffix = '']) =>
      p.join(_staging(id), '$_restoredName$suffix');

  /// Every path this class touches for [restoreId] (regression tests).
  @visibleForTesting
  List<String> pathsFor(String restoreId) => [
    _staging(restoreId),
    for (final suffix in ['', ...IoDatasetFileSystem.sidecarSuffixes]) ...[
      _live(suffix),
      _previous(restoreId, suffix),
      _restored(restoreId, suffix),
    ],
  ];

  // ---------------------------------------------------------------------
  // Forward procedure

  /// Replaces the dataset with [staged] under [owner]'s lock. [quiesce]
  /// withdraws and closes the live session (S1). [expectedIdentity], when
  /// given (reset confirmation of an unavailable dataset), must match the
  /// marker. [key] stays owned by the caller.
  Future<RestoreReplaceResult> replace(
    StagedRestore staged,
    PassphraseKey key, {
    required DatasetBootstrap owner,
    required Future<void> Function() quiesce,
    DatasetIdentity? expectedIdentity,
  }) => owner.runExclusive(() async {
    try {
      return await _replace(staged, key, quiesce, expectedIdentity);
    } on _HookAbort catch (abort) {
      Error.throwWithStackTrace(abort.error, abort.stackTrace);
    }
  });

  Future<RestoreReplaceResult> _replace(
    StagedRestore staged,
    PassphraseKey key,
    Future<void> Function() quiesce,
    DatasetIdentity? expectedIdentity,
  ) async {
    final DatasetMarker old;
    try {
      final marker = await _readMarker();
      if (marker == null ||
          marker.lifecycle != DatasetLifecycle.ready ||
          marker.hasJournal ||
          !await _exists(_live()) ||
          staged.directory != _staging(staged.restoreId) ||
          !await _exists(staged.payloadPath)) {
        return const RestoreRefused(RestoreRefusal.datasetNotReplaceable);
      }
      old = marker;
    } on _HookAbort {
      rethrow;
    } on Object {
      return const RestoreFailed(RecoveryOutcome.ioFailure, beforeS0: true);
    }
    if (expectedIdentity != null &&
        (expectedIdentity.datasetId != old.datasetId ||
            expectedIdentity.generation != old.generation)) {
      return const RestoreRefused(RestoreRefusal.identityConflict);
    }

    var newId = _randomHex();
    while (newId == old.datasetId) {
      newId = _randomHex();
    }
    final journal = RestoreJournal(
      restoreId: staged.restoreId,
      newDatasetId: newId,
      phase: RestorePhase.prepared,
    );
    // S0: from here every interruption resumes from the journal.
    try {
      await _files.writeMarker(old.withRestore(journal).encode());
    } on Object {
      return const RestoreFailed(RecoveryOutcome.ioFailure, beforeS0: true);
    }
    await _step('s0');

    try {
      final failure = await _prepare(staged, key, journal);
      if (failure != null) return await _settleAfterFailure(newId, failure);

      // S1: quiesce and close the live session.
      await quiesce();
      if (NativeEncryptedDatabaseOpener.isOwned(_files.databasePath)) {
        return await _settleAfterFailure(newId);
      }
      await _step('s1');

      final swapping = old.withRestore(
        journal.withPhase(RestorePhase.swapping),
      );
      await _files.writeMarker(swapping.encode());
      await _step('swapping');

      // S2: sidecars first, so an absent ledger.db means all moved.
      for (final suffix in IoDatasetFileSystem.sidecarSuffixes) {
        if (await _exists(_live(suffix))) {
          await _move(_live(suffix), _previous(journal.restoreId, suffix));
          await _step('s2:$suffix');
        }
      }
      await _move(_live(), _previous(journal.restoreId));
      await _step('s2:main');

      // S3
      await _swapIn(journal.restoreId);
      await _step('s3');

      await _rollForward(swapping);
      return RestoreCompleted(
        DatasetIdentity(newId, RestoreJournal.newGeneration),
      );
    } on _HookAbort {
      rethrow;
    } on Object {
      return _settleAfterFailure(newId);
    }
  }

  /// Settles from durable facts after a failure in the forward procedure,
  /// taking the same decision as the next launch: rolled back reports
  /// [failure], rolled forward to [newId] reports completion. If even that
  /// fails, the journal stays and the next launch resumes.
  Future<RestoreReplaceResult> _settleAfterFailure(
    String newId, [
    RecoveryOutcome failure = RecoveryOutcome.ioFailure,
  ]) async {
    try {
      final marker = await _readMarker();
      if (marker != null && marker.hasJournal) {
        if (await _resume(marker) != null) {
          return const RestoreFailed(RecoveryOutcome.ioFailure);
        }
      }
      final settled = await _readMarker();
      if (settled != null &&
          !settled.hasJournal &&
          settled.datasetId == newId) {
        return RestoreCompleted(
          DatasetIdentity(settled.datasetId, settled.generation),
        );
      }
    } on _HookAbort {
      rethrow;
    } on Object {
      return const RestoreFailed(RecoveryOutcome.ioFailure);
    }
    return RestoreFailed(failure);
  }

  /// P: key, restored copy, identity rewrite, migration and verification.
  /// Returns null on success or the outcome to report after rollback.
  Future<RecoveryOutcome?> _prepare(
    StagedRestore staged,
    PassphraseKey key,
    RestoreJournal journal,
  ) async {
    final newKey = generateDatasetKey(_random);
    try {
      final KeyWriteResult written;
      try {
        written = await _keyStore.write(journal.newKeyAlias, newKey);
      } on Object {
        return RecoveryOutcome.ioFailure;
      }
      if (written != KeyWriteResult.written) return RecoveryOutcome.ioFailure;
      await _step('prepare:key');

      final payloadPath = staged.payloadPath;
      final restoredPath = _restored(journal.restoreId);
      final kdfIter = staged.header.kdfIter;
      final passphrase = key.use(Uint8List.fromList);
      final copyKey = Uint8List.fromList(newKey);
      final newId = journal.newDatasetId;
      final RecoveryOutcome? copied;
      try {
        copied = await Isolate.run(
          () => _copyIntoRestored(
            payloadPath,
            passphrase,
            kdfIter,
            restoredPath,
            copyKey,
            newId,
          ),
        );
      } finally {
        passphrase.fillRange(0, passphrase.length, 0);
        copyKey.fillRange(0, copyKey.length, 0);
      }
      if (copied != null) return copied;
      await _step('prepare:copy');

      final verified = await _verifyRestored(
        restoredPath,
        newKey,
        newId,
        staged,
      );
      if (verified != null) return verified;
      for (final suffix in IoDatasetFileSystem.sidecarSuffixes) {
        if (await _exists(_restored(journal.restoreId, suffix))) {
          return RecoveryOutcome.ioFailure;
        }
      }
      await _step('prepare:verify');
      return null;
    } finally {
      newKey.fillRange(0, newKey.length, 0);
    }
  }

  /// Opens `restored.db` through the production opener and the ledger
  /// schema checks under the new identity, running the existing migrations
  /// when the staged schema is older, then records the provenance row.
  Future<RecoveryOutcome?> _verifyRestored(
    String path,
    Uint8List key,
    String newId,
    StagedRestore staged,
  ) async {
    final opened = await _opener.open(
      path,
      Uint8List.fromList(key),
      EncryptedOpenMode.openExisting,
    );
    final EncryptedLedgerConnection handle;
    switch (opened) {
      case EncryptedOpenFailed(:final failure):
        return failure == EncryptedOpenFailure.ioFailure ||
                failure == EncryptedOpenFailure.alreadyOpen
            ? RecoveryOutcome.ioFailure
            : RecoveryOutcome.damaged;
      case EncryptedOpenSuccess(:final connection):
        handle = connection;
    }
    final db = LedgerDatabase(
      handle.connection,
      identity: LedgerDatasetIdentity(newId, RestoreJournal.newGeneration),
      clock: _clock,
      plan: _plan,
    );
    try {
      return switch (await db.verifyOpen()) {
        LedgerOpenOutcome.ready => await _recordProvenance(db, staged),
        LedgerOpenOutcome.schemaTooNew => RecoveryOutcome.incompatibleNewer,
        LedgerOpenOutcome.migrationFailed => RecoveryOutcome.incompatibleOlder,
        LedgerOpenOutcome.ioFailure => RecoveryOutcome.ioFailure,
        LedgerOpenOutcome.unknownSchema ||
        LedgerOpenOutcome.identityMismatch ||
        LedgerOpenOutcome.integrityFailure => RecoveryOutcome.damaged,
      };
    } finally {
      try {
        await db.close();
      } on Object {
        // Released by the handle close below.
      }
      await handle.close();
    }
  }

  /// Appends this restore's `restore_provenance` row (codes, IDs and
  /// instants only). Schemas before v3 have no table: the plan migrates the
  /// restored file to the build's schema before this runs.
  static Future<RecoveryOutcome?> _recordProvenance(
    LedgerDatabase db,
    StagedRestore staged,
  ) async {
    if (db.schemaVersion < captureSchemaVersion) return null;
    try {
      await db
          .into(db.restoreProvenance)
          .insert(
            RestoreProvenanceCompanion.insert(
              restoreId: staged.restoreId,
              restoredAtUtc: db.nowUtcMicros(),
              originDatasetId: staged.manifest.originDatasetId,
              backupCreatedAtUtc: staged.manifest.createdAtUtc
                  .toUtc()
                  .microsecondsSinceEpoch,
              containerVersion: backupContainerVersion,
              sourceSchemaVersion: staged.manifest.schemaVersion,
            ),
          );
      return null;
    } on Object catch (error) {
      return storageOutcome(error);
    }
  }

  // ---------------------------------------------------------------------
  // Resume (DatasetMaintenance)

  @override
  Future<DatasetUnavailableReason?> resume(DatasetMarker marker) async {
    try {
      return await _resume(marker);
    } on _HookAbort catch (abort) {
      Error.throwWithStackTrace(abort.error, abort.stackTrace);
    }
  }

  Future<DatasetUnavailableReason?> _resume(DatasetMarker marker) async {
    try {
      if (marker.lifecycle != DatasetLifecycle.ready) {
        return DatasetUnavailableReason.markerInvalid;
      }
      if (marker.cleanup case final cleanup?) {
        if (!await _exists(_live()) ||
            await _exists(_restored(cleanup.restoreId))) {
          return DatasetUnavailableReason.markerInvalid;
        }
        await _finishCleanup(marker, cleanup);
        return null;
      }
      final journal = marker.restore;
      if (journal == null) return null;
      final id = journal.restoreId;
      final live = await _exists(_live());
      final previous = await _exists(_previous(id));
      final restored = await _exists(_restored(id));
      switch (journal.phase) {
        case RestorePhase.prepared when live && !previous:
          await _rollBack(marker, journal);
          return null;
        case RestorePhase.swapping when !live && previous && restored:
        case RestorePhase.swapping when live && !previous && restored:
          await _rollBack(marker, journal);
          return null;
        case RestorePhase.swapping when live && previous && !restored:
          final reason = await _opensWithNewKey(journal);
          if (reason != null) return reason;
          await _rollForward(marker);
          return null;
        default:
          return DatasetUnavailableReason.markerInvalid;
      }
    } on _HookAbort {
      rethrow;
    } on _Inconsistent {
      return DatasetUnavailableReason.markerInvalid;
    } on _KeyFailure catch (failure) {
      return failure.reason;
    } on Object {
      return DatasetUnavailableReason.ioFailure;
    }
  }

  /// Moves the old files back (sidecars first) and records phase
  /// `prepared` again, then removes staging and the new key, then clears the
  /// journal. Each intermediate state is a resume-table row, so an
  /// interrupted rollback resumes.
  Future<void> _rollBack(DatasetMarker marker, RestoreJournal journal) async {
    final id = journal.restoreId;
    for (final suffix in [...IoDatasetFileSystem.sidecarSuffixes, '']) {
      if (await _exists(_previous(id, suffix))) {
        await _move(_previous(id, suffix), _live(suffix));
        await _step('rollback:move${suffix.isEmpty ? ':main' : suffix}');
      }
    }
    if (journal.phase != RestorePhase.prepared) {
      await _files.writeMarker(
        marker.withRestore(journal.withPhase(RestorePhase.prepared)).encode(),
      );
      await _step('rollback:prepared');
    }
    await _deleteTree(_staging(id));
    await _step('rollback:staging');
    await _deleteKey(journal.newKeyAlias);
    await _step('rollback:key');
    await _files.writeMarker(marker.withoutJournal().encode());
    await _step('rollback:marker');
  }

  /// S4 then S5 from a `swapping` marker whose new file is live.
  Future<void> _rollForward(DatasetMarker swapping) async {
    final journal = swapping.restore!;
    final cleanup = DatasetMarker(
      datasetId: journal.newDatasetId,
      generation: RestoreJournal.newGeneration,
      lifecycle: DatasetLifecycle.ready,
      cleanup: CleanupJournal(
        retiredKeyAlias: swapping.keyAlias,
        restoreId: journal.restoreId,
      ),
    );
    await _files.writeMarker(cleanup.encode());
    await _step('s4');
    await _finishCleanup(cleanup, cleanup.cleanup!);
  }

  /// S5: retired key, staging, then the marker without a journal.
  Future<void> _finishCleanup(
    DatasetMarker marker,
    CleanupJournal cleanup,
  ) async {
    await _deleteKey(cleanup.retiredKeyAlias);
    await _step('s5:key');
    await _deleteTree(_staging(cleanup.restoreId));
    await _step('s5:staging');
    await _files.writeMarker(marker.withoutJournal().encode());
    await _step('s5:marker');
  }

  /// S3: requires that no live sidecar and no sidecar of the restored file
  /// exists, so no stale journal can ever be applied to the new file.
  Future<void> _swapIn(String restoreId) async {
    for (final suffix in IoDatasetFileSystem.sidecarSuffixes) {
      if (await _exists(_live(suffix)) ||
          await _exists(_restored(restoreId, suffix))) {
        throw const _Inconsistent();
      }
    }
    await _move(_restored(restoreId), _live());
  }

  /// Before rolling forward: `ledger.db` must open with the new key.
  Future<DatasetUnavailableReason?> _opensWithNewKey(
    RestoreJournal journal,
  ) async {
    final KeyReadResult read;
    try {
      read = await _keyStore.read(journal.newKeyAlias);
    } on Object {
      return DatasetUnavailableReason.keyStoreFailure;
    }
    switch (read) {
      case KeyPresent(:final key):
        final opened = await _opener.open(
          _files.databasePath,
          key,
          EncryptedOpenMode.openExisting,
        );
        key.fillRange(0, key.length, 0);
        switch (opened) {
          case EncryptedOpenSuccess(:final connection):
            await connection.close();
            return null;
          case EncryptedOpenFailed(failure: EncryptedOpenFailure.ioFailure):
            return DatasetUnavailableReason.ioFailure;
          case EncryptedOpenFailed():
            return DatasetUnavailableReason.markerInvalid;
        }
      case KeyLocked():
        return DatasetUnavailableReason.keyLocked;
      case KeyStoreFailure():
        return DatasetUnavailableReason.keyStoreFailure;
      case KeyAbsent() || KeyCorrupt():
        return DatasetUnavailableReason.markerInvalid;
    }
  }

  // ---------------------------------------------------------------------
  // Launch sweep (DatasetMaintenance)

  /// Removes `capture_tmp/` and `staging/` and the outbox work files and
  /// `outbox/tmp/`. Verified containers stay. Only called by the bootstrap
  /// while no journal is pending, so no staging directory is in use.
  @override
  Future<void> sweep() async {
    await OutboxStore(_directory).sweep();
    for (final name in [
      IoDatasetFileSystem.captureTmpDirectoryName,
      IoDatasetFileSystem.stagingDirectoryName,
    ]) {
      await _deleteTree(p.join(_directory, name));
    }
  }

  // ---------------------------------------------------------------------
  // Helpers

  Future<void> _step(String name) async {
    final hook = _onStep;
    if (hook == null) return;
    try {
      await hook(name);
    } on Object catch (error, stackTrace) {
      throw _HookAbort(error, stackTrace);
    }
  }

  Future<DatasetMarker?> _readMarker() async =>
      switch (await _files.readMarker()) {
        MarkerText(:final text) => DatasetMarker.decode(text),
        MarkerMissing() => null,
      };

  /// Only ENOENT is absence; any other stat failure is an I/O error.
  static Future<bool> _exists(String path) async =>
      await FileSystemEntity.type(path, followLinks: false) !=
      FileSystemEntityType.notFound;

  /// Atomic rename inside the dataset directory; never over a file.
  static Future<void> _move(String from, String to) async {
    if (await _exists(to)) throw const _Inconsistent();
    await File(from).rename(to);
  }

  static Future<void> _deleteTree(String path) async {
    try {
      await Directory(path).delete(recursive: true);
    } on PathNotFoundException {
      return;
    }
  }

  Future<void> _deleteKey(String alias) async {
    final KeyDeleteResult result;
    try {
      result = await _keyStore.delete(alias);
    } on Object {
      throw const _KeyFailure(DatasetUnavailableReason.keyStoreFailure);
    }
    switch (result) {
      case KeyDeleteResult.deleted:
        return;
      case KeyDeleteResult.locked:
        throw const _KeyFailure(DatasetUnavailableReason.keyLocked);
      case KeyDeleteResult.failed:
        throw const _KeyFailure(DatasetUnavailableReason.keyStoreFailure);
    }
  }

  String _randomHex() {
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

final class _KeyFailure implements Exception {
  const _KeyFailure(this.reason);

  final DatasetUnavailableReason reason;
}

/// Copies the staged payload into a new `restored.db` keyed with [newKey]
/// at the default KDF (the live settings), rewrites the dataset identity and
/// drops the manifest, in one transaction. Runs on a background isolate and
/// zero-fills its key copies.
Future<RecoveryOutcome?> _copyIntoRestored(
  String payloadPath,
  Uint8List passphrase,
  int kdfIter,
  String restoredPath,
  Uint8List newKey,
  String newDatasetId,
) async {
  Database? payload;
  Database? target;
  try {
    for (final suffix in ['', ...IoDatasetFileSystem.sidecarSuffixes]) {
      final leftover = File('$restoredPath$suffix');
      if (leftover.existsSync()) leftover.deleteSync();
    }
    payload = sqlite3.open(payloadPath, mode: OpenMode.readOnly);
    final payloadKeyed = keyBackupConnection(
      payload,
      passphrase,
      kdfIter: kdfIter,
    );
    passphrase.fillRange(0, passphrase.length, 0);
    target = sqlite3.open(restoredPath, mode: OpenMode.readWriteCreate);
    final targetKeyed = keyBackupConnection(target, newKey);
    newKey.fillRange(0, newKey.length, 0);
    if (!payloadKeyed || !targetKeyed) return RecoveryOutcome.ioFailure;

    await payload.backup(target, nPage: -1).drain<void>();
    payload.close();
    payload = null;

    target.execute('BEGIN IMMEDIATE');
    final trigger = target.select(
      "SELECT sql FROM sqlite_master WHERE type = 'trigger' AND "
      "name = 'dataset_meta_identity'",
    );
    if (trigger.isNotEmpty) {
      target.execute('DROP TRIGGER dataset_meta_identity');
    }
    target.execute(
      'UPDATE dataset_meta SET dataset_id = ?, generation = ? '
      'WHERE singleton = 1',
      [newDatasetId, RestoreJournal.newGeneration],
    );
    if (target.updatedRows != 1) {
      target.execute('ROLLBACK');
      return RecoveryOutcome.damaged;
    }
    if (trigger.isNotEmpty) {
      target.execute(trigger.single['sql'] as String);
    }
    target.execute('DROP TABLE backup_manifest');
    target.execute('COMMIT');
    final check = target.select('PRAGMA integrity_check');
    if (check.length != 1 || check.single.values.single != 'ok') {
      return RecoveryOutcome.damaged;
    }
    return null;
  } on SqliteException catch (e) {
    final outcome = storageOutcome(e);
    return outcome == RecoveryOutcome.storageFull
        ? outcome
        : (e.resultCode == 11 || e.resultCode == 26
              ? RecoveryOutcome.damaged
              : RecoveryOutcome.ioFailure);
  } on FileSystemException catch (e) {
    return storageOutcome(e);
  } finally {
    passphrase.fillRange(0, passphrase.length, 0);
    newKey.fillRange(0, newKey.length, 0);
    payload?.close();
    target?.close();
  }
}
