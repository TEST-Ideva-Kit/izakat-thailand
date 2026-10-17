// 004 T014: contract tests of the ports consumed by 005 (D-10) against the
// real adapters on a seeded encrypted database. 005 checks its consumers
// against fakes with the same types. Synthetic data only; the policy is
// UNAPPROVED, every assessment is provisional and never certified, and no
// port returns an outstanding balance.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/anniversary_review.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/planning_ports.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';
import 'package:mobile/features/zakat/data/planning_sources.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import '../support/ledger_harness.dart';
import '../support/service_harness.dart';
import 'support/planning_store.dart';

final Currency _usd = CurrencyRegistry.bundled.lookup('USD')!;

/// A store whose session can be "locked" (null).
final class _LockableStore implements LedgerStoreAccess {
  _LockableStore(this.inner);

  final TestStore inner;
  bool locked = false;

  @override
  LedgerSession? get session => locked ? null : inner.session;
}

RecordPaymentPayload _payment(
  String id,
  String date, {
  String amount = '1000.00',
  PaymentLedgerLink link = PaymentLedgerLink.none,
  OperationId? linked,
  String? note,
}) => RecordPaymentPayload(
  paymentId: id,
  amountText: amount,
  currencyCode: 'THB',
  effectiveDate: dateOnlyOn(date),
  link: link,
  linkedOperationId: linked,
  note: note,
);

