// T014 (005): restore staging and validation V1–V7 over real
// SQLite3MultipleCiphers files on the host. Every refused input yields its
// exact outcome, the live dataset (logical dump and file hash) is unchanged
// and `staging/` is empty afterwards. Synthetic data only.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/domain/backup_container.dart';
import 'package:mobile/features/recovery/domain/backup_manifest.dart';
import 'package:mobile/features/recovery/domain/recovery_outcomes.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../support/recovery_harness.dart';

/// The schema this build writes and opens; backups made here carry it.
final int _current = LedgerMigrationPlan.current.targetVersion;

void main() {
  late RecoveryHarness h;
  late Uint8List good;
  late Directory scratch;
  late Map<String, List<String>> liveDump;
  late String liveHash;

  setUpAll(() async {
    h = await RecoveryHarness.create();
    await h.seed();
    final result = await h.backupService().createBackup(newPassphraseKey());
    expect(result.outcome, BackupOutcome.verified);
    good = File(p.join(h.outbox.path, result.name!)).readAsBytesSync();
    liveDump = await h.dumpLive();
    liveHash = h.liveHash();
  });

  tearDownAll(() => h.dispose());

  setUp(() async {
    scratch = await Directory.systemTemp.createTemp('izakat_t014_');
  });

  tearDown(() async {
    // After every case: the live dataset is unchanged and staging is empty.
    expect(h.liveHash(), liveHash);
    expect(await h.dumpLive(), liveDump);
    expect(h.listUnder('staging'), isEmpty);
    await scratch.delete(recursive: true);
  });

  String write(List<int> bytes, [String name = 'candidate.izkbak']) {
    final path = p.join(scratch.path, name);
    File(path).writeAsBytesSync(bytes, flush: true);
    return path;
  }

  Future<StageResult> stageBytes(
    List<int> bytes, {
    String passphrase = testPassphrase,
    RestoreStager? stager,
  }) async {
    final key = restoreKey(passphrase);
    try {
      return await (stager ?? h.stager()).stageFile(write(bytes), key);
    } finally {
      key.dispose();
    }
  }

  Future<RecoveryOutcome> outcomeOf(
    List<int> bytes, {
    String passphrase = testPassphrase,
    RestoreStager? stager,
  }) async {
    final result = await stageBytes(
      bytes,
      passphrase: passphrase,
      stager: stager,
    );
    if (result is StageOk) {
      await h.stager().discard(result.staged);
      fail('staged unexpectedly');
    }
    return (result as StageFailed).outcome;
  }

  /// Decrypts the good payload, applies [mutate] with the passphrase and
  /// wraps it in a fresh container (valid header and digest).
  Uint8List craft(void Function(Database db) mutate) {
    final payloadPath = p.join(scratch.path, 'crafted.db');
    File(payloadPath)
        .writeAsBytesSync(good.sublist(backupHeaderLength), flush: true);
    final db = sqlite3.open(payloadPath);
    try {
      db.execute("PRAGMA cipher = 'chacha20'");
      db.execute('PRAGMA kdf_iter = $fastKdfIter');
      db.execute("PRAGMA hexkey = '${hexOf(utf8.encode(testPassphrase))}'");
      mutate(db);
    } finally {
      db.close();
    }
    return encodeContainer(
      File(payloadPath).readAsBytesSync(),
      kdfIter: fastKdfIter,
    );
  }

  void setManifest(Database db, String key, String value) => db.execute(
    'UPDATE backup_manifest SET value = ? WHERE key = ?',
    [value, key],
  );

  test('a valid container stages with its manifest; discard empties '
      'staging', () async {
    final result = await stageBytes(good);
    expect(result, isA<StageOk>(), reason: '$result');
    final staged = (result as StageOk).staged;
    expect(staged.restoreId, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(p.isWithin(h.datasetDir, staged.directory), isTrue);
    expect(staged.header.kdfIter, fastKdfIter);
    expect(staged.manifest.schemaVersion, _current);
    expect(staged.manifest.recordCounts['accounts'], 2);
    expect(staged.unknownPolicyIds, isEmpty);
    // Only the encrypted payload stays staged; no plaintext marker in it.
    expect(h.listUnder('staging'), [
      staged.restoreId,
      p.join(staged.restoreId, 'payload.db'),
    ]);
    final payload = File(staged.payloadPath).readAsBytesSync();
    for (final marker in recoveryMarkers) {
      expect(containsBytes(payload, utf8.encode(marker)), isFalse);
    }
    await h.stager().discard(staged);
  });

  test('wrong password -> wrongPassword', () async {
    expect(
      await outcomeOf(good, passphrase: otherPassphrase),
      RecoveryOutcome.wrongPassword,
    );
  });

  group('damage -> damaged', () {
    final flips = <String, int Function(int length)>{
      'header kdf_iter': (_) => 17,
      'header payload_length': (_) => 30,
      'header reserved': (_) => 40,
      'digest': (_) => 60,
      'payload salt': (_) => backupHeaderLength + 3,
      'payload page 1': (_) => backupHeaderLength + 200,
      'payload middle': (n) => backupHeaderLength + (n - 80) ~/ 2,
      'payload last byte': (n) => n - 1,
    };
    flips.forEach((name, offsetOf) {
      test('single-byte flip in $name', () async {
        final bytes = Uint8List.fromList(good);
        bytes[offsetOf(bytes.length)] ^= 0x01;
        expect(await outcomeOf(bytes), RecoveryOutcome.damaged);
      });
    });

    for (final cut in [8, 40, 79, 80, 81, 80 + 4096]) {
      test('truncated to $cut bytes', () async {
        expect(await outcomeOf(good.sublist(0, cut)), RecoveryOutcome.damaged);
      });
    }

    test('truncated by one byte', () async {
      expect(
        await outcomeOf(good.sublist(0, good.length - 1)),
        RecoveryOutcome.damaged,
      );
    });
  });

  group('not a backup -> notABackup', () {
    test('zero-length file', () async {
      expect(await outcomeOf(const []), RecoveryOutcome.notABackup);
    });

    test('plain SQLite file', () async {
      final path = p.join(scratch.path, 'plain.db');
      final db = sqlite3.open(path);
      db.execute('CREATE TABLE t (v TEXT)');
      db.close();
      expect(
        await outcomeOf(File(path).readAsBytesSync()),
        RecoveryOutcome.notABackup,
      );
    });

    test('the 002 live database file', () async {
      expect(
        await outcomeOf(File(h.files.databasePath).readAsBytesSync()),
        RecoveryOutcome.notABackup,
      );
    });
  });

  group('compatibility', () {
    test('container version 2 -> incompatibleNewer', () async {
      final bytes = Uint8List.fromList(good)..[9] = 2;
      expect(await outcomeOf(bytes), RecoveryOutcome.incompatibleNewer);
    });

    test('unknown cipher scheme -> incompatibleFormat', () async {
      final bytes = Uint8List.fromList(good)..[12] = 2;
      expect(await outcomeOf(bytes), RecoveryOutcome.incompatibleFormat);
    });

    test('schema v99 -> incompatibleNewer', () async {
      final bytes = craft((db) {
        setManifest(db, 'schema_version', '99');
        db.execute('UPDATE dataset_meta SET schema_version = 99');
        db.execute('PRAGMA user_version = 99');
      });
      expect(await outcomeOf(bytes), RecoveryOutcome.incompatibleNewer);
    });

    test('schema one above this build -> incompatibleNewer', () async {
      final newer = _current + 1;
      final bytes = craft((db) {
        setManifest(db, 'schema_version', '$newer');
        db.execute('UPDATE dataset_meta SET schema_version = $newer');
        db.execute('PRAGMA user_version = $newer');
      });
      expect(await outcomeOf(bytes), RecoveryOutcome.incompatibleNewer);
    });

    test('newer manifest format -> incompatibleNewer', () async {
      final bytes = craft(
        (db) => setManifest(
          db,
          'backup_format_version',
          '${backupFormatVersion + 1}',
        ),
      );
      expect(await outcomeOf(bytes), RecoveryOutcome.incompatibleNewer);
    });

    test('below the minimum supported schema -> incompatibleOlder', () async {
      expect(
        await outcomeOf(
          good,
          stager: h.stager(minimumSchemaVersion: _current + 1),
        ),
        RecoveryOutcome.incompatibleOlder,
      );
    });

    test('an older schema than the build is accepted for migration', () async {
      final result = await stageBytes(
        good,
        stager: h.stager(currentSchemaVersion: _current + 1),
      );
      expect(result, isA<StageOk>());
      await h.stager().discard((result as StageOk).staged);
    });

    test('unknown 004 policy IDs stage read-only (004 D-09)', () async {
      final bytes = craft(
        (db) =>
            setManifest(db, 'policy_ids', jsonEncode(['provisional-2099.1'])),
      );
      final result = await stageBytes(bytes);
      expect(result, isA<StageOk>(), reason: '$result');
      final staged = (result as StageOk).staged;
      expect(staged.unknownPolicyIds, ['provisional-2099.1']);
      await h.stager().discard(staged);
    });
  });

  group('decrypted content checks -> damaged', () {
    final mutations = <String, void Function(Database db)>{
      'manifest table missing': (db) =>
          db.execute('DROP TABLE backup_manifest'),
      'manifest has a note key': (db) =>
          db.execute("INSERT INTO backup_manifest VALUES ('note', 'x')"),
      'manifest schema differs from user_version': (db) =>
          db.execute('PRAGMA user_version = 7'),
      'record counts differ from the payload': (db) => db.execute(
        "UPDATE backup_manifest SET value = '{\"accounts\":9}' "
        "WHERE key = 'record_counts'",
      ),
      'origin dataset differs from dataset_meta': (db) => db.execute(
        "UPDATE backup_manifest SET value = '${'0' * 32}' "
        "WHERE key = 'origin_dataset_id'",
      ),
      'foreign application_id': (db) => db.execute('PRAGMA application_id = 7'),
    };
    mutations.forEach((name, mutate) {
      test(name, () async {
        expect(await outcomeOf(craft(mutate)), RecoveryOutcome.damaged);
      });
    });
  });

  group('storage failures (V7)', () {
    Future<RecoveryOutcome> failingAt(String step, Object error) async {
      final stager = h.stager(
        onStep: (s) async {
          if (s == step) throw error;
        },
      );
      return outcomeOf(good, stager: stager);
    }

    for (final step in ['copy', 'extract', 'validate']) {
      test('no space at $step -> storageFull', () async {
        expect(
          await failingAt(
            step,
            const FileSystemException('', '', OSError('', 28)),
          ),
          RecoveryOutcome.storageFull,
        );
      });

      test('another write failure at $step -> ioFailure', () async {
        expect(
          await failingAt(
            step,
            const FileSystemException('', '', OSError('', 5)),
          ),
          RecoveryOutcome.ioFailure,
        );
      });
    }

    test('an unreadable source -> ioFailure', () async {
      final key = restoreKey();
      try {
        final result = await h.stager().stage(
          Stream<List<int>>.error(const FileSystemException()),
          key,
        );
        expect((result as StageFailed).outcome, RecoveryOutcome.ioFailure);
      } finally {
        key.dispose();
      }
    });
  });

  test('outcomes and staged values carry no path or content', () async {
    expect(
      const StageFailed(RecoveryOutcome.damaged).toString(),
      'StageFailed(damaged)',
    );
    final result = await stageBytes(good);
    final staged = (result as StageOk).staged;
    expect(staged.toString(), isNot(contains(h.datasetDir)));
    await h.stager().discard(staged);
  });
}

String hexOf(List<int> bytes) =>
    [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
