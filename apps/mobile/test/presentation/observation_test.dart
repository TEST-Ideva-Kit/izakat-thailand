// T031: absolute targets versus derived adjustments, included/excluded
// same-day movements, known-negative versus uncertain-order messages, full
// and partial sales, and explicit reconfirmation of out-of-date specified
// amounts. Real service over an in-memory ledger. Synthetic data only.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/ledger/presentation/entry_screen.dart';
import 'package:mobile/features/ledger/presentation/observation_screen.dart';
import 'package:mobile/features/ledger/presentation/open_editors.dart';
import 'package:mobile/features/ledger/presentation/sale_screen.dart';
import 'package:mobile/features/ledger/presentation/selection_review.dart';
import 'package:mobile/features/ledger/presentation/transfer_screen.dart'
    show ChangePreviewCard;

import '../support/presentation_harness.dart';

final CalendarDate _march1 = CalendarDate(2026, 3, 1);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _enter(WidgetTester tester, Key key, String text) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

Future<void> _settle(WidgetTester tester, MemoryLedger ledger) async {
  await ledger.run(tester, () async {});
  await tester.pump(const Duration(milliseconds: 400));
}

Future<Money> _balance(
  WidgetTester tester,
  MemoryLedger ledger,
  AccountId id,
) async {
  final view = await ledger.run(
    tester,
    () => ledger.service.readLedgerView(asOf: ledger.today),
  );
  return (view.account(id)!.balance as KnownBalance).amount;
}

Future<void> _openObservation(
  WidgetTester tester,
  MemoryLedger ledger, {
  String? draftId,
  Locale locale = const Locale('en'),
  List<Object?>? results,
  OpenEditors? editors,
}) async {
  await pumpRoute(
    tester,
    (_) => ObservationScreen(
      service: ledger.service,
      clock: ledger.clock,
      draftId: draftId,
      editors: editors,
      editorRoute: editors == null ? null : 'observation',
    ),
    locale: locale,
    results: results,
  );
  await pumpUntil(
    tester,
    () => find.byKey(ObservationKeys.confirm).evaluate().isNotEmpty,
  );
}

Future<void> _openSale(
  WidgetTester tester,
  MemoryLedger ledger, {
  Locale locale = const Locale('en'),
  List<Object?>? results,
}) async {
  await pumpRoute(
    tester,
    (_) => SaleScreen(service: ledger.service, clock: ledger.clock),
    locale: locale,
    results: results,
  );
  await pumpUntil(
    tester,
    () => find.byKey(SaleKeys.confirm).evaluate().isNotEmpty,
  );
}

/// Cash 40,000 and a fund of 120,000 (1 March) plus a 5,000 DCA on
/// 15 March: the fund's recorded balance is 125,000.
final class _Seed {
  late AccountId cash;
  late AccountId fund;

  Future<void> plant(WidgetTester tester, MemoryLedger ledger) async {
    cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(40000),
      date: _march1,
      mode: SelectionMode.full,
    );
    fund = await ledger.account(
      tester,
      'Fund',
      type: AccountType.investment,
      opening: baht(120000),
      date: _march1,
      mode: SelectionMode.full,
    );
    await transfer(tester, ledger, CalendarDate(2026, 3, 15));
  }

  Future<CommandResult> transfer(
    WidgetTester tester,
    MemoryLedger ledger,
    CalendarDate date,
  ) => ledger.submit(
    tester,
    TransferPayload(
      source: TrackedEndpoint(cash),
      destination: TrackedEndpoint(fund),
      sourceAmount: baht(5000),
      effectiveDate: on(date),
    ),
  );
}

