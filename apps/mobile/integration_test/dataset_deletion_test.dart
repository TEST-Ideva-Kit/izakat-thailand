// T005 device deletion/reset and T020 lifecycle/recovery over the real
// ledger tables and drafts: real app-private files, SQLite3MultipleCiphers
// and platform secure storage. Synthetic data only.
//
// Run: flutter test integration_test/dataset_deletion_test.dart -d <device>
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/deletion_scenarios.dart';
import '../test/support/lifecycle_scenarios.dart';
import '../test/support/posix_mode.dart';

/// The production secure-storage configuration (one shared constant).
const FlutterSecureStorage secureStorage = datasetSecureStorage;

Future<void> _removeAllDatasetKeys() async {
  final all = await secureStorage.readAll();
  for (final alias in all.keys) {
    if (alias.startsWith(datasetKeyAliasPrefix)) {
      await secureStorage.delete(key: alias);
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;

  Future<Directory> freshRoot() async {
    final support = await getApplicationSupportDirectory();
    root = Directory(p.join(support.path, 't005_spike'));
    if (await root.exists()) await root.delete(recursive: true);
    await root.create(recursive: true);
    await _removeAllDatasetKeys();
    return root;
  }

  testWidgets('build mode is recorded (non-financial)', (tester) async {
    debugPrint(
      'T005 mode=${kReleaseMode
          ? 'release'
          : kProfileMode
          ? 'profile'
          : 'debug'}'
      ' os=${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
    );
  });

  defineDeletionScenarios(
    define: (name, body) =>
        testWidgets(name, (tester) async => tester.runAsync(body)),
    keyStore: SecureKeyStore(secureStorage),
    root: freshRoot,
    cleanUp: () async {
      if (await root.exists()) {
        await restoreTreeModes(root);
        await root.delete(recursive: true);
      }
      await _removeAllDatasetKeys();
    },
  );

  defineLifecycleScenarios(
    define: (name, body) =>
        testWidgets(name, (tester) async => tester.runAsync(body)),
    keyStore: SecureKeyStore(secureStorage),
    root: () async {
      final support = await getApplicationSupportDirectory();
      root = Directory(p.join(support.path, 't020_lifecycle'));
      if (await root.exists()) await root.delete(recursive: true);
      await root.create(recursive: true);
      await _removeAllDatasetKeys();
      return root;
    },
    cleanUp: () async {
      if (await root.exists()) {
        await restoreTreeModes(root);
        await root.delete(recursive: true);
      }
      await _removeAllDatasetKeys();
    },
  );
}
