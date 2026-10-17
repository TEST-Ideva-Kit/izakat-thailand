/// Writes the encrypted backup payload and container (005 plan "Backup
/// container and procedure", steps 2–4; D-05 proven by T001).
///
/// - Payload: the online backup API copies the live file, opened read-only
///   with the device key, into a new file keyed `cipher=chacha20`,
///   `kdf_iter` (default 600,000, read back as text) and `hexkey` of the
///   passphrase bytes, in one step (`nPage: -1`; the package default sleeps
///   250 ms per 5 pages). The manifest is built from the copy, so its
///   revision and counts describe exactly the snapshot, then inserted and
///   checked with `PRAGMA integrity_check`.
/// - Container: the 80-byte header with a zero digest placeholder, then the
///   payload while hashing, then the final header; flushed before the caller
///   verifies and renames it.
///
/// Both run on background isolates. Every file is encrypted; temporary data
/// stays in memory. Key copies are zero-filled after keying. Failures are
/// codes only, never SQL, paths or content.
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../../ledger/data/encrypted_connection.dart';
import '../domain/backup_container.dart';
import '../domain/backup_manifest.dart';
import '../domain/recovery_outcomes.dart';
import 'restore_stager.dart'
    show countManifestTables, keyBackupConnection, storageOutcome;

/// Non-financial manifest inputs supplied by the service.
final class ManifestInputs {
  ManifestInputs({
    required this.appVersion,
    required this.createdAtUtc,
    required List<String> policyIds,
    required this.prototype,
  }) : policyIds = List.unmodifiable(policyIds);

  final String appVersion;
  final DateTime createdAtUtc;
  final List<String> policyIds;
  final bool prototype;
}

/// Result of [writeBackupPayload]: the manifest written, or a failure code.
final class PayloadResult {
  const PayloadResult.written(BackupManifest this.manifest) : failure = null;

  const PayloadResult.failed(RecoveryOutcome this.failure) : manifest = null;

  final BackupManifest? manifest;
  final RecoveryOutcome? failure;

  @override
  String toString() => 'PayloadResult(${failure?.name ?? 'written'})';
}

/// Copies the live database at [sourcePath] into a new passphrase-keyed
/// file at [targetPath] and adds the manifest. [deviceKey] and [passphrase]
/// are copied to the worker isolate, which zero-fills its copies after
/// keying; the caller zero-fills its own buffers.
Future<PayloadResult> writeBackupPayload({
  required String sourcePath,
  required Uint8List deviceKey,
  required Uint8List passphrase,
  required String targetPath,
  required int kdfIter,
  required ManifestInputs inputs,
}) => Isolate.run(
  () => _writePayload(
    sourcePath,
    deviceKey,
    passphrase,
    targetPath,
    kdfIter,
    inputs,
  ),
);

Future<PayloadResult> _writePayload(
  String sourcePath,
  Uint8List deviceKey,
  Uint8List passphrase,
  String targetPath,
  int kdfIter,
  ManifestInputs inputs,
) async {
  Database? source;
  Database? target;
  try {
    source = sqlite3.open(sourcePath, mode: OpenMode.readOnly);
    final sourceKeyed = keyBackupConnection(source, deviceKey);
    deviceKey.fillRange(0, deviceKey.length, 0);
    if (!sourceKeyed) {
      return const PayloadResult.failed(RecoveryOutcome.ioFailure);
    }

    target = sqlite3.open(targetPath, mode: OpenMode.readWriteCreate);
    final targetKeyed = keyBackupConnection(
      target,
      passphrase,
      kdfIter: kdfIter,
    );
    passphrase.fillRange(0, passphrase.length, 0);
    if (!targetKeyed ||
        target.select('SELECT count(*) AS c FROM sqlite_master').single['c'] !=
            0) {
      return const PayloadResult.failed(RecoveryOutcome.ioFailure);
    }

    await source.backup(target, nPage: -1).drain<void>();
    source.close();
    source = null;

    if (target.select('PRAGMA application_id').single.values.single !=
        ledgerApplicationId) {
      return const PayloadResult.failed(RecoveryOutcome.ioFailure);
    }
    final meta = target
        .select(
          'SELECT dataset_id, schema_version, ledger_revision '
          'FROM dataset_meta',
        )
        .single;
    final BackupManifest manifest;
    try {
      manifest = BackupManifest(
        appVersion: inputs.appVersion,
        schemaVersion: meta['schema_version'] as int,
        ledgerRevision: meta['ledger_revision'] as int,
        createdAtUtc: inputs.createdAtUtc,
        originDatasetId: meta['dataset_id'] as String,
        policyIds: inputs.policyIds,
        recordCounts: countManifestTables(target),
        prototype: inputs.prototype,
      );
    } on ArgumentError {
      return const PayloadResult.failed(RecoveryOutcome.ioFailure);
    }
    target.execute('BEGIN IMMEDIATE');
    target.execute(
      'CREATE TABLE backup_manifest (key TEXT PRIMARY KEY, '
      'value TEXT NOT NULL) STRICT',
    );
    final insert = target.prepare(
      'INSERT INTO backup_manifest (key, value) VALUES (?, ?)',
    );
    try {
      for (final MapEntry(:key, :value) in manifest.toRows().entries) {
        insert.execute([key, value]);
      }
    } finally {
      insert.close();
    }
    target.execute('COMMIT');
    final check = target.select('PRAGMA integrity_check');
    if (check.length != 1 || check.single.values.single != 'ok') {
      return const PayloadResult.failed(RecoveryOutcome.ioFailure);
    }
    return PayloadResult.written(manifest);
  } on SqliteException catch (e) {
    return PayloadResult.failed(storageOutcome(e));
  } on FileSystemException catch (e) {
    return PayloadResult.failed(storageOutcome(e));
  } finally {
    deviceKey.fillRange(0, deviceKey.length, 0);
    passphrase.fillRange(0, passphrase.length, 0);
    source?.close();
    target?.close();
  }
}

/// Streams the container: header with a zero digest, the payload while
/// hashing, then the final header at offset 0, and flushes. A container
/// left by an interrupted write keeps the zero digest and fails V3.
Future<void> writeContainer({
  required String payloadPath,
  required String containerPath,
  required int kdfIter,
  bool attachmentsPresent = false,
}) => Isolate.run(() async {
  final payload = File(payloadPath);
  final draft = BackupContainerHeader(
    payloadLength: await payload.length(),
    kdfIter: kdfIter,
    attachmentsPresent: attachmentsPresent,
  );
  final out = await File(containerPath).open(mode: FileMode.write);
  try {
    await out.writeFrom(draft.encode());
    final digest = ContainerDigest(draft);
    await for (final chunk in payload.openRead()) {
      digest.add(chunk);
      await out.writeFrom(chunk);
    }
    final header = draft.withDigest(digest.close());
    await out.setPosition(0);
    await out.writeFrom(header.encode());
    await out.flush();
  } finally {
    await out.close();
  }
});
