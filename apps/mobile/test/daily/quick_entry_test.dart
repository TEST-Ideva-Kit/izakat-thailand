// 009 US2: the keypad entry saves one expense through the real service,
// and a note seen before preselects its category. Synthetic data only.
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/daily/application/day_groups.dart';
import 'package:mobile/features/daily/presentation/quick_entry_screen.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

import '../support/presentation_harness.dart';

Future<void> _open(WidgetTester tester, MemoryLedger ledger) async {
  // Exercise the compact layout at a 360px-wide handset viewport.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await pumpRoute(
    tester,
    (_) => QuickEntryScreen(service: ledger.service, clock: ledger.clock),
  );
  await pumpUntil(
    tester,
    () => find.byKey(QuickEntryKeys.category('cat-food')).evaluate().isNotEmpty,
  );
}

Future<void> _keys(WidgetTester tester, String keys) async {
  for (final k in keys.split('')) {
    await tester.tap(find.byKey(QuickEntryKeys.key(k)));
    await tester.pump();
  }
}

Future<List<OperationRevision>> _expenses(
  WidgetTester tester,
  MemoryLedger ledger,
) async {
  final page = await ledger.run(
    tester,
    () =>
        ledger.service.queryHistory(HistoryFilter(types: {EntryType.expense})),
  );
  return (page as HistoryPage).entries;
}

