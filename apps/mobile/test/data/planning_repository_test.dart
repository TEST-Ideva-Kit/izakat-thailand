// 004 T012: the planning repository on real SQLite3MultipleCiphers files.
// Receipt-first idempotency, expected-revision checks, one transaction per
// command with its receipt and planning revision bump, the combined
// payment-and-expense command, immutable snapshots (FX-09) and serialized
// concurrent submits. Synthetic data only; the policy is UNAPPROVED and
// every amount is a provisional planning estimate.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/payments.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/policy_evaluator.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';
import 'package:mobile/features/zakat/application/start_assertions.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

import '../support/ledger_harness.dart';
import '../zakat/support/planning_store.dart';

RecordBenchmarkPricePayload price(String id, String date, String text) =>
    RecordBenchmarkPricePayload(
      priceId: id,
      priceDate: d(date),
      priceText: text,
      unit: BenchmarkUnitCode.fineGram,
      source: 'Synthetic board',
    );

RecordPaymentPayload payment(
  String id, {
  String amount = '10000.00',
  String date = '2026-02-15',
  PaymentLedgerLink link = PaymentLedgerLink.none,
  OperationId? linked,
}) => RecordPaymentPayload(
  paymentId: id,
  amountText: amount,
  currencyCode: 'THB',
  effectiveDate: dateOnlyOn(date),
  link: link,
  linkedOperationId: linked,
);

EntryPayload expense(int satangs, String date) => EntryPayload(
  type: RoutineEntryType.expense,
  accountId: const AccountId('bank'),
  amount: satang(satangs),
  effectiveDate: dateOnlyOn(date),
);