Future<void> _fillObservation(
  WidgetTester tester,
  AccountId account,
  String target, {
  ObservationKind kind = ObservationKind.valuation,
  String? reason,
}) async {
  await _tap(tester, find.byKey(ObservationKeys.account(account)));
  await _tap(tester, find.byKey(ObservationKeys.kind(kind)));
  await _enter(tester, ObservationKeys.target, target);
  if (reason != null) await _enter(tester, ObservationKeys.reason, reason);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WidgetController.hitTestWarningShouldBeFatal = true;

  group('observations', () {
    testWidgets('a 128,000 total on a 125,000 fund derives +3,000; it is '
        'not a deposit and not income', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      final results = <Object?>[];
      await _openObservation(tester, ledger, results: results);
      await _fillObservation(tester, seed.fund, '128,000');
      expect(
        find.text(en.observationLedgerBalance('Apr 1, 2026', '125,000.00 THB')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(ObservationKeys.preview));
      await _settle(tester, ledger);
      expect(find.text(en.observationDerived('3,000.00 THB')), findsOneWidget);
      await _tap(tester, find.byKey(ObservationKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      expect(await _balance(tester, ledger, seed.fund), baht(128000));
      final page = await ledger.run(
        tester,
        () => ledger.service.queryHistory(
          HistoryFilter(types: const {EntryType.valuation}),
        ),
      );
      final observation = (page as HistoryPage).entries.single;
      final view = await ledger.run(
        tester,
        () => ledger.service.readOperation(observation.operationId),
      );
      expect(view!.adjustment!.delta, baht(3000));
      expect(view.adjustment!.target, baht(128000));
      final state = await ledger.overview(
        tester,
        OverviewQuery(
          asOf: ledger.today,
          reportingCurrency: thb,
          cashFlowFrom: _march1,
        ),
      );
      expect(state.view.cashFlow!.income, isEmpty);
      expect(state.view.aggregate.recordedWealth['THB'], baht(163000));
    });

    for (final include in [true, false]) {
      testWidgets('a same-day movement must be marked '
          '${include ? 'included' : 'excluded'} before the total is saved', (
        tester,
      ) async {
        final ledger = MemoryLedger();
        final seed = _Seed();
        await seed.plant(tester, ledger);
        await seed.transfer(tester, ledger, ledger.today); // same day
        await _openObservation(tester, ledger);
        await _fillObservation(tester, seed.fund, '133000');
        await _tap(tester, find.byKey(ObservationKeys.confirm));
        await _settle(tester, ledger);
        expect(find.text(en.coverageHeading), findsOneWidget);
        expect(find.textContaining(en.issueUnresolvedCoverage), findsOneWidget);
        // Kept as a draft, not saved as reconciled.
        final drafts = await ledger.run(tester, ledger.service.drafts);
        expect(drafts.single.body, isA<CommandDraftBody>());
        expect(await _balance(tester, ledger, seed.fund), baht(130000));

        final sameDay = (await ledger.run(
          tester,
          () => ledger.service.queryHistory(
            HistoryFilter(
              types: const {EntryType.transfer},
              from: ledger.today,
            ),
          ),
        ) as HistoryPage).entries.single.operationId;
        await _tap(
          tester,
          find.byKey(
            include
                ? CoverageChooser.includeKey(sameDay)
                : CoverageChooser.excludeKey(sameDay),
          ),
        );
        await _tap(tester, find.byKey(ObservationKeys.confirm));
        await _settle(tester, ledger);
        // Included: 133,000 is the closing total. Excluded: the same-day
        // 5,000 came after it.
        expect(
          await _balance(tester, ledger, seed.fund),
          include ? baht(133000) : baht(138000),
        );
        expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
      });
    }

    testWidgets('a preview of an older ledger is dropped after a conflict', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await _openObservation(tester, ledger);
      await _fillObservation(tester, seed.fund, '128,000');
      await _tap(tester, find.byKey(ObservationKeys.preview));
      await _settle(tester, ledger);
      expect(find.byType(ChangePreviewCard), findsOneWidget);
      // Another change lands before the user confirms.
      await seed.transfer(tester, ledger, CalendarDate(2026, 3, 20));
      await _tap(tester, find.byKey(ObservationKeys.confirm));
      await _settle(tester, ledger);
      expect(find.text(en.conflictStaleRevision), findsOneWidget);
      expect(find.byType(ChangePreviewCard), findsNothing);
    });

    testWidgets('coverage choices name their movement, and answers are '
        'cleared when the account changes', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await seed.transfer(tester, ledger, ledger.today); // same day
      await _openObservation(tester, ledger);
      await _fillObservation(tester, seed.fund, '133000');
      await _tap(tester, find.byKey(ObservationKeys.confirm));
      await _settle(tester, ledger);
      expect(find.text(en.coverageHeading), findsOneWidget);
      final semantics = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(RegExp('${en.coverageIncluded}, .*Fund')),
        findsOneWidget,
      );
      semantics.dispose();
      await _tap(tester, find.byKey(ObservationKeys.account(seed.cash)));
      expect(find.text(en.coverageHeading), findsNothing);
    });

    testWidgets('a total that makes later history negative is a known '
        'negative, not an uncertain order', (tester) async {
      final ledger = MemoryLedger();
      final cash = await ledger.account(
        tester,
        'Cash',
        opening: baht(1000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: cash,
          amount: baht(900),
          effectiveDate: on(CalendarDate(2026, 3, 20)),
        ),
      );
      // The statement is dated 10 March, before the expense.
      ledger.clock.today_ = CalendarDate(2026, 3, 10);
      await _openObservation(tester, ledger);
      ledger.clock.today_ = CalendarDate(2026, 4, 1);
      await _fillObservation(
        tester,
        cash,
        '100',
        kind: ObservationKind.reconciliation,
        reason: 'Synthetic statement',
      );
      await _tap(tester, find.byKey(ObservationKeys.confirm));
      await _settle(tester, ledger);
      expect(find.textContaining(en.issueNegativeBalance), findsOneWidget);
      expect(find.textContaining(en.issueChronologyUncertain), findsNothing);
      // Nothing was saved: the balance stays as recorded.
      expect(await _balance(tester, ledger, cash), baht(100));
    });

    testWidgets('same-day entries of unknown order that may go negative are '
        'an uncertain order, not a known negative', (tester) async {
      final ledger = MemoryLedger();
      final cash = await ledger.account(
        tester,
        'Cash',
        opening: baht(1000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.income,
          accountId: cash,
          amount: baht(500),
          effectiveDate: on(ledger.today),
        ),
      );
      await pumpRoute(
        tester,
        (_) => EntryScreen(service: ledger.service, clock: ledger.clock),
      );
      await pumpUntil(
        tester,
        () => find.byKey(EntryKeys.post).evaluate().isNotEmpty,
      );
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '1200');
      await _tap(tester, find.byKey(EntryKeys.post));
      await tester.pump(const Duration(milliseconds: 500));
      await _settle(tester, ledger);
      expect(find.textContaining(en.issueChronologyUncertain), findsOneWidget);
      expect(find.textContaining(en.issueNegativeBalance), findsNothing);
      expect(await _balance(tester, ledger, cash), baht(1500));
    });
  });

  group('sales', () {
    testWidgets('a full sale of 128,000 for 130,000 with a 100 fee leaves 0 '
        'and adds 129,900 to cash; the gain is not income', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await ledger.submit(
        tester,
        ObservationPayload(
          accountId: seed.fund,
          target: baht(128000),
          kind: ObservationKind.valuation,
          effectiveDate: on(CalendarDate(2026, 3, 31)),
        ),
      );
      final results = <Object?>[];
      await _openSale(tester, ledger, results: results);
      await _tap(tester, find.byKey(SaleKeys.investment(seed.fund)));
      await _tap(tester, find.byKey(SaleKeys.cash(seed.cash)));
      expect(
        find.text(en.salePreSaleValue('Apr 1, 2026', '128,000.00 THB')),
        findsOneWidget,
      );
      await _enter(tester, SaleKeys.gross, '130000');
      await _enter(tester, SaleKeys.fee, '100');
      await _tap(tester, find.byKey(SaleKeys.preview));
      await _settle(tester, ledger);
      expect(
        find.text(en.previewBalance('Fund', '128,000.00 THB', '0.00 THB')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(SaleKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      expect(await _balance(tester, ledger, seed.fund), Money.zero(thb));
      expect(await _balance(tester, ledger, seed.cash), baht(35000 + 129900));
      final state = await ledger.overview(
        tester,
        OverviewQuery(
          asOf: ledger.today,
          reportingCurrency: thb,
          cashFlowFrom: _march1,
        ),
      );
      expect(state.view.cashFlow!.income, isEmpty);
      expect(state.view.cashFlow!.expense['THB'], baht(100));
    });

    testWidgets('a partial sale needs the removed value; then 100,000 less '
        '20,000 for 22,000 and a 100 fee leaves 80,000 and +21,900', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await ledger.account(
        tester,
        'Cash',
        opening: baht(10000),
        date: _march1,
        mode: SelectionMode.full,
      );
      final fund = await ledger.account(
        tester,
        'Fund',
        type: AccountType.investment,
        opening: baht(100000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await _openSale(tester, ledger);
      await _tap(tester, find.byKey(SaleKeys.investment(fund)));
      await _tap(tester, find.byKey(SaleKeys.cash(cash)));
      await _tap(tester, find.byKey(SaleKeys.kind(SaleKind.partial)));
      await _enter(tester, SaleKeys.gross, '22000');
      await _enter(tester, SaleKeys.fee, '100');
      await _tap(tester, find.byKey(SaleKeys.confirm));
      await _settle(tester, ledger);
      expect(find.textContaining(en.issueMissingRemovedValue), findsOneWidget);
      expect(
        (await ledger.run(tester, ledger.service.drafts)).single.body,
        isA<CommandDraftBody>(),
      );
      expect(await _balance(tester, ledger, fund), baht(100000));

      await _enter(tester, SaleKeys.removed, '20000');
      await _tap(tester, find.byKey(SaleKeys.confirm));
      await _settle(tester, ledger);
      expect(await _balance(tester, ledger, fund), baht(80000));
      expect(await _balance(tester, ledger, cash), baht(31900));
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
    });

    testWidgets('a same-day DCA marked as after the sale is outside the '
        'pre-sale value, and the sale saves', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await seed.transfer(tester, ledger, ledger.today); // same day
      final dca = (await ledger.run(
        tester,
        () => ledger.service.queryHistory(
          HistoryFilter(types: const {EntryType.transfer}, from: ledger.today),
        ),
      ) as HistoryPage).entries.single.operationId;
      final results = <Object?>[];
      await _openSale(tester, ledger, results: results);
      await _tap(tester, find.byKey(SaleKeys.investment(seed.fund)));
      await _tap(tester, find.byKey(SaleKeys.cash(seed.cash)));
      await _settle(tester, ledger);
      // The same-day DCA must be placed before or after the sale.
      expect(find.text(en.coverageHeading), findsOneWidget);
      await _tap(tester, find.byKey(CoverageChooser.excludeKey(dca)));
      await _settle(tester, ledger);
      expect(
        find.text(en.salePreSaleValue('Apr 1, 2026', '125,000.00 THB')),
        findsOneWidget,
      );
      await _enter(tester, SaleKeys.gross, '126000');
      await _tap(tester, find.byKey(SaleKeys.preview));
      await _settle(tester, ledger);
      await _tap(tester, find.byKey(SaleKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      // The DCA after the sale stays in the fund.
      expect(await _balance(tester, ledger, seed.fund), baht(5000));
      expect(
        await _balance(tester, ledger, seed.cash),
        baht(40000 - 5000 - 5000 + 126000),
      );
    });

    testWidgets('changing the fee asks for its confirmation again', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await _openSale(tester, ledger);
      await _tap(tester, find.byKey(SaleKeys.investment(seed.fund)));
      await _tap(tester, find.byKey(SaleKeys.cash(seed.cash)));
      await _enter(tester, SaleKeys.fee, '100');
      await _tap(tester, find.byKey(SaleKeys.feeConfirmed));
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(SaleKeys.feeConfirmed))
            .value,
        isTrue,
      );
      await _enter(tester, SaleKeys.fee, '150');
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(SaleKeys.feeConfirmed))
            .value,
        isFalse,
      );
    });

    testWidgets('coverage answers are cleared when the account or date '
        'changes', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await seed.transfer(tester, ledger, ledger.today); // same day
      await _openSale(tester, ledger);
      await _tap(tester, find.byKey(SaleKeys.investment(seed.fund)));
      await _tap(tester, find.byKey(SaleKeys.cash(seed.cash)));
      await _settle(tester, ledger);
      expect(find.text(en.coverageHeading), findsOneWidget);
      final stocks = await ledger.account(
        tester,
        'Stocks',
        type: AccountType.investment,
        opening: baht(1000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await _openSale(tester, ledger);
      await _tap(tester, find.byKey(SaleKeys.investment(seed.fund)));
      await _settle(tester, ledger);
      expect(find.text(en.coverageHeading), findsOneWidget);
      await _tap(tester, find.byKey(SaleKeys.investment(stocks)));
      await _settle(tester, ledger);
      // The fund's same-day question does not apply to stocks.
      expect(find.text(en.coverageHeading), findsNothing);
    });

    testWidgets('net-only proceeds need the fee confirmed', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await _openSale(tester, ledger);
      await _tap(tester, find.byKey(SaleKeys.investment(seed.fund)));
      await _tap(tester, find.byKey(SaleKeys.cash(seed.cash)));
      await _enter(tester, SaleKeys.net, '129900');
      await _enter(tester, SaleKeys.fee, '100');
      await _tap(tester, find.byKey(SaleKeys.preview));
      await _settle(tester, ledger);
      expect(
        find.textContaining(en.issueFeeConfirmationRequired),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(SaleKeys.feeConfirmed));
      await _tap(tester, find.byKey(SaleKeys.confirm));
      await _settle(tester, ledger);
      expect(await _balance(tester, ledger, seed.fund), Money.zero(thb));
      expect(await _balance(tester, ledger, seed.cash), baht(35000 + 129900));
    });
  });

  group('backgrounding', () {
    testWidgets('a filled observation form is kept as form text before '
        'the dataset closes, reopens on its draft and commits under the '
        "draft's command ID; nothing is applied before", (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      final editors = OpenEditors();
      await _openObservation(tester, ledger, editors: editors);
      expect(editors.targets, isEmpty);
      await _fillObservation(tester, seed.fund, '128,000');
      final revision = await ledger.run(tester, ledger.service.currentRevision);

      await ledger.run(tester, editors.flushAll);
      final target = editors.targets.single;
      expect(target.route, 'observation');
      final kept = (await ledger.run(tester, ledger.service.drafts)).single;
      expect(kept.id, target.draftId);
      final form = kept.body as FormDraftBody;
      expect(form.editor, FormEditorKind.observation);
      expect(form.fields['account'], seed.fund.value);
      expect(form.fields['target'], '128,000');
      expect(
        await ledger.run(tester, ledger.service.currentRevision),
        revision,
      );

      final results = <Object?>[];
      await _openObservation(
        tester,
        ledger,
        draftId: target.draftId,
        editors: editors,
        results: results,
      );
      expect(find.text('128,000'), findsOneWidget);
      await _tap(tester, find.byKey(ObservationKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      expect(await _balance(tester, ledger, seed.fund), baht(128000));
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
      final page = await ledger.run(
        tester,
        () => ledger.service.queryHistory(
          HistoryFilter(types: const {EntryType.valuation}),
        ),
      );
      expect((page as HistoryPage).entries.single.commandId, kept.commandId);
    });

    testWidgets('a half-filled form is kept too, never applied and shows no '
        'errors', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      final editors = OpenEditors();
      await _openObservation(tester, ledger, editors: editors);
      final revision = await ledger.run(tester, ledger.service.currentRevision);
      await _tap(tester, find.byKey(ObservationKeys.account(seed.fund)));
      await ledger.run(tester, editors.flushAll);
      final kept = (await ledger.run(tester, ledger.service.drafts)).single;
      expect((kept.body as FormDraftBody).fields['account'], seed.fund.value);
      expect(editors.targets.single.draftId, kept.id);
      expect(
        await ledger.run(tester, ledger.service.currentRevision),
        revision,
      );
      // The form shows no new errors from the background save.
      expect(find.text(en.fieldRequired), findsNothing);

      await _openObservation(tester, ledger, draftId: kept.id);
      final group = tester.widget<RadioGroup<AccountId>>(
        find.byType(RadioGroup<AccountId>).first,
      );
      expect(group.groupValue, seed.fund);
    });
  });

  group('selection review', () {
    testWidgets('an out-of-date specified amount is shown, not counted, and '
        'only reconfirmed explicitly, never rescaled', (tester) async {
      final ledger = MemoryLedger();
      final savings = await ledger.account(
        tester,
        'Savings',
        type: AccountType.bank,
        opening: baht(100000),
        date: _march1,
        mode: SelectionMode.specified,
        specified: baht(30000),
      );
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.income,
          accountId: savings,
          amount: baht(1000),
          effectiveDate: on(CalendarDate(2026, 3, 5)),
        ),
      );
      await pumpRoute(
        tester,
        (_) => SelectionReviewScreen(
          service: ledger.service,
          clock: ledger.clock,
          onChange: (_) async {},
        ),
      );
      await pumpUntil(
        tester,
        () =>
            find.byKey(SelectionReviewKeys.row(savings)).evaluate().isNotEmpty,
      );
      expect(
        find.text(en.selectionStatusStale('30,000.00 THB')),
        findsOneWidget,
      );
      expect(find.text(en.reviewStaleNotCounted), findsOneWidget);
      var view = await ledger.run(
        tester,
        () => ledger.service.readLedgerView(asOf: ledger.today),
      );
      expect(view.account(savings)!.selectionValue, isA<StaleSpecified>());

      await _tap(tester, find.byKey(SelectionReviewKeys.keep(savings)));
      await _settle(tester, ledger);
      expect(find.text(en.reviewEmpty), findsOneWidget);
      view = await ledger.run(
        tester,
        () => ledger.service.readLedgerView(asOf: ledger.today),
      );
      final value = view.account(savings)!.selectionValue as SelectedAmount;
      expect(value.amount, baht(30000));
      expect(value.mode, SelectionMode.specified);
    });

    testWidgets('an amount above the current balance explains why it '
        "can't be confirmed again", (tester) async {
      final ledger = MemoryLedger();
      final savings = await ledger.account(
        tester,
        'Savings',
        type: AccountType.bank,
        opening: baht(100000),
        date: _march1,
        mode: SelectionMode.specified,
        specified: baht(30000),
      );
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: savings,
          amount: baht(80000),
          effectiveDate: on(CalendarDate(2026, 3, 5)),
        ),
      );
      await pumpRoute(
        tester,
        (_) => SelectionReviewScreen(
          service: ledger.service,
          clock: ledger.clock,
          onChange: (_) async {},
        ),
      );
      await pumpUntil(
        tester,
        () =>
            find.byKey(SelectionReviewKeys.row(savings)).evaluate().isNotEmpty,
      );
      expect(
        tester
            .widget<TextButton>(find.byKey(SelectionReviewKeys.keep(savings)))
            .onPressed,
        isNull,
      );
      expect(find.text(en.reviewKeepTooHigh), findsOneWidget);
    });

    testWidgets('nothing is confirmed while content is concealed', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final savings = await ledger.account(
        tester,
        'Savings',
        type: AccountType.bank,
        opening: baht(100000),
        date: _march1,
        mode: SelectionMode.specified,
        specified: baht(30000),
      );
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.income,
          accountId: savings,
          amount: baht(1000),
          effectiveDate: on(CalendarDate(2026, 3, 5)),
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpRoute(
        tester,
        (_) => SelectionReviewScreen(
          service: ledger.service,
          clock: ledger.clock,
          onChange: (_) async {},
        ),
        privacyCover: true,
      );
      await pumpUntil(
        tester,
        () =>
            find.byKey(SelectionReviewKeys.row(savings)).evaluate().isNotEmpty,
      );
      final revision = await ledger.run(tester, ledger.service.currentRevision);

      // A tap already on its way when the app goes inactive.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      for (final key in [
        SelectionReviewKeys.keep(savings),
        SelectionReviewKeys.full(savings),
      ]) {
        tester
            .widget<TextButton>(find.byKey(key, skipOffstage: false))
            .onPressed!();
        await _settle(tester, ledger);
      }
      expect(
        await ledger.run(tester, ledger.service.currentRevision),
        revision,
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await _tap(tester, find.byKey(SelectionReviewKeys.keep(savings)));
      await _settle(tester, ledger);
      expect(find.text(en.reviewEmpty), findsOneWidget);
    });
  });

  group('large text', () {
    for (final locale in const [Locale('en'), Locale('th')]) {
      for (final scale in const [2.0, 3.2]) {
        testWidgets('${locale.languageCode} at $scale: value, sale and review '
            'fit a small phone', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          addTearDown(tester.view.reset);
          final ledger = MemoryLedger();
          final seed = _Seed();
          await seed.plant(tester, ledger);
          await seed.transfer(tester, ledger, ledger.today);
          await _openObservation(tester, ledger, locale: locale);
          await _fillObservation(tester, seed.fund, '133000');
          await _tap(tester, find.byKey(ObservationKeys.confirm));
          await _settle(tester, ledger);
          await _tap(tester, find.byKey(ObservationKeys.preview));
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);

          await _openSale(tester, ledger, locale: locale);
          await _tap(tester, find.byKey(SaleKeys.investment(seed.fund)));
          await _tap(tester, find.byKey(SaleKeys.kind(SaleKind.partial)));
          await _tap(tester, find.byKey(SaleKeys.preview));
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);

          await pumpRoute(
            tester,
            (_) => SelectionReviewScreen(
              service: ledger.service,
              clock: ledger.clock,
              onChange: (_) async {},
            ),
            locale: locale,
          );
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
