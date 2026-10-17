// Service capabilities for Stories 3-5 (dated FX evidence, ownership
// adjustments and ownership-opening corrections, explained switch
// adjustments, submission previews and account history), through the same
// service boundary the UI uses, over a real encrypted database. Synthetic
// data only.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/templates.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';
import '../support/ledger_harness.dart';
import '../support/service_harness.dart';

void main() {
  late TempDataset ds;
  late TestStore store;
  late LedgerService service;

  setUp(() async {
    ds = await TempDataset.create();
    store = TestStore(ds);
    await store.open();
    service = LedgerService(
      store: store,
      clock: FixedClock(),
      ids: CounterIds(),
    );
  });

  tearDown(() async {
    await store.close();
    await ds.delete();
  });

  Future<LedgerCommand> command(CommandPayload payload, {String? id}) async =>
      LedgerCommand(
        id: CommandId(id ?? service.newId()),
        expectedRevision: await service.currentRevision(),
        payload: payload,
      );

  Future<CommandResult> send(CommandPayload payload, {String? id}) async =>
      service.submit(await command(payload, id: id));

  Future<void> ok(CommandPayload payload, {String? id}) async {
    final result = await send(payload, id: id);
    expect(result, isA<Committed>(), reason: describeResult(result));
  }

  Future<void> account(String id, String type, {String currency = 'THB'}) => ok(
    CreateAccountPayload(
      accountId: AccountId(id),
      name: 'Synthetic $id',
      typeCode: type,
      currencyCode: currency,
    ),
  );

  Future<void> opening(String id, Money amount) => ok(
    OpeningPayload(
      accountId: AccountId(id),
      amount: amount,
      effectiveDate: on(3, 1),
    ),
    id: 'open_$id',
  );

  Future<OverviewView> overview(CalendarDate asOf) =>
      store.session!.queries.overview(
        OverviewQuery(asOf: asOf, reportingCurrency: thb),
        today: testToday,
        recordedAtUtc: auditTime,
      );

  Future<AccountBalance> balance(String id, CalendarDate asOf) async =>
      (await service.readLedgerView(asOf: asOf))
          .account(AccountId(id))!
          .balance;

  List<FieldError> errorsOf(CommandResult result) =>
      (result as ValidationFailed).errors;

  List<ReviewIssueCode> issuesOf(CommandResult result) => [
    for (final i in (result as NeedsReview).issues) i.code,
  ];

  group('standalone dated FX evidence', () {
    setUp(() async {
      await account('cash', 'cash');
      await account('usd', 'bank', currency: 'USD');
      await opening('cash', baht(1000));
      await opening('usd', dollars(100));
    });

    RecordFxEvidencePayload rate(
      String id,
      int thbPerUsd, {
      CalendarDate? asOf,
      String? replaces,
    }) => RecordFxEvidencePayload(
      evidenceId: id,
      baseCode: 'USD',
      quoteCode: 'THB',
      quotePerBase: Ratio.ints(thbPerUsd, 1),
      asOf: asOf ?? day(3, 20),
      source: 'Synthetic bank board',
      replacesEvidenceId: replaces,
    );

    test('a recorded rate converts only its own date; retries return the '
        'receipt', () async {
      final before = await overview(day(3, 20));
      expect(before.reportingWealth, isA<IncompleteReportingTotal>());

      final record = await command(rate('fx1', 35), id: 'fx_cmd');
      expect(await service.submit(record), isA<Committed>());
      expect(await service.submit(record), isA<AlreadyCommitted>());

      final converted = await overview(day(3, 20));
      final total = converted.reportingWealth as CompleteReportingTotal;
      expect(total.total, baht(4500));
      // Never carried forward to another date.
      expect(
        (await overview(day(3, 21))).reportingWealth,
        isA<IncompleteReportingTotal>(),
      );

      final view = await service.readLedgerView(asOf: day(3, 20));
      final evidence = view.fxEvidence.single;
      expect(evidence.evidence.id, 'fx1');
      expect(evidence.evidence.isUserSupplied, isTrue);
      expect(evidence.evidence.origin, RateOrigin.userSupplied);
      expect(evidence.evidence.source, 'Synthetic bank board');
      expect(evidence.withTransfer, isFalse);
      expect(evidence.usedForReporting, isTrue);
    });

    test('a different rate for the same date needs a replacement; the '
        'replaced rate stays for audit', () async {
      await ok(rate('fx1', 35));
      final conflict = await send(rate('fx2', 36));
      expect(issuesOf(conflict), [ReviewIssueCode.conflictingFx]);
      expect((conflict as NeedsReview).issues.single.subjects, ['fx1', 'fx2']);
      // The same rate again adds nothing.
      expect(
        errorsOf(await send(rate('fx_same', 35))).single,
        const FieldError('rate', FieldErrorCode.noChange),
      );

      // Wrong pair, unknown target, or the evidence ID taken.
      expect(
        errorsOf(
          await send(
            RecordFxEvidencePayload(
              evidenceId: 'fx_jpy',
              baseCode: 'JPY',
              quoteCode: 'THB',
              quotePerBase: Ratio.ints(1, 4),
              asOf: day(3, 20),
              source: 'Synthetic',
              replacesEvidenceId: 'fx1',
            ),
          ),
        ).single,
        const FieldError('replacesEvidenceId', FieldErrorCode.invalidLink),
      );
      expect(
        errorsOf(await send(rate('fx3', 36, replaces: 'nope'))).single.code,
        FieldErrorCode.invalidLink,
      );
      expect(
        errorsOf(await send(rate('fx1', 36))).single,
        const FieldError('id', FieldErrorCode.invalidLink),
      );

      await ok(rate('fx1_fix', 36, replaces: 'fx1'));
      final total =
          (await overview(day(3, 20))).reportingWealth
              as CompleteReportingTotal;
      expect(total.total, baht(4600));

      // A replaced record cannot be replaced twice.
      expect(
        errorsOf(await send(rate('fx4', 37, replaces: 'fx1'))).single.code,
        FieldErrorCode.invalidLink,
      );
      final view = await service.readLedgerView(asOf: day(3, 20));
      final byId = {for (final e in view.fxEvidence) e.evidence.id: e};
      expect(byId['fx1']!.replacedBy, 'fx1_fix');
      expect(byId['fx1']!.usedForReporting, isFalse);
      expect(byId['fx1_fix']!.replaces, 'fx1');

      // Survives a relaunch.
      await store.close();
      await store.open();
      final reopened = await service.readLedgerView(asOf: day(3, 20));
      expect(
        reopened.fxEvidence
            .where((e) => e.usedForReporting)
            .map((e) => e.evidence.id),
        ['fx1_fix'],
      );
    });

    test(
      'future, unsupported, sourceless and same-currency rates are '
      'rejected; a transfer rate is changed by revising the transfer',
      () async {
        expect(issuesOf(await send(rate('fx_future', 35, asOf: day(4, 2)))), [
          ReviewIssueCode.futureDate,
        ]);
        expect(
          errorsOf(
            await send(
              RecordFxEvidencePayload(
                evidenceId: 'fx_bad',
                baseCode: 'THB',
                quoteCode: 'THB',
                quotePerBase: Ratio.ints(1, 1),
                asOf: day(3, 20),
                source: 'Synthetic',
              ),
            ),
          ).single.field,
          'rate',
        );
        expect(
          errorsOf(
            await send(
              RecordFxEvidencePayload(
                evidenceId: 'fx_bad',
                baseCode: 'USD',
                quoteCode: 'THB',
                quotePerBase: Ratio.ints(35, 1),
                asOf: day(3, 20),
                source: '  ',
              ),
            ),
          ).single,
          const FieldError('source', FieldErrorCode.required),
        );

        await ok(
          TransferPayload(
            source: const TrackedEndpoint(AccountId('cash')),
            destination: const TrackedEndpoint(AccountId('usd')),
            sourceAmount: baht(350),
            destinationAmount: dollars(10),
            effectiveDate: on(3, 10),
            suppliedRate: RateEvidence(
              id: 'fx_t',
              rate: switch (FxRate.of(usd, thb, Ratio.ints(35, 1))) {
                MoneyOk(:final value) => value,
                MoneyFailure() => throw StateError('rate'),
              },
              asOf: day(3, 10),
              origin: RateOrigin.userSupplied,
              source: 'Synthetic receipt',
              recordedAtUtc: auditTime,
            ),
          ),
        );
        final view = await service.readLedgerView(asOf: day(3, 10));
        expect(view.fxEvidence.single.withTransfer, isTrue);
        expect(
          errorsOf(await send(rate('fx_x', 36, replaces: 'fx_t'))).single.code,
          FieldErrorCode.invalidLink,
        );
        // The transfer's implied 35 THB/USD already governs that date.
        expect(issuesOf(await send(rate('fx_y', 36, asOf: day(3, 10)))), [
          ReviewIssueCode.conflictingFx,
        ]);
      },
    );
  });

  group('retiring standalone FX evidence', () {
    setUp(() async {
      await account('cash', 'cash');
      await account('usd', 'bank', currency: 'USD');
      await opening('cash', baht(1000));
      await opening('usd', dollars(100));
      await ok(
        RecordFxEvidencePayload(
          evidenceId: 'fx1',
          baseCode: 'USD',
          quoteCode: 'THB',
          quotePerBase: Ratio.ints(35, 1),
          asOf: day(3, 20),
          source: 'Synthetic bank board',
        ),
      );
    });

    test('a retired record stays for audit and stops converting', () async {
      expect(
        (await overview(day(3, 20))).reportingWealth,
        isA<CompleteReportingTotal>(),
      );
      await ok(
        const RetireFxEvidencePayload(
          evidenceId: 'fx1',
          reason: 'Rate was for another branch',
        ),
      );
      expect(
        (await overview(day(3, 20))).reportingWealth,
        isA<IncompleteReportingTotal>(),
      );
      final view = await service.readLedgerView(asOf: day(3, 20));
      final fx1 = view.fxEvidence.single;
      expect(fx1.retired, isTrue);
      expect(fx1.retirementReason, 'Rate was for another branch');
      expect(fx1.usedForReporting, isFalse);

      // Once retired: no second retirement, no replacement; a new record
      // for the date is fine.
      expect(
        errorsOf(
          await send(
            const RetireFxEvidencePayload(evidenceId: 'fx1', reason: 'Again'),
          ),
        ).single,
        const FieldError('evidenceId', FieldErrorCode.invalidLink),
      );
      expect(
        errorsOf(
          await send(
            RecordFxEvidencePayload(
              evidenceId: 'fx2',
              baseCode: 'USD',
              quoteCode: 'THB',
              quotePerBase: Ratio.ints(36, 1),
              asOf: day(3, 20),
              source: 'Synthetic',
              replacesEvidenceId: 'fx1',
            ),
          ),
        ).single.field,
        'replacesEvidenceId',
      );
      await ok(
        RecordFxEvidencePayload(
          evidenceId: 'fx2',
          baseCode: 'USD',
          quoteCode: 'THB',
          quotePerBase: Ratio.ints(36, 1),
          asOf: day(3, 20),
          source: 'Synthetic',
        ),
      );
      final total =
          (await overview(day(3, 20))).reportingWealth
              as CompleteReportingTotal;
      expect(total.total, baht(4600));

      await store.close();
      await store.open();
      final reopened = await service.readLedgerView(asOf: day(3, 20));
      expect(
        {for (final e in reopened.fxEvidence) e.evidence.id: e.retired},
        {'fx1': true, 'fx2': false},
      );
    });

    test(
      'only an existing standalone record with a reason can be retired',
      () async {
        expect(
          errorsOf(
            await send(
              const RetireFxEvidencePayload(evidenceId: 'fx1', reason: ' '),
            ),
          ).single,
          const FieldError('reason', FieldErrorCode.required),
        );
        expect(
          errorsOf(
            await send(
              const RetireFxEvidencePayload(evidenceId: 'nope', reason: 'x'),
            ),
          ).single.code,
          FieldErrorCode.invalidLink,
        );
        await ok(
          RecordFxEvidencePayload(
            evidenceId: 'fx1_fix',
            baseCode: 'USD',
            quoteCode: 'THB',
            quotePerBase: Ratio.ints(36, 1),
            asOf: day(3, 20),
            source: 'Synthetic',
            replacesEvidenceId: 'fx1',
          ),
        );
        // Already replaced.
        expect(
          errorsOf(
            await send(
              const RetireFxEvidencePayload(evidenceId: 'fx1', reason: 'x'),
            ),
          ).single.code,
          FieldErrorCode.invalidLink,
        );
      },
    );
  });

  test('an ownership adjustment whose basis changes later is a review item '
      'until corrected', () async {
    await account('joint', 'bank');
    await ok(
      ConfirmOwnershipPayload(
        opening: OpeningPayload(
          accountId: const AccountId('joint'),
          amount: baht(100000),
          effectiveDate: on(1, 15),
        ),
        wholeValue: baht(200000),
        share: Ratio.ints(1, 2),
      ),
    );
    await ok(
      OwnershipAdjustmentPayload(
        accountId: const AccountId('joint'),
        effectiveDate: on(3, 1),
        recordedBalance: baht(100000),
        newOwnedAmount: baht(80000),
        reason: 'Share changed to 40%',
        wholeValue: baht(200000),
        share: Ratio.ints(2, 5),
      ),
      id: 'own1',
    );
    final adjustment = (await service.readOperation(
      const OperationId('own1'),
    ))!;
    expect(adjustment.active.adjustmentBasis, baht(100000));
    const changed = ReviewIssue(ReviewIssueCode.ownershipBasisChanged, [
      'own1',
      'joint',
    ]);
    expect((await overview(day(3, 31))).ledgerIssues, isNot(contains(changed)));

    final backdated = await command(
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('joint'),
        amount: baht(5000),
        effectiveDate: on(2, 1),
      ),
      id: 'late',
    );
    final preview = await service.previewSubmission(backdated);
    expect(preview.newIssues, contains(changed));
    // Not blocking: the expense posts, and the stale basis is visible.
    expect(await service.submit(backdated), isA<Committed>());
    expect(knownAmount(await balance('joint', day(3, 1))), baht(75000));
    expect((await overview(day(3, 31))).ledgerIssues, contains(changed));

    // Correcting the adjustment against the current basis clears it.
    await ok(
      ReviseOperationPayload(
        operationId: const OperationId('own1'),
        baseRevision: 1,
        reason: 'Earlier expense found',
        replacement: OwnershipAdjustmentPayload(
          accountId: const AccountId('joint'),
          effectiveDate: on(3, 1),
          recordedBalance: baht(95000),
          newOwnedAmount: baht(80000),
          reason: 'Share changed to 40%',
          wholeValue: baht(200000),
          share: Ratio.ints(2, 5),
        ),
      ),
    );
    expect(knownAmount(await balance('joint', day(3, 1))), baht(80000));
    expect((await overview(day(3, 31))).ledgerIssues, isNot(contains(changed)));
    await store.close();
    await store.open();
    expect(
      (await service.readOperation(const OperationId('own1')))!
          .active
          .adjustmentBasis,
      baht(95000),
    );
  });

  group('ownership', () {
    setUp(() async {
      await account('joint', 'bank');
      await ok(
        ConfirmOwnershipPayload(
          opening: OpeningPayload(
            accountId: const AccountId('joint'),
            amount: baht(50000),
            effectiveDate: on(3, 1),
          ),
          wholeValue: baht(100000),
          share: Ratio.ints(1, 2),
        ),
        id: 'open_joint',
      );
    });

    test('a dated adjustment changes the owned amount from its date only, '
        'with evidence, outside cash flow', () async {
      await ok(
        ConfirmSelectionPayload(
          selectionId: 'sel1',
          accountId: const AccountId('joint'),
          effectiveDate: on(3, 2),
          mode: SelectionMode.specified,
          specifiedAmount: baht(20000),
        ),
      );
      final adjust = OwnershipAdjustmentPayload(
        accountId: const AccountId('joint'),
        effectiveDate: on(3, 15),
        recordedBalance: baht(50000),
        newOwnedAmount: baht(40000),
        reason: 'Share changed to 40%',
        wholeValue: baht(100000),
        share: Ratio.ints(2, 5),
      );
      await ok(adjust, id: 'own1');

      expect(knownAmount(await balance('joint', day(3, 14))), baht(50000));
      expect(knownAmount(await balance('joint', day(3, 15))), baht(40000));
      final op = (await service.readOperation(const OperationId('own1')))!;
      expect(op.active.type, EntryType.ownershipAdjustment);
      expect(op.active.movements.single.role, MovementRole.adjustment);
      expect(op.active.movements.single.amount, baht(-10000));
      expect(op.active.note, 'Share changed to 40%');
      expect(op.ownership!.share, Ratio.ints(2, 5));
      expect(op.ownership!.ownedAmount, baht(40000));

      // The opening keeps its own evidence; history is not rescaled.
      final view = await service.readLedgerView(asOf: day(3, 20));
      final joint = view.account(const AccountId('joint'))!;
      expect(joint.ownership!.share, Ratio.ints(1, 2));
      expect(joint.openingAmount, baht(50000));
      // The specified amount is stale until reconfirmed.
      expect(joint.selectionValue, isA<StaleSpecified>());

      final flow = await store.session!.queries.overview(
        OverviewQuery(
          asOf: day(3, 31),
          reportingCurrency: thb,
          cashFlowFrom: day(3, 1),
        ),
        today: testToday,
        recordedAtUtc: auditTime,
      );
      expect(flow.cashFlow!.income, isEmpty);
      expect(flow.cashFlow!.expense, isEmpty);

      // Correct it (the basis excludes the adjustment itself), then void.
      await ok(
        ReviseOperationPayload(
          operationId: const OperationId('own1'),
          baseRevision: 1,
          reason: 'Share was 45%',
          replacement: OwnershipAdjustmentPayload(
            accountId: const AccountId('joint'),
            effectiveDate: on(3, 15),
            recordedBalance: baht(50000),
            newOwnedAmount: baht(45000),
            reason: 'Share changed to 45%',
            wholeValue: baht(100000),
            share: Ratio.ints(9, 20),
          ),
        ),
      );
      expect(knownAmount(await balance('joint', day(3, 20))), baht(45000));
      final revised = (await service.readOperation(const OperationId('own1')))!;
      expect(revised.history, hasLength(2));
      expect(revised.ownership!.share, Ratio.ints(9, 20));
      await ok(
        VoidOperationPayload(
          operationId: const OperationId('own1'),
          baseRevision: 2,
          reason: 'Entered by mistake',
        ),
      );
      expect(knownAmount(await balance('joint', day(3, 20))), baht(50000));
    });

    test('adjustments must match the ledger and their evidence', () async {
      OwnershipAdjustmentPayload adjust({
        Money? recorded,
        Money? owned,
        Money? whole,
        Ratio? share,
        String reason = 'Synthetic change',
        EffectiveDate? date,
      }) => OwnershipAdjustmentPayload(
        accountId: const AccountId('joint'),
        effectiveDate: date ?? on(3, 15),
        recordedBalance: recorded ?? baht(50000),
        newOwnedAmount: owned ?? baht(40000),
        reason: reason,
        wholeValue: whole,
        share: share,
      );

      expect(
        errorsOf(await send(adjust(recorded: baht(49000)))).single,
        const FieldError('recordedBalance', FieldErrorCode.doesNotMatchLedger),
      );
      expect(
        errorsOf(
          await send(adjust(whole: baht(100000), share: Ratio.ints(1, 4))),
        ).single,
        const FieldError('newOwnedAmount', FieldErrorCode.doesNotMatchLedger),
      );
      expect(
        errorsOf(await send(adjust(whole: baht(100000)))).single.field,
        'ownershipShare',
      );
      expect(
        errorsOf(await send(adjust(owned: baht(50000)))).single.code,
        FieldErrorCode.noChange,
      );
      expect(
        errorsOf(await send(adjust(reason: ' '))).single,
        const FieldError('reason', FieldErrorCode.required),
      );
      expect(
        errorsOf(await send(adjust(owned: baht(-1)))).single.code,
        FieldErrorCode.mustBeNonNegative,
      );
      expect(issuesOf(await send(adjust(date: on(4, 2)))), [
        ReviewIssueCode.futureDate,
      ]);
      // Before the opening the owned balance is unknown.
      expect(issuesOf(await send(adjust(date: on(2, 20)))), [
        ReviewIssueCode.unknownBalance,
      ]);
    });

    test(
      'an ownership-derived opening is corrected with new evidence',
      () async {
        await ok(
          ReviseOperationPayload(
            operationId: const OperationId('open_joint'),
            baseRevision: 1,
            reason: 'Share was 60%',
            replacement: ConfirmOwnershipPayload(
              opening: OpeningPayload(
                accountId: const AccountId('joint'),
                amount: baht(60000),
                effectiveDate: on(3, 1),
              ),
              wholeValue: baht(100000),
              share: Ratio.ints(3, 5),
            ),
          ),
        );
        final joint = (await service.readLedgerView(asOf: day(3, 20)))
            .account(const AccountId('joint'))!;
        expect(joint.openingAmount, baht(60000));
        expect(joint.ownership!.share, Ratio.ints(3, 5));
        final op = (await service.readOperation(
          const OperationId('open_joint'),
        ))!;
        expect(op.history.map((r) => r.revision), [1, 2]);
        expect(op.ownership!.wholeValue, baht(100000));

        expect(
          errorsOf(
            await send(
              ReviseOperationPayload(
                operationId: const OperationId('open_joint'),
                baseRevision: 2,
                reason: 'Mismatch',
                replacement: ConfirmOwnershipPayload(
                  opening: OpeningPayload(
                    accountId: const AccountId('joint'),
                    amount: baht(70000),
                    effectiveDate: on(3, 1),
                  ),
                  wholeValue: baht(100000),
                  share: Ratio.ints(3, 5),
                ),
              ),
            ),
          ).single,
          const FieldError('amount', FieldErrorCode.doesNotMatchLedger),
        );
      },
    );
  });

  group('explained representation switch', () {
    setUp(() async {
      await account('total', 'investment');
      await account('c', 'investment');
      await account('d', 'investment');
      await opening('total', baht(110000));
      await opening('c', baht(60000));
      await opening('d', baht(40000));
      await ok(
        ConfigureAggregationPayload(
          groupId: 'g',
          totalAccountId: const AccountId('total'),
          holdingAccountIds: const [AccountId('c'), AccountId('d')],
        ),
      );
      await ok(
        SwitchAggregationPayload(
          revisionId: 'r1',
          groupId: 'g',
          effectiveDate: day(3, 2),
          representation: Representation.total,
        ),
      );
    });

    SwitchAggregationPayload toHoldings(ExplainedAdjustment? adjustment) =>
        SwitchAggregationPayload(
          revisionId: 'r2',
          groupId: 'g',
          effectiveDate: day(3, 10),
          representation: Representation.holdings,
          reason: adjustment?.reason,
          adjustment: adjustment,
        );

    test('an adjustment into the newly active representation is posted on '
        'the switch date, so the reconciled value counts', () async {
      await ok(
        toHoldings(
          ExplainedAdjustment(
            accountId: const AccountId('c'),
            amount: baht(10000),
            reason: 'Synthetic holding value not yet recorded',
          ),
        ),
        id: 'switch2',
      );
      expect(knownAmount(await balance('c', day(3, 9))), baht(60000));
      expect(knownAmount(await balance('c', day(3, 10))), baht(70000));
      final after = (await overview(day(3, 10))).aggregate;
      expect(after.recordedWealth['THB'], baht(110000));
      expect(after.wealthComplete, isTrue);

      final posted = (await service.readOperation(
        const OperationId('switch2'),
      ))!;
      expect(posted.active.type, EntryType.reconciliation);
      expect(posted.active.movements.single.role, MovementRole.adjustment);
      expect(posted.active.effectiveDate.timeZoneId, bangkok);
      expect(posted.active.note, 'Synthetic holding value not yet recorded');

      // Part of the switch: never corrected or voided on its own.
      expect(
        errorsOf(
          await send(
            VoidOperationPayload(
              operationId: const OperationId('switch2'),
              baseRevision: 1,
              reason: 'Try',
            ),
          ),
        ).single,
        const FieldError('operationId', FieldErrorCode.notAllowedForMode),
      );

      // Not cash flow; survives a relaunch with its link.
      final flow = await store.session!.queries.overview(
        OverviewQuery(
          asOf: day(3, 31),
          reportingCurrency: thb,
          cashFlowFrom: day(3, 1),
        ),
        today: testToday,
        recordedAtUtc: auditTime,
      );
      expect(flow.cashFlow!.income, isEmpty);
      await store.close();
      await store.open();
      final group = (await service.readLedgerView(asOf: day(3, 10)))
          .groups
          .single;
      expect(group.active!.adjustmentOperationId, const OperationId('switch2'));
      expect(group.active!.reconciliation!.reconciledValue, baht(110000));
    });

    test('the switch and its posted adjustment commit together or not at '
        'all', () async {
      final payload = toHoldings(
        ExplainedAdjustment(
          accountId: const AccountId('c'),
          amount: baht(10000),
          reason: 'Synthetic holding value not yet recorded',
        ),
      );
      final switching = await command(payload, id: 'switch2');
      for (final point in [
        FaultPoint.betweenLegs,
        FaultPoint.beforeReceipt,
        FaultPoint.afterReceiptBeforeCommit,
      ]) {
        store.faults = (p, _) {
          if (p == point) throw StateError('injected');
        };
        expect(await service.submit(switching), isA<StorageUnavailable>());
        store.faults = null;
        expect(
          await service.readOperation(const OperationId('switch2')),
          isNull,
        );
        final group = (await service.readLedgerView(asOf: day(3, 10)))
            .groups
            .single;
        expect(group.active!.id, 'r1');
      }
      expect(await service.submit(switching), isA<Committed>());
      expect(await service.submit(switching), isA<AlreadyCommitted>());
      expect(knownAmount(await balance('c', day(3, 10))), baht(70000));
    });

    test('a switch broken by a backdated correction is repaired by revising '
        'the choice; its posted adjustment is revised with it', () async {
      await ok(
        toHoldings(
          ExplainedAdjustment(
            accountId: const AccountId('c'),
            amount: baht(10000),
            reason: 'Synthetic holding value not yet recorded',
          ),
        ),
        id: 'switch2',
      );
      // A backdated expense in the total's active period breaks the switch.
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('total'),
          amount: baht(2000),
          effectiveDate: on(3, 5),
        ),
      );
      const broken = ReviewIssue(
        ReviewIssueCode.representationSwitchUnreconciled,
        ['g', 'r2'],
      );
      expect(
        (await overview(day(3, 10))).aggregate.wealthIssues,
        contains(broken),
      );

      ReviseRepresentationChoicePayload revise(
        String revisionId,
        String newRevisionId,
        ExplainedAdjustment? adjustment,
      ) => ReviseRepresentationChoicePayload(
        revisionId: revisionId,
        newRevisionId: newRevisionId,
        reason: 'Earlier total expense found',
        adjustment: adjustment,
      );

      // Still +10,000 does not reconcile 108,000 against 100,000.
      expect(
        issuesOf(
          await send(
            revise(
              'r2',
              'r2b',
              ExplainedAdjustment(
                accountId: const AccountId('c'),
                amount: baht(10000),
                reason: 'Unchanged',
              ),
            ),
          ),
        ),
        [ReviewIssueCode.representationSwitchUnreconciled],
      );
      await ok(
        revise(
          'r2',
          'r2b',
          ExplainedAdjustment(
            accountId: const AccountId('c'),
            amount: baht(8000),
            reason: 'Synthetic holding value not yet recorded',
          ),
        ),
      );
      final repaired = (await overview(day(3, 10))).aggregate;
      expect(repaired.wealthIssues, isEmpty);
      expect(repaired.recordedWealth['THB'], baht(108000));
      expect(knownAmount(await balance('c', day(3, 10))), baht(68000));
      final posted = (await service.readOperation(
        const OperationId('switch2'),
      ))!;
      expect(posted.history.map((r) => r.revision), [1, 2]);
      expect(posted.active.movements.single.amount, baht(8000));
      expect(posted.active.reason, 'Earlier total expense found');

      final group = (await service.readLedgerView(asOf: day(3, 10)))
          .groups
          .single;
      expect(group.active!.id, 'r2b');
      expect(group.active!.supersedesRevisionId, 'r2');
      expect(group.active!.adjustmentOperationId, const OperationId('switch2'));
      expect(group.active!.reconciliation!.reconciledValue, baht(108000));
      expect(group.history.map((r) => r.id), containsAll(['r1', 'r2', 'r2b']));

      // Moving the explanation to the outgoing total voids the posting.
      await ok(
        revise(
          'r2b',
          'r2c',
          ExplainedAdjustment(
            accountId: const AccountId('total'),
            amount: baht(-8000),
            reason: 'Synthetic total overstated',
          ),
        ),
      );
      final voided = (await service.readOperation(
        const OperationId('switch2'),
      ))!;
      expect(voided.active.isActive, isFalse);
      expect(
        (await overview(day(3, 10))).aggregate.recordedWealth['THB'],
        baht(100000),
      );

      // Superseded, unknown and non-switch choices cannot be revised.
      for (final id in ['r2', 'r2b', 'nope']) {
        expect(
          errorsOf(await send(revise(id, 'r9', null))).single,
          const FieldError('revisionId', FieldErrorCode.invalidLink),
        );
      }
      expect(
        errorsOf(await send(revise('r1', 'r9', null))).single,
        const FieldError('revisionId', FieldErrorCode.notAllowedForMode),
      );

      // A superseded choice keeps its ID.
      expect(
        errorsOf(
          await send(
            SwitchAggregationPayload(
              revisionId: 'r2',
              groupId: 'g',
              effectiveDate: day(3, 20),
              representation: Representation.total,
            ),
          ),
        ).single,
        const FieldError('id', FieldErrorCode.invalidStableId),
      );

      await store.close();
      await store.open();
      final reopened = (await service.readLedgerView(asOf: day(3, 10)))
          .groups
          .single;
      expect(reopened.active!.id, 'r2c');
      expect(reopened.active!.supersedesRevisionId, 'r2b');
    });

    test('an adjustment of the outgoing representation only explains; an '
        'adjustment without a switch is refused', () async {
      await ok(
        toHoldings(
          ExplainedAdjustment(
            accountId: const AccountId('total'),
            amount: baht(-10000),
            reason: 'Synthetic total overstated',
          ),
        ),
        id: 'switch2',
      );
      expect(await service.readOperation(const OperationId('switch2')), isNull);
      expect(
        (await overview(day(3, 10))).aggregate.recordedWealth['THB'],
        baht(100000),
      );
      final group = (await service.readLedgerView(asOf: day(3, 10)))
          .groups
          .single;
      expect(group.active!.adjustmentOperationId, isNull);

      expect(
        errorsOf(
          await send(
            SwitchAggregationPayload(
              revisionId: 'r3',
              groupId: 'g',
              effectiveDate: day(3, 20),
              representation: Representation.holdings,
              adjustment: ExplainedAdjustment(
                accountId: const AccountId('c'),
                amount: baht(5),
                reason: 'Nothing to explain',
              ),
            ),
          ),
        ).single,
        const FieldError('adjustment', FieldErrorCode.notAllowedForMode),
      );
    });
  });

  group('previewSubmission', () {
    setUp(() async {
      await account('cash', 'cash');
      await account('fund', 'investment');
      await opening('cash', baht(340000));
      await opening('fund', baht(120000));
      await ok(
        ConfirmSelectionPayload(
          selectionId: 's_cash',
          accountId: const AccountId('cash'),
          effectiveDate: on(3, 1),
          mode: SelectionMode.full,
        ),
      );
      await ok(
        ConfirmSelectionPayload(
          selectionId: 's_fund',
          accountId: const AccountId('fund'),
          effectiveDate: on(3, 1),
          mode: SelectionMode.excluded,
        ),
      );
    });

    test('a transfer between differently selected accounts explains the '
        'selected change without writing', () async {
      final dca = await command(
        TransferPayload(
          source: const TrackedEndpoint(AccountId('cash')),
          destination: const TrackedEndpoint(AccountId('fund')),
          sourceAmount: baht(5000),
          effectiveDate: on(3, 10),
        ),
        id: 'dca',
      );
      final revision = await service.currentRevision();
      final preview = await service.previewSubmission(dca);
      expect(preview.canSubmit, isTrue);
      expect(preview.basedOn, revision);
      expect(await service.currentRevision(), revision);
      expect(await service.readOperation(const OperationId('dca')), isNull);

      final cash = preview.selectionChanges.single;
      expect(cash.accountId, const AccountId('cash'));
      expect((cash.before as SelectedAmount).amount, baht(340000));
      expect((cash.after as SelectedAmount).amount, baht(335000));
      expect(preview.aggregateBefore!.recordedWealth['THB'], baht(460000));
      expect(preview.aggregateAfter!.recordedWealth['THB'], baht(460000));
      expect(
        preview.aggregateBefore!.selectedKnownSubtotal['THB'],
        baht(340000),
      );
      expect(
        preview.aggregateAfter!.selectedKnownSubtotal['THB'],
        baht(335000),
      );
      expect(preview.affectedAccounts.map((e) => e.accountId), [
        const AccountId('cash'),
        const AccountId('fund'),
      ]);

      expect(await service.submit(dca), isA<Committed>());
      // Receipt first, exactly like submit: a retry previews its receipt.
      final retry = await service.previewSubmission(dca);
      expect(retry.canSubmit, isFalse);
      expect((retry.plan as PlanRejected).result, isA<AlreadyCommitted>());
      final reused = await service.previewSubmission(
        LedgerCommand(
          id: dca.id,
          expectedRevision: await service.currentRevision(),
          payload: TransferPayload(
            source: const TrackedEndpoint(AccountId('cash')),
            destination: const TrackedEndpoint(AccountId('fund')),
            sourceAmount: baht(6000),
            effectiveDate: on(3, 10),
          ),
        ),
      );
      expect(
        ((reused.plan as PlanRejected).result as Conflict).reason,
        ConflictReason.commandIdReused,
      );
      final stale = await service.previewSubmission(
        LedgerCommand(
          id: const CommandId('dca_again'),
          expectedRevision: revision,
          payload: dca.payload,
        ),
      );
      expect(
        ((stale.plan as PlanRejected).result as Conflict).reason,
        ConflictReason.staleRevision,
      );
    });

    test(
      'rejections, selections and corrections preview consistently',
      () async {
        final unknown = await service.previewSubmission(
          await command(
            EntryPayload(
              type: RoutineEntryType.expense,
              accountId: const AccountId('nope'),
              amount: baht(10),
              effectiveDate: on(3, 10),
            ),
          ),
        );
        expect((unknown.plan as PlanRejected).result, isA<ValidationFailed>());
        expect(unknown.aggregateAfter, isNull);

        final specify = await service.previewSubmission(
          await command(
            ConfirmSelectionPayload(
              selectionId: 's_fund2',
              accountId: const AccountId('fund'),
              effectiveDate: on(3, 20),
              mode: SelectionMode.specified,
              specifiedAmount: baht(80000),
            ),
          ),
        );
        expect(specify.canSubmit, isTrue);
        expect(specify.selectionChanges.single.after, isA<SelectedAmount>());
        expect(
          specify.aggregateAfter!.selectedKnownSubtotal['THB'],
          baht(420000),
        );

        await ok(
          EntryPayload(
            type: RoutineEntryType.expense,
            accountId: const AccountId('cash'),
            amount: baht(200),
            effectiveDate: on(3, 12),
          ),
          id: 'lunch',
        );
        final fix = await command(
          ReviseOperationPayload(
            operationId: const OperationId('lunch'),
            baseRevision: 1,
            reason: 'Was 250',
            replacement: EntryPayload(
              type: RoutineEntryType.expense,
              accountId: const AccountId('cash'),
              amount: baht(250),
              effectiveDate: on(3, 12),
            ),
          ),
        );
        final viaSubmission = await service.previewSubmission(fix);
        final viaCorrection = await service.previewCorrection(fix);
        expect(viaSubmission.affectedDates, viaCorrection.affectedDates);
        expect(
          knownAmount(viaSubmission.affectedAccounts.single.after),
          knownAmount(viaCorrection.affectedAccounts.single.after),
        );
        expect(viaCorrection.selectionChanges, hasLength(1));

        // A valuation sharing a date with a movement of unknown order lists
        // the movement to include or exclude.
        await ok(
          TransferPayload(
            source: const TrackedEndpoint(AccountId('cash')),
            destination: const TrackedEndpoint(AccountId('fund')),
            sourceAmount: baht(5000),
            effectiveDate: on(3, 25),
          ),
          id: 'dca25',
        );
        final valuation = await service.previewSubmission(
          await command(
            ObservationPayload(
              accountId: const AccountId('fund'),
              target: baht(128000),
              kind: ObservationKind.valuation,
              effectiveDate: on(3, 25),
            ),
            id: 'val',
          ),
        );
        final review = (valuation.plan as PlanRejected).result as NeedsReview;
        expect(
          review.issues,
          contains(
            const ReviewIssue(ReviewIssueCode.unresolvedCoverage, [
              'val',
              'dca25',
            ]),
          ),
        );
      },
    );
  });

  test(
    'account history: renames and archive keep the balance counted',
    () async {
      await account('cash', 'cash');
      await account('old', 'bank');
      await opening('cash', baht(1000));
      await opening('old', baht(500));
      await ok(
        UpdateAccountPayload(
          accountId: const AccountId('old'),
          baseRevision: 1,
          reason: 'Bank renamed',
          name: 'Synthetic renamed bank',
        ),
      );
      await ok(
        ArchiveAccountPayload(
          accountId: const AccountId('old'),
          baseRevision: 2,
          reason: 'No longer used',
        ),
      );
      final history = await service.readAccountHistory(const AccountId('old'));
      expect(history.map((r) => r.revision), [1, 2, 3]);
      expect(history.map((r) => r.reason), [
        null,
        'Bank renamed',
        'No longer used',
      ]);
      expect(history[0].account.name, 'Synthetic old');
      expect(history[1].account.name, 'Synthetic renamed bank');
      expect(history[2].account.archived, isTrue);
      expect(
        await service.readAccountHistory(const AccountId('nope')),
        isEmpty,
      );

      final view = await service.readLedgerView(asOf: day(3, 20));
      expect(view.account(const AccountId('old'))!.account.archived, isTrue);
      expect(view.routineAccounts.map((a) => a.account.id), [
        const AccountId('cash'),
      ]);
      expect(
        (await overview(day(3, 20))).aggregate.recordedWealth['THB'],
        baht(1500),
      );
    },
  );

  group('pasted-date evidence in drafts', () {
    setUp(() async {
      await account('cash', 'cash');
      await opening('cash', baht(1000));
    });

    LedgerDraft stored(LedgerDraft from, EntryDraftBody body) => LedgerDraft(
      id: from.id,
      commandId: from.commandId,
      body: body,
      createdAtUtc: from.createdAtUtc,
      updatedAtUtc: auditTime,
    );

    test('a confirmed pasted reading survives save and load and posts as '
        'pasted with its interpretation', () async {
      final fresh = service.newEntryDraft(
        RoutineEntryType.expense,
        recentAccount: const AccountId('cash'),
      );
      final entry = (fresh.body as EntryDraftBody).draft.edit(
        amount: baht(120),
      );
      final parsed = parseDateText('03/04/2026') as DateRequiresConfirmation;

      // Pending: the text and its candidates round-trip; not submittable.
      await service.saveDraft(
        stored(
          fresh,
          EntryDraftBody(
            entry,
            pendingDateText: parsed.originalText,
            pendingCandidates: parsed.candidates,
            pendingSuggested: parsed.candidates.first,
          ),
        ),
      );
      final pending =
          (await service.loadDraft(fresh.id))!.body as EntryDraftBody;
      expect(pending.pendingDateText, '03/04/2026');
      expect(pending.pendingCandidates, parsed.candidates);
      expect(pending.pendingSuggested, parsed.candidates.first);
      expect(
        await service.submitDraft(
          fresh.id,
          expectedRevision: await service.currentRevision(),
        ),
        isA<NeedsReview>(),
      );

      // Confirmed: 4 March (month/day/year), kept as pasted evidence.
      final march = pending.pendingCandidates.firstWhere(
        (c) => c.interpretation.order == DateFieldOrder.monthDayYear,
      );
      final confirmed = pending.draft.confirmPastedDate(march);
      await service.saveDraft(stored(fresh, EntryDraftBody(confirmed)));
      await store.close();
      await store.open();
      final resumed =
          ((await service.loadDraft(fresh.id))!.body as EntryDraftBody).draft;
      expect(resumed.effectiveDate, confirmed.effectiveDate);
      expect(resumed.dateSource, DateEvidenceSource.pasted);
      expect(resumed.date, day(3, 4));
      expect(resumed.dateInterpretation, march.interpretation);

      final result = await service.submitDraft(
        fresh.id,
        expectedRevision: await service.currentRevision(),
      );
      expect(result, isA<Committed>(), reason: describeResult(result));
      final posted = (await service.readOperation(
        OperationId(fresh.commandId.value),
      ))!.active.effectiveDate;
      expect(posted.source, DateEvidenceSource.pasted);
      expect(posted.date, day(3, 4));
      expect(posted.interpretation!.originalText, '03/04/2026');
      expect(posted.interpretation!.order, DateFieldOrder.monthDayYear);
      expect(posted.interpretation!.calendar, DateCalendar.gregorian);
      expect(await service.loadDraft(fresh.id), isNull);
    });

    test(
      'a later typed date drops the reading; an instant round-trips',
      () async {
        final fresh = service.newEntryDraft(
          RoutineEntryType.expense,
          recentAccount: const AccountId('cash'),
        );
        final candidate =
            (parseDateText('2026-03-04') as DateResolved).candidate;
        final pasted = (fresh.body as EntryDraftBody).draft.confirmPastedDate(
          candidate,
        );
        final typed = pasted.edit(date: day(3, 5));
        expect(typed.dateSource, DateEvidenceSource.userEntered);
        expect(typed.dateInterpretation, isNull);
        // Category and type edits keep the pasted evidence.
        final kept = pasted
            .edit(type: RoutineEntryType.income, categoryId: 'cat')
            .edit(clearCategory: true);
        expect(kept.effectiveDate, pasted.effectiveDate);
        expect(kept.type, RoutineEntryType.income);
        expect(kept.categoryId, isNull);

        final instant = EntryDraft.restore(
          id: fresh.id,
          commandId: fresh.commandId,
          type: RoutineEntryType.expense,
          date: day(3, 4),
          timeZoneId: bangkok,
          dateSource: DateEvidenceSource.pasted,
          source: EntrySource.pasted,
          accountId: const AccountId('cash'),
          amount: baht(10),
          interpretation: candidate.interpretation,
          localTime: LocalTime.tryCreate(9, 30),
          utcOffsetMinutes: 420,
        );
        await service.saveDraft(stored(fresh, EntryDraftBody(instant)));
        final loaded =
            ((await service.loadDraft(fresh.id))!.body as EntryDraftBody).draft;
        expect(loaded.effectiveDate, instant.effectiveDate);
        expect(loaded.effectiveDate.precision, TimePrecision.instant);
        expect(
          () => EntryDraft.restore(
            id: 'x',
            commandId: const CommandId('x'),
            type: RoutineEntryType.expense,
            date: day(3, 4),
            timeZoneId: bangkok,
            dateSource: DateEvidenceSource.userEntered,
            source: EntrySource.manual,
            localTime: LocalTime.tryCreate(9, 30),
          ),
          throwsArgumentError,
        );
      },
    );

    test('version 1 entry drafts still decode; inconsistent version 2 date '
        'evidence is unreadable', () async {
      const v1 =
          '{"commandId":"c_v1","entryType":"expense","account":"cash",'
          '"amount":null,"date":"2026-03-04","zone":"Asia/Bangkok",'
          '"dateSource":"pasted","source":"manual","category":null,'
          '"note":null,"template":null,"occurrence":null,'
          '"pendingDateText":null}';
      const v2Bad =
          '{"commandId":"c_v2","entryType":"expense","account":"cash",'
          '"amount":null,"date":"2026-03-04","zone":"Asia/Bangkok",'
          '"dateSource":"pasted","source":"manual","category":null,'
          '"note":null,"template":null,"occurrence":null,'
          '"pendingDateText":null,"pendingCandidates":[],'
          '"pendingSuggested":null,"effectiveDate":{"date":"2026-03-05",'
          '"zone":"Asia/Bangkok","source":"pasted","precision":"dateOnly",'
          '"time":null,"offset":null,"instant":null,"calendar":null,'
          '"order":null,"text":null}}';
      await store.session!.repository.exclusive((db) async {
        for (final (id, command, version, body) in [
          ('d_v1', 'c_v1', 1, v1),
          ('d_v2', 'c_v2', 2, v2Bad),
        ]) {
          await db.customStatement(
            'INSERT INTO drafts (id, command_id, kind, format_version, '
            'body, missing_fields, review_codes, created_at_utc, '
            "updated_at_utc) VALUES (?, ?, 'entry', ?, ?, '', '', 1, 1)",
            [id, command, version, body],
          );
        }
      });
      final old =
          ((await service.loadDraft('d_v1'))!.body as EntryDraftBody).draft;
      expect(old.date, day(3, 4));
      expect(old.dateSource, DateEvidenceSource.pasted);
      expect(old.dateInterpretation, isNull);
      expect(old.effectiveDate.precision, TimePrecision.dateOnly);
      expect(await service.unreadableDrafts(), ['d_v2']);
    });
  });
}
