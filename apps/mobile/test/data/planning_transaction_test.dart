// 004 T012: fault injection and process death for planning writes and the
// combined payment-and-expense command, on real SQLite3MultipleCiphers
// files (host).
//
// In-process: a hook throws at every planning boundary (and every 002
// boundary inside the combined command); only the old state survives, no
// commit is announced, and a retry with the same IDs commits once. A
// failure after COMMIT loses only the acknowledgement; the retry returns
// both saved receipts.
//
// Process death: a separate Dart process (`planning_crash_child.dart`)
// parks at each boundary and is SIGKILLed there. The reopened file holds
// exactly the old state (killed before COMMIT) or exactly the new state
// (killed after COMMIT), never one part without the other; a retry
// commits once or returns both receipts. Limits as in 002 T021: host macOS
// file system, SIGKILL not power loss. Synthetic data and a synthetic test
// key only.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/data/planning_repository.dart';
import 'package:mobile/platform/key_store.dart';

import '../support/crash_scenarios.dart';
import '../support/ledger_harness.dart';
import '../support/planning_crash_scenarios.dart';
import '../zakat/support/planning_store.dart';

final class _Injected implements Exception {
  const _Injected();
}

RecordPaymentWithExpensePayload _paid() => RecordPaymentWithExpensePayload(
  paymentId: 'pay_c',
  amountText: '10000.00',
  currencyCode: 'THB',
  effectiveDate: dateOnlyOn('2026-02-15'),
  expenseCommandId: const CommandId('exp_pay'),
);

EntryPayload _spent() => EntryPayload(
  type: RoutineEntryType.expense,
  accountId: const AccountId('bank'),
  amount: satang(1000000),
  effectiveDate: dateOnlyOn('2026-02-15'),
);

Future<OpenLedger> _openCrash(TempDataset ds, {bool create = false}) async =>
    (await ds.open(key: testKey(9), identity: crashIdentity, create: create))!;

Future<void> _integrity(OpenLedger ledger) async {
  final check = await ledger.db.customSelect('PRAGMA integrity_check').get();
  expect(check.single.data.values.first, 'ok');
  expect(
    await ledger.db.customSelect('PRAGMA foreign_key_check').get(),
    isEmpty,
  );
}

