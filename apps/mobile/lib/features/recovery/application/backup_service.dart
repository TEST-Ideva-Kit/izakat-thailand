/// The backup service (005 plan "Backup container and procedure"; FR-011 to
/// FR-015).
///
/// 1. Preflight: an open session, the retention limit, the device key of the
///    marker's dataset.
/// 2. Snapshot under the ledger write gate (the repository's serial queue):
///    concurrent writes wait; the live file is only read. The manifest's
///    `policy_ids` are the 004 policy IDs saved assessments reference,
///    read under the same gate, so they describe exactly the snapshot.
/// 3. Container written and flushed as `outbox/<id>.izkbak.part`.
/// 4. Verify: the work file is staged and passes restore validation V1–V7,
///    and its manifest equals the one written. Only then does it get its
///    final name (atomic rename), so a listed container is always verified
///    and an interrupted backup never leaves a file that looks complete.
/// 5. History (codes only), then retention: the oldest container is removed
///    only after the new one is verified, and only when the caller
///    confirmed replacing it.
///
/// Backgrounding closes the session; the backup notices at the next step
/// and cancels, removing its work files. Termination leaves only work
/// files and staging, removed by the launch sweep. Nothing is logged;
/// results carry codes, counts and the outbox name, never content, a path
/// or the passphrase.
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../platform/dataset_bootstrap.dart';
import '../../../platform/key_store.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_database.dart';
import '../../ledger/data/migrations.dart';
import '../../zakat/data/planning_queries.dart' show referencedPolicyIdsOf;
import '../data/backup_writer.dart';
import '../data/outbox_store.dart';
import '../data/restore_stager.dart';
import '../domain/backup_container.dart';
import '../domain/backup_manifest.dart';
import '../domain/passphrase_policy.dart';
import '../domain/recovery_outcomes.dart';

/// Result code of one backup attempt (the `backup_history.outcome` code).
enum BackupOutcome {
  /// Written, verified and listed in the outbox.
  verified,

  /// Backgrounded or locked during the backup; nothing was kept.
  cancelled,

  /// [maxVerifiedBackups] exist and replacing the oldest was not confirmed.
  retentionLimit,

  /// No open dataset (locked, backgrounded, unavailable).
  storageUnavailable,
  storageFull,
  ioFailure,

  /// The written container did not pass restore validation.
  verificationFailed,
}

/// Coarse progress for the UI.
enum BackupStage { snapshot, container, verifying, done }

final class BackupResult {
  const BackupResult(
    this.outcome, {
    this.name,
    this.manifest,
    this.removedName,
  });

  final BackupOutcome outcome;

  /// The outbox name of the verified container.
  final String? name;

  /// Created-at, versions and counts only (shown as "Created and verified").
  final BackupManifest? manifest;

  /// The oldest container removed after confirmation, if any.
  final String? removedName;

  @override
  String toString() => 'BackupResult(${outcome.name})';
}

enum BackupHistoryKind { backup, restore, restoreSource }

/// One `backup_history` row (005 data-model): codes, versions, counts,
/// instants and the outbox name only. No path, passphrase or amount.
final class BackupHistoryEntry {
  const BackupHistoryEntry({
    required this.kind,
    required this.outcome,
    required this.createdAtUtc,
    this.containerVersion = backupContainerVersion,
    this.schemaVersion,
    this.ledgerRevision,
    this.verifiedAtUtc,
    this.outboxName,
  });

  final BackupHistoryKind kind;
  final BackupOutcome outcome;
  final int containerVersion;
  final int? schemaVersion;
  final int? ledgerRevision;
  final DateTime createdAtUtc;
  final DateTime? verifiedAtUtc;
  final String? outboxName;

  @override
  String toString() =>
      'BackupHistoryEntry(${kind.name}, ${outcome.name}, '
      'v$containerVersion, $outboxName)';
}

/// Where backup outcomes are recorded: `LedgerBackupHistoryLog` writes the
/// `backup_history` table (schema v3). History is advisory: a log that
/// cannot write never changes a backup's outcome.
abstract interface class BackupHistoryLog {
  Future<void> record(BackupHistoryEntry entry);
}

/// Simulated process death from the test hook: skips every handler.
final class _HookAbort implements Exception {
  const _HookAbort(this.error, this.stackTrace);

  final Object error;
  final StackTrace stackTrace;
}

final class _Stop implements Exception {
  const _Stop(this.outcome);

  final BackupOutcome outcome;
}

