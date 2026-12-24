/// Encrypted, device-local store for the Golden Set Manager.
///
/// Slips never leave this vault. The database uses the same SQLite3MultipleCiphers
/// configuration as the ledger, while its random key lives in platform-protected
/// secure storage. No temporary image files are created.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:mobile/platform/key_store.dart';

const _keyAlias = 'izakat.golden-set.key.v1';
const _databaseName = 'golden-set.sqlite';
const _applicationId = 0x495A4753; // IZGS
final _id = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// Metadata and original image bytes for locally consented slip samples.
///
/// [open] creates a fresh key only when no key and no database exist. Any
/// mismatch fails closed so a lost key never silently creates another vault.
final class GoldenVault {
  GoldenVault._(this._database, this._key);

  final Database _database;
  final Uint8List _key;
  bool _closed = false;

  static Future<GoldenVault> open({
    Directory? directory,
    KeyStore? keyStore,
  }) async {
    final root =
        directory ??
        Directory(
          path.join(
            (await getApplicationSupportDirectory()).path,
            'golden-set',
          ),
        );
    if (!root.existsSync()) root.createSync(recursive: true);
    final databaseFile = File(path.join(root.path, _databaseName));
    final keys = keyStore ?? SecureKeyStore();
    final key = switch (await keys.read(_keyAlias)) {
      KeyPresent(:final key) => key,
      KeyAbsent() when !databaseFile.existsSync() => await _createKey(keys),
      KeyAbsent() => throw StateError('Golden Set key is unavailable.'),
      KeyLocked() => throw StateError('Golden Set is locked.'),
      KeyCorrupt() ||
      KeyStoreFailure() => throw StateError('Golden Set key cannot be read.'),
    };
    try {
      return GoldenVault._(_openDatabase(databaseFile.path, key), key);
    } catch (_) {
      key.fillRange(0, key.length, 0);
      rethrow;
    }
  }

  static Future<Uint8List> _createKey(KeyStore keys) async {
    final key = generateDatasetKey();
    if (await keys.write(_keyAlias, key) != KeyWriteResult.written) {
      key.fillRange(0, key.length, 0);
      throw StateError('Golden Set key cannot be stored.');
    }
    return key;
  }

  static Database _openDatabase(String databasePath, Uint8List key) {
    final database = sqlite3.open(databasePath);
    try {
      database.execute("PRAGMA cipher = 'chacha20'");
      final cipher = database.select('PRAGMA cipher');
      if (cipher.length != 1 || cipher.first.values.first != 'chacha20') {
        throw StateError('Encrypted storage is unavailable.');
      }
      database.execute("PRAGMA hexkey = '${encodeDatasetKey(key)}'");
      final applicationId =
          database.select('PRAGMA application_id').first.values.first as int;
      if (applicationId != 0 && applicationId != _applicationId) {
        throw StateError('Golden Set storage is incompatible.');
      }
      database.execute('PRAGMA application_id = $_applicationId');
      if (database.select('PRAGMA quick_check').single.values.single != 'ok') {
        throw StateError('Golden Set storage is corrupt.');
      }
      database.execute('PRAGMA temp_store = MEMORY');
      database.execute('''
        CREATE TABLE IF NOT EXISTS samples (
          id TEXT PRIMARY KEY NOT NULL,
          metadata TEXT NOT NULL,
          image BLOB NOT NULL,
          CHECK(length(id) BETWEEN 1 AND 64)
        ) STRICT
      ''');
      return database;
    } catch (_) {
      database.close();
      rethrow;
    }
  }

  /// Metadata records include [id] and never include image bytes.
  List<Map<String, dynamic>> list() {
    _ensureOpen();
    return [
      for (final row in _database.select(
        'SELECT id, metadata FROM samples ORDER BY id',
      ))
        _metadata(row['id'] as String, row['metadata'] as String),
    ];
  }

  /// A copy of a sample image. Missing samples fail closed.
  Uint8List image(String id) {
    _ensureOpen();
    _validateId(id);
    final rows = _database.select('SELECT image FROM samples WHERE id = ?', [
      id,
    ]);
    if (rows.length != 1) throw StateError('Golden Set sample is unavailable.');
    return Uint8List.fromList(rows.single['image'] as Uint8List);
  }

  /// Adds or updates metadata. Omitted [image] preserves an existing image.
  void put(String id, Map<String, dynamic> metadata, {Uint8List? image}) {
    _ensureOpen();
    _validateId(id);
    final encoded = jsonEncode(_withoutId(metadata));
    if (image == null) {
      _database.execute('UPDATE samples SET metadata = ? WHERE id = ?', [
        encoded,
        id,
      ]);
      if (_database.updatedRows == 0) {
        throw ArgumentError('New Golden Set samples need an image.');
      }
      return;
    }
    _database.execute(
      'INSERT INTO samples(id, metadata, image) VALUES (?, ?, ?) '
      'ON CONFLICT(id) DO UPDATE SET metadata = excluded.metadata, image = excluded.image',
      [id, encoded, image],
    );
  }

  /// Change queue metadata atomically without decoding the images.
  void assignBank(List<Map<String, dynamic>> queue, String bank) {
    _ensureOpen();
    _database.execute('BEGIN IMMEDIATE');
    try {
      for (final row in queue) {
        final id = row['id'] as String;
        final current = _database.select(
          'SELECT metadata FROM samples WHERE id = ?',
          [id],
        ).single;
        final data = _metadata(id, current['metadata'] as String);
        if (data['verified'] != null ||
            data['group'] != row['group'] ||
            data['queueBank'] != row['queueBank']) {
          throw StateError('Queue changed');
        }
        data.remove('id');
        if (bank.isEmpty) {
          data.remove('queueBank');
        } else {
          data['queueBank'] = bank;
        }
        put(id, data);
      }
      _database.execute('COMMIT');
    } catch (_) {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  void remove(String id) {
    _ensureOpen();
    _validateId(id);
    _database.execute('DELETE FROM samples WHERE id = ?', [id]);
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _database.close();
    _key.fillRange(0, _key.length, 0);
  }

  Map<String, dynamic> _metadata(String id, String encoded) {
    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic> || decoded.containsKey('id')) {
      throw StateError('Golden Set metadata is invalid.');
    }
    return {'id': id, ...decoded};
  }

  Map<String, dynamic> _withoutId(Map<String, dynamic> metadata) {
    if (metadata.containsKey('id')) {
      throw ArgumentError.value(metadata, 'metadata', 'must not contain id');
    }
    return Map<String, dynamic>.from(metadata);
  }

  void _ensureOpen() {
    if (_closed) throw StateError('Golden Set is closed.');
  }

  void _validateId(String id) {
    if (!_id.hasMatch(id)) throw ArgumentError.value(id, 'id');
  }
}
