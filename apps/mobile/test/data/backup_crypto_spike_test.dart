// T001 (005): backup-crypto spike on the development host. Proves that the
// bundled SQLite3MultipleCiphers 2.5.0 can copy a live `chacha20` ledger
// (random 32-byte `hexkey`, default KDF) into a passphrase-keyed backup file
// with the online backup API, and back into a freshly keyed live file that
// opens through the production opener. Device/emulator runs are deferred
// (2026-10-17 decision). Synthetic data only.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../fixtures/ledger_cases.dart';
import '../support/ledger_harness.dart';

/// Synthetic markers written into the dataset; none may appear in a backup.
const String accountMarker = 'SYNTHETIC-T001-ACCOUNT-9c41';
const String noteMarker = 'SYNTHETIC-T001-NOTE-5be2';

/// Backup KDF iterations selected in plan D-05.
const int backupKdfIter = 600000;

/// SQLite3MultipleCiphers chacha20 default (`CHACHA20_KDF_ITER_DEFAULT`).
const int chacha20DefaultKdfIter = 64007;

const String passphrase = 'synthetic backup passphrase 1';
const String thaiPassphrase = 'รหัสสำรองข้อมูลทดสอบ 2026';

final List<int> sqliteMagic = utf8.encode('SQLite format 3\u0000');

