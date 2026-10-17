import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/platform/key_store.dart';

/// Platform storage that fails every call, reporting whether protected data
/// (the iOS Keychain) is available. Records every delete it receives.
class _FailingStorage extends Fake implements FlutterSecureStorage {
  _FailingStorage({required this.protectedDataAvailable});

  final bool? protectedDataAvailable;
  bool availabilityThrows = false;
  final List<String> deletes = [];

  Never _fail() => throw PlatformException(code: 'synthetic-failure');

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _fail();

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _fail();

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deletes.add(key);
    _fail();
  }

  @override
  Future<Map<String, String>> readAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _fail();

  @override
  Future<bool?> isCupertinoProtectedDataAvailable() async {
    if (availabilityThrows) _fail();
    return protectedDataAvailable;
  }
}

void main() {
  const alias = '${datasetKeyAliasPrefix}0123456789abcdef0123456789abcdef.g1';
  final key = Uint8List.fromList(List<int>.generate(32, (i) => 255 - i));

  test('key encoding is strict 64-char lowercase hex', () {
    final encoded = encodeDatasetKey(key);
    expect(encoded, hasLength(64));
    expect(decodeDatasetKey(encoded), key);
    for (final bad in ['', encoded.toUpperCase(), '${encoded}00', 'zz' * 32]) {
      expect(decodeDatasetKey(bad), isNull, reason: bad);
    }
    expect(() => encodeDatasetKey(Uint8List(16)), throwsArgumentError);
  });

  test(
    'SecureKeyStore reports absent, present and corrupt separately',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final store = SecureKeyStore();
      expect(await store.read(alias), isA<KeyAbsent>());

      expect(await store.write(alias, key), KeyWriteResult.written);
      final read = await store.read(alias);
      expect((read as KeyPresent).key, key);
      expect(read.toString(), isNot(contains(encodeDatasetKey(key))));

      FlutterSecureStorage.setMockInitialValues({alias: 'not-a-key'});
      expect(await SecureKeyStore().read(alias), isA<KeyCorrupt>());
    },
  );

  test('alias listing is limited to app dataset keys', () async {
    FlutterSecureStorage.setMockInitialValues({
      alias: encodeDatasetKey(key),
      'unrelated.setting': 'x',
    });
    final listed = await SecureKeyStore().listDatasetAliases();
    expect((listed as KeyAliases).aliases, {alias});
  });

  group('platform failures map to sanitized results (security review)', () {
    test(
      'locked protected data is locked; other failures are failures',
      () async {
        final locked = SecureKeyStore(
          _FailingStorage(protectedDataAvailable: false),
        );
        expect(await locked.read(alias), isA<KeyLocked>());
        expect(await locked.write(alias, key), KeyWriteResult.locked);
        expect(await locked.delete(alias), KeyDeleteResult.locked);
        expect(await locked.listDatasetAliases(), isA<KeyAliasesLocked>());

        final failing = SecureKeyStore(
          _FailingStorage(protectedDataAvailable: true),
        );
        expect(await failing.read(alias), isA<KeyStoreFailure>());
        expect(await failing.write(alias, key), KeyWriteResult.failed);
        expect(await failing.delete(alias), KeyDeleteResult.failed);
        expect(await failing.listDatasetAliases(), isA<KeyAliasesFailed>());

        final unknown = _FailingStorage(protectedDataAvailable: null)
          ..availabilityThrows = true;
        expect(
          await SecureKeyStore(unknown).read(alias),
          isA<KeyStoreFailure>(),
        );
      },
    );

    test('delete refuses a foreign alias without touching storage', () async {
      final storage = _FailingStorage(protectedDataAvailable: true);
      final store = SecureKeyStore(storage);
      for (final foreign in ['other.app.key', 'izakat.dataset.ke', '']) {
        expect(await store.delete(foreign), KeyDeleteResult.failed);
      }
      expect(storage.deletes, isEmpty);
    });

    test('one shared production storage configuration', () {
      expect(datasetSecureStorage.aOptions.toMap()['resetOnError'], 'false');
      expect(
        datasetSecureStorage.iOptions.toMap()['accessibility'],
        KeychainAccessibility.unlocked_this_device.name,
      );
      expect(datasetSecureStorage.iOptions.toMap()['synchronizable'], 'false');
    });
  });
}
