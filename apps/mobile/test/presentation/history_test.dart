// T027: filtered history with revision-bound paging, linked refunds and
// reversals with the remaining amount, and the period's income, expenses,
// refunds, reversals and net totals shown separately. Opening values,
// transfers and adjustments are not cash flow; an unclassified refund is
// never income. Real service over an in-memory ledger. Synthetic data.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/ledger/presentation/history_screen.dart';
import 'package:mobile/features/ledger/presentation/ledger_format.dart';
import 'package:mobile/features/ledger/presentation/refund_editor.dart';

import '../support/presentation_harness.dart';

final CalendarDate _today = CalendarDate(2026, 3, 31);
CalendarDate _march(int day) => CalendarDate(2026, 3, day);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _settle(WidgetTester tester, MemoryLedger ledger) async {
  await ledger.run(tester, () async {});
  await tester.pump(const Duration(milliseconds: 400));
}

/// Synthetic March ledger: openings on 1 March, a 300,000 bonus, expenses
/// of 200 and 1,000 and a 5,000 transfer into the fund.
final class _Seed {
  late AccountId cash;
  late AccountId fund;
  late String salary;
  late String food;
  late OperationId bonus;
  late OperationId bigExpense;

  Future<void> plant(WidgetTester tester, MemoryLedger ledger) async {
    cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(40000),
      date: _march(1),
      mode: SelectionMode.full,
    );
    fund = await ledger.account(
      tester,
      'Fund',
      type: AccountType.investment,
      opening: baht(120000),
      date: _march(1),
      mode: SelectionMode.full,
    );
    salary = await ledger.category(tester, 'Synthetic salary');
    food = await ledger.category(tester, 'Synthetic food');
    bonus = await entry(
      tester,
      ledger,
      RoutineEntryType.income,
      baht(300000),
      _march(10),
      category: salary,
    );
    await entry(
      tester,
      ledger,
      RoutineEntryType.expense,
      baht(200),
      _march(12),
      category: food,
    );
    bigExpense = await entry(
      tester,
      ledger,
      RoutineEntryType.expense,
      baht(1000),
      _march(15),
      category: food,
    );
    await ledger.submit(
      tester,
      TransferPayload(
        source: TrackedEndpoint(cash),
        destination: TrackedEndpoint(fund),
        sourceAmount: baht(5000),
        effectiveDate: on(_march(20)),
      ),
    );
  }

  Future<OperationId> entry(
    WidgetTester tester,
    MemoryLedger ledger,
    RoutineEntryType type,
    Money amount,
    CalendarDate date, {
    String? category,
    OperationId? linked,
    EntryType? offsets,
    bool expectCommitted = true,
  }) async {
    final result = await ledger.submit(
      tester,
      EntryPayload(
        type: type,
        accountId: cash,
        amount: amount,
        effectiveDate: on(date),
        categoryId: category,
        linkedOperationId: linked,
        offsetsEntryType: offsets,
      ),
      expectCommitted: expectCommitted,
    );
    return switch (result) {
      Committed(:final receipt) => receipt.operationIds.single,
      _ => const OperationId(''),
    };
  }
}

Future<void> _showHistory(
  WidgetTester tester,
  MemoryLedger ledger, {
  Locale locale = const Locale('en'),
  int pageSize = 50,
  List<OperationId>? offsets,
}) async {
  await pumpRoute(
    tester,
    (_) => HistoryScreen(
      service: ledger.service,
      clock: ledger.clock,
      pageSize: pageSize,
      onOffset: (id) async => offsets?.add(id),
    ),
    locale: locale,
  );
  await pumpUntil(
    tester,
    () => find
        .descendant(
          of: find.byKey(HistoryKeys.summary),
          matching: find.byType(CircularProgressIndicator),
        )
        .evaluate()
        .isEmpty,
  );
  await _settle(tester, ledger);
}

Finder _summary(String text) => find.descendant(
  of: find.byKey(HistoryKeys.summary),
  matching: find.text(text),
);

