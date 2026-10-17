// 004 T022: the spec's stories 1 to 5 run through `LedgerService` and the
// planning service on fresh encrypted datasets (host), the same boundary
// the planning screens use: dated nisab comparisons, the hawl timeline,
// start-date assertions, saved estimates that later spending never changes
// (FX-09) with a revised estimate after a backdated correction, and
// payments with each ledger-link type. Expected policy values come from
// fixtures.json or its stated arithmetic. Synthetic data only; the policy
// is UNAPPROVED and every result is provisional.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/anniversary_review.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/payments.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/planning_service.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';
import 'package:mobile/features/zakat/application/start_assertions.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

import '../zakat/support/fixture_loader.dart' as fx;
import '../zakat/support/ledger_fixture_seeder.dart';
import '../zakat/support/planning_ledger.dart' show d, dateOnlyOn, satang, usd;

const AccountId _bank = AccountId('bank');

RecordBenchmarkPricePayload _price(
  String id,
  String date, {
  String text = '4000.00',
  BenchmarkUnitCode unit = BenchmarkUnitCode.fineGram,
}) => RecordBenchmarkPricePayload(
  priceId: id,
  priceDate: d(date),
  priceText: text,
  unit: unit,
  source: 'Synthetic board',
);

/// One bank account with an opening of [openingMinor] on [date] and a
/// full selection, through 002 commands.
Future<void> _bankWith(ServiceWorld w, int openingMinor, String date) async {
  await w.ledgerOk(
    'acc_bank',
    const CreateAccountPayload(
      accountId: _bank,
      name: 'Synthetic bank',
      typeCode: 'bank',
      currencyCode: 'THB',
    ),
  );
  await w.ledgerOk(
    'open_bank',
    OpeningPayload(
      accountId: _bank,
      amount: satang(openingMinor),
      effectiveDate: dateOnlyOn(date),
    ),
  );
  await w.ledgerOk(
    'sel_bank',
    ConfirmSelectionPayload(
      selectionId: 'sel_bank',
      accountId: _bank,
      effectiveDate: dateOnlyOn(date),
      mode: SelectionMode.full,
    ),
  );
}

TimelinePointView _point(PlanningEvaluation e, String date) =>
    e.points.singleWhere((p) => p.date.gregorian == d(date));

Iterable<PlanningEvent> _events(PlanningEvaluation e, PlanningEventKind k) =>
    e.events.where((x) => x.kind == k);

Future<ServiceWorld> _fixtureWorld(fx.Json document, String id) async {
  final fixture = fx.fixtureById(document, id);
  final w = await ServiceWorld.open(
    d((fixture['asOf']! as fx.Json)['gregorian']! as String),
  );
  await seedFixture(w, fixture);
  return w;
}

