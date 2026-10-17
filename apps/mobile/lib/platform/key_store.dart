import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Length in bytes of a dataset encryption key.
const int datasetKeyLength = 32;

/// Prefix shared by every dataset key alias owned by this app.
const String datasetKeyAliasPrefix = 'izakat.dataset.key.';

/// Generates a new dataset key from a cryptographically secure source.
///
/// The key is never derived from a device identifier or hard-coded.
Uint8List generateDatasetKey([Random? secureRandom]) {
  final random = secureRandom ?? Random.secure();
  final key = Uint8List(datasetKeyLength);
  for (var i = 0; i < key.length; i++) {
    key[i] = random.nextInt(256);
  }
  return key;
}

/// Result of reading a dataset key. Each failure is reported separately; no
/// variant ever carries a default or replacement key.
sealed class KeyReadResult {
  const KeyReadResult();
}

final class KeyPresent extends KeyReadResult {
  const KeyPresent(this.key);

  final Uint8List key;

  @override
  String toString() => 'KeyPresent(<redacted>)';
}

final class KeyAbsent extends KeyReadResult {
  const KeyAbsent();
}

/// Platform storage exists but is temporarily inaccessible (device locked).
final class KeyLocked extends KeyReadResult {
  const KeyLocked();
}

/// A value exists under the alias but is not a well-formed dataset key.
final class KeyCorrupt extends KeyReadResult {
  const KeyCorrupt();
}

/// Platform storage failed for another reason. No platform message is kept.
final class KeyStoreFailure extends KeyReadResult {
  const KeyStoreFailure();
}

enum KeyWriteResult { written, locked, failed }

/// Result of deleting one dataset key. [deleted] also covers an alias that
/// was already absent; absence must still be verified by a later read.
enum KeyDeleteResult { deleted, locked, failed }

sealed class KeyAliasListResult {
  const KeyAliasListResult();
}

final class KeyAliases extends KeyAliasListResult {
  const KeyAliases(this.aliases);

  final Set<String> aliases;
}

final class KeyAliasesLocked extends KeyAliasListResult {
  const KeyAliasesLocked();
}

final class KeyAliasesFailed extends KeyAliasListResult {
  const KeyAliasesFailed();
}

/// Platform-protected storage for per-dataset keys.
abstract interface class KeyStore {
  Future<KeyReadResult> read(String alias);

  /// Writes [key] and confirms it reads back identically through the
  /// platform API. On Android the read-back can be served from the plugin's
  /// in-memory cache, so it does not prove the value reached disk.
  Future<KeyWriteResult> write(String alias, Uint8List key);

  /// Lists app-owned dataset key aliases without returning key material.
  Future<KeyAliasListResult> listDatasetAliases();

  /// Deletes the key stored under [alias] only. A later read reporting
  /// absence is not proof of on-disk removal on Android (see [write]); a key
  /// that reappears after a kill is handled as an orphan key, which has its
  /// own confirmed reset.
  Future<KeyDeleteResult> delete(String alias);
}

/// Encodes a key for storage as lowercase hexadecimal.
String encodeDatasetKey(Uint8List key) {
  if (key.length != datasetKeyLength) {
    throw ArgumentError('dataset key must be $datasetKeyLength bytes');
  }
  final buffer = StringBuffer();
  for (final byte in key) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

final RegExp _encodedKeyPattern = RegExp(r'^[0-9a-f]{64}$');

/// Decodes a stored key, returning null when it is malformed.
Uint8List? decodeDatasetKey(String encoded) {
  if (!_encodedKeyPattern.hasMatch(encoded)) {
    return null;
  }
  final key = Uint8List(datasetKeyLength);
  for (var i = 0; i < datasetKeyLength; i++) {
    key[i] = int.parse(encoded.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return key;
}

bool _sameBytes(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// The one production configuration of platform secure storage for
/// dataset keys. Integration tests use this same constant.
///
/// Android `resetOnError` is disabled so a storage error can never silently
/// erase the key (which would orphan the encrypted dataset). iOS items are
/// device-only, non-synchronizable and readable only while unlocked.
const FlutterSecureStorage datasetSecureStorage = FlutterSecureStorage(
  aOptions: AndroidOptions(resetOnError: false),
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.unlocked_this_device,
    synchronizable: false,
  ),
);

/// [KeyStore] backed by Android Keystore-wrapped storage and the iOS Keychain
/// ([datasetSecureStorage]).
///
/// Durability note: on Android the plugin persists through
/// SharedPreferences `apply()`, which writes to disk asynchronously; the
/// read-back in [write] and the absence check after [delete] may observe the
/// plugin's in-memory state, not the file. No on-disk durability is claimed
/// on Android. A key whose deletion did not reach disk can reappear after
/// process death; it then surfaces as an orphan key (no marker, no files)
/// with an explicit confirmed reset (`DatasetDeletion.resetOrphanKeys`).
class SecureKeyStore implements KeyStore {
  SecureKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? datasetSecureStorage;

  final FlutterSecureStorage _storage;

  @override
  Future<KeyReadResult> read(String alias) async {
    final String? stored;
    try {
      stored = await _storage.read(key: alias);
    } on PlatformException {
      return await _isLocked() ? const KeyLocked() : const KeyStoreFailure();
    }
    if (stored == null) return const KeyAbsent();
    final key = decodeDatasetKey(stored);
    return key == null ? const KeyCorrupt() : KeyPresent(key);
  }

  @override
  Future<KeyWriteResult> write(String alias, Uint8List key) async {
    try {
      await _storage.write(key: alias, value: encodeDatasetKey(key));
    } on PlatformException {
      return await _isLocked() ? KeyWriteResult.locked : KeyWriteResult.failed;
    }
    final readBack = await read(alias);
    return switch (readBack) {
      KeyPresent(key: final stored) when _sameBytes(stored, key) =>
        KeyWriteResult.written,
      KeyLocked() => KeyWriteResult.locked,
      _ => KeyWriteResult.failed,
    };
  }

  @override
  Future<KeyAliasListResult> listDatasetAliases() async {
    final Map<String, String> all;
    try {
      all = await _storage.readAll();
    } on PlatformException {
      return await _isLocked()
          ? const KeyAliasesLocked()
          : const KeyAliasesFailed();
    }
    return KeyAliases(
      all.keys
          .where((alias) => alias.startsWith(datasetKeyAliasPrefix))
          .toSet(),
    );
  }

  @override
  Future<KeyDeleteResult> delete(String alias) async {
    if (!alias.startsWith(datasetKeyAliasPrefix)) return KeyDeleteResult.failed;
    try {
      await _storage.delete(key: alias);
      return KeyDeleteResult.deleted;
    } on PlatformException {
      return await _isLocked()
          ? KeyDeleteResult.locked
          : KeyDeleteResult.failed;
    }
  }

  Future<bool> _isLocked() async {
    try {
      return await _storage.isCupertinoProtectedDataAvailable() == false;
    } on PlatformException {
      return false;
    }
  }
}
