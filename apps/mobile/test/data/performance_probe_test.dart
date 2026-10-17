// T038 early probe on the host (ACC-14): not baseline-device evidence.
// Prints one `PERF {...}` line (timings and counts only).
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:path/path.dart' as p;

import '../fixtures/performance_seed.dart';
import '../support/performance_probe.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('the fixture is deterministic, valid and at the declared size', () {
    final a = buildPerformanceSeed();
    final b = buildPerformanceSeed();
    expect(a.accounts, hasLength(50));
    expect(a.logicalOperations, 10000);
    expect(
      [for (final r in a.revisions) r.revisionToken],
      [for (final r in b.revisions) r.revisionToken],
    );
    final replay = LedgerReplay.of(
      LedgerContext(
        accounts: a.accounts,
        revisions: a.revisions,
        today: a.lastDate,
        recordedAtUtc: DateTime.utc(2026, 4, 1),
      ),
    );
    expect(replay.issues, isEmpty);
    for (final account in a.accounts) {
      expect(replay.balanceAt(account.id, a.lastDate), isA<KnownBalance>());
    }
  });

  test('early performance probe (host)', () async {
    final dir = await Directory.systemTemp.createTemp('izakat_perf_');
    try {
      final report = await runPerformanceProbe(
        path: p.join(dir.path, 'ledger.db'),
        platform: '${Platform.operatingSystem} host (Dart VM, JIT)',
      );
      // ignore: avoid_print
      print('PERF ${jsonEncode(report)}');
    } finally {
      await dir.delete(recursive: true);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
