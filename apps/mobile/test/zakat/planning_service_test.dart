// 004 T013: the planning service, the evaluation runner and the
// availability guard, exercised through the same service boundary the
// planning UI uses, on real SQLite3MultipleCiphers files (host). Synthetic
// data only; the policy is UNAPPROVED and every result is provisional
// (isCertified false). The performance check is a host measurement only,
// not device evidence.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/anniversary_review.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/evaluation_runner.dart';
import 'package:mobile/features/zakat/application/payments.dart';
import 'package:mobile/features/zakat/application/planning_availability.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/planning_service.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';
import 'package:mobile/features/zakat/application/start_assertions.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import '../fixtures/performance_seed.dart';
import '../support/ledger_harness.dart';
import '../support/performance_probe.dart' show bulkLoad, perfIdentity;
import '../support/service_harness.dart';
import 'support/planning_store.dart';

int _isolateMarker = 0;

final PolicyVersion _approved = PolicyVersion.approved(
  id: 'synthetic-approved-test',
  parameters: provisional2026_1.parameters,
  calendarConvention: tabularCivilConvention,
  approval: ApprovalRecord(
    reviewerName: 'Synthetic reviewer (test only)',
    qualification: 'Synthetic (test only)',
    approvalDate: CalendarDate(2026, 1, 1),
    references: const ['synthetic'],
    approvedFixtureIds: const ['FX-01'],
  ),
);

final class _DateClock implements Clock {
  _DateClock(this._today);

  final CalendarDate _today;

  @override
  DateTime nowUtc() => fixedClock();

  @override
  CalendarDate today() => _today;

  @override
  String get timeZoneId => 'Asia/Bangkok';
}

/// A store whose session can be "locked" (null) and restored.
final class _LockableStore implements LedgerStoreAccess {
  _LockableStore(this.inner);

  final TestStore inner;
  bool locked = false;

  @override
  LedgerSession? get session => locked ? null : inner.session;
}

RecordBenchmarkPricePayload _price(
  String id,
  String date, [
  String p = '4000',
]) => RecordBenchmarkPricePayload(
  priceId: id,
  priceDate: d(date),
  priceText: p,
  unit: BenchmarkUnitCode.fineGram,
  source: 'Synthetic board',
);

EntryPayload _expense(int satangs, String date) => EntryPayload(
  type: RoutineEntryType.expense,
  accountId: const AccountId('bank'),
  amount: satang(satangs),
  effectiveDate: dateOnlyOn(date),
);

Future<T> _value<T>(Future<PlanningReadResult<T>> read) async {
  final result = await read;
  expect(result, isA<PlanningAvailable<T>>(), reason: '$result');
  return (result as PlanningAvailable<T>).value;
}