/// Runs the child until it reports `AT:<target>`, then SIGKILLs it.
Future<void> _killAt(String dbPath, String target) async {
  final process = await Process.start('dart', [
    'run',
    'test/support/planning_crash_child.dart',
    dbPath,
    encodeDatasetKey(testKey(9)),
    target,
  ], workingDirectory: Directory.current.path);
  final reached = Completer<void>();
  final lines = <String>[];
  final sub = process.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen((line) {
        lines.add(line);
        if (line == 'AT:$target' && !reached.isCompleted) reached.complete();
      });
  final stderrDone = process.stderr.drain<void>();
  // Generous: under the full parallel suite, `dart run` of the child can
  // wait for other children (002 crash suite) to compile.
  await reached.future.timeout(
    const Duration(minutes: 5),
    onTimeout: () => fail('child never reached $target: $lines'),
  );
  expect(process.kill(ProcessSignal.sigkill), isTrue);
  final code = await process.exitCode;
  await sub.cancel();
  await stderrDone;
  expect(code, isNot(0), reason: 'the child was killed, not finished');
  expect(lines, isNot(contains(startsWith('DONE'))));
  expect(lines, contains('CIPHER:chacha20'), reason: 'cipher active in child');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('failure injection (in-process, rolls back)', () {
    late PlanningHarness h;

    setUp(() async {
      h = await PlanningHarness.open('izakat_t012_tx_');
      await h.seedFx03Ledger();
      await h.seedFx03Prices();
    });
    tearDown(() async => h.dispose());

    for (final point in PlanningFaultPoint.values) {
      if (point == PlanningFaultPoint.betweenParts) continue;
      test('plain command: failure at ${point.name}', () async {
        final command = h.command(
          'c_price',
          RecordBenchmarkPricePayload(
            priceId: 'p_new',
            priceDate: d('2026-03-01'),
            priceText: '4100.00',
            unit: BenchmarkUnitCode.fineGram,
            source: 'Synthetic board',
          ),
          3,
        );
        final before = await dumpAll(h.db);
        final events = <int>[];
        final sub = h.planning.commits.listen(events.add);
        h.planningFaults = (p, id) {
          if (p == point && id == command.id) throw const _Injected();
        };
        if (point == PlanningFaultPoint.afterCommitBeforeAck) {
          await expectLater(h.run(command), throwsA(isA<_Injected>()));
          expect(events, [4]);
          expect(await dumpAll(h.db), isNot(before));
        } else {
          expect(await h.run(command), isA<PlanningStorageUnavailable>());
          expect(events, isEmpty);
          expect(await dumpAll(h.db), before);
        }
        h.planningFaults = null;
        final retry = await h.run(command);
        expect(
          retry,
          point == PlanningFaultPoint.afterCommitBeforeAck
              ? isA<PlanningAlreadyCommitted>()
              : isA<PlanningCommitted>(),
        );
        expect(await h.run(command), isA<PlanningAlreadyCommitted>());
        expect(await h.planningRevision(), 4);
        await sub.cancel();
      });
    }

    test(
      'saveSnapshot: a failure before the receipt keeps no snapshot row',
      () async {
        final snapshot = await h.preview('snap1');
        final before = await dumpAll(h.db);
        h.planningFaults = (p, id) {
          if (p == PlanningFaultPoint.beforeReceipt) throw const _Injected();
        };
        expect(
          await h.save('c_save', snapshot),
          isA<PlanningStorageUnavailable>(),
        );
        expect(await dumpAll(h.db), before);
        h.planningFaults = null;
        expect(await h.save('c_save', snapshot), isA<PlanningCommitted>());
        expect(await h.count('assessment_snapshots'), 1);
      },
    );

    final combinedPoints = <String, bool Function(Object, CommandId)>{
      for (final p in PlanningFaultPoint.values)
        'planning:${p.name}': (at, _) => at == p,
      for (final p in [
        FaultPoint.beforeWrite,
        FaultPoint.betweenLegs,
        FaultPoint.beforeReceipt,
        FaultPoint.afterReceiptBeforeCommit,
      ])
        'ledger:${p.name}': (at, _) => at == p,
    };

    for (final MapEntry(key: name, value: hit) in combinedPoints.entries) {
      test('combined command: failure at $name', () async {
        final ledgerBefore = await h.ledgerRevision();
        final planningCommand = h.command('pay_cmd', _paid(), 3);
        final expense = LedgerCommand(
          id: const CommandId('exp_pay'),
          expectedRevision: ledgerBefore,
          payload: _spent(),
        );
        final before = await dumpAll(h.db);
        final planningEvents = <int>[];
        final ledgerEvents = <LedgerRevision>[];
        final subs = [
          h.planning.commits.listen(planningEvents.add),
          h.ledgerRepository.commits.listen(ledgerEvents.add),
        ];
        final afterCommit = name == 'planning:afterCommitBeforeAck';
        if (name.startsWith('planning:')) {
          h.planningFaults = (p, id) {
            if (hit(p, id)) throw const _Injected();
          };
        } else {
          h.ledgerFaults = (p, id) {
            if (hit(p, id) && id == expense.id) throw const _Injected();
          };
        }
        if (afterCommit) {
          await expectLater(
            h.runCombined(planningCommand, expense),
            throwsA(isA<_Injected>()),
          );
          expect(planningEvents, [4]);
          expect(ledgerEvents, [ledgerBefore.next()]);
          expect(await dumpAll(h.db), isNot(before));
        } else {
          expect(
            await h.runCombined(planningCommand, expense),
            isA<PlanningStorageUnavailable>(),
          );
          expect(planningEvents, isEmpty);
          expect(ledgerEvents, isEmpty);
          expect(await dumpAll(h.db), before);
          // The 002 cache was not advanced by the rolled-back part.
          expect(await h.ledgerRevision(), ledgerBefore);
          final view = await h.ledger.readLedgerView(asOf: testToday);
          expect(view.revision, ledgerBefore);
        }
        h.planningFaults = null;
        h.ledgerFaults = null;
        final retry = await h.runCombined(planningCommand, expense);
        final (receipt, ledgerReceipt) = switch (retry) {
          PlanningCommitted(:final receipt, :final ledgerReceipt) ||
          PlanningAlreadyCommitted(
            :final receipt,
            :final ledgerReceipt,
          ) => (receipt, ledgerReceipt),
          _ => fail('unexpected ${describePlanning(retry)}'),
        };
        expect(
          retry,
          afterCommit
              ? isA<PlanningAlreadyCommitted>()
              : isA<PlanningCommitted>(),
        );
        expect(receipt.resultingPlanningRevision, 4);
        expect(receipt.ledgerCommandId, expense.id);
        expect(ledgerReceipt!.resultingRevision, ledgerBefore.next());
        expect(
          await h.runCombined(planningCommand, expense),
          isA<PlanningAlreadyCommitted>(),
        );
        expect(await h.ledgerRevision(), ledgerBefore.next());
        expect(await h.planningRevision(), 4);
        expect(await h.count('zakat_payments'), 1);
        final expenses = await h.rows(
          "SELECT count(*) AS c FROM operations WHERE id = 'exp_pay'",
        );
        expect(expenses.single['c'], 1);
        for (final s in subs) {
          await s.cancel();
        }
      });
    }
  });

  group('process death (SIGKILL) at every combined-command boundary', () {
    for (final target in combinedKillPoints) {
      test('killed at $target leaves old-or-new state only', () async {
        final base = await TempDataset.create('izakat_t012_kill_');
        final clean = await TempDataset.create('izakat_t012_clean_');
        try {
          var ledger = await _openCrash(base, create: true);
          await seedCrashLedger(LedgerRepository(ledger.db));
          final oldState = await dumpAll(ledger.db);
          await ledger.close();

          await File(base.path).copy(clean.path);
          final copy = await _openCrash(clean);
          final cleanResult = await submitCombined(
            PlanningRepository(LedgerRepository(copy.db)),
          );
          expect(cleanResult, isA<PlanningCommitted>());
          final newState = await dumpAll(copy.db);
          await copy.close();
          expect(newState, isNot(oldState));

          await _killAt(base.path, target);

          ledger = await _openCrash(base);
          await _integrity(ledger);
          final committed = target == 'planning:afterCommitBeforeAck';
          expect(await dumpAll(ledger.db), committed ? newState : oldState);

          final planning = PlanningRepository(LedgerRepository(ledger.db));
          final retry = await submitCombined(planning);
          expect(
            retry,
            committed
                ? isA<PlanningAlreadyCommitted>()
                : isA<PlanningCommitted>(),
            reason: describePlanning(retry),
          );
          expect(await dumpAll(ledger.db), newState);
          final again = await submitCombined(planning);
          expect(again, isA<PlanningAlreadyCommitted>());
          final receipts = again as PlanningAlreadyCommitted;
          expect(receipts.receipt.resultingPlanningRevision, 1);
          expect(
            receipts.ledgerReceipt!.resultingRevision.value,
            crashSeedRevision + 1,
          );
          await ledger.close();
        } finally {
          await base.delete();
          await clean.delete();
        }
      }, timeout: const Timeout(Duration(minutes: 7)));
    }
  });
}