/// The review of [anniversary] and its saved snapshot, at the revisions
/// it was built from.
Future<AssessmentSnapshot> _saveEstimate(
  ServiceWorld w,
  String anniversary, {
  String? supersedesId,
}) async {
  final review = await w.read(w.planning.openAnniversaryReview(d(anniversary)));
  final snapshot = w.planning.previewSnapshot(
    review,
    supersedesId: supersedesId,
  );
  await w.planOk(
    'save_${snapshot.id}',
    SaveSnapshotPayload(snapshot),
    ledgerRevision: snapshot.ledgerRevision,
  );
  return snapshot;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final document = fx.loadFixtureDocument();
  final worlds = <ServiceWorld>[];

  Future<ServiceWorld> open(String today) async {
    final w = await ServiceWorld.open(d(today));
    worlds.add(w);
    return w;
  }

  Future<ServiceWorld> fixture(String id) async {
    final w = await _fixtureWorld(document, id);
    worlds.add(w);
    return w;
  }

  tearDown(() async {
    for (final w in worlds) {
      await w.dispose();
    }
    worlds.clear();
  });

  group('Story 1: the selected amount against a dated nisab', () {
    test('4,000.00 per fine gram gives 340,000.00; 340,000.00 meets it and '
        '339,999.99 does not', () async {
      for (final (opening, classification) in [
        (34000000, Classification.meets),
        (33999999, Classification.below),
      ]) {
        final w = await open('2026-03-01');
        await _bankWith(w, opening, '2026-03-01');
        await w.planOk('p1', _price('p_0301', '2026-03-01'));
        final e = (await w.timeline()).evaluation;
        final point = _point(e, '2026-03-01');
        expect(point.threshold, satang(34000000));
        expect(point.benchmarkDate, d('2026-03-01'));
        expect(point.benchmarkAgeDays, 0);
        expect(point.classification, classification);
        expect(e.policyId, 'provisional-2026.1');
        expect(e.isCertified, isFalse);
        expect(e.labelKeys, planningLabelKeys);
      }
    });

    test(
      'a 96.5% bar quote of 58,970.00 gives the 003 ceiling 340,740.54',
      () async {
        final w = await open('2026-03-10');
        await _bankWith(w, 35000000, '2026-03-10');
        await w.planOk(
          'p1',
          _price(
            'p_bar',
            '2026-03-10',
            text: '58970.00',
            unit: BenchmarkUnitCode.thaiBar965,
          ),
        );
        final point = _point((await w.timeline()).evaluation, '2026-03-10');
        expect(point.threshold, satang(34074054));
        expect(point.classification, Classification.meets);
      },
    );

    test('no price within 30 days needs review with the known base; zero is '
        'never used', () async {
      final w = await open('2026-04-15');
      await _bankWith(w, 35000000, '2026-04-15');
      await w.planOk('p1', _price('p_old', '2026-03-15'));
      final e = (await w.timeline()).evaluation;
      final point = _point(e, '2026-04-15');
      expect(point.threshold, isNull);
      expect(point.reasons, contains(ReviewReason.missingBenchmark));
      expect(point.base, isA<KnownAmount>());
      expect(e.displayStatus, ZakatStatus.needsReview);
    });

    test('a replaced and a retired price stay in history and the points are '
        'recomputed', () async {
      final w = await open('2026-03-01');
      await _bankWith(w, 34000000, '2026-03-01');
      await w.planOk('p1', _price('p_a', '2026-03-01'));
      await w.planOk(
        'p2',
        ReplaceBenchmarkPricePayload(
          priceId: 'p_b',
          replacesId: 'p_a',
          reason: 'Typed the wrong price',
          priceDate: d('2026-03-01'),
          priceText: '4100.00',
          unit: BenchmarkUnitCode.fineGram,
          source: 'Synthetic board',
        ),
      );
      var point = _point((await w.timeline()).evaluation, '2026-03-01');
      expect(point.threshold, satang(34850000));
      expect(point.classification, Classification.below);
      await w.planOk(
        'p3',
        const RetireBenchmarkPricePayload(priceId: 'p_b', reason: 'Unclear'),
      );
      point = _point((await w.timeline()).evaluation, '2026-03-01');
      expect(point.threshold, isNull);
      final history = await w.read(w.planning.listBenchmarkPrices());
      expect(
        {for (final p in history) p.stored.record.id: p.status},
        {
          'p_a': BenchmarkRecordStatus.replaced,
          'p_b': BenchmarkRecordStatus.retired,
        },
      );
    });
  });

  group('Story 2: the hawl timeline in both calendars', () {
    test('FX-06: the interruption on 2025-06-15 and the new start on '
        '2025-08-01; the abandoned anniversary is not reached', () async {
      final w = await fixture('FX-06');
      final e = (await w.timeline()).evaluation;
      final interruption = _events(e, PlanningEventKind.interruption).single;
      expect(interruption.date.gregorian, d('2025-06-15'));
      expect(interruption.date.conventionId, tabularCivilConvention);
      final starts = _events(e, PlanningEventKind.start).toList();
      expect(starts.last.date.gregorian, d('2025-08-01'));
      expect(starts.last.date.hijri, HijriDate.tryParseIso('1447-02-06'));
      expect(_events(e, PlanningEventKind.reachedAnniversary), isEmpty);
      final projected = _events(
        e,
        PlanningEventKind.projectedAnniversary,
      ).toList();
      expect(projected, isNotEmpty);
      expect(projected.every((p) => p.isProvisional), isTrue);
    });

    test(
      'a backdated correction is recomputed for the new ledger revision',
      () async {
        final w = await fixture('FX-06');
        final before = (await w.timeline()).evaluation;
        expect(_events(before, PlanningEventKind.interruption), hasLength(1));
        // The 2025-06-15 expense was smaller than recorded.
        await w.ledgerOk(
          'fx06_fix',
          ReviseOperationPayload(
            operationId: OperationId(eventId('FX-06', 2)),
            baseRevision: 1,
            reason: 'Synthetic correction',
            replacement: EntryPayload(
              type: RoutineEntryType.expense,
              accountId: _bank,
              amount: satang(100),
              effectiveDate: dateOnlyOn('2025-06-15'),
            ),
          ),
        );
        final after = (await w.timeline()).evaluation;
        expect(after.ledgerRevision, isNot(before.ledgerRevision));
        expect(_events(after, PlanningEventKind.interruption), isEmpty);
      },
    );
  });

  group('Story 3: reconstruct or correct the start date', () {
    test('a Hijri known date is stored with its Gregorian date and convention, '
        'user-attested; a range keeps the start unknown with a window; a '
        'withdrawal keeps every version', () async {
      final w = await fixture('FX-05');
      expect((await w.timeline()).evaluation.reasons, [
        ReviewReason.startUnknown,
      ]);
      await w.planOk(
        'a1',
        AssertStartDatePayload(
          assertionId: 'a1',
          assertionKind: AssertionKind.exactDate,
          start: HijriEntry(HijriDate.tryCreate(1447, 5, 29)!),
          evidenceSource: AssertionEvidenceSource.recollection,
          reason: 'Synthetic recollection',
        ),
      );
      var view = await w.read(w.planning.readStartAssertions());
      expect(view.active!.start.gregorian, d('2025-11-20'));
      expect(view.active!.conventionId, tabularCivilConvention);
      expect(view.active!.enteredCalendar, EnteredCalendar.hijri);
      expect(view.inferredStart, isNull);
      var result = (await w.timeline()).evaluation.result!;
      expect(result.evidence, EvidenceQuality.userAttested);
      expect(result.anniversary!.gregorian, d('2026-11-10'));

      await w.planOk(
        'a2',
        AssertStartDatePayload(
          assertionId: 'a2',
          assertionKind: AssertionKind.dateRange,
          start: GregorianEntry(d('2025-11-01')),
          end: GregorianEntry(d('2025-11-30')),
          evidenceSource: AssertionEvidenceSource.estimate,
          reason: 'Only the month is known',
          priorId: 'a1',
        ),
      );
      view = await w.read(w.planning.readStartAssertions());
      expect(view.window, isNotNull);
      expect(view.window!.isProvisional, isTrue);
      result = (await w.timeline()).evaluation.result!;
      expect(result.reasons, [ReviewReason.startUnknown]);

      await w.planOk(
        'a3',
        const WithdrawStartAssertionPayload(
          assertionId: 'a3',
          priorId: 'a2',
          reason: 'Not sure',
        ),
      );
      view = await w.read(w.planning.readStartAssertions());
      expect(view.active, isNull);
      expect(view.history.map((a) => a.id), ['a1', 'a2', 'a3']);
      expect(view.withdrawn.single.reason, 'Not sure');
    });

    test('a conflicting record needs review, both stay visible, and '
        'withdrawing never removes the recorded interruption', () async {
      final w = await fixture('FX-06');
      await w.planOk(
        'a1',
        AssertStartDatePayload(
          assertionId: 'a1',
          assertionKind: AssertionKind.exactDate,
          start: GregorianEntry(d('2025-01-01')),
          evidenceSource: AssertionEvidenceSource.recollection,
          reason: 'Synthetic recollection',
        ),
      );
      var e = (await w.timeline()).evaluation;
      expect(e.reasons, contains(ReviewReason.assertionConflict));
      expect(_point(e, '2025-01-05').classification, Classification.below);
      expect((await w.read(w.planning.readStartAssertions())).active!.id, 'a1');
      await w.planOk(
        'a2',
        const WithdrawStartAssertionPayload(
          assertionId: 'a2',
          priorId: 'a1',
          reason: 'Entered by mistake',
        ),
      );
      e = (await w.timeline()).evaluation;
      expect(
        _events(e, PlanningEventKind.interruption).single.date.gregorian,
        d('2025-06-15'),
      );
    });
  });

  group('Story 4: the anniversary review and saved estimates', () {
    test('FX-03 saves 400,000.00 × 1/40 = 10,000.00; FX-09 later spending '
        'interrupts the current timeline but never the saved estimate; a '
        'backdated correction offers a linked revision', () async {
      final w = await fixture('FX-03');
      final review = await w.read(
        w.planning.openAnniversaryReview(d('2026-01-21')),
      );
      expect(review.formulaBase, satang(40000000));
      expect(review.amount, satang(1000000));
      expect(review.amountKind, AmountKind.provisional);
      expect(review.isCertified, isFalse);
      final original = await _saveEstimate(w, '2026-01-21');

      // FX-09: a 300,000.00 expense on 2026-02-10.
      w.clock.today_ = d('2026-02-10');
      await w.ledgerOk(
        'fx09_expense',
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: _bank,
          amount: satang(30000000),
          effectiveDate: dateOnlyOn('2026-02-10'),
        ),
      );
      final e = (await w.timeline()).evaluation;
      expect(e.result!.status, ZakatStatus.belowNisab);
      expect(e.result!.interruptedOn!.gregorian, d('2026-02-10'));
      var saved = await w.read(w.planning.listSnapshots());
      expect(saved.single.stored.snapshot.zakatMinor, 1000000);
      expect(saved.single.stored.snapshot.inputsDigest, original.inputsDigest);
      expect(saved.single.notice, isA<NoRevision>());

      // A backdated correction before the anniversary.
      await w.ledgerOk(
        'fx03_fix',
        ReviseOperationPayload(
          operationId: OperationId(eventId('FX-03', 1)),
          baseRevision: 1,
          reason: 'Synthetic correction',
          replacement: EntryPayload(
            type: RoutineEntryType.income,
            accountId: _bank,
            amount: satang(21000000),
            effectiveDate: dateOnlyOn('2025-02-01'),
          ),
        ),
      );
      saved = await w.read(w.planning.listSnapshots());
      final notice = saved.single.notice as RevisedEstimate;
      expect(notice.causes, [RevisionCause.ledgerCorrection]);
      expect(notice.preview.zakatMinor, 1025000);
      expect(saved.single.stored.snapshot.zakatMinor, 1000000);
      await w.planOk(
        'save_revision',
        SaveSnapshotPayload(notice.preview),
        ledgerRevision: notice.preview.ledgerRevision,
      );
      saved = await w.read(w.planning.listSnapshots());
      expect(saved, hasLength(2));
      final revision = saved.singleWhere((s) => s.stored.id != original.id);
      expect(revision.stored.snapshot.supersedesId, original.id);
      expect(
        saved.singleWhere((s) => s.stored.id == original.id).supersededById,
        revision.stored.id,
      );

      // Withdrawing keeps the original visible with its reason.
      await w.planOk(
        'withdraw',
        WithdrawSnapshotPayload(
          annotationId: 'ann1',
          snapshotId: original.id,
          reason: 'Superseded',
        ),
      );
      saved = await w.read(w.planning.listSnapshots());
      final kept = saved.singleWhere((s) => s.stored.id == original.id);
      expect(kept.stored.withdrawnReason, 'Superseded');
      expect(kept.stored.snapshot.zakatMinor, 1000000);
    });

    test('an investment without a value on the anniversary needs a 002 '
        'valuation or a user confirmation', () async {
      final w = await fixture('FX-03');
      w.clock.today_ = d('2026-02-01');
      await w.ledgerOk(
        'acc_fund',
        const CreateAccountPayload(
          accountId: AccountId('fund'),
          name: 'Synthetic fund',
          typeCode: 'investment',
          currencyCode: 'THB',
        ),
      );
      await w.ledgerOk(
        'open_fund',
        OpeningPayload(
          accountId: const AccountId('fund'),
          amount: satang(1000000),
          effectiveDate: dateOnlyOn('2025-01-05'),
        ),
      );
      await w.ledgerOk(
        'sel_fund',
        ConfirmSelectionPayload(
          selectionId: 'sel_fund',
          accountId: const AccountId('fund'),
          effectiveDate: dateOnlyOn('2025-01-05'),
          mode: SelectionMode.full,
        ),
      );
      var review = await w.read(
        w.planning.openAnniversaryReview(d('2026-01-21')),
      );
      expect(
        review.assembled.issues.map((i) => i.code),
        contains(PlanningInputIssueCode.anniversaryValueUnconfirmed),
      );
      review = await w.read(
        w.planning.openAnniversaryReview(
          d('2026-01-21'),
          userConfirmed: {const AccountId('fund')},
        ),
      );
      expect(
        review.confirmations[const AccountId('fund')],
        AnniversaryConfirmation.userConfirmed,
      );
      await w.ledgerOk(
        'value_fund',
        ObservationPayload(
          accountId: const AccountId('fund'),
          target: satang(1200000),
          kind: ObservationKind.valuation,
          effectiveDate: dateOnlyOn('2026-01-21'),
        ),
      );
      review = await w.read(w.planning.openAnniversaryReview(d('2026-01-21')));
      expect(
        review.confirmations[const AccountId('fund')],
        AnniversaryConfirmation.observedOnDate,
      );
      expect(review.amountKind, AmountKind.illustrative);
    });
  });

  group('Story 5: record what I paid', () {
    test('payments with each link type count once; allocations are same '
        'currency with provisional remaining amounts; advance and foreign '
        'payments need review', () async {
      final w = await fixture('FX-03');
      w.clock.today_ = d('2026-02-01');
      final estimate = await _saveEstimate(w, '2026-01-21');
      Future<Money> balance() async {
        final view = await w.ledger.readLedgerView(asOf: d('2026-02-01'));
        return (view.account(_bank)!.balance as KnownBalance).amount;
      }

      expect(await balance(), satang(40000000));

      // No link: not reflected in balances.
      await w.planOk(
        'pay1',
        RecordPaymentPayload(
          paymentId: 'pay1',
          amountText: '10000',
          currencyCode: 'THB',
          effectiveDate: dateOnlyOn('2026-01-25'),
        ),
      );
      // "Also record this as spending": one transaction; a retry with both
      // IDs creates nothing twice.
      final combined = PlanningCommand(
        id: const CommandId('pay2_cmd'),
        expectedPlanningRevision: await w.planningRevision(),
        payload: RecordPaymentWithExpensePayload(
          paymentId: 'pay2',
          amountText: '2000',
          currencyCode: 'THB',
          effectiveDate: dateOnlyOn('2026-01-26'),
          expenseCommandId: const CommandId('pay2_exp'),
        ),
      );
      final expense = LedgerCommand(
        id: const CommandId('pay2_exp'),
        expectedRevision: await w.ledger.currentRevision(),
        payload: EntryPayload(
          type: RoutineEntryType.expense,
          accountId: _bank,
          amount: satang(200000),
          effectiveDate: dateOnlyOn('2026-01-26'),
        ),
      );
      expect(
        await w.planning.submitPaymentWithExpense(combined, expense),
        isA<PlanningCommitted>(),
      );
      expect(
        await w.planning.submitPaymentWithExpense(combined, expense),
        isA<PlanningAlreadyCommitted>(),
      );
      expect(await balance(), satang(39800000));

      // An existing expense: the balance changes once, not twice.
      await w.ledgerOk(
        'exp3',
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: _bank,
          amount: satang(300000),
          effectiveDate: dateOnlyOn('2026-01-27'),
        ),
      );
      await w.planOk(
        'pay3',
        RecordPaymentPayload(
          paymentId: 'pay3',
          amountText: '3000',
          currencyCode: 'THB',
          effectiveDate: dateOnlyOn('2026-01-27'),
          link: PaymentLedgerLink.existingExpense,
          linkedOperationId: const OperationId('exp3'),
        ),
      );
      expect(await balance(), satang(39500000));
      final payments = await w.read(
        w.planning.listPayments(const PaymentQuery()),
      );
      expect(
        {
          for (final p in payments)
            p.current.paymentId: p.ledger.reflectedInBalances,
        },
        {'pay1': false, 'pay2': true, 'pay3': true},
      );

      // Allocation: remaining after the user's allocations, provisional.
      await w.planOk(
        'alloc1',
        AllocatePaymentPayload(
          allocationId: 'alloc1',
          paymentId: 'pay1',
          snapshotId: estimate.id,
          amountText: '10000',
        ),
      );
      var item = (await w.read(w.planning.listSnapshots())).single;
      expect(item.allocations.allocatedTotal, satang(1000000));
      expect(item.allocations.remainingAfterYourAllocations, satang(0));
      expect(item.allocations.isProvisional, isTrue);
      expect(item.allocations.allocationRulesApproved, isFalse);

      // A payment dated before the anniversary is unallocated by default.
      await w.planOk(
        'pay4',
        RecordPaymentPayload(
          paymentId: 'pay4',
          amountText: '500',
          currencyCode: 'THB',
          effectiveDate: dateOnlyOn('2026-01-10'),
        ),
      );
      Future<PlanningCommandResult> allocate(
        String id,
        String payment, {
        bool confirm = false,
      }) async => w.planning.submit(
        PlanningCommand(
          id: CommandId(id),
          expectedPlanningRevision: await w.planningRevision(),
          payload: AllocatePaymentPayload(
            allocationId: id,
            paymentId: payment,
            snapshotId: estimate.id,
            amountText: '1',
            confirmAdvancePayment: confirm,
          ),
        ),
      );
      expect(
        await allocate('alloc2', 'pay4'),
        isA<PlanningValidationFailed>().having(
          (r) => r.errors.map((e) => e.field),
          'fields',
          contains('advancePaymentConfirmation'),
        ),
      );
      expect(
        await allocate('alloc3', 'pay4', confirm: true),
        isA<PlanningCommitted>(),
      );
      item = (await w.read(w.planning.listSnapshots())).single;
      expect(item.allocations.allocatedMoreThanEstimate, isTrue);

      // A foreign-currency payment is recorded but cannot be allocated.
      await w.planOk(
        'pay5',
        RecordPaymentPayload(
          paymentId: 'pay5',
          amountText: '100',
          currencyCode: usd.code,
          effectiveDate: dateOnlyOn('2026-01-28'),
        ),
      );
      expect(
        await allocate('alloc4', 'pay5'),
        isA<PlanningValidationFailed>().having(
          (r) => r.errors.map((e) => e.code),
          'codes',
          contains(FieldErrorCode.currencyMismatch),
        ),
      );
    });
  });
}