Future<PlanningUnavailableCode?> _code(
  Future<PlanningReadResult<Object?>> r,
) async => switch (await r) {
  PlanningUnavailable(:final code) => code,
  PlanningAvailable() => null,
};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late PlanningHarness h;
  late _LockableStore store;

  ZakatPlanningService service({
    PlanningBuild build = PlanningBuild.syntheticPrototype,
    PolicyVersion? policy,
    EvaluationExecutor? executor,
    Clock? clock,
  }) => ZakatPlanningService(
    store: store,
    clock: clock ?? FixedClock(),
    ids: CounterIds(),
    build: build,
    policy: policy,
    executor: executor ?? isolateExecutor,
  );

  Future<PlanningCommandResult> submit(
    ZakatPlanningService s,
    String id,
    PlanningPayload payload, {
    LedgerRevision? ledgerRevision,
    int? expected,
  }) async => s.submit(
    PlanningCommand(
      id: CommandId(id),
      expectedPlanningRevision:
          expected ?? await _value(s.currentPlanningRevision()),
      expectedLedgerRevision: ledgerRevision,
      payload: payload,
    ),
  );

  setUp(() async {
    h = await PlanningHarness.open('izakat_t013_');
    await h.seedFx03Ledger();
    store = _LockableStore(h.store!);
  });
  tearDown(() async => h.dispose());

  group('availability guard', () {
    test('enabled for the synthetic prototype under provisional-2026.1; '
        'disabled for a non-prototype build under an unapproved policy', () {
      expect(
        PlanningAvailability.resolve(
          provisional2026_1,
          PlanningBuild.syntheticPrototype,
        ),
        PlanningAvailabilityStatus.enabled,
      );
      expect(
        PlanningAvailability.resolve(
          provisional2026_1,
          PlanningBuild.distributable,
        ),
        PlanningAvailabilityStatus.disabledUnapprovedPolicy,
      );
      expect(
        PlanningAvailability.resolve(_approved, PlanningBuild.distributable),
        PlanningAvailabilityStatus.enabled,
      );
    });

    test('the guard is release-mode logic, not a debug assertion', () {
      final source = File(
        'lib/features/zakat/application/planning_availability.dart',
      ).readAsStringSync();
      expect(source, isNot(contains('assert(')));
      expect(source, isNot(contains('kDebugMode')));
      expect(source, isNot(contains('kReleaseMode')));
      expect(source, contains('syntheticPrototype'));
    });

    test('a disabled build answers every call with the guard code and '
        'writes nothing', () async {
      final s = service(build: PlanningBuild.distributable);
      expect(
        s.availability,
        PlanningAvailabilityStatus.disabledUnapprovedPolicy,
      );
      final before = await dumpAll(h.db);
      expect(
        await s.submit(h.command('c1', _price('p1', '2026-03-01'), 0)),
        isA<PlanningDisabled>(),
      );
      const disabled = PlanningUnavailableCode.disabledUnapprovedPolicy;
      expect(await _code(s.readTimeline()), disabled);
      expect(await _code(s.listBenchmarkPrices()), disabled);
      expect(await _code(s.listSnapshots()), disabled);
      expect(await _code(s.listPayments(const PaymentQuery())), disabled);
      expect(
        await s.watchEvaluation().first,
        isA<PlanningEvaluationUnavailable>().having(
          (u) => u.code,
          'code',
          disabled,
        ),
      );
      expect(await dumpAll(h.db), before);
    });
  });

  group('contracts', () {
    test('submit returns every documented variant', () async {
      final s = service();
      final first = h.command('c1', _price('p1', '2026-03-01'), 0);
      expect(await s.submit(first), isA<PlanningCommitted>());
      expect(await s.submit(first), isA<PlanningAlreadyCommitted>());
      expect(
        await s.submit(h.command('c1', _price('p1', '2026-03-01', '1'), 1)),
        isA<PlanningConflict>().having(
          (c) => c.reason,
          'reason',
          ConflictReason.commandIdReused,
        ),
      );
      expect(
        await s.submit(h.command('c2', _price('p2', '2026-03-02'), 0)),
        isA<PlanningConflict>().having(
          (c) => c.reason,
          'reason',
          ConflictReason.staleRevision,
        ),
      );
      expect(
        await s.submit(h.command('c3', _price('p3', '2026-03-03', '0'), 1)),
        isA<PlanningValidationFailed>(),
      );
      expect(
        await submit(
          s,
          'c4',
          AssertStartDatePayload(
            assertionId: 'a1',
            assertionKind: AssertionKind.exactDate,
            start: GregorianEntry(CalendarDate(1850, 1, 1)),
            evidenceSource: AssertionEvidenceSource.estimate,
            reason: 'Out of range',
          ),
        ),
        isA<PlanningNeedsReview>(),
      );
      store.locked = true;
      expect(
        await s.submit(h.command('c5', _price('p5', '2026-03-05'), 1)),
        isA<PlanningStorageUnavailable>(),
      );
    });

    test('submitPaymentWithExpense commits both parts or neither', () async {
      final s = service();
      final ledgerBefore = await h.ledgerRevision();
      final planning = h.command(
        'pay_cmd',
        RecordPaymentWithExpensePayload(
          paymentId: 'pay1',
          amountText: '10000.00',
          currencyCode: 'THB',
          effectiveDate: dateOnlyOn('2026-02-15'),
          expenseCommandId: const CommandId('exp1'),
        ),
        0,
      );
      final mismatched = await s.submitPaymentWithExpense(
        planning,
        LedgerCommand(
          id: const CommandId('exp1'),
          expectedRevision: ledgerBefore,
          payload: const VoidOperationPayload(
            operationId: OperationId('income_bank'),
            baseRevision: 1,
            reason: 'Not an expense',
          ),
        ),
      );
      expect(mismatched, isA<PlanningValidationFailed>());
      final result = await s.submitPaymentWithExpense(
        planning,
        LedgerCommand(
          id: const CommandId('exp1'),
          expectedRevision: ledgerBefore,
          payload: _expense(1000000, '2026-02-15'),
        ),
      );
      expect(
        result,
        isA<PlanningCommitted>(),
        reason: describePlanning(result),
      );
      expect((result as PlanningCommitted).ledgerReceipt, isNotNull);
      expect(await h.ledgerRevision(), ledgerBefore.next());
      final payments = await _value(s.listPayments(const PaymentQuery()));
      expect(
        payments.single.current.ledgerLink,
        PaymentLedgerLink.createdExpense,
      );
      expect(payments.single.ledger.reflectedInBalances, isTrue);
    });

    test('timeline, review, preview, save, list and notices', () async {
      final s = service();
      await h.seedFx03Prices();
      final asOf = fx03Anniversary;
      var timeline = await _value(s.readTimeline(asOf: asOf));
      final view = timeline.evaluation;
      expect(view.displayStatus, ZakatStatus.dueProvisional);
      expect(view.isCertified, isFalse);
      expect(view.policyId, 'provisional-2026.1');
      expect(view.policyStatus, PolicyStatus.unapproved);
      expect(view.labelKeys, planningLabelKeys);
      expect(view.ledgerRevision, await h.ledgerRevision());
      expect(view.planningRevision, 3);
      expect(view.tasks.single.kind, PlanningTaskKind.anniversaryReached);
      expect(view.tasks.single.anniversary.gregorian, asOf);

      final review = await _value(s.openAnniversaryReview(asOf));
      expect(review.amount, satang(1000000));
      expect(review.amountKind, AmountKind.provisional);
      expect(review.isCertified, isFalse);
      expect(review.evaluation.planningRevision, 3);
      final preview = s.previewSnapshot(review);
      expect(preview.inputsDigest, hasLength(64));
      expect(
        await s.submit(
          PlanningCommand(
            id: const CommandId('save1'),
            expectedPlanningRevision: preview.planningRevision,
            expectedLedgerRevision: preview.ledgerRevision,
            payload: SaveSnapshotPayload(preview),
          ),
        ),
        isA<PlanningCommitted>(),
      );
      timeline = await _value(s.readTimeline(asOf: asOf));
      expect(timeline.evaluation.tasks, isEmpty);
      expect(timeline.saved.single.id, preview.id);

      var items = await _value(s.listSnapshots());
      expect(items.single.stored.id, preview.id);
      expect(items.single.notice, isA<NoRevision>());
      expect(items.single.isCertified, isFalse);
      expect(items.single.allocations.allocationRulesApproved, isFalse);
      expect(await _value(s.readRevisionNotice(preview.id)), isA<NoRevision>());

      // A backdated correction: the saved estimate stays, a notice appears.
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
      items = await _value(s.listSnapshots());
      expect(items.single.stored.snapshot.zakatMinor, 1000000);
      final notice = items.single.notice as RevisedEstimate;
      expect(notice.causes, [RevisionCause.ledgerCorrection]);
      expect(notice.preview.supersedesId, preview.id);
      expect(
        await _value(s.readRevisionNotice(preview.id)),
        isA<RevisedEstimate>(),
      );
      expect(
        await _code(s.readRevisionNotice('missing')),
        PlanningUnavailableCode.notFound,
      );
    });

    test('benchmark prices, start assertions and scope history', () async {
      final s = service();
      await h.seedFx03Prices();
      await submit(s, 'r1', _price('p_x', '2026-03-01'));
      await submit(
        s,
        'r2',
        ReplaceBenchmarkPricePayload(
          priceId: 'p_y',
          replacesId: 'p_x',
          reason: 'Typo',
          priceDate: d('2026-03-01'),
          priceText: '4100',
          unit: BenchmarkUnitCode.fineGram,
          source: 'Synthetic board',
        ),
      );
      await submit(
        s,
        'r3',
        const RetireBenchmarkPricePayload(priceId: 'p_y', reason: 'Wrong'),
      );
      final prices = await _value(s.listBenchmarkPrices());
      BenchmarkPriceView priceOf(String id) =>
          prices.singleWhere((v) => v.stored.record.id == id);
      expect(priceOf('p_x').status, BenchmarkRecordStatus.replaced);
      expect(priceOf('p_x').replacedById, 'p_y');
      expect(priceOf('p_y').status, BenchmarkRecordStatus.retired);
      expect(priceOf('p_y').retirementReason, 'Wrong');
      expect(priceOf('p_y').stored.replacementReason, 'Typo');
      expect(priceOf('p_20250201').status, BenchmarkRecordStatus.active);

      // The inferred start comes from records alone (no exact assertion).
      final inferred = (await _value(s.readTimeline()))
          .evaluation
          .result
          ?.hawlStart
          ?.gregorian;
      var assertions = await _value(s.readStartAssertions());
      expect(assertions.active, isNull);
      expect(assertions.inferredStart?.gregorian, inferred);
      await submit(
        s,
        'a1',
        AssertStartDatePayload(
          assertionId: 'as1',
          assertionKind: AssertionKind.dateRange,
          start: GregorianEntry(d('2025-01-20')),
          end: GregorianEntry(d('2025-02-05')),
          evidenceSource: AssertionEvidenceSource.recollection,
          reason: 'Around the salary month',
        ),
      );
      await submit(
        s,
        'a2',
        const WithdrawStartAssertionPayload(
          assertionId: 'as2',
          priorId: 'as1',
          reason: 'Use records',
        ),
      );
      assertions = await _value(s.readStartAssertions());
      expect(assertions.active, isNull);
      expect(assertions.history.map((a) => a.id), ['as1', 'as2']);
      expect(assertions.withdrawn.single.id, 'as2');
      expect(assertions.inferredStart?.gregorian, inferred);

      final scope = await _value(s.readScopeHistory(const AccountId('bank')));
      expect(scope.revisions.single.id, 'sel_bank');
      expect(scope.governing?.mode, SelectionMode.full);
      expect(scope.freshness, SelectionFreshness.none);
    });

    test('payments: filtered by date range and void state', () async {
      final s = service();
      for (final (id, date) in [
        ('pay_a', '2026-01-10'),
        ('pay_b', '2026-02-10'),
        ('pay_c', '2026-03-10'),
      ]) {
        await submit(
          s,
          'c_$id',
          RecordPaymentPayload(
            paymentId: id,
            amountText: '100',
            currencyCode: 'THB',
            effectiveDate: dateOnlyOn(date),
          ),
        );
      }
      await submit(
        s,
        'void_b',
        const VoidPaymentPayload(
          paymentId: 'pay_b',
          baseRevision: 1,
          reason: 'Duplicate',
        ),
      );
      final all = await _value(
        s.listPayments(const PaymentQuery(includeVoided: true)),
      );
      expect(all.map((p) => p.current.paymentId), ['pay_a', 'pay_b', 'pay_c']);
      final active = await _value(s.listPayments(const PaymentQuery()));
      expect(active.map((p) => p.current.paymentId), ['pay_a', 'pay_c']);
      final ranged = await _value(
        s.listPayments(
          PaymentQuery(
            from: d('2026-02-01'),
            to: d('2026-03-31'),
            includeVoided: true,
          ),
        ),
      );
      expect(ranged.map((p) => p.current.paymentId), ['pay_b', 'pay_c']);
      expect(ranged.first.history, hasLength(2));
      expect(ranged.first.ledger.reflectedInBalances, isFalse);
    });

    test('while the dataset is locked every call returns '
        'storageUnavailable', () async {
      final s = service();
      store.locked = true;
      const unavailable = PlanningUnavailableCode.storageUnavailable;
      expect(await _code(s.currentPlanningRevision()), unavailable);
      expect(await _code(s.readTimeline()), unavailable);
      expect(
        await _code(s.readScopeHistory(const AccountId('bank'))),
        unavailable,
      );
      expect(await _code(s.listBenchmarkPrices()), unavailable);
      expect(await _code(s.readStartAssertions()), unavailable);
      expect(
        await _code(s.openAnniversaryReview(fx03Anniversary)),
        unavailable,
      );
      expect(await _code(s.listSnapshots()), unavailable);
      expect(await _code(s.readRevisionNotice('x')), unavailable);
      expect(await _code(s.listPayments(const PaymentQuery())), unavailable);
      expect(
        await s.submit(h.command('c1', _price('p1', '2026-03-01'), 0)),
        isA<PlanningStorageUnavailable>(),
      );
      expect(
        await s.submitPaymentWithExpense(
          h.command(
            'pay',
            RecordPaymentWithExpensePayload(
              paymentId: 'pay1',
              amountText: '1',
              currencyCode: 'THB',
              effectiveDate: dateOnlyOn('2026-02-15'),
              expenseCommandId: const CommandId('exp1'),
            ),
            0,
          ),
          LedgerCommand(
            id: const CommandId('exp1'),
            expectedRevision: LedgerRevision(4),
            payload: _expense(100, '2026-02-15'),
          ),
        ),
        isA<PlanningStorageUnavailable>(),
      );
      expect(
        await s.watchEvaluation().first,
        isA<PlanningEvaluationUnavailable>().having(
          (u) => u.code,
          'code',
          unavailable,
        ),
      );
      // A closed session too (not only a locked one).
      store.locked = false;
      await h.close();
      expect(await _code(s.listSnapshots()), unavailable);
    });
  });

  group('evaluation runner', () {
    test('the default executor runs off the calling isolate', () async {
      _isolateMarker = 42;
      expect(await isolateExecutor(() => _isolateMarker), 0);
      expect(_isolateMarker, 42);
    });

    test('a ledger or planning commit during a run discards the stale '
        'result; the previous view stays updating', () async {
      await h.seedFx03Prices();
      final gate = Completer<void>();
      final started = StreamController<int>.broadcast();
      var runs = 0;
      Future<T> gated<T>(T Function() task) async {
        runs++;
        started.add(runs);
        if (runs == 1) await gate.future;
        return isolateExecutor(task);
      }

      final s = service(executor: gated);
      final states = <PlanningEvaluationState>[];
      final ready = StreamController<PlanningEvaluation>.broadcast();
      final sub = s
          .watchEvaluation(PlanningQuery(asOf: fx03Anniversary))
          .listen((state) {
            states.add(state);
            if (state is PlanningEvaluationReady) ready.add(state.view);
          });
      await started.stream.first;
      final staleRevision = await h.ledgerRevision();
      await h.ledgerOk('during', _expense(100, '2026-03-01'));
      final firstReady = ready.stream.first;
      gate.complete();
      final view = await firstReady;
      expect(view.ledgerRevision, staleRevision.next());
      expect(
        states.whereType<PlanningEvaluationReady>().map(
          (r) => r.view.ledgerRevision,
        ),
        isNot(contains(staleRevision)),
      );
      expect(states.first, isA<PlanningEvaluationUpdating>());
      expect(runs, greaterThanOrEqualTo(2));

      // A planning commit: the previous view is shown as updating, then
      // the new one; no published view mixes revisions.
      final next = ready.stream.first;
      final count = states.length;
      await submit(s, 'p_more', _price('p_more', '2026-03-02'));
      final updated = await next;
      expect(updated.planningRevision, 4);
      final after = states.sublist(count);
      expect(
        after.first,
        isA<PlanningEvaluationUpdating>().having(
          (u) => u.previous?.planningRevision,
          'previous',
          3,
        ),
      );
      final (ledgerNow, planningNow) = await h.planning.currentRevisions();
      expect(updated.ledgerRevision, ledgerNow);
      expect(updated.planningRevision, planningNow);
      await sub.cancel();
      await ready.close();
      await started.close();
    });

    test('an evaluator exception gives unavailable(evaluationFailed) and '
        'ledger calls still succeed', () async {
      Future<T> failing<T>(T Function() task) =>
          Future<T>.error(StateError('synthetic evaluator failure'));
      final s = service(executor: failing);
      expect(
        await s.watchEvaluation().firstWhere(
          (e) => e is PlanningEvaluationUnavailable,
        ),
        isA<PlanningEvaluationUnavailable>().having(
          (u) => u.code,
          'code',
          PlanningUnavailableCode.evaluationFailed,
        ),
      );
      expect(
        await _code(s.readTimeline()),
        PlanningUnavailableCode.evaluationFailed,
      );
      await h.ledgerOk('still_ok', _expense(100, '2026-03-01'));
      expect(
        (await h.ledger.readLedgerView(asOf: testToday)).accounts,
        isNotEmpty,
      );
    });

    test('the 10,000-operation performance seed evaluates within 3 s on '
        'the host or shows updating (host measurement only)', () async {
      final seed = buildPerformanceSeed();
      final ds = await TempDataset.create('izakat_t013_perfdb_');
      try {
        final ledger = (await ds.open(identity: perfIdentity))!;
        await bulkLoad(ledger.db, seed);
        final repository = LedgerRepository(ledger.db);
        final session = LedgerSession(
          repository: repository,
          queries: LedgerQueries(repository),
          drafts: DraftRepository(repository),
          clock: _DateClock(seed.lastDate),
        );
        final s = ZakatPlanningService(
          store: _FixedSession(session),
          clock: _DateClock(seed.lastDate),
          ids: CounterIds(),
          build: PlanningBuild.syntheticPrototype,
        );
        final watch = Stopwatch()..start();
        final states = <PlanningEvaluationState>[];
        final first = await s
            .watchEvaluation()
            .map((e) {
              states.add(e);
              return e;
            })
            .firstWhere((e) => e is! PlanningEvaluationUpdating);
        watch.stop();
        expect(first, isA<PlanningEvaluationReady>());
        final elapsed = watch.elapsedMilliseconds;
        // Either within 3 s, or the updating state was shown first.
        expect(
          elapsed <= 3000 || states.first is PlanningEvaluationUpdating,
          isTrue,
        );
        expect(states.first, isA<PlanningEvaluationUpdating>());
        // ignore: avoid_print
        print(
          'PERF004 ${jsonEncode({'operations': seed.logicalOperations, 'accounts': seed.accounts.length, 'firstReadyMs': elapsed, 'platform': '${Platform.operatingSystem} host (Dart VM, JIT)'})}',
        );
        await session.close();
        await ledger.close();
      } finally {
        await ds.delete();
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  });

  test('no planning service file logs, prints or names an obligation', () {
    for (final path in [
      'lib/features/zakat/application/planning_service.dart',
      'lib/features/zakat/application/evaluation_runner.dart',
      'lib/features/zakat/application/planning_availability.dart',
      'lib/features/zakat/application/planning_commands.dart',
      'lib/features/zakat/data/planning_repository.dart',
      'lib/features/zakat/data/planning_queries.dart',
    ]) {
      final code = File(path)
          .readAsLinesSync()
          .where((l) => !l.trimLeft().startsWith('//'))
          .join('\n');
      for (final banned in [
        'print(',
        'debugPrint',
        'log(',
        'developer',
        'you owe',
        'outstanding',
      ]) {
        expect(code, isNot(contains(banned)), reason: '$path: $banned');
      }
    }
  });
}

final class _FixedSession implements LedgerStoreAccess {
  _FixedSession(this.session);

  @override
  final LedgerSession? session;
}