EntryPayload _expense(int satangs, String date) => EntryPayload(
  type: RoutineEntryType.expense,
  accountId: const AccountId('bank'),
  amount: satang(satangs),
  effectiveDate: dateOnlyOn(date),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late PlanningHarness h;
  late _LockableStore store;
  late PaymentHistorySource payments;
  late AssessmentReportSource reports;

  setUp(() async {
    h = await PlanningHarness.open('izakat_t014_');
    await h.seedFx03Ledger();
    store = _LockableStore(h.store!);
    payments = LedgerPaymentHistorySource(store, clock: FixedClock());
    reports = LedgerAssessmentReportSource(store, clock: FixedClock());
  });
  tearDown(() async => h.dispose());

  /// FX-03 plus a fully selected USD account with a same-date rate on
  /// every evaluation point, prices, an original estimate, its linked
  /// revision and a withdrawn estimate of another date.
  Future<void> seedAssessments() async {
    await h.ledgerOk(
      'acc_usd',
      const CreateAccountPayload(
        accountId: AccountId('usd'),
        name: 'Synthetic USD',
        typeCode: 'bank',
        currencyCode: 'USD',
      ),
    );
    await h.ledgerOk(
      'open_usd',
      OpeningPayload(
        accountId: const AccountId('usd'),
        amount: Money(_usd, minorUnits: 100000),
        effectiveDate: dateOnlyOn('2025-01-05'),
      ),
    );
    await h.ledgerOk(
      'sel_usd',
      ConfirmSelectionPayload(
        selectionId: 'sel_usd',
        accountId: const AccountId('usd'),
        effectiveDate: dateOnlyOn('2025-01-05'),
        mode: SelectionMode.full,
      ),
    );
    for (final (i, date) in [
      '2025-01-05',
      '2025-02-01',
      '2026-01-21',
    ].indexed) {
      await h.ledgerOk(
        'fx_cmd_$i',
        RecordFxEvidencePayload(
          evidenceId: 'fx_usd_$i',
          baseCode: 'USD',
          quoteCode: 'THB',
          quotePerBase: Ratio.ints(35, 1),
          asOf: d(date),
          source: 'Synthetic bank board',
        ),
      );
    }
    await h.seedFx03Prices();
    expect(
      await h.save('save1', await h.preview('snap1')),
      isA<PlanningCommitted>(),
    );
    await h.ledgerOk(
      'fix_income',
      ReviseOperationPayload(
        operationId: const OperationId('income_bank'),
        baseRevision: 1,
        reason: 'Backdated correction',
        replacement: EntryPayload(
          type: RoutineEntryType.income,
          accountId: const AccountId('bank'),
          amount: satang(25000000),
          effectiveDate: dateOnlyOn('2025-02-01'),
        ),
      ),
    );
    expect(
      await h.save('save2', await h.preview('snap2', supersedesId: 'snap1')),
      isA<PlanningCommitted>(),
    );
    final other = await h.preview('snap3', anniversary: d('2026-02-01'));
    expect(await h.save('save3', other), isA<PlanningCommitted>());
    await h.ok(
      'withdraw3',
      const WithdrawSnapshotPayload(
        annotationId: 'w3',
        snapshotId: 'snap3',
        reason: 'Not an anniversary',
      ),
    );
  }

  group('PaymentHistorySource', () {
    test('returns every documented field, ordered by effective date then '
        'ID, with reflectedInBalances only for an active linked '
        'expense', () async {
      await h.seedFx03Prices();
      await h.save('save1', await h.preview('snap1'));
      final kept = await h.ledgerOk('exp_kept', _expense(100000, '2026-02-01'));
      final voided = await h.ledgerOk(
        'exp_voided',
        _expense(200000, '2026-02-02'),
      );
      await h.ok('p1', _payment('pay_none', '2026-02-03', note: 'Synthetic'));
      await h.ok(
        'p2',
        _payment(
          'pay_kept',
          '2026-02-01',
          link: PaymentLedgerLink.existingExpense,
          linked: kept.operationIds.single,
        ),
      );
      await h.ok(
        'p3',
        _payment(
          'pay_voided_link',
          '2026-02-01',
          link: PaymentLedgerLink.existingExpense,
          linked: voided.operationIds.single,
        ),
      );
      await h.ledgerOk(
        'void_exp',
        const VoidOperationPayload(
          operationId: OperationId('exp_voided'),
          baseRevision: 1,
          reason: 'Duplicate',
        ),
      );
      final combined = await h.runCombined(
        h.command(
          'p4',
          RecordPaymentWithExpensePayload(
            paymentId: 'pay_created',
            amountText: '500.00',
            currencyCode: 'THB',
            effectiveDate: dateOnlyOn('2026-01-10'),
            expenseCommandId: const CommandId('exp_created'),
          ),
          await h.planningRevision(),
        ),
        LedgerCommand(
          id: const CommandId('exp_created'),
          expectedRevision: await h.ledgerRevision(),
          payload: _expense(50000, '2026-01-10'),
        ),
      );
      expect(combined, isA<PlanningCommitted>());
      await h.ok(
        'p5',
        const AllocatePaymentPayload(
          allocationId: 'al1',
          paymentId: 'pay_created',
          snapshotId: 'snap1',
          amountText: '200.00',
          confirmAdvancePayment: true,
        ),
      );
      await h.ok('p6', _payment('pay_void', '2026-03-01'));
      await h.ok(
        'p7',
        const VoidPaymentPayload(
          paymentId: 'pay_void',
          baseRevision: 1,
          reason: 'Entered twice',
        ),
      );

      final result = await payments.readPaymentHistory(
        const PaymentHistoryQuery(includeVoided: true),
      );
      final page = (result as PaymentHistoryAvailable).page;
      expect(page.ledgerRevision, await h.ledgerRevision());
      expect(page.planningRevision, await h.planningRevision());
      expect(page.payments.map((p) => p.paymentId), [
        'pay_created',
        'pay_kept',
        'pay_voided_link',
        'pay_none',
        'pay_void',
      ]);
      PaymentRecordView of(String id) =>
          page.payments.singleWhere((p) => p.paymentId == id);

      final created = of('pay_created');
      expect(created.revision, 1);
      expect(created.state, PaymentState.confirmed);
      expect(created.amount, satang(50000));
      expect(created.effectiveDate, dateOnlyOn('2026-01-10'));
      expect(created.ledgerLink, PaymentLedgerLink.createdExpense);
      expect(created.linkedOperationId, const OperationId('exp_created'));
      expect(created.reflectedInBalances, isTrue);
      expect(created.linkedExpenseVoided, isFalse);
      expect(created.receiptAttached, isFalse);
      expect(created.allocations.single.snapshotId, 'snap1');
      expect(created.allocations.single.amount, satang(20000));
      expect(created.allocations.single.state, AllocationState.active);
      expect(created.allocations.single.advancePaymentReview, isTrue);

      expect(of('pay_kept').reflectedInBalances, isTrue);
      expect(of('pay_voided_link').reflectedInBalances, isFalse);
      expect(of('pay_voided_link').linkedExpenseVoided, isTrue);
      expect(of('pay_none').reflectedInBalances, isFalse);
      expect(of('pay_none').note, 'Synthetic');
      expect(of('pay_none').ledgerLink, PaymentLedgerLink.none);
      expect(of('pay_void').state, PaymentState.voided);
      expect(of('pay_void').revision, 2);
      expect(of('pay_void').reflectedInBalances, isFalse);

      final confirmed = await payments.readPaymentHistory(
        const PaymentHistoryQuery(),
      );
      expect(
        (confirmed as PaymentHistoryAvailable).page.payments.map(
          (p) => p.paymentId,
        ),
        isNot(contains('pay_void')),
      );
      final ranged = await payments.readPaymentHistory(
        PaymentHistoryQuery(from: d('2026-02-01'), to: d('2026-02-02')),
      );
      expect(
        (ranged as PaymentHistoryAvailable).page.payments.map(
          (p) => p.paymentId,
        ),
        ['pay_kept', 'pay_voided_link'],
      );
    });
  });

  group('AssessmentReportSource', () {
    test('returns originals, revisions and withdrawn snapshots with links, '
        'labels, evidence, scope lines, benchmark and FX evidence; never '
        'certified; allocation rules unapproved', () async {
      await seedAssessments();
      final result = await reports.readAssessments(
        const AssessmentReportQuery(),
      );
      final available = result as AssessmentReportAvailable;
      expect(available.planningRevision, await h.planningRevision());
      expect(available.assessments.map((a) => a.snapshotId), [
        'snap1',
        'snap2',
        'snap3',
      ]);
      AssessmentReportView of(String id) =>
          available.assessments.singleWhere((a) => a.snapshotId == id);

      final original = of('snap1');
      expect(original.supersedesSnapshotId, isNull);
      expect(original.supersededBySnapshotId, 'snap2');
      expect(original.withdrawnReason, isNull);
      expect(original.policyId, provisionalPolicyId);
      expect(original.policyStatus, PolicyApprovalStatus.unapproved);
      expect(original.isCertified, isFalse);
      expect(original.allocationRulesApproved, isFalse);
      expect(original.labelKeys, planningLabelKeys);
      expect(original.conventionId, tabularCivilConvention);
      expect(original.anniversary.gregorian, d('2026-01-21'));
      expect(original.anniversary.hijri.toIso(), '1447-08-02');
      expect(original.asOf, original.anniversary);
      expect(original.hawlStart?.gregorian, d('2025-02-01'));
      expect(original.evidence, 'supportedByRecords');
      expect(original.policyStatusCode, 'dueProvisional');
      expect(original.displayStatus, 'dueProvisional');
      expect(original.reasons, isEmpty);
      expect(original.inputIssues, isEmpty);
      expect(original.amountKind, AmountKind.provisional);
      expect(original.base, isA<KnownAmount>());
      expect((original.base as KnownAmount).amount, satang(43500000));
      expect(original.threshold, satang(34000000));
      expect(original.amount, satang(1087500));
      expect(original.formulaKey, formulaBaseTimesRateKey);
      expect(original.inputsDigest, hasLength(64));
      expect(original.allocatedTotal, satang(0));
      expect(original.remainingAfterUserAllocations, original.amount);

      final bank = original.scope.singleWhere(
        (l) => l.accountId == const AccountId('bank'),
      );
      expect(bank.recordedValue, satang(40000000));
      expect(bank.selectionMode, SelectionMode.full);
      expect(bank.contribution, satang(40000000));
      expect(bank.contributionStatus, ContributionStatus.included);
      final usd = original.scope.singleWhere(
        (l) => l.accountId == const AccountId('usd'),
      );
      expect(usd.recordedValue, Money(_usd, minorUnits: 100000));
      expect(usd.contribution, satang(3500000));
      expect(original.fxRates.single.evidenceId, 'fx_usd_2');
      expect(original.fxRates.single.rate, Ratio.ints(35, 1));
      expect(original.fxRates.single.accountId, const AccountId('usd'));
      expect(
        original.benchmarks.map((b) => b.priceDate),
        containsAll([d('2025-01-05'), d('2025-02-01'), d('2026-01-21')]),
      );
      final benchmark = original.benchmarks.last;
      expect(benchmark.price, satang(400000));
      expect(benchmark.source, 'Synthetic board');
      expect(benchmark.userSupplied, isTrue);
      expect(benchmark.unitMassMg, 1000);

      final revision = of('snap2');
      expect(revision.supersedesSnapshotId, 'snap1');
      expect(revision.supersededBySnapshotId, isNull);
      expect(revision.inputsDigest, isNot(original.inputsDigest));
      expect(of('snap3').withdrawnReason, 'Not an anniversary');

      final heads = await reports.readAssessments(
        const AssessmentReportQuery(
          includeSuperseded: false,
          includeWithdrawn: false,
        ),
      );
      expect(
        (heads as AssessmentReportAvailable).assessments.map(
          (a) => a.snapshotId,
        ),
        ['snap2'],
      );
      final ranged = await reports.readAssessments(
        AssessmentReportQuery(
          anniversaryFrom: d('2026-01-22'),
          anniversaryTo: d('2026-12-31'),
        ),
      );
      expect(
        (ranged as AssessmentReportAvailable).assessments.map(
          (a) => a.snapshotId,
        ),
        ['snap3'],
      );
    });

    test('referencedPolicyIds() returns {provisional-2026.1} for the seed; '
        'an unknown policy ID is returned with unknownToBuild', () async {
      await seedAssessments();
      expect(await reports.referencedPolicyIds(), {provisionalPolicyId});

      // A snapshot of a policy this build does not implement (as a later
      // build or a restore could leave), written below the planner.
      final future = PolicyVersion.unapproved(
        id: 'future-2099.1',
        parameters: provisional2026_1.parameters,
        calendarConvention: tabularCivilConvention,
      );
      final read = await h.planning.read(
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      final review = openAnniversaryReview(
        history: read.historyAt(testToday),
        anniversary: d('2026-03-01'),
        planning: read.planning.inputs,
        planningRevision: read.planning.revision,
        policy: future,
      );
      final foreign = buildSnapshot(review, id: 'snap_future');
      expect(foreign.policyId, 'future-2099.1');
      final records = [
        for (final b in foreign.benchmarksUsed)
          read.planning.priceRecords.firstWhere(
            (r) => r.priceDate == b.priceDate,
          ),
      ];
      final command = h.command(
        'save_future',
        SaveSnapshotPayload(foreign),
        read.planning.revision,
      );
      final written = await h.planning.submit(
        command,
        planner: (state, ledger) => PlanningWrite(
          PlanningChanges(snapshots: [SnapshotWrite(foreign, records)]),
        ),
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      expect(written, isA<PlanningCommitted>());

      expect(await reports.referencedPolicyIds(), {
        provisionalPolicyId,
        'future-2099.1',
      });
      final result = await reports.readAssessments(
        const AssessmentReportQuery(),
      );
      final view = (result as AssessmentReportAvailable).assessments
          .singleWhere((a) => a.snapshotId == 'snap_future');
      expect(view.policyId, 'future-2099.1');
      expect(view.policyStatus, PolicyApprovalStatus.unknownToBuild);
      expect(view.isCertified, isFalse);
      expect(view.labelKeys, planningLabelKeys);
    });
  });

  test('both ports return unavailable while storage is unavailable', () async {
    store.locked = true;
    expect(
      await payments.readPaymentHistory(const PaymentHistoryQuery()),
      isA<PaymentHistoryUnavailable>().having(
        (u) => u.reason,
        'reason',
        PlanningSourceUnavailable.storageUnavailable,
      ),
    );
    expect(
      await reports.readAssessments(const AssessmentReportQuery()),
      isA<AssessmentReportUnavailable>().having(
        (u) => u.reason,
        'reason',
        PlanningSourceUnavailable.storageUnavailable,
      ),
    );
    await expectLater(
      reports.referencedPolicyIds(),
      throwsA(
        isA<PlanningSourceException>().having(
          (e) => e.reason,
          'reason',
          PlanningSourceUnavailable.storageUnavailable,
        ),
      ),
    );
    store.locked = false;
    await h.close();
    expect(
      await reports.readAssessments(const AssessmentReportQuery()),
      isA<AssessmentReportUnavailable>(),
    );
  });

  test('neither port names an outstanding obligation or carries platform '
      'message text', () {
    final code = File('lib/features/zakat/application/planning_ports.dart')
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n')
        .toLowerCase();
    for (final banned in [
      'outstanding',
      'owe',
      'obligation',
      'message',
      'stacktrace',
      'exception.tostring',
    ]) {
      expect(code, isNot(contains(banned)), reason: banned);
    }
    // Unavailable results carry only an enum reason.
    expect(PlanningSourceUnavailable.values.map((v) => v.name), [
      'storageUnavailable',
      'notInstalled',
    ]);
    expect(
      const PlanningSourceException(
        PlanningSourceUnavailable.storageUnavailable,
      ).toString(),
      'PlanningSourceException(storageUnavailable)',
    );
  });

  test('every port type is pure application code (no Flutter, IO or '
      'network)', () {
    final code = File('lib/features/zakat/application/planning_ports.dart')
        .readAsStringSync();
    expect(code, isNot(contains('package:flutter')));
    expect(code, isNot(contains('dart:io')));
    expect(code, contains('abstract interface class PaymentHistorySource'));
    expect(code, contains('abstract interface class AssessmentReportSource'));
  });

  test('dates in views are dual-calendar PlanningDate values', () {
    final date = PlanningDate.tryOf(CalendarDate(2026, 1, 21))!;
    expect(date.conventionId, tabularCivilConvention);
    expect(ZakatStatus.values.map((s) => s.name), contains('dueProvisional'));
  });
}
