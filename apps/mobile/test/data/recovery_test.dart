// T020 host suite: lifecycle, unavailable recovery and confirmed deletion
// over real files, real SQLite3MultipleCiphers and the real ledger tables,
// with a fake key store. The same scenarios run on device in
// integration_test/dataset_deletion_test.dart with platform secure storage.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/lifecycle_scenarios.dart';
import '../support/storage_fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory root;
  final keys = FakeKeyStore(StorageEvents());

  defineLifecycleScenarios(
    define: test,
    keyStore: keys,
    root: () async =>
        root = await Directory.systemTemp.createTemp('izakat_t020_'),
    cleanUp: () async {
      await Process.run('chmod', ['-R', '700', root.path]);
      await root.delete(recursive: true);
      keys.keys.clear();
    },
  );
}