void main() {
  late PlanningHarness h;

  setUp(() async {
    h = await PlanningHarness.open();
    await h.seedFx03Ledger();
  });
  tearDown(() async => h.dispose());

  group('receipts and revision checks', () {
    test('receipt lookup comes before the expected-revision check', () async {
      final first = h.command('c_price', price('p1', '2026-03-01', '4000'), 0);
      final committed = await h.run(first);
      expect(committed, isA<PlanningCommitted>());
      await h.ok('c_other', price('p2', '2026-03-02', '4001'));
      final before = await dumpAll(h.db);

      final retry = await h.run(first);
      expect(retry, isA<PlanningAlreadyCommitted>());
      final receipt = (retry as PlanningAlreadyCommitted).receipt;
      final original = (committed as PlanningCommitted).receipt;
      expect(receipt.resultingPlanningRevision, 1);
      expect(
        receipt.resultingPlanningRevision,
        original.resultingPlanningRevision,
      );
      expect(receipt.payloadDigest, original.payloadDigest);
      expect(receipt.kind, PlanningCommandKind.recordBenchmarkPrice);
      expect(await dumpAll(h.db), before);
    });

    test('a changed payload under a used ID is a conflict', () async {
      await h.run(h.command('c_price', price('p1', '2026-03-01', '4000'), 0));
      final before = await dumpAll(h.db);
      final changed = await h.run(
        h.command('c_price', price('p1', '2026-03-01', '4001'), 1),
      );
      expect(changed, isA<PlanningConflict>());
      expect(
        (changed as PlanningConflict).reason,
        ConflictReason.commandIdReused,
      );
      expect(await dumpAll(h.db), before);
    });

    test('a stale planning revision is rejected', () async {
      await h.ok('c1', price('p1', '2026-03-01', '4000'));
      final before = await dumpAll(h.db);
      final stale = await h.run(
        h.command('c2', price('p2', '2026-03-02', '4000'), 0),
      );
      expect((stale as PlanningConflict).reason, ConflictReason.staleRevision);
      expect(await dumpAll(h.db), before);
    });

    test('a stale ledger revision on saveSnapshot is rejected', () async {
      await h.seedFx03Prices();
      final snapshot = await h.preview('snap1');
      await h.ledgerOk('later', expense(100, '2026-03-01'));
      final before = await dumpAll(h.db);
      final stale = await h.save('c_save', snapshot);
      expect((stale as PlanningConflict).reason, ConflictReason.staleRevision);
      expect(await dumpAll(h.db), before);
    });

    test(
      'a rejected command writes nothing and keeps both revisions',
      () async {
        final before = await dumpAll(h.db);
        final invalid = await h.run(
          h.command('c_bad', price('p1', '2099-01-01', '0'), 0),
        );
        expect(invalid, isA<PlanningValidationFailed>());
        expect(await dumpAll(h.db), before);
        expect(await h.planningRevision(), 0);
      },
    );

    test('a planning write never changes the ledger revision', () async {
      final ledgerBefore = await h.ledgerRevision();
      await h.ok('c1', price('p1', '2026-03-01', '4000'));
      expect(await h.ledgerRevision(), ledgerBefore);
      expect(await h.planningRevision(), 1);
    });
  });

  group('every command kind writes rows, receipt and bump together', () {
    Future<void> expectCommitted(
      String id,
      PlanningPayload payload,
      PlanningCommandKind kind,
      Map<String, int> added, {
      LedgerRevision? ledgerRevision,
    }) async {
      final before = {for (final t in planningTables) t: await h.count(t)};
      final revision = await h.planningRevision();
      final ledgerBefore = await h.ledgerRevision();
      final receipt = await h.ok(id, payload, ledgerRevision: ledgerRevision);
      expect(receipt.kind, kind);
      expect(receipt.resultingPlanningRevision, revision + 1);
      expect(await h.planningRevision(), revision + 1);
      expect(await h.ledgerRevision(), ledgerBefore);
      for (final t in planningTables) {
        final expected =
            (added[t] ?? 0) + (t == 'planning_command_receipts' ? 1 : 0);
        if (t == 'planning_meta') continue;
        expect(await h.count(t) - before[t]!, expected, reason: '$id $t');
      }
      final stored = await h.rows(
        "SELECT kind, ledger_command_id FROM planning_command_receipts "
        "WHERE command_id = '$id'",
      );
      expect(stored.single['kind'], kind.name);
      expect(stored.single['ledger_command_id'], isNull);
    }

    test('all thirteen single-transaction kinds', () async {
      await expectCommitted(
        'k1',
        price('p1', '2026-03-01', '4000'),
        PlanningCommandKind.recordBenchmarkPrice,
        {'benchmark_prices': 1},
      );
      await expectCommitted(
        'k2',
        ReplaceBenchmarkPricePayload(
          priceId: 'p1b',
          replacesId: 'p1',
          reason: 'Typo in price',
          priceDate: d('2026-03-01'),
          priceText: '4010.00',
          unit: BenchmarkUnitCode.fineGram,
          source: 'Synthetic board',
        ),
        PlanningCommandKind.replaceBenchmarkPrice,
        {'benchmark_prices': 1},
      );
      await expectCommitted(
        'k3',
        const RetireBenchmarkPricePayload(priceId: 'p1b', reason: 'Wrong'),
        PlanningCommandKind.retireBenchmarkPrice,
        {'benchmark_price_retirements': 1},
      );
      await expectCommitted(
        'k4',
        AssertStartDatePayload(
          assertionId: 'a1',
          assertionKind: AssertionKind.exactDate,
          start: GregorianEntry(d('2025-02-01')),
          evidenceSource: AssertionEvidenceSource.recollection,
          reason: 'Salary month',
        ),
        PlanningCommandKind.assertStartDate,
        {'start_assertions': 1},
      );
      await expectCommitted(
        'k5',
        AssertStartDatePayload(
          assertionId: 'a2',
          priorId: 'a1',
          assertionKind: AssertionKind.dateRange,
          start: GregorianEntry(d('2025-01-20')),
          end: GregorianEntry(d('2025-02-05')),
          evidenceSource: AssertionEvidenceSource.estimate,
          reason: 'Not sure of the day',
        ),
        PlanningCommandKind.reviseStartAssertion,
        {'start_assertions': 1},
      );
      await expectCommitted(
        'k6',
        const WithdrawStartAssertionPayload(
          assertionId: 'a3',
          priorId: 'a2',
          reason: 'Use records only',
        ),
        PlanningCommandKind.withdrawStartAssertion,
        {'start_assertions': 1},
      );
      await h.seedFx03Prices();
      final snapshot = await h.preview('snap1');
      await expectCommitted(
        'k7',
        SaveSnapshotPayload(snapshot),
        PlanningCommandKind.saveSnapshot,
        {
          'assessment_snapshots': 1,
          'assessment_contributions': 1,
          'assessment_benchmarks_used': snapshot.benchmarksUsed.length,
          'assessment_receipts': snapshot.receipts.length,
        },
        ledgerRevision: snapshot.ledgerRevision,
      );
      await expectCommitted(
        'k9',
        payment('pay1'),
        PlanningCommandKind.recordPayment,
        {'zakat_payments': 1, 'zakat_payment_revisions': 1},
      );
      await expectCommitted(
        'k10',
        const RevisePaymentPayload(
          paymentId: 'pay1',
          baseRevision: 1,
          reason: 'Amount typo',
          amountText: '9000.00',
        ),
        PlanningCommandKind.revisePayment,
        {'zakat_payment_revisions': 1},
      );
      await expectCommitted(
        'k12',
        const AllocatePaymentPayload(
          allocationId: 'al1',
          paymentId: 'pay1',
          snapshotId: 'snap1',
          amountText: '5000.00',
        ),
        PlanningCommandKind.allocatePayment,
        {'payment_allocations': 1},
      );
      await expectCommitted(
        'k13',
        const WithdrawAllocationPayload(
          withdrawalId: 'al1w',
          allocationId: 'al1',
        ),
        PlanningCommandKind.withdrawAllocation,
        {'payment_allocations': 1},
      );
      await expectCommitted(
        'k11',
        const VoidPaymentPayload(
          paymentId: 'pay1',
          baseRevision: 2,
          reason: 'Duplicate',
        ),
        PlanningCommandKind.voidPayment,
        {'zakat_payment_revisions': 1},
      );
      await expectCommitted(
        'k8',
        const WithdrawSnapshotPayload(
          annotationId: 'w1',
          snapshotId: 'snap1',
          reason: 'Entered for the wrong year',
        ),
        PlanningCommandKind.withdrawSnapshot,
        {'snapshot_annotations': 1},
      );

      final read = await h.planning.read(
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      final state = read.planning;
      expect(state.revision, await h.planningRevision());
      expect(state.prices.map((p) => p.record.id), containsAll(['p1', 'p1b']));
      expect(
        state.prices.singleWhere((p) => p.record.id == 'p1b').replacementReason,
        'Typo in price',
      );
      expect(state.retirements.single.priceId, 'p1b');
      expect(state.assertions.map((a) => a.id), ['a1', 'a2', 'a3']);
      expect(activeStartAssertion(state.assertions), isNull);
      expect(
        state.snapshots.single.withdrawnReason,
        'Entered for the wrong year',
      );
      expect(state.currentPayment('pay1')!.state, PaymentState.voided);
      expect(state.payments.map((p) => p.revision), [1, 2, 3]);
      expect(activeAllocations(state.allocations), isEmpty);
      expect(state.allocations.map((a) => a.state), [
        AllocationState.active,
        AllocationState.withdrawn,
      ]);
    });

    test('an existing-expense link names a confirmed 002 expense', () async {
      final spent = await h.ledgerOk('exp1', expense(1000000, '2026-02-10'));
      final op = spent.operationIds.single;
      await h.ok(
        'c_pay',
        payment('pay1', link: PaymentLedgerLink.existingExpense, linked: op),
      );
      final again = await h.run(
        h.command(
          'c_pay2',
          payment('pay2', link: PaymentLedgerLink.existingExpense, linked: op),
          await h.planningRevision(),
        ),
      );
      expect(again, isA<PlanningValidationFailed>());
      final row = await h.rows(
        "SELECT ledger_link, linked_operation_id FROM zakat_payment_revisions "
        "WHERE payment_id = 'pay1'",
      );
      expect(row.single['ledger_link'], 'existingExpense');
      expect(row.single['linked_operation_id'], op.value);
    });
  });

  group('the combined payment-and-expense command', () {
    test('writes the 002 expense and the payment in one transaction with '
        'both receipts and both revision bumps', () async {
      final ledgerBefore = await h.ledgerRevision();
      final expenseCommand = LedgerCommand(
        id: const CommandId('exp_pay'),
        expectedRevision: ledgerBefore,
        payload: expense(1000000, '2026-02-15'),
      );
      final planningCommand = h.command(
        'pay_cmd',
        RecordPaymentWithExpensePayload(
          paymentId: 'pay_c',
          amountText: '10000.00',
          currencyCode: 'THB',
          effectiveDate: dateOnlyOn('2026-02-15'),
          expenseCommandId: const CommandId('exp_pay'),
        ),
        0,
      );
      final result = await h.runCombined(planningCommand, expenseCommand);
      expect(
        result,
        isA<PlanningCommitted>(),
        reason: describePlanning(result),
      );
      final committed = result as PlanningCommitted;
      expect(committed.receipt.ledgerCommandId, const CommandId('exp_pay'));
      expect(committed.receipt.resultingPlanningRevision, 1);
      expect(
        committed.ledgerReceipt!.resultingRevision.value,
        ledgerBefore.value + 1,
      );
      expect(await h.ledgerRevision(), ledgerBefore.next());
      expect(await h.planningRevision(), 1);
      final row = await h.rows(
        "SELECT ledger_link, linked_operation_id FROM zakat_payment_revisions",
      );
      expect(row.single['ledger_link'], 'createdExpense');
      expect(row.single['linked_operation_id'], 'exp_pay');

      // A retry with both IDs returns both receipts and writes nothing.
      final before = await dumpAll(h.db);
      final retry = await h.runCombined(planningCommand, expenseCommand);
      expect(retry, isA<PlanningAlreadyCommitted>());
      final again = retry as PlanningAlreadyCommitted;
      expect(again.receipt.ledgerCommandId, const CommandId('exp_pay'));
      expect(
        again.ledgerReceipt!.resultingRevision,
        committed.ledgerReceipt!.resultingRevision,
      );
      expect(await dumpAll(h.db), before);
    });

    test('a ledger rejection writes neither part', () async {
      final before = await dumpAll(h.db);
      final result = await h.runCombined(
        h.command(
          'pay_cmd',
          RecordPaymentWithExpensePayload(
            paymentId: 'pay_c',
            amountText: '10000.00',
            currencyCode: 'THB',
            effectiveDate: dateOnlyOn('2026-02-15'),
            expenseCommandId: const CommandId('exp_pay'),
          ),
          0,
        ),
        LedgerCommand(
          id: const CommandId('exp_pay'),
          expectedRevision: await h.ledgerRevision(),
          payload: expense(900000000, '2026-02-15'),
        ),
      );
      expect(result, isA<PlanningLedgerRejected>());
      expect(await dumpAll(h.db), before);
    });

    test('a planning rejection writes neither part', () async {
      final before = await dumpAll(h.db);
      final result = await h.runCombined(
        h.command(
          'pay_cmd',
          RecordPaymentWithExpensePayload(
            paymentId: 'pay_c',
            amountText: '0',
            currencyCode: 'THB',
            effectiveDate: dateOnlyOn('2026-02-15'),
            expenseCommandId: const CommandId('exp_pay'),
          ),
          0,
        ),
        LedgerCommand(
          id: const CommandId('exp_pay'),
          expectedRevision: await h.ledgerRevision(),
          payload: expense(1000000, '2026-02-15'),
        ),
      );
      expect(result, isA<PlanningValidationFailed>());
      expect(await dumpAll(h.db), before);
    });

    test('a stale ledger revision writes neither part', () async {
      final stale = await h.ledgerRevision();
      await h.ledgerOk('other', expense(100, '2026-03-01'));
      final before = await dumpAll(h.db);
      final result = await h.runCombined(
        h.command(
          'pay_cmd',
          RecordPaymentWithExpensePayload(
            paymentId: 'pay_c',
            amountText: '10000.00',
            currencyCode: 'THB',
            effectiveDate: dateOnlyOn('2026-02-15'),
            expenseCommandId: const CommandId('exp_pay'),
          ),
          0,
        ),
        LedgerCommand(
          id: const CommandId('exp_pay'),
          expectedRevision: stale,
          payload: expense(1000000, '2026-02-15'),
        ),
      );
      expect((result as PlanningConflict).reason, ConflictReason.staleRevision);
      expect(await dumpAll(h.db), before);
    });

    test('the combined payload is refused without its 002 command', () async {
      final before = await dumpAll(h.db);
      final result = await h.run(
        h.command(
          'pay_cmd',
          RecordPaymentWithExpensePayload(
            paymentId: 'pay_c',
            amountText: '10000.00',
            currencyCode: 'THB',
            effectiveDate: dateOnlyOn('2026-02-15'),
            expenseCommandId: const CommandId('exp_pay'),
          ),
          0,
        ),
      );
      expect(result, isA<PlanningValidationFailed>());
      expect(await dumpAll(h.db), before);
    });

    test('a ledger command ID already used alone is a conflict', () async {
      await h.ledgerOk('exp_pay', expense(1000000, '2026-02-15'));
      final before = await dumpAll(h.db);
      final result = await h.runCombined(
        h.command(
          'pay_cmd',
          RecordPaymentWithExpensePayload(
            paymentId: 'pay_c',
            amountText: '10000.00',
            currencyCode: 'THB',
            effectiveDate: dateOnlyOn('2026-02-15'),
            expenseCommandId: const CommandId('exp_pay'),
          ),
          0,
        ),
        LedgerCommand(
          id: const CommandId('exp_pay'),
          expectedRevision: await h.ledgerRevision(),
          payload: expense(1000000, '2026-02-15'),
        ),
      );
      expect(
        (result as PlanningConflict).reason,
        ConflictReason.commandIdReused,
      );
      expect(await dumpAll(h.db), before);
    });
  });

  group('saved snapshots (FX-09)', () {
    test('a saved snapshot is byte-identical after a later 300,000.00 '
        'expense, a backdated correction and a selection change', () async {
      await h.seedFx03Prices();
      final snapshot = await h.preview('snap1');
      expect(snapshot.displayStatus, ZakatStatus.dueProvisional);
      expect(snapshot.amountKind, AmountKind.provisional);
      expect(snapshot.zakatMinor, 1000000);
      expect(snapshot.baseMinor, 40000000);
      expect(snapshot.isCertified, isFalse);
      expect(await h.save('c_save', snapshot), isA<PlanningCommitted>());
      final saved = await dumpRows(h.db, snapshotTables);
      final digest = await h.one<String>(
        'SELECT inputs_digest FROM assessment_snapshots',
        'inputs_digest',
      );

      await h.ledgerOk('spend', expense(30000000, '2026-02-10'));
      await h.ledgerOk(
        'fix_income',
        ReviseOperationPayload(
          operationId: const OperationId('income_bank'),
          baseRevision: 1,
          reason: 'Backdated correction',
          replacement: EntryPayload(
            type: RoutineEntryType.income,
            accountId: const AccountId('bank'),
            amount: satang(15000000),
            effectiveDate: dateOnlyOn('2025-02-01'),
          ),
        ),
      );
      await h.ledgerOk(
        'sel_change',
        ConfirmSelectionPayload(
          selectionId: 'sel_bank2',
          accountId: const AccountId('bank'),
          effectiveDate: dateOnlyOn('2025-06-01'),
          mode: SelectionMode.excluded,
        ),
      );
      await h.ok('later_price', price('p_late', '2026-02-10', '5000'));

      expect(await dumpRows(h.db, snapshotTables), saved);
      final read = await h.planning.read(
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      final stored = read.planning.snapshots.single;
      expect(stored.snapshot.inputsDigest, digest);
      expect(
        canonicalEncode(snapshotCanonicalFields(stored.snapshot)),
        canonicalEncode(snapshotCanonicalFields(snapshot)),
      );
      expect(reevaluateSnapshot(stored.snapshot), isA<Reproduced>());
      expect(stored.knownToBuild, isTrue);
      expect(stored.storedPolicyStatus, 'unapproved');
      // A fresh review differs; the saved estimate does not.
      final fresh = await h.preview('snap2');
      expect(fresh.inputsDigest, isNot(digest));
    });

    test('a second original for the same anniversary is refused; a linked '
        'revision is accepted', () async {
      await h.seedFx03Prices();
      expect(
        await h.save('c_save', await h.preview('snap1')),
        isA<PlanningCommitted>(),
      );
      final duplicate = await h.save('c_dup', await h.preview('snap2'));
      expect(duplicate, isA<PlanningValidationFailed>());
      final revision = await h.save(
        'c_rev',
        await h.preview('snap3', supersedesId: 'snap1'),
      );
      expect(revision, isA<PlanningCommitted>());
      final read = await h.planning.read(
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      expect(read.planning.supersederOf('snap1')!.id, 'snap3');
    });

    test('a tampered preview is refused', () async {
      await h.seedFx03Prices();
      final s = await h.preview('snap1');
      final tampered = AssessmentSnapshot(
        id: s.id,
        supersedesId: s.supersedesId,
        asOfDate: s.asOfDate,
        anniversary: s.anniversary,
        conventionId: s.conventionId,
        policy: policyById(s.policyId)!,
        ledgerRevision: s.ledgerRevision,
        planningRevision: s.planningRevision,
        currency: s.currency,
        inputsEncoding: s.inputsEncoding,
        inputsDigest: 'b' * 64,
        explanation: s.explanation,
        result: s.result,
        contributions: s.contributions,
        benchmarksUsed: s.benchmarksUsed,
        receipts: s.receipts,
      );
      expect(await h.save('c_save', tampered), isA<PlanningValidationFailed>());
      expect(await h.count('assessment_snapshots'), 0);
    });
  });

  group('serialization', () {
    test(
      'concurrent planning submits serialize into contiguous revisions',
      () async {
        Future<PlanningCommandResult> submitWithReload(int i) async {
          while (true) {
            final result = await h.run(
              h.command(
                'c$i',
                price(
                  'p$i',
                  '2026-03-${(i + 1).toString().padLeft(2, '0')}',
                  '400$i',
                ),
                await h.planningRevision(),
              ),
            );
            if (result is PlanningConflict &&
                result.reason == ConflictReason.staleRevision) {
              continue;
            }
            return result;
          }
        }

        final results = await Future.wait([
          for (var i = 0; i < 10; i++) submitWithReload(i),
        ]);
        final revisions = [
          for (final r in results)
            (r as PlanningCommitted).receipt.resultingPlanningRevision,
        ]..sort();
        expect(revisions, [for (var v = 1; v <= 10; v++) v]);
      },
    );

    test('concurrent identical retries commit exactly once', () async {
      final command = h.command('c1', price('p1', '2026-03-01', '4000'), 0);
      final results = await Future.wait([
        for (var i = 0; i < 6; i++) h.run(command),
      ]);
      expect(results.whereType<PlanningCommitted>(), hasLength(1));
      expect(results.whereType<PlanningAlreadyCommitted>(), hasLength(5));
      expect(await h.count('benchmark_prices'), 1);
    });

    test('planning and ledger writes interleave without mixing', () async {
      final ledgerStart = (await h.ledgerRevision()).value;
      await Future.wait([
        for (var i = 0; i < 5; i++) ...[
          h.run(
            h.command('pc$i', price('p$i', '2026-03-0${i + 1}', '400$i'), i),
          ),
          h.ledger.submit(
            LedgerCommand(
              id: CommandId('lc$i'),
              expectedRevision: LedgerRevision(ledgerStart + i),
              payload: expense(100 + i, '2026-03-0${i + 1}'),
            ),
          ),
        ],
      ]);
      expect(await h.planningRevision(), 5);
      expect((await h.ledgerRevision()).value, ledgerStart + 5);
    });
  });

  test('a closed store returns storage unavailable', () async {
    final repository = h.planning;
    await h.close();
    final result = await repository.submit(
      h.command('c1', price('p1', '2026-03-01', '4000'), 0),
      planner: (s, l) => throw StateError('never planned'),
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    expect(result, isA<PlanningStorageUnavailable>());
  });
}
