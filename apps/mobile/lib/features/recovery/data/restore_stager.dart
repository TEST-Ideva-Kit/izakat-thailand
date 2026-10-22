/// Restore staging and validation (005 plan "Restore design", V1–V7).
///
/// A candidate is copied into `izakat_dataset/staging/<restoreId>/` and
/// validated there, in this fixed order, first failure wins:
///
/// - V1–V3: container size and magic, header fields, then the SHA-256 digest
///   over header and payload while the payload is extracted to `payload.db`.
/// - V4: the payload opens with the passphrase (cipher pinned, `kdf_iter`
///   from the header); a failed first read is `wrongPassword`.
/// - V5: `application_id`, `PRAGMA integrity_check`, a well-formed manifest
///   consistent with the payload (schema version, origin dataset, counts).
/// - V6: manifest format; schema newer than this build (`incompatibleNewer`)
///   or older than the minimum (`incompatibleOlder`). Policy IDs unknown to
///   this build stay restorable and are reported for read-only display
///   (004 D-09).
/// - V7: write failures, `storageFull` for no space, otherwise `ioFailure`.
///
/// Before V1, the copy stops as soon as the source exceeds the size cap
/// ([maxBackupContainerBytes]): the source is cancelled and the candidate
/// is reported as `notABackup` (T029, imported files).
///
/// Every failure deletes the staging directory. The live dataset is never
/// opened. Nothing here logs; outcomes are codes without paths or content.
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../../platform/dataset_bootstrap.dart';
import '../../ledger/application/ports.dart' show SecureIdGenerator;
import '../../ledger/data/encrypted_connection.dart';
import '../domain/backup_container.dart';
import '../domain/backup_manifest.dart';
import '../domain/passphrase_policy.dart';
import '../domain/recovery_outcomes.dart';

/// Payload file name inside a staging directory.
const String stagedPayloadFileName = 'payload.db';
const String _containerPartName = 'container.part';

/// Largest container staged (1 GiB). Far above a synthetic-prototype
/// backup; it bounds the storage an imported file can take. A larger file
/// is not treated as a backup of this build.
const int maxBackupContainerBytes = 1024 * 1024 * 1024;

/// A validated candidate awaiting the user's replace confirmation.
final class StagedRestore {
  StagedRestore._({
    required this.restoreId,
    required this.directory,
    required this.header,
    required this.manifest,
    required List<String> unknownPolicyIds,
  }) : unknownPolicyIds = List.unmodifiable(unknownPolicyIds);

  /// Random 32 lowercase hex; names the staging directory.
  final String restoreId;
  final String directory;
  final BackupContainerHeader header;

  /// Shown to the user before confirmation: no amounts, names or notes.
  final BackupManifest manifest;

  /// 004 policy IDs this build does not know. Their snapshots are restored
  /// read-only and not re-evaluated (004 D-09).
  final List<String> unknownPolicyIds;

  /// The encrypted payload, still under the backup passphrase.
  String get payloadPath => p.join(directory, stagedPayloadFileName);

  @override
  String toString() => 'StagedRestore(v${manifest.formatVersion})';
}

sealed class StageResult {
  const StageResult();
}

final class StageOk extends StageResult {
  const StageOk(this.staged);

  final StagedRestore staged;

  @override
  String toString() => 'StageOk';
}

final class StageFailed extends StageResult {
  const StageFailed(this.outcome);

  final RecoveryOutcome outcome;

  @override
  String toString() => 'StageFailed(${outcome.name})';
}

class RestoreStager {
  RestoreStager({
    required this._datasetDirectory,
    required this._currentSchemaVersion,
    this._minimumSchemaVersion = 1,
    Set<String> knownPolicyIds = const {},
    Random? random,
    this._maxContainerBytes = maxBackupContainerBytes,
    @visibleForTesting this._onStep,
  }) : _knownPolicyIds = Set.unmodifiable(knownPolicyIds),
       _ids = SecureIdGenerator(random);

  final String _datasetDirectory;

  /// The schema version this build opens (`LedgerMigrationPlan.current`).
  final int _currentSchemaVersion;