String _hex(List<int> bytes) =>
    [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();

Uint8List _randomKey() {
  final random = Random.secure();
  return Uint8List.fromList(List<int>.generate(32, (_) => random.nextInt(256)));
}

/// Opens [path] with the chacha20 scheme, an optional `kdf_iter` and
/// `hexkey(keyMaterial)`, in the order used by plan D-05.
Database openKeyed(
  String path,
  List<int> keyMaterial, {
  int? kdfIter,
  OpenMode mode = OpenMode.readWrite,
}) {
  final db = sqlite3.open(path, mode: mode);
  db.execute("PRAGMA cipher = 'chacha20'");
  if (kdfIter != null) db.execute('PRAGMA kdf_iter = $kdfIter');
  db.execute("PRAGMA hexkey = '${_hex(keyMaterial)}'");
  return db;
}

/// True only when the key decrypts every page and `integrity_check` is ok.
bool opensClean(String path, List<int> keyMaterial, {int? kdfIter}) {
  final db = openKeyed(path, keyMaterial, kdfIter: kdfIter);
  try {
    db.select('SELECT count(*) FROM sqlite_master');
    final check = db.select('PRAGMA integrity_check');
    return check.length == 1 && check.first.values.first == 'ok';
  } on SqliteException {
    return false;
  } finally {
    db.close();
  }
}

/// Full online backup in one step (the package default of 5 pages per step
/// sleeps 250 ms between steps).
Future<void> backupAll(Database from, Database to) =>
    from.backup(to, nPage: -1).drain<void>();

bool _contains(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

Map<String, List<String>> dumpRaw(Database db) => {
  for (final table in ledgerTables)
    table: [for (final row in db.select('SELECT * FROM $table')) '$row']
      ..sort(),
};

/// Reads a single integer; SQLite3MultipleCiphers reports its cipher
/// parameters (for example `PRAGMA kdf_iter`) as text.
int readInt(Database db, String sql) {
  final value = db.select(sql).first.values.first;
  return value is int ? value : int.parse(value as String);
}

void copyFlipped(String from, String to, int offset) {
  final bytes = File(from).readAsBytesSync();
  bytes[offset] ^= 0x01;
  File(to).writeAsBytesSync(bytes, flush: true);
}

/// Creates a small file with the given key settings (for keying probes).
void createProbe(String path, List<int> keyMaterial, {int? kdfIter}) {
  final db = openKeyed(
    path,
    keyMaterial,
    kdfIter: kdfIter,
    mode: OpenMode.readWriteCreate,
  );
  db.execute('CREATE TABLE probe (label TEXT)');
  db.execute("INSERT INTO probe VALUES ('synthetic probe')");
  db.close();
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}

void main() {
  late TempDataset live;
  late Map<String, List<String>> expectedTables;
  late Directory work;

  setUpAll(() async {
    live = await TempDataset.create('izakat_t001_live_');
    final ledger = await live.openReady();
    final repo = LedgerRepository(ledger.db);
    await repo.commit(
      'cmd_accounts',
      TestAccountsPayload([
        valid(
          validateNewAccount(
            id: const AccountId('cash'),
            name: '$accountMarker cash',
            typeCode: 'cash',
            currencyCode: 'THB',
          ),
        ),
        account('bank'),
      ]),
    );
    for (var i = 0; i < 120; i++) {
      await repo.commit(
        'e_$i',
        EntryPayload(
          type: i.isEven ? RoutineEntryType.income : RoutineEntryType.expense,
          accountId: AccountId(i.isEven ? 'cash' : 'bank'),
          amount: baht(100 + i),
          effectiveDate: on(3, 1 + i % 28),
          note: '$noteMarker #$i',
        ),
      );
    }
    expectedTables = await dumpTables(ledger.db);
    await ledger.close();
  });

  tearDownAll(() async {
    await live.delete();
  });

  setUp(() async {
    work = await Directory.systemTemp.createTemp('izakat_t001_work_');
  });

  tearDown(() async {
    await work.delete(recursive: true);
  });

  /// Backs the live dataset up into [target] under the backup settings.
  Future<void> writeBackup(String target, {List<int>? keyMaterial}) async {
    final source = openKeyed(live.path, testKey(), mode: OpenMode.readOnly);
    final dest = openKeyed(
      target,
      keyMaterial ?? utf8.encode(passphrase),
      kdfIter: backupKdfIter,
      mode: OpenMode.readWriteCreate,
    );
    try {
      expect(readInt(dest, 'PRAGMA kdf_iter'), backupKdfIter);
      await backupAll(source, dest);
    } finally {
      dest.close();
      source.close();
    }
  }

  test('live dataset contains the synthetic markers (positive control)', () {
    // The decrypted dataset holds both markers.
    final source = openKeyed(live.path, testKey(), mode: OpenMode.readOnly);
    try {
      final text = dumpRaw(source).values.expand((rows) => rows).join();
      expect(text, contains(accountMarker));
      expect(text, contains(noteMarker));
    } finally {
      source.close();
    }
    // The byte search finds the markers in an unkeyed (plaintext) file.
    final plainPath = p.join(work.path, 'plain.db');
    final plain = sqlite3.open(plainPath);
    try {
      plain.execute('CREATE TABLE t (v TEXT)');
      plain.execute('INSERT INTO t VALUES (?), (?)', [
        accountMarker,
        noteMarker,
      ]);
    } finally {
      plain.close();
    }
    final plainBytes = File(plainPath).readAsBytesSync();
    expect(plainBytes.sublist(0, 16), sqliteMagic);
    expect(_contains(plainBytes, utf8.encode(accountMarker)), isTrue);
    expect(_contains(plainBytes, utf8.encode(noteMarker)), isTrue);
  });

  test('forward backup: live chacha20 file -> passphrase-keyed file', () async {
    final backupPath = p.join(work.path, 'backup.payload');
    await writeBackup(backupPath);

    // Opens with the right passphrase and kdf_iter; contents identical.
    final db = openKeyed(
      backupPath,
      utf8.encode(passphrase),
      kdfIter: backupKdfIter,
    );
    try {
      expect(readInt(db, 'PRAGMA application_id'), ledgerApplicationId);
      expect(db.select('PRAGMA integrity_check').first.values.first, 'ok');
      expect(dumpRaw(db), expectedTables);
      expect(readInt(db, 'PRAGMA page_size'), 4096);
    } finally {
      db.close();
    }
    expect(
      opensClean(backupPath, utf8.encode(passphrase), kdfIter: backupKdfIter),
      isTrue,
    );
  });

  test(
    'backup fails with a wrong passphrase or the default kdf_iter',
    () async {
      final backupPath = p.join(work.path, 'backup.payload');
      await writeBackup(backupPath);

      expect(
        opensClean(backupPath, utf8.encode(passphrase), kdfIter: backupKdfIter),
        isTrue,
      );
      // Wrong passphrase (one character differs).
      expect(
        opensClean(
          backupPath,
          utf8.encode('synthetic backup passphrase 2'),
          kdfIter: backupKdfIter,
        ),
        isFalse,
      );
      // Right passphrase, default kdf_iter (not set) and explicit default.
      expect(opensClean(backupPath, utf8.encode(passphrase)), isFalse);
      expect(
        opensClean(
          backupPath,
          utf8.encode(passphrase),
          kdfIter: chacha20DefaultKdfIter,
        ),
        isFalse,
      );
      // Off by one: the count is a KDF input, not a minimum.
      expect(
        opensClean(
          backupPath,
          utf8.encode(passphrase),
          kdfIter: backupKdfIter - 1,
        ),
        isFalse,
      );
      // The live device key does not open the backup.
      expect(opensClean(backupPath, testKey()), isFalse);
      // The setting is per connection: a fresh connection reports the default.
      final fresh = sqlite3.open(p.join(work.path, 'unrelated.db'));
      try {
        fresh.execute("PRAGMA cipher = 'chacha20'");
        expect(readInt(fresh, 'PRAGMA kdf_iter'), chacha20DefaultKdfIter);
      } finally {
        fresh.close();
      }
    },
  );

  test('backup bytes: no SQLite magic, no marker; layout recorded', () async {
    final backupPath = p.join(work.path, 'backup.payload');
    await writeBackup(backupPath);
    final bytes = File(backupPath).readAsBytesSync();
    final liveBytes = File(live.path).readAsBytesSync();

    expect(bytes.length % 4096, 0);
    expect(bytes.sublist(0, 16), isNot(equals(sqliteMagic)));
    for (final marker in [accountMarker, noteMarker, 'SYNTHETIC-T001']) {
      expect(_contains(bytes, utf8.encode(marker)), isFalse, reason: marker);
      expect(_contains(liveBytes, utf8.encode(marker)), isFalse);
    }
    // Header bytes 16..23 stay plaintext in the chacha20 scheme so SQLite can
    // read the page size and reserved bytes before decryption.
    final header = bytes.sublist(16, 24);
    final liveHeader = liveBytes.sublist(16, 24);
    final pageSize = (header[0] << 8) | header[1];
    final reserved = header[4];
    expect(pageSize, 4096);
    expect(reserved, 32); // 16-byte nonce + 16-byte Poly1305 tag.
    expect(header, liveHeader);
    // Salts differ: each file has its own random 16-byte KDF salt.
    expect(bytes.sublist(0, 16), isNot(equals(liveBytes.sublist(0, 16))));
    // ignore: avoid_print
    print(
      'T001 LAYOUT ${jsonEncode({'pageSize': pageSize, 'reservedBytes': reserved, 'backupBytes': bytes.length, 'liveBytes': liveBytes.length, 'header16to23': _hex(header)})}',
    );
  });

  test('a flipped byte fails open or integrity_check', () async {
    final backupPath = p.join(work.path, 'backup.payload');
    await writeBackup(backupPath);
    final key = utf8.encode(passphrase);
    final size = File(backupPath).lengthSync();
    final offsets = <String, int>{
      'salt (page 1, byte 3)': 3,
      'page 1 payload': 200,
      'page 2 payload': 4096 + 200,
      'last page payload': size - 4096 + 100,
      'last page tag': size - 8,
    };
    for (final entry in offsets.entries) {
      final tampered = p.join(work.path, 'tampered.db');
      copyFlipped(backupPath, tampered, entry.value);
      expect(
        opensClean(tampered, key, kdfIter: backupKdfIter),
        isFalse,
        reason: entry.key,
      );
      File(tampered).deleteSync();
    }
    // Control: the untouched file still opens.
    expect(opensClean(backupPath, key, kdfIter: backupKdfIter), isTrue);
  });

  test('reverse backup into a fresh random hexkey opens via the production '
      'opener with identical contents', () async {
    final backupPath = p.join(work.path, 'backup.payload');
    await writeBackup(backupPath);

    final restored = await TempDataset.create('izakat_t001_restored_');
    try {
      final newKey = _randomKey();
      final payload = openKeyed(
        backupPath,
        utf8.encode(passphrase),
        kdfIter: backupKdfIter,
        mode: OpenMode.readOnly,
      );
      // Same settings as the production createNew path (cipher, hexkey,
      // default KDF).
      final target = openKeyed(
        restored.path,
        newKey,
        mode: OpenMode.readWriteCreate,
      );
      try {
        await backupAll(payload, target);
      } finally {
        target.close();
        payload.close();
      }

      // Neither the passphrase nor the old device key opens the restored
      // file; the new random key does.
      expect(
        opensClean(
          restored.path,
          utf8.encode(passphrase),
          kdfIter: backupKdfIter,
        ),
        isFalse,
      );
      expect(opensClean(restored.path, testKey()), isFalse);

      final result = await const NativeEncryptedDatabaseOpener().open(
        restored.path,
        Uint8List.fromList(newKey),
        EncryptedOpenMode.openExisting,
      );
      expect(result, isA<EncryptedOpenSuccess>(), reason: '$result');
      await (result as EncryptedOpenSuccess).connection.close();

      // Full schema verification (LedgerDatabase.verifyOpen) and contents.
      final ledger = await restored.openReady(key: newKey);
      try {
        expect(await dumpTables(ledger.db), expectedTables);
      } finally {
        await ledger.close();
      }
    } finally {
      await restored.delete();
    }
  });

  group('keying semantics (SQLite3MultipleCiphers 2.5.0, chacha20)', () {
    test('hexkey material goes through PBKDF2, including the live 32-byte '
        'random key', () {
      final path = p.join(work.path, 'k.db');
      final key = _randomKey();
      createProbe(path, key);
      expect(opensClean(path, key), isTrue);
      // Not used as a raw key: a different iteration count fails.
      expect(opensClean(path, key, kdfIter: 1), isFalse);
      expect(opensClean(path, key, kdfIter: chacha20DefaultKdfIter), isTrue);
      // The same material as a raw key (`x'..'` syntax) also fails.
      final raw = sqlite3.open(path);
      try {
        raw.execute("PRAGMA cipher = 'chacha20'");
        raw.execute("PRAGMA key = \"x'${_hex(key)}'\"");
        expect(
          () => raw.select('SELECT count(*) FROM sqlite_master'),
          throwsA(isA<SqliteException>()),
        );
      } finally {
        raw.close();
      }
    });

    test('hexkey(utf8(passphrase)) equals PRAGMA key with the same text', () {
      for (final text in [passphrase, thaiPassphrase]) {
        final path = p.join(work.path, 'pk-${text.length}.db');
        createProbe(path, utf8.encode(text), kdfIter: backupKdfIter);
        final db = sqlite3.open(path);
        try {
          db.execute("PRAGMA cipher = 'chacha20'");
          db.execute('PRAGMA kdf_iter = $backupKdfIter');
          db.execute("PRAGMA key = '$text'");
          expect(
            db.select('SELECT label FROM probe').single['label'],
            'synthetic probe',
          );
        } finally {
          db.close();
        }
        expect(opensClean(path, utf8.encode(text)), isFalse, reason: text);
      }
    });

    test('passphrases shaped like raw-key syntax bypass the KDF (hazard for '
        'the T012 passphrase policy)', () {
      final random = Random(1);
      String hexChars(int n) =>
          [for (var i = 0; i < n; i++) random.nextInt(16).toRadixString(16)]
              .join();
      final shaped = <String>[
        'raw:${'A' * 32}', // binary key
        'raw:${'B' * 48}', // binary key + salt
        'raw:${hexChars(64)}', // hex key
        "x'${hexChars(64)}'", // SQLCipher raw-key syntax
        "X'${hexChars(64)}'", // case-insensitive prefix
      ];
      for (final text in shaped) {
        final path = p.join(work.path, 'raw.db');
        createProbe(path, utf8.encode(text), kdfIter: backupKdfIter);
        // Opens with any iteration count: no PBKDF2 was applied.
        expect(
          opensClean(path, utf8.encode(text), kdfIter: 1),
          isTrue,
          reason: text,
        );
        File(path).deleteSync();
      }
      // Control: an ordinary passphrase of the same length is KDF-bound.
      final ordinary = 'ordinary ${'C' * 27}';
      final path = p.join(work.path, 'ordinary.db');
      createProbe(path, utf8.encode(ordinary), kdfIter: backupKdfIter);
      expect(opensClean(path, utf8.encode(ordinary), kdfIter: 1), isFalse);
    });
  });

  test('KDF open timing on the host', () async {
    final backupPath = p.join(work.path, 'backup.payload');
    final backupTimer = Stopwatch()..start();
    await writeBackup(backupPath);
    backupTimer.stop();

    double timeOpen(String path, List<int> key, int? kdfIter) {
      final s = Stopwatch()..start();
      final db = openKeyed(
        path,
        key,
        kdfIter: kdfIter,
        mode: OpenMode.readOnly,
      );
      try {
        db.select('SELECT count(*) FROM sqlite_master');
      } finally {
        db.close();
      }
      return s.elapsedMicroseconds / 1000;
    }

    final probe = sqlite3.openInMemory();
    final String mcVersion;
    try {
      mcVersion =
          probe.select('SELECT sqlite3mc_version()').single.values.first
              as String;
    } finally {
      probe.close();
    }
    expect(mcVersion, contains('2.5.0'));

    final key = utf8.encode(passphrase);
    final backupOpens = [
      for (var i = 0; i < 5; i++) timeOpen(backupPath, key, backupKdfIter),
    ];
    final liveOpens = [
      for (var i = 0; i < 5; i++) timeOpen(live.path, testKey(), null),
    ];
    final report = {
      'platform': '${Platform.operatingSystem} host (Dart VM, JIT)',
      'sqlite': sqlite3.version.libVersion,
      'sqlite3mc': mcVersion,
      'backupKdfIter': backupKdfIter,
      'backupOpenMs': backupOpens,
      'backupOpenMedianMs': _median(backupOpens),
      'liveDefaultKdfOpenMs': liveOpens,
      'liveDefaultKdfOpenMedianMs': _median(liveOpens),
      'forwardBackupIncludingTargetKdfMs': backupTimer.elapsedMilliseconds,
    };
    // ignore: avoid_print
    print('T001 TIMING ${jsonEncode(report)}');
    expect(_median(backupOpens), greaterThan(_median(liveOpens)));
  });
}
