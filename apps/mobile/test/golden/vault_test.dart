import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/platform/key_store.dart';

import '../../tool/golden/vault.dart';

final class MemoryKeyStore implements KeyStore {
  Uint8List? key;

  @override
  Future<KeyReadResult> read(String alias) async =>
      key == null ? const KeyAbsent() : KeyPresent(Uint8List.fromList(key!));

  @override
  Future<KeyWriteResult> write(String alias, Uint8List value) async {
    key = Uint8List.fromList(value);
    return KeyWriteResult.written;
  }

  @override
  Future<KeyAliases> listDatasetAliases() async => const KeyAliases({});

  @override
  Future<KeyDeleteResult> delete(String alias) async {
    key = null;
    return KeyDeleteResult.deleted;
  }
}

void main() {
  late Directory directory;
  late MemoryKeyStore keys;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('izakat-golden-vault-');
    keys = MemoryKeyStore();
  });
  tearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  test(
    'encrypted samples survive a reopen and metadata updates preserve image',
    () async {
      final vault = await GoldenVault.open(
        directory: directory,
        keyStore: keys,
      );
      vault.put('scb-001', {
        'bank': 'SCB',
        'amount': '1250.00',
      }, image: Uint8List.fromList([1, 2, 3, 4]));
      vault.put('scb-001', {'bank': 'SCB', 'status': 'verified'});
      expect(vault.list(), [
        {'id': 'scb-001', 'bank': 'SCB', 'status': 'verified'},
      ]);
      expect(vault.image('scb-001'), [1, 2, 3, 4]);
      vault.close();

      final reopened = await GoldenVault.open(
        directory: directory,
        keyStore: keys,
      );
      expect(reopened.list().single['status'], 'verified');
      expect(reopened.image('scb-001'), [1, 2, 3, 4]);
      reopened.remove('scb-001');
      expect(reopened.list(), isEmpty);
      reopened.close();
    },
  );

  test('database bytes do not contain inserted metadata or image', () async {
    final vault = await GoldenVault.open(directory: directory, keyStore: keys);
    const secret = 'DO-NOT-STORE-THIS-PLAINTEXT';
    vault.put('kbank-001', {
      'note': secret,
    }, image: Uint8List.fromList([...secret.codeUnits, 9, 8, 7]));
    vault.close();

    final bytes = File('${directory.path}/golden-set.sqlite').readAsBytesSync();
    expect(String.fromCharCodes(bytes), isNot(contains(secret)));
  });

  test('missing image and missing key fail closed', () async {
    final vault = await GoldenVault.open(directory: directory, keyStore: keys);
    expect(() => vault.put('bad', {'bank': 'SCB'}), throwsArgumentError);
    vault.put('ok', {'bank': 'SCB'}, image: Uint8List(1));
    vault.close();
    keys.key = null;
    await expectLater(
      GoldenVault.open(directory: directory, keyStore: keys),
      throwsA(isA<StateError>()),
    );
  });
}