  /// The oldest schema the existing migrations bring forward.
  final int _minimumSchemaVersion;
  final Set<String> _knownPolicyIds;
  final SecureIdGenerator _ids;

  /// The size cap of a staged container.
  final int _maxContainerBytes;

  /// Test seam called after `copy`, `extract` and `validate`. An exception
  /// thrown here is handled like a failure of that step.
  final Future<void> Function(String step)? _onStep;

  /// `izakat_dataset/staging`.
  String get stagingRoot =>
      p.join(_datasetDirectory, IoDatasetFileSystem.stagingDirectoryName);

  /// Stages the container at [path] (for example an outbox entry).
  Future<StageResult> stageFile(String path, PassphraseKey key) =>
      stage(File(path).openRead(), key);

  /// Copies [source] into a new staging directory and validates it with
  /// [key]. [key] stays owned by the caller.
  Future<StageResult> stage(Stream<List<int>> source, PassphraseKey key) async {
    final restoreId = _ids.newId();
    final directory = p.join(stagingRoot, restoreId);
    try {
      final result = await _stage(source, key, restoreId, directory);
      if (result is StageFailed) await _deleteQuietly(directory);
      return result;
    } on Object catch (error) {
      await _deleteQuietly(directory);
      return StageFailed(storageOutcome(error));
    }
  }

  /// Removes a staged candidate that will not be restored.
  Future<void> discard(StagedRestore staged) async {
    if (p.dirname(staged.directory) != stagingRoot ||
        !DatasetMarker.isValidDatasetId(staged.restoreId)) {
      throw ArgumentError('not a staging directory');
    }
    await _deleteQuietly(staged.directory);
  }

  Future<StageResult> _stage(
    Stream<List<int>> source,
    PassphraseKey key,
    String restoreId,
    String directory,
  ) async {
    await Directory(directory).create(recursive: true);
    final containerPath = p.join(directory, _containerPartName);
    if (!await _copyCapped(source, containerPath, _maxContainerBytes)) {
      return const StageFailed(RecoveryOutcome.notABackup);
    }
    await _step('copy');

    // V1–V3: header, then the digest while extracting the payload.
    final container = File(containerPath);
    final length = await container.length();
    final leading = await _readLeading(container, length);
    final decoded = BackupContainerHeader.decode(leading, fileLength: length);
    final BackupContainerHeader header;
    switch (decoded) {
      case RecoveryRejected(:final outcome):
        return StageFailed(outcome);
      case RecoveryOk(:final value):
        header = value;
    }
    final payloadPath = p.join(directory, stagedPayloadFileName);
    final digest = ContainerDigest(header);
    final payload = File(payloadPath).openWrite();
    try {
      await for (final chunk in container.openRead(backupHeaderLength)) {
        digest.add(chunk);
        payload.add(chunk);
      }
      await payload.flush();
    } finally {
      await payload.close();
    }
    await container.delete();
    if (!digest.matches()) return const StageFailed(RecoveryOutcome.damaged);
    await _step('extract');

    // V4–V6 on a background isolate (KDF and integrity check).
    final passphrase = key.use(Uint8List.fromList);
    final kdfIter = header.kdfIter;
    final _PayloadFacts facts;
    try {
      facts = await Isolate.run(
        () => _readPayload(payloadPath, passphrase, kdfIter),
      );
    } finally {
      passphrase.fillRange(0, passphrase.length, 0);
    }
    await _step('validate');
    final failure = facts.failure;
    if (failure != null) return StageFailed(failure);

    final BackupManifest manifest;
    switch (BackupManifest.fromRows(facts.manifestRows)) {
      case RecoveryRejected(:final outcome):
        return StageFailed(outcome);
      case RecoveryOk(:final value):
        manifest = value;
    }
    if (!_consistent(manifest, facts)) {
      return const StageFailed(RecoveryOutcome.damaged);
    }
    if (manifest.schemaVersion > _currentSchemaVersion) {
      return const StageFailed(RecoveryOutcome.incompatibleNewer);
    }
    if (manifest.schemaVersion < _minimumSchemaVersion) {
      return const StageFailed(RecoveryOutcome.incompatibleOlder);
    }
    return StageOk(
      StagedRestore._(
        restoreId: restoreId,
        directory: directory,
        header: header,
        manifest: manifest,
        unknownPolicyIds: [
          for (final id in manifest.policyIds)
            if (!_knownPolicyIds.contains(id)) id,
        ],
      ),
    );
  }

