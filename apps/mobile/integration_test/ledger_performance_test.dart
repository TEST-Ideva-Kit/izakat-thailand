// T038 early performance probe on a device (ACC-14). Early probe only: the
// declared baseline devices (Pixel 6a / Android 14, iPhone 11 / iOS 17) were
// not available, so this is not baseline-device evidence. Profile builds:
// flutter drive --profile --driver=test_driver/integration_test.dart \
//   --target=integration_test/ledger_performance_test.dart -d <device>
// Output: `PERF ...` lines with timings and counts only. Synthetic data.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/performance_probe.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('early performance probe (device)', (tester) async {
    await tester.runAsync(() async {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(p.join(support.path, 't038_probe'));
      if (await dir.exists()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      try {
        final mode = kReleaseMode
            ? 'release'
            : kProfileMode
            ? 'profile'
            : 'debug';
        final report = await runPerformanceProbe(
          path: p.join(dir.path, 'ledger.db'),
          platform:
              '${Platform.operatingSystem} ${Platform.operatingSystemVersion} '
              '$mode',
          log: (line) => debugPrint('PERF-LOG $line'),
        );
        final timings = report.remove('timings')! as List<Object>;
        debugPrint('PERF ${jsonEncode(report)}');
        for (final t in timings) {
          debugPrint('PERF ${jsonEncode(t)}');
        }
      } finally {
        if (await dir.exists()) await dir.delete(recursive: true);
      }
    });
  }, timeout: const Timeout(Duration(minutes: 30)));
}
