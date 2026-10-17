// T005 deletion over real files and real SQLite3MultipleCiphers on the
// development host, with a fake key store. The same scenarios run on a
// device in integration_test/dataset_deletion_test.dart.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/deletion_scenarios.dart';
import '../support/storage_fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final keyStore = FakeKeyStore(StorageEvents());
  Directory? dir;

  defineDeletionScenarios(
    define: test,
    keyStore: keyStore,
    root: () async => dir = await Directory.systemTemp.createTemp('t005_'),
    cleanUp: () async {
      final current = dir;
      if (current != null && await current.exists()) {
        await Process.run('chmod', ['-R', '700', current.path]);
        await current.delete(recursive: true);
      }
      keyStore.keys.clear();
    },
  );
}