  /// V5: the manifest describes this payload.
  static bool _consistent(BackupManifest manifest, _PayloadFacts facts) {
    if (manifest.schemaVersion != facts.userVersion ||
        manifest.schemaVersion != facts.metaSchemaVersion ||
        manifest.originDatasetId != facts.metaDatasetId) {
      return false;
    }
    final counts = manifest.recordCounts;
    final actual = facts.recordCounts;
    return counts.length == actual.length &&
        actual.entries.every((e) => counts[e.key] == e.value);
  }

  Future<void> _step(String name) async => _onStep?.call(name);

  /// Copies [source] to [path]; false, with the source cancelled at the
  /// first chunk over [maxBytes], when it is larger. Static so that the
  /// closure captures no stager state (the payload check later runs a
  /// closure on another isolate from `_stage`).
  static Future<bool> _copyCapped(
    Stream<List<int>> source,
    String path,
    int maxBytes,
  ) async {
    final sink = File(path).openWrite();
    var copied = 0;
    try {
      await sink.addStream(
        source.takeWhile((chunk) => (copied += chunk.length) <= maxBytes),
      );
      await sink.flush();
    } finally {
      await sink.close();
    }
    return copied <= maxBytes;
  }

  static Future<List<int>> _readLeading(File file, int length) async {
    final handle = await file.open();
    try {
      return await handle.read(min(length, backupHeaderLength));
    } finally {
      await handle.close();
    }
  }

  static Future<void> _deleteQuietly(String directory) async {
    try {
      await Directory(directory).delete(recursive: true);
    } on FileSystemException {
      // Swept at the next launch.
    }
  }
}

/// Maps a storage failure to its V7 outcome: no space is `storageFull`,
/// anything else `ioFailure`. Never inspects message text.
RecoveryOutcome storageOutcome(Object error) {
  const enospc = 28; // ENOSPC on Android, iOS, macOS and Linux.
  const sqliteFull = 13;
  if (error is FileSystemException && error.osError?.errorCode == enospc) {
    return RecoveryOutcome.storageFull;
  }
  if (error is SqliteException && error.resultCode == sqliteFull) {
    return RecoveryOutcome.storageFull;
  }
  return RecoveryOutcome.ioFailure;
}

/// What V4–V5 read from a decrypted payload; no row content beyond the
/// manifest values and counts.
final class _PayloadFacts {
  const _PayloadFacts.failed(this.failure)
    : manifestRows = const {},
      userVersion = 0,
      metaSchemaVersion = null,
      metaDatasetId = null,
      recordCounts = const {};

  const _PayloadFacts({
    required this.manifestRows,
    required this.userVersion,
    required this.metaSchemaVersion,
    required this.metaDatasetId,
    required this.recordCounts,
  }) : failure = null;

  final RecoveryOutcome? failure;
  final Map<String, String> manifestRows;
  final int userVersion;
  final int? metaSchemaVersion;
  final String? metaDatasetId;
  final Map<String, int> recordCounts;
}