Future<void> _show(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a longer account list posts only to the chosen wallet', (
    tester,
  ) async {
    final ledger = MemoryLedger();
    for (final name in ['Cash', 'Debit', 'Savings']) {
      await ledger.account(
        tester,
        name,
        opening: baht(500),
        date: addDays(ledger.today, -1),
      );
    }
    final wallet = await ledger.account(
      tester,
      'Wallet',
      type: AccountType.eWallet,
      opening: baht(500),
      date: addDays(ledger.today, -1),
    );
    await _open(tester, ledger);
    await tester.tap(find.byType(DropdownButton<AccountId>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wallet').last);
    await tester.pumpAndSettle();
    await _keys(tester, '25');
    await tester.tap(find.byKey(QuickEntryKeys.save));
    await pumpUntil(
      tester,
      () => find.text(en.dailyEntrySaved).evaluate().isNotEmpty,
    );
    final movement = (await _expenses(tester, ledger)).single.movements.single;
    expect(movement.accountId, wallet);
    expect(movement.amount.minorUnits, -2500);
  });
  testWidgets(
    'one tap changes the expense account, and the next expense remembers it',
    (tester) async {
      final ledger = MemoryLedger();
      final yesterday = addDays(ledger.today, -1);
      await ledger.account(tester, 'Cash', opening: baht(500), date: yesterday);
      final bank = await ledger.account(
        tester,
        'Daily bank',
        type: AccountType.bank,
        opening: baht(700),
        date: yesterday,
      );
      await _open(tester, ledger);
      await tester.tap(find.byKey(QuickEntryKeys.account(bank)));
      await tester.pump();
      await tester.tap(find.byKey(QuickEntryKeys.category('cat-transport')));
      await _keys(tester, '35');
      await tester.tap(find.byKey(QuickEntryKeys.save));
      await pumpUntil(
        tester,
        () => find.text(en.dailyEntrySaved).evaluate().isNotEmpty,
      );
      final e = (await _expenses(tester, ledger)).single;
      expect(e.movements.single.accountId, bank);
      expect(e.movements.single.amount.minorUnits, -3500);
      expect(e.categoryId, 'cat-transport');
      await _open(tester, ledger);
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(QuickEntryKeys.account(bank)))
            .selected,
        isTrue,
      );
    },
  );

  testWidgets(
    'Thai expense entry reflows with larger text and the system keyboard',
    (tester) async {
      final ledger = MemoryLedger();
      await ledger.account(tester, 'เงินสด', opening: baht(500));
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpRoute(
        tester,
        (_) => QuickEntryScreen(
          service: ledger.service,
          clock: ledger.clock,
          onTransfer: () {},
        ),
        locale: const Locale('th'),
      );
      await pumpUntil(
        tester,
        () => find.byKey(QuickEntryKeys.note).evaluate().isNotEmpty,
      );
      expect(find.text(th.dailyCategoryFood), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.pumpAndSettle();
      expect(find.byKey(QuickEntryKeys.save), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('100+20 shows 120.00 and saves one Food expense from cash', (
    tester,
  ) async {
    final ledger = MemoryLedger();
    final cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(5000),
      date: addDays(ledger.today, -3),
    );
    await _open(tester, ledger);

    await _keys(tester, '100+20');
    expect(
      find.descendant(
        of: find.byKey(QuickEntryKeys.amount),
        matching: find.text('120.00 THB'),
      ),
      findsOneWidget,
    );
    await _show(tester, find.byKey(QuickEntryKeys.category('cat-food')));
    await tester.tap(find.byKey(QuickEntryKeys.category('cat-food')));
    await tester.tap(find.byKey(QuickEntryKeys.save));
    await pumpUntil(
      tester,
      () => find.text(en.dailyEntrySaved).evaluate().isNotEmpty,
    );

    final saved = await _expenses(tester, ledger);
    expect(saved, hasLength(1));
    expect(saved.single.categoryId, 'cat-food');
    expect(saved.single.movements.single.accountId, cash);
    expect(saved.single.movements.single.amount.minorUnits, -12000);
  });

  testWidgets('tags are saved in the note, suggested again, and do not '
      'change the category suggestion', (tester) async {
    final ledger = MemoryLedger();
    final cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(5000),
      date: addDays(ledger.today, -3),
    );
    await _open(tester, ledger);
    await ledger.submit(
      tester,
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: cash,
        amount: baht(60),
        effectiveDate: on(addDays(ledger.today, -1)),
        categoryId: 'cat-transport',
        note: 'Synthetic Taxi #trip',
      ),
    );
    await _open(tester, ledger);
    await _show(tester, find.byKey(QuickEntryKeys.note));
    await tester.enterText(find.byKey(QuickEntryKeys.note), 'synthetic taxi');
    await tester.pump();
    await _show(tester, find.text(en.dailyEntrySuggested));
    expect(find.text(en.dailyEntrySuggested), findsOneWidget);
    await _show(tester, find.text('#trip'));
    expect(find.text('#trip'), findsOneWidget);
    await tester.enterText(find.byKey(QuickEntryKeys.tag), '#Work');
    await tester.tap(find.byTooltip(en.dailyEntryAddTag));
    await tester.pump();
    expect(find.byKey(QuickEntryKeys.tagChip('work')), findsOneWidget);
    await _keys(tester, '50');
    await tester.tap(find.byKey(QuickEntryKeys.save));
    await pumpUntil(
      tester,
      () => find.text(en.dailyEntrySaved).evaluate().isNotEmpty,
    );
    final saved = await _expenses(tester, ledger);
    expect(saved.map((e) => e.note), contains('synthetic taxi #work'));
  });

  testWidgets('a note used before preselects its category; a tap changes it', (
    tester,
  ) async {
    final ledger = MemoryLedger();
    final cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(5000),
      date: addDays(ledger.today, -3),
    );
    await ledger.category(tester, 'Coffee');
    await _open(tester, ledger);
    await ledger.submit(
      tester,
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: cash,
        amount: baht(60),
        effectiveDate: on(addDays(ledger.today, -1)),
        categoryId: 'cat-transport',
        note: 'Synthetic Taxi',
      ),
    );
    await _open(tester, ledger);
    await _show(tester, find.byKey(QuickEntryKeys.note));
    await tester.enterText(find.byKey(QuickEntryKeys.note), ' synthetic taxi ');
    await tester.pump();
    await _show(tester, find.text(en.dailyEntrySuggested));
    expect(find.text(en.dailyEntrySuggested), findsOneWidget);
    await _show(tester, find.byKey(QuickEntryKeys.category('cat-transport')));
    final transport = tester.getSemantics(
      find.byKey(QuickEntryKeys.category('cat-transport')),
    );
    expect(transport.flagsCollection.isSelected, Tristate.isTrue);

    await _show(tester, find.byKey(QuickEntryKeys.category('cat-food')));
    await tester.tap(find.byKey(QuickEntryKeys.category('cat-food')));
    await tester.pump();
    expect(find.text(en.dailyEntrySuggested), findsNothing);
  });

  testWidgets('saving without an amount explains and writes nothing', (
    tester,
  ) async {
    final ledger = MemoryLedger();
    await ledger.account(tester, 'Cash', opening: baht(5000));
    await _open(tester, ledger);
    await tester.tap(find.byKey(QuickEntryKeys.save));
    await tester.pump();
    await _show(tester, find.text(en.dailyEntryNeedAmount));
    expect(find.text(en.dailyEntryNeedAmount), findsOneWidget);
    expect(await _expenses(tester, ledger), isEmpty);
  });
}