class BackupService {
  BackupService({
    required this._store,
    required this._files,
    required this._keyStore,
    required this._clock,
    required this._appVersion,
    this._history,
    this._kdfIter = defaultKdfIter,
    Random? random,
    @visibleForTesting this._onStep,
  }) : _random = random ?? Random.secure();

  final LedgerStoreAccess _store;
  final DatasetFileSystem _files;
  final KeyStore _keyStore;
  final Clock _clock;

  /// Build name and number, such as `1.0.0+1`.
  final String _appVersion;
  final BackupHistoryLog? _history;

  /// PBKDF2 iterations written; 600,000 (D-05). Tests of procedure
  /// boundaries use the minimum accepted value to stay fast.
  final int _kdfIter;
  final Random _random;

  /// Test seam called after each step (`snapshot` runs inside the write
  /// gate before the copy). An exception thrown here propagates unchanged
  /// and skips cleanup, modelling process death.
  final Future<void> Function(String step)? _onStep;

  OutboxStore get _outbox => OutboxStore(_files.directoryPath);

  /// Creates a verified backup under [key], which stays owned by the
  /// caller. [replaceOldest] is the user's confirmation to remove the
  /// oldest of [maxVerifiedBackups] containers once the new one is verified.
  /// [isCancelled] is the user's cancel: checked at every step boundary
  /// before the rename, like backgrounding, it gives
  /// [BackupOutcome.cancelled] and removes the work files.
  Future<BackupResult> createBackup(
    PassphraseKey key, {
    bool replaceOldest = false,
    void Function(BackupStage stage)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final createdAt = _clock.nowUtc().toUtc();
    final session = _store.session;
    if (session == null || !session.isOpen) {
      return _finish(BackupOutcome.storageUnavailable, createdAt);
    }
    final List<OutboxEntry> existing;
    final Uint8List deviceKey;
    try {
      existing = await _outbox.list();
      if (existing.length >= maxVerifiedBackups && !replaceOldest) {
        return const BackupResult(BackupOutcome.retentionLimit);
      }
      final key = await _deviceKey();
      if (key == null) {
        return await _finish(BackupOutcome.storageUnavailable, createdAt);
      }
      deviceKey = key;
    } on Object catch (error) {
      return _finish(_storage(error), createdAt);
    }

    final id = _randomHex();
    String? payloadPath;
    String? containerPath;
    try {
      payloadPath = await _outbox.workFile(id, 'payload');
      containerPath = await _outbox.workFile(id, 'izkbak');
      final passphrase = key.use(Uint8List.fromList);
      onProgress?.call(BackupStage.snapshot);
      final PayloadResult written;
      try {
        final target = payloadPath;
        written = await session.repository.exclusiveLocal((db) async {
          await _step('snapshot');
          final policyIds = await _policyIdsOf(db);
          return writeBackupPayload(
            sourcePath: _files.databasePath,
            deviceKey: deviceKey,
            passphrase: passphrase,
            targetPath: target,
            kdfIter: _kdfIter,
            inputs: ManifestInputs(
              appVersion: _appVersion,
              createdAtUtc: createdAt,
              policyIds: policyIds,
              prototype: true,
            ),
          );
        });
      } finally {
        deviceKey.fillRange(0, deviceKey.length, 0);
        passphrase.fillRange(0, passphrase.length, 0);
      }
      final manifest = written.manifest;
      if (manifest == null) {
        throw _Stop(_fromRecovery(written.failure!));
      }
      await _step('payload');
      _continueWhileOpen(session, isCancelled);

      onProgress?.call(BackupStage.container);
      await writeContainer(
        payloadPath: payloadPath,
        containerPath: containerPath,
        kdfIter: _kdfIter,
        attachmentsPresent: (manifest.recordCounts['attachments'] ?? 0) > 0,
      );
      await OutboxStore.deleteWorkFile(payloadPath);
      await _step('container');
      _continueWhileOpen(session, isCancelled);

      onProgress?.call(BackupStage.verifying);
      await _verify(containerPath, key, manifest);
      await _step('verify');
      _continueWhileOpen(session, isCancelled);

      final name = await _outbox.finalize(containerPath, createdAt);
      await _step('rename');
      await _record(
        BackupHistoryEntry(
          kind: BackupHistoryKind.backup,
          outcome: BackupOutcome.verified,
          createdAtUtc: createdAt,
          schemaVersion: manifest.schemaVersion,
          ledgerRevision: manifest.ledgerRevision,
          verifiedAtUtc: _clock.nowUtc().toUtc(),
          outboxName: name,
        ),
      );
      await _step('history');

      String? removed;
      if (existing.length >= maxVerifiedBackups) {
        try {
          await _outbox.remove(existing.first.name);
          removed = existing.first.name;
        } on Object {
          // The new backup is verified and recorded: the oldest stays
          // listed and the result is still verified.
        }
      }
      onProgress?.call(BackupStage.done);
      return BackupResult(
        BackupOutcome.verified,
        name: name,
        manifest: manifest,
        removedName: removed,
      );
    } on _HookAbort catch (abort) {
      Error.throwWithStackTrace(abort.error, abort.stackTrace);
    } on Object catch (error) {
      await _discard(payloadPath, containerPath);
      return _finish(
        error is _Stop ? error.outcome : _storage(error),
        createdAt,
      );
    } finally {
      // Also on a failure before the snapshot (already zero after it).
      deviceKey.fillRange(0, deviceKey.length, 0);
    }
  }

  /// The 004 policy IDs saved assessments reference, sorted; none below
  /// the planning schema (v2), which has no assessment table.
  static Future<List<String>> _policyIdsOf(LedgerDatabase db) async {
    final meta = await db.select(db.datasetMeta).getSingle();
    if (meta.schemaVersion < planningSchemaVersion) return const [];
    return (await referencedPolicyIdsOf(db)).toList()..sort();
  }

  /// Restore validation on the exact bytes that will be renamed.
  Future<void> _verify(
    String containerPath,
    PassphraseKey key,
    BackupManifest written,
  ) async {
    final stager = RestoreStager(
      datasetDirectory: _files.directoryPath,
      currentSchemaVersion: LedgerMigrationPlan.current.targetVersion,
      random: _random,
    );
    final result = await stager.stageFile(containerPath, key);
    switch (result) {
      case StageFailed(:final outcome):
        throw _Stop(
          outcome == RecoveryOutcome.storageFull ||
                  outcome == RecoveryOutcome.ioFailure
              ? _fromRecovery(outcome)
              : BackupOutcome.verificationFailed,
        );
      case StageOk(:final staged):
        await stager.discard(staged);
        final same = _sameRows(staged.manifest.toRows(), written.toRows());
        if (!same) throw const _Stop(BackupOutcome.verificationFailed);
    }
  }

  void _continueWhileOpen(LedgerSession session, bool Function()? cancelled) {
    if (!session.isOpen ||
        !identical(_store.session, session) ||
        (cancelled?.call() ?? false)) {
      throw const _Stop(BackupOutcome.cancelled);
    }
  }

  Future<Uint8List?> _deviceKey() async {
    final read = await _files.readMarker();
    if (read is! MarkerText) return null;
    final marker = DatasetMarker.decode(read.text);
    if (marker == null ||
        marker.lifecycle != DatasetLifecycle.ready ||
        marker.hasJournal) {
      return null;
    }
    final key = await _keyStore.read(marker.keyAlias);
    return key is KeyPresent ? key.key : null;
  }

  Future<BackupResult> _finish(
    BackupOutcome outcome,
    DateTime createdAt,
  ) async {
    try {
      await _record(
        BackupHistoryEntry(
          kind: BackupHistoryKind.backup,
          outcome: outcome,
          createdAtUtc: createdAt,
        ),
      );
    } on Object {
      // History is advisory; the outcome is still reported.
    }
    return BackupResult(outcome);
  }

  Future<void> _record(BackupHistoryEntry entry) async =>
      _history?.record(entry);

  Future<void> _step(String name) async {
    final hook = _onStep;
    if (hook == null) return;
    try {
      await hook(name);
    } on Object catch (error, stackTrace) {
      throw _HookAbort(error, stackTrace);
    }
  }

  static Future<void> _discard(String? payload, String? container) async {
    for (final path in [payload, container]) {
      if (path == null) continue;
      try {
        await OutboxStore.deleteWorkFile(path);
      } on Object {
        // Swept at the next launch.
      }
    }
  }

  static BackupOutcome _storage(Object error) =>
      _fromRecovery(storageOutcome(error));

  static BackupOutcome _fromRecovery(RecoveryOutcome outcome) =>
      switch (outcome) {
        RecoveryOutcome.storageFull => BackupOutcome.storageFull,
        RecoveryOutcome.ioFailure => BackupOutcome.ioFailure,
        _ => BackupOutcome.verificationFailed,
      };

  static bool _sameRows(Map<String, String> a, Map<String, String> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  String _randomHex() {
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
