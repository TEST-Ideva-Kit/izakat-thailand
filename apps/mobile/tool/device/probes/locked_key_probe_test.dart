// Device probe for a real locked-device key read (T003 "locked key").
// Interactive; not part of any default test run. Synthetic data only.
//
// iOS: run in debug (flutter drive's default) so the app stays attached and
// is not suspended while the screen is locked (`flutter test` would run a
// file outside integration_test/ on the host instead):
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=tool/device/probes/locked_key_probe_test.dart -d <iphone>
// When `IZK-LOCK-NOW` appears, press the side button to lock the device
// (passcode set, "Require Passcode: Immediately"). The probe polls for up to
// 90 s. Expected: `IZK-LOCKED-READ keyLocked` (not keyAbsent, never an empty
// dataset), then unlock and `IZK-UNLOCKED-READ open`.
// Android: there is no locked state for this key (no user-authentication
// requirement); expected `IZK-LOCKED-READ open` and the runbook's
// credential-encrypted (before-first-unlock) procedure applies instead.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

void _say(String line) => debugPrint('IZK-$line');

/// Starts from a clean slate like the other device suites: removes the probe
/// directory and every app-owned dataset key (key aliases are device-wide,
/// so a leftover key would read as an orphan key). Test devices only: this
/// also makes any other dataset on the device unreadable.
Future<void> _freshProbeState(Directory dir) async {
  if (await dir.exists()) await dir.delete(recursive: true);
  final all = await datasetSecureStorage.readAll();
  for (final alias in all.keys) {
    if (alias.startsWith(datasetKeyAliasPrefix)) {
      await datasetSecureStorage.delete(key: alias);
    }
  }
}

String _code(DatasetState s) => switch (s) {
  DatasetOpen() => 'open',
  DatasetEmpty() => 'EMPTY',
  DatasetUnavailable(:final reason) => reason.name,
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('locked-device key read probe', (tester) async {
    await tester.runAsync(() async {
      final support = await getApplicationSupportDirectory();
      final directory = Directory(p.join(support.path, 'izk_locked_probe'));
      await _freshProbeState(directory);
      final files = IoDatasetFileSystem(directory);
      final keys = SecureKeyStore();
      final first = DatasetBootstrap(files: files, keyStore: keys);
      var created = await first.open();
      if (created is DatasetEmpty) created = await first.createDataset();
      expect(created, isA<DatasetOpen>(), reason: _code(created));
      final identity = (created as DatasetOpen).identity;
      await first.close();

      _say('LOCK-NOW (${Platform.operatingSystem})');
      DatasetState? locked;
      for (var i = 0; i < 90; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
        final probe = DatasetBootstrap(files: files, keyStore: keys);
        final state = await probe.open();
        await probe.close();
        if (state is! DatasetOpen) {
          locked = state;
          break;
        }
      }
      _say('LOCKED-READ ${locked == null ? 'open' : _code(locked)}');
      if (Platform.isIOS) {
        expect(locked, isA<DatasetUnavailable>());
        expect(
          (locked! as DatasetUnavailable).reason,
          DatasetUnavailableReason.keyLocked,
        );
      }
      expect(locked is DatasetEmpty, isFalse, reason: 'never an empty dataset');

      _say('UNLOCK-NOW');
      DatasetState after = locked ?? created;
      for (var i = 0; i < 120 && after is! DatasetOpen; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
        final probe = DatasetBootstrap(files: files, keyStore: keys);
        after = await probe.open();
        await probe.close();
      }
      _say('UNLOCKED-READ ${_code(after)}');
      expect(after, isA<DatasetOpen>());

      final outcome = await DatasetDeletion(
        files: files,
        keyStore: keys,
      ).deleteLocalDataset(DeletionConfirmation(identity));
      expect(outcome, DeletionOutcome.complete);
      _say('CLEANED');
    });
  }, timeout: const Timeout(Duration(minutes: 6)));
}