/// Opens [path] under the passphrase in [passphrase] and reads the V5 facts.
/// Runs on a background isolate; zero-fills its copy of the key bytes.
_PayloadFacts _readPayload(String path, Uint8List passphrase, int kdfIter) {
  Database? db;
  try {
    db = sqlite3.open(path, mode: OpenMode.readOnly);
    if (!keyBackupConnection(db, passphrase, kdfIter: kdfIter)) {
      return const _PayloadFacts.failed(RecoveryOutcome.ioFailure);
    }
    try {
      db.select('SELECT count(*) FROM sqlite_master');
    } on SqliteException {
      // The digest passed, so an undecryptable page 1 is the passphrase.
      return const _PayloadFacts.failed(RecoveryOutcome.wrongPassword);
    }
    try {
      if (db.select('PRAGMA application_id').single.values.single !=
          ledgerApplicationId) {
        return const _PayloadFacts.failed(RecoveryOutcome.damaged);
      }
      final check = db.select('PRAGMA integrity_check');
      if (check.length != 1 || check.single.values.single != 'ok') {
        return const _PayloadFacts.failed(RecoveryOutcome.damaged);
      }
      final rows = <String, String>{};
      for (final row in db.select('SELECT key, value FROM backup_manifest')) {
        final key = row['key'];
        final value = row['value'];
        if (key is! String || value is! String || rows.containsKey(key)) {
          return const _PayloadFacts.failed(RecoveryOutcome.damaged);
        }
        rows[key] = value;
      }
      final meta = db.select(
        'SELECT dataset_id, schema_version FROM dataset_meta',
      );
      if (meta.length != 1) {
        return const _PayloadFacts.failed(RecoveryOutcome.damaged);
      }
      final userVersion = db.select('PRAGMA user_version').single.values.single;
      return _PayloadFacts(
        manifestRows: rows,
        userVersion: userVersion is int ? userVersion : -1,
        metaSchemaVersion: meta.single['schema_version'] as int?,
        metaDatasetId: meta.single['dataset_id'] as String?,
        recordCounts: countManifestTables(db),
      );
    } on SqliteException catch (e) {
      return _PayloadFacts.failed(
        storageOutcome(e) == RecoveryOutcome.storageFull
            ? RecoveryOutcome.storageFull
            : RecoveryOutcome.damaged,
      );
    } on TypeError {
      return const _PayloadFacts.failed(RecoveryOutcome.damaged);
    }
  } on SqliteException {
    return const _PayloadFacts.failed(RecoveryOutcome.ioFailure);
  } finally {
    passphrase.fillRange(0, passphrase.length, 0);
    db?.close();
  }
}

/// Pins the cipher, applies `kdf_iter` (checked by reading it back, as text)
/// and keys [db] with `hexkey` of [passphrase]; temporary data stays in
/// memory. False when SQLite3MultipleCiphers is not active or the iteration
/// count did not take. Never falls back to plaintext. Used by the backup
/// writer, the stager and the restore preparation.
bool keyBackupConnection(Database db, Uint8List passphrase, {int? kdfIter}) {
  if (!isCipherReported(db.select('PRAGMA cipher'))) return false;
  db.execute("PRAGMA cipher = '$ledgerCipherName'");
  if (kdfIter != null) {
    db.execute('PRAGMA kdf_iter = $kdfIter');
    final applied = db.select('PRAGMA kdf_iter').single.values.single;
    if (parseKdfIterPragma(applied) != kdfIter) return false;
  }
  // Hex digits only: no SQL quoting, and the statement is never logged.
  db.execute("PRAGMA hexkey = '${hexKey(passphrase)}'");
  db.execute('PRAGMA temp_store = MEMORY');
  return true;
}

/// The table counted for each manifest `record_counts` key. 004
/// assessments are saved snapshots (`assessment_snapshots`, schema v2) and
/// payments are payment heads (`zakat_payments`, one row per payment; its
/// revisions are history).
const Map<String, String> manifestCountTables = {
  'accounts': 'accounts',
  'operations': 'operations',
  'operation_revisions': 'operation_revisions',
  'attachments': 'attachments',
  'capture_items': 'capture_items',
  'templates': 'templates',
  'assessments': 'assessment_snapshots',
  'payments': 'zakat_payments',
};

/// Row counts of the manifest's `record_counts` tables present in [db],
/// keyed by [BackupManifest.recordCountKeys] entry. A key whose table the
/// payload's schema lacks (for example 004 tables in a v1 payload) is
/// absent.
Map<String, int> countManifestTables(Database db) {
  final present = {
    for (final row in db.select(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    ))
      row['name'] as String,
  };
  return {
    for (final key in BackupManifest.recordCountKeys.toList()..sort())
      if (manifestCountTables[key] case final table?
          when present.contains(table))
        key: db.select('SELECT count(*) AS c FROM "$table"').single['c'] as int,
  };
}