int _cards(WidgetTester tester) => find
    .byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('history-entry-'),
    )
    .evaluate()
    .length;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets('Office handoff 60 interaction', (tester) async {
    final ledger = MemoryLedger(today: _today);
    final seed = _Seed();
    await seed.plant(tester, ledger);
    await _showHistory(tester, ledger);
    final action = find.text('This month');
    expect(action, findsOneWidget);

    final account = find.byKey(HistoryKeys.accountFilter(seed.fund));
    await _tap(tester, account);
    await _settle(tester, ledger);
    final count = _cards(tester);
    expect(count, greaterThan(0));
    await _tap(
      tester,
      find.text(
        MaterialLocalizations.of(tester.element(find.byType(HistoryScreen)))
            .currentDateLabel,
      ),
    );
    await _settle(tester, ledger);
    expect(_cards(tester), lessThan(count));
    await tester.ensureVisible(action);
    await tester.pump();
    await tester.tap(action);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await _settle(tester, ledger);
    expect(tester.widget<FilterChip>(account).selected, isTrue);
    expect(_cards(tester), count);
    expect(
      tester
          .widgetList<DateChoiceTile>(find.byType(DateChoiceTile))
          .map((w) => w.date),
      [_march(1), _today],
    );
  });
  testWidgets('Office history returns to today without clearing filters', (
    tester,
  ) async {
    final ledger = MemoryLedger(today: _today);
    final seed = _Seed();
    await seed.plant(tester, ledger);
    await _showHistory(tester, ledger);

    await _tap(tester, find.byKey(HistoryKeys.accountFilter(seed.fund)));
    await _tap(tester, find.byKey(HistoryKeys.typeFilter(EntryType.transfer)));
    await _settle(tester, ledger);
    final today = find.text(
      MaterialLocalizations.of(tester.element(find.byType(HistoryScreen)))
          .currentDateLabel,
    );
    expect(today, findsOneWidget);
    await _tap(tester, today);
    await _settle(tester, ledger);

    expect(
      tester
          .widget<FilterChip>(find.byKey(HistoryKeys.accountFilter(seed.fund)))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<FilterChip>(
            find.byKey(HistoryKeys.typeFilter(EntryType.transfer)),
          )
          .selected,
      isTrue,
    );
    expect(_cards(tester), 0);

    await _showHistory(tester, ledger, locale: const Locale('th'));
    expect(
      find.text(
        MaterialLocalizations.of(tester.element(find.byType(HistoryScreen)))
            .currentDateLabel,
      ),
      findsOneWidget,
    );
  });

  testWidgets('income, expenses, refunds and nets are separate; openings '
      'and transfers are not cash flow', (tester) async {
    final ledger = MemoryLedger(today: _today);
    await _Seed().plant(tester, ledger);
    await _showHistory(tester, ledger);
    expect(
      _summary(en.cashFlowLine(en.cashFlowIncome, '300,000.00 THB')),
      findsOneWidget,
    );
    expect(
      _summary(en.cashFlowLine(en.cashFlowExpense, '1,200.00 THB')),
      findsOneWidget,
    );
    expect(
      _summary(en.cashFlowLine(en.cashFlowNetExpense, '1,200.00 THB')),
      findsOneWidget,
    );
    expect(_summary(en.cashFlowExcludes), findsOneWidget);
    // Neither the 160,000 of openings nor the 5,000 transfer appears.
    expect(find.textContaining('160,000'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(HistoryKeys.summary),
        matching: find.textContaining('5,000.00'),
      ),
      findsNothing,
    );
    // Openings, entries and the transfer are listed in display order.
    expect(_cards(tester), 6);
  });

  testWidgets('filters by account, type and category', (tester) async {
    final ledger = MemoryLedger(today: _today);
    final seed = _Seed();
    await seed.plant(tester, ledger);
    await _showHistory(tester, ledger);

    await _tap(tester, find.byKey(HistoryKeys.accountFilter(seed.fund)));
    await _settle(tester, ledger);
    expect(_cards(tester), 2); // the fund's opening and the transfer

    await _tap(tester, find.byKey(HistoryKeys.clear));
    await _settle(tester, ledger);
    await _tap(tester, find.byKey(HistoryKeys.typeFilter(EntryType.expense)));
    await _settle(tester, ledger);
    expect(_cards(tester), 2);

    await _tap(tester, find.byKey(HistoryKeys.clear));
    await _settle(tester, ledger);
    await _tap(tester, find.byKey(HistoryKeys.categoryFilter(seed.salary)));
    await _settle(tester, ledger);
    expect(_cards(tester), 1);
    expect(find.byKey(HistoryKeys.entry(seed.bonus)), findsOneWidget);
  });

  testWidgets('an invalid range shows no figures or entries', (tester) async {
    final ledger = MemoryLedger(today: _today);
    await _Seed().plant(tester, ledger);
    await _showHistory(tester, ledger);
    expect(_cards(tester), 6);
    Future<void> pick(String label, String day) async {
      final tile = find.ancestor(
        of: find.text(label),
        matching: find.byType(ListTile),
      );
      await _tap(tester, tile);
      await tester.pumpAndSettle();
      await tester.tap(find.text(day));
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await pick(en.historyFromLabel, '20');
    await pick(en.historyToLabel, '10');
    await _settle(tester, ledger);
    expect(find.text(en.historyRangeInvalid), findsOneWidget);
    expect(_cards(tester), 0);
    expect(find.byKey(HistoryKeys.summary), findsNothing);
  });

  testWidgets('a date range narrows both the list and the summary', (
    tester,
  ) async {
    final ledger = MemoryLedger(today: _today);
    await _Seed().plant(tester, ledger);
    final vm = HistoryViewModel(service: ledger.service, clock: ledger.clock);
    await ledger.run(tester, vm.load);
    vm.setDates(from: _march(11), to: _march(16));
    await _settle(tester, ledger);
    expect(vm.entries.map((e) => e.type), [
      EntryType.expense,
      EntryType.expense,
    ]);
    expect(vm.summary!.expense['THB'], baht(1200));
    expect(vm.summary!.income, isEmpty);
    vm.dispose();
    await _settle(tester, ledger);
  });

  testWidgets('a page cursor from an older revision reloads from the start', (
    tester,
  ) async {
    final ledger = MemoryLedger(today: _today);
    final seed = _Seed();
    await seed.plant(tester, ledger);
    await _showHistory(tester, ledger, pageSize: 2);
    expect(_cards(tester), 2);
    await seed.entry(
      tester,
      ledger,
      RoutineEntryType.expense,
      baht(50),
      _march(25),
    );
    await _tap(tester, find.byKey(HistoryKeys.loadMore));
    await _settle(tester, ledger);
    expect(find.text(en.historyReloaded), findsOneWidget);
    expect(_cards(tester), 2);
    await _tap(tester, find.byKey(HistoryKeys.loadMore));
    await _settle(tester, ledger);
    expect(_cards(tester), 4);
  });

  testWidgets('a linked refund shows the remaining amount and offsets the '
      'expense once', (tester) async {
    final ledger = MemoryLedger(today: _today);
    final seed = _Seed();
    await seed.plant(tester, ledger);
    final offsets = <OperationId>[];
    await _showHistory(tester, ledger, offsets: offsets);
    await _tap(tester, find.byKey(HistoryKeys.offset(seed.bigExpense)));
    expect(offsets, [seed.bigExpense]);

    Future<void> openEditor() async {
      await pumpRoute(
        tester,
        (_) => RefundEditorScreen(
          service: ledger.service,
          clock: ledger.clock,
          original: seed.bigExpense,
        ),
      );
      await pumpUntil(
        tester,
        () => find.byKey(RefundKeys.post).evaluate().isNotEmpty,
      );
    }

    await openEditor();
    expect(
      find.text(
        en.refundOriginal(en.entryTypeExpense, '1,000.00 THB', 'Mar 15, 2026'),
      ),
      findsOneWidget,
    );
    expect(find.text(en.refundRemaining('1,000.00 THB')), findsOneWidget);
    await tester.enterText(find.byKey(RefundKeys.amount), '200');
    await _tap(tester, find.byKey(RefundKeys.post));
    await _settle(tester, ledger);

    await openEditor();
    expect(find.text(en.refundRemaining('800.00 THB')), findsOneWidget);
    await tester.enterText(find.byKey(RefundKeys.amount), '900');
    await _tap(tester, find.byKey(RefundKeys.post));
    await _settle(tester, ledger);
    expect(find.text(en.fieldExceedsRemaining), findsOneWidget);

    await _showHistory(tester, ledger);
    expect(
      _summary(en.cashFlowLine(en.cashFlowRefunds, '200.00 THB')),
      findsOneWidget,
    );
    expect(
      _summary(en.cashFlowLine(en.cashFlowNetExpense, '1,000.00 THB')),
      findsOneWidget,
    );
    expect(
      _summary(en.cashFlowLine(en.cashFlowIncome, '300,000.00 THB')),
      findsOneWidget,
    );
  });

  testWidgets('an income can only be reversed, on its own account', (
    tester,
  ) async {
    final ledger = MemoryLedger(today: _today);
    final seed = _Seed();
    await seed.plant(tester, ledger);
    await pumpRoute(
      tester,
      (_) => RefundEditorScreen(
        service: ledger.service,
        clock: ledger.clock,
        original: seed.bonus,
      ),
    );
    await pumpUntil(
      tester,
      () => find.byKey(RefundKeys.post).evaluate().isNotEmpty,
    );
    expect(find.byKey(RefundKeys.kind(RoutineEntryType.refund)), findsNothing);
    expect(
      find.byKey(RefundKeys.kind(RoutineEntryType.reversal)),
      findsOneWidget,
    );
    expect(find.byKey(RefundKeys.account(seed.cash)), findsOneWidget);
    expect(find.byKey(RefundKeys.account(seed.fund)), findsNothing);
    await tester.enterText(find.byKey(RefundKeys.amount), '1000');
    await _tap(tester, find.byKey(RefundKeys.post));
    await _settle(tester, ledger);
    await _showHistory(tester, ledger);
    expect(
      _summary(en.cashFlowLine(en.cashFlowIncomeReversals, '1,000.00 THB')),
      findsOneWidget,
    );
    expect(
      _summary(en.cashFlowLine(en.cashFlowNetIncome, '299,000.00 THB')),
      findsOneWidget,
    );
  });

  testWidgets('an unclassified refund is rejected for review and never '
      'counted as income', (tester) async {
    final ledger = MemoryLedger(today: _today);
    final seed = _Seed();
    await seed.plant(tester, ledger);
    final result = await ledger.submit(
      tester,
      EntryPayload(
        type: RoutineEntryType.refund,
        accountId: seed.cash,
        amount: baht(700),
        effectiveDate: on(_march(28)),
      ),
      expectCommitted: false,
    );
    expect(result, isA<NeedsReview>());
    await _showHistory(tester, ledger);
    expect(
      _summary(en.cashFlowLine(en.cashFlowIncome, '300,000.00 THB')),
      findsOneWidget,
    );
    expect(find.textContaining('700.00'), findsNothing);
  });

  for (final locale in const [Locale('en'), Locale('th')]) {
    for (final scale in const [2.0, 3.2]) {
      testWidgets('${locale.languageCode} at $scale: history and refund fit '
          'a small phone', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.view.reset);
        final ledger = MemoryLedger(today: _today);
        final seed = _Seed();
        await seed.plant(tester, ledger);
        await _showHistory(tester, ledger, locale: locale);
        expect(tester.takeException(), isNull);
        await pumpRoute(
          tester,
          (_) => RefundEditorScreen(
            service: ledger.service,
            clock: ledger.clock,
            original: seed.bigExpense,
          ),
          locale: locale,
        );
        await _settle(tester, ledger);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
