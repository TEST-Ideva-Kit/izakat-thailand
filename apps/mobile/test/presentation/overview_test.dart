// T024: overview and portfolio representation review through the real
// service, watchOverview projections and replay over an in-memory ledger.
// Recorded wealth and the known selected subtotal are separate; unknown is
// never zero; no obligation status appears. Synthetic data only.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/presentation/aggregation_editor.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';

import '../support/presentation_harness.dart';

final CalendarDate _march1 = CalendarDate(2026, 3, 1);
final CalendarDate _march2 = CalendarDate(2026, 3, 2);

Future<void> _showOverview(
  WidgetTester tester,
  MemoryLedger ledger, {
  Locale locale = const Locale('en'),
}) async {
  await pumpRoute(
    tester,
    (_) => Scaffold(
      body: SingleChildScrollView(
        child: OverviewScreen(
          service: ledger.service,
          clock: ledger.clock,
          onManageAccounts: () {},
          onPortfolioGroups: () {},
        ),
      ),
    ),
    locale: locale,
  );
  await pumpUntil(
    tester,
    () =>
        find.byKey(OverviewKeys.wealth).evaluate().isNotEmpty ||
        find.text(en.storageReadFailed).evaluate().isNotEmpty,
  );
}

Finder _inCard(Key card, String text) =>
    find.descendant(of: find.byKey(card), matching: find.text(text));

Finder _inCardContaining(Key card, String text) =>
    find.descendant(of: find.byKey(card), matching: find.textContaining(text));

/// The three Story 1 accounts, all explicitly full.
Future<Map<String, AccountId>> _story1(
  WidgetTester tester,
  MemoryLedger ledger, {
  SelectionMode investments = SelectionMode.full,
}) async => {
  'cash': await ledger.account(
    tester,
    'Cash',
    opening: baht(40000),
    mode: SelectionMode.full,
  ),
  'fund': await ledger.account(
    tester,
    'Fund',
    type: AccountType.investment,
    opening: baht(120000),
    mode: investments,
  ),
  'stocks': await ledger.account(
    tester,
    'Stocks',
    type: AccountType.investment,
    opening: baht(9000),
    mode: investments,
  ),
};

Future<void> _entry(
  WidgetTester tester,
  MemoryLedger ledger,
  AccountId account,
  RoutineEntryType type,
  Money amount,
  CalendarDate date,
) => ledger.submit(
  tester,
  EntryPayload(
    type: type,
    accountId: account,
    amount: amount,
    effectiveDate: on(date),
  ),
);

Future<(AccountId, AccountId, AccountId, String)> _portfolio(
  WidgetTester tester,
  MemoryLedger ledger, {
  int total = 100000,
}) async {
  final p = await ledger.account(
    tester,
    'Portfolio',
    type: AccountType.investment,
    opening: baht(total),
    date: _march1,
    mode: SelectionMode.full,
  );
  final a = await ledger.account(
    tester,
    'Holding A',
    type: AccountType.investment,
    opening: baht(60000),
    date: _march1,
    mode: SelectionMode.full,
  );
  final b = await ledger.account(
    tester,
    'Holding B',
    type: AccountType.investment,
    opening: baht(40000),
    date: _march1,
    mode: SelectionMode.full,
  );
  return (p, a, b, await ledger.group(tester, p, [a, b]));
}

Future<void> _showGroups(
  WidgetTester tester,
  MemoryLedger ledger, {
  Locale locale = const Locale('en'),
}) async {
  await pumpRoute(
    tester,
    (_) =>
        AggregationEditorScreen(service: ledger.service, clock: ledger.clock),
    locale: locale,
  );
  await pumpUntil(
    tester,
    () =>
        find.text(en.groupsIntro).evaluate().isNotEmpty ||
        find.text(th.groupsIntro).evaluate().isNotEmpty,
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WidgetController.hitTestWarningShouldBeFatal = true;

  group('totals', () {
    testWidgets('recorded wealth and the selected subtotal are separate, '
        'with the required label', (tester) async {
      final ledger = MemoryLedger();
      await _story1(tester, ledger);
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, '169,000.00 THB'), findsOneWidget);
      expect(_inCard(OverviewKeys.wealth, en.wealthComplete), findsOneWidget);
      expect(
        _inCard(
          OverviewKeys.selected,
          'Based on the assets and amounts you '
          'selected.',
        ),
        findsOneWidget,
      );
      expect(_inCard(OverviewKeys.selected, '169,000.00 THB'), findsOneWidget);
      expect(
        _inCard(OverviewKeys.selected, en.selectedSubtotalLabel),
        findsOneWidget,
      );
      expect(find.text(en.overviewAsOf('Apr 1, 2026')), findsOneWidget);
    });

    testWidgets('undecided investments leave a visibly incomplete known '
        'subtotal of 40,000 while wealth stays 169,000', (tester) async {
      final ledger = MemoryLedger();
      await _story1(tester, ledger, investments: SelectionMode.undecided);
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, '169,000.00 THB'), findsOneWidget);
      expect(_inCard(OverviewKeys.selected, '40,000.00 THB'), findsOneWidget);
      expect(
        _inCard(OverviewKeys.selected, en.selectedKnownSubtotalLabel),
        findsOneWidget,
      );
      expect(
        _inCard(OverviewKeys.selected, en.selectedIncomplete),
        findsOneWidget,
      );
      for (final name in ['Fund', 'Stocks']) {
        expect(
          _inCard(
            OverviewKeys.selected,
            en.issueForSubject(name, en.issueUndecidedSelection),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('exclusion is the user\'s explicit choice, not a ruling', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final ids = await _story1(tester, ledger);
      await ledger.run(tester, () async {});
      final s = await ledger.snapshot(tester);
      await ledger.select(
        tester,
        ids['stocks']!,
        SelectionMode.excluded,
        prior: s.selections[ids['stocks']]!.single.id,
      );
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.selected, '160,000.00 THB'), findsOneWidget);
      expect(
        _inCard(OverviewKeys.selected, en.excludedByChoice('Stocks')),
        findsOneWidget,
      );
      expect(
        _inCard(OverviewKeys.selected, en.selectedComplete),
        findsOneWidget,
      );
      expect(_inCard(OverviewKeys.wealth, '169,000.00 THB'), findsOneWidget);
    });

    testWidgets('an unknown balance is never zero', (tester) async {
      final ledger = MemoryLedger();
      await ledger.account(tester, 'No opening yet');
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, en.noAmountKnown), findsOneWidget);
      expect(_inCard(OverviewKeys.wealth, en.wealthIncomplete), findsOneWidget);
      expect(
        _inCard(
          OverviewKeys.wealth,
          en.issueForSubject('No opening yet', en.issueUnknownBalance),
        ),
        findsOneWidget,
      );
      expect(find.text(en.balanceUnknownNoOpening), findsOneWidget);
      expect(find.textContaining(RegExp(r'\b0\.00\b')), findsNothing);
    });

    testWidgets('a specified amount goes stale after +1,000 and stays stale '
        'after -1,000', (tester) async {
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
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.selected, '30,000.00 THB'), findsOneWidget);

      await _entry(
        tester,
        ledger,
        savings,
        RoutineEntryType.income,
        baht(1000),
        CalendarDate(2026, 3, 5),
      );
      await _entry(
        tester,
        ledger,
        savings,
        RoutineEntryType.expense,
        baht(1000),
        CalendarDate(2026, 3, 6),
      );
      await pumpUntil(
        tester,
        () => _inCard(
          OverviewKeys.selected,
          en.issueForSubject('Savings', en.issueStaleSelection),
        ).evaluate().isNotEmpty,
      );
      expect(_inCard(OverviewKeys.wealth, '100,000.00 THB'), findsOneWidget);
      expect(_inCard(OverviewKeys.selected, en.noAmountKnown), findsOneWidget);
      expect(
        find.textContaining(en.selectionStatusStale('30,000.00 THB')),
        findsOneWidget,
      );
    });

    testWidgets('conflicting same-day choices are a review reason', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await ledger.account(
        tester,
        'Cash',
        opening: baht(500),
        mode: SelectionMode.full,
      );
      await ledger.select(tester, cash, SelectionMode.excluded);
      await _showOverview(tester, ledger);
      expect(
        _inCard(
          OverviewKeys.selected,
          en.issueForSubject('Cash', en.issueConflictingSelection),
        ),
        findsOneWidget,
      );
    });

    testWidgets('unlike currencies stay separate; a missing dated rate '
        'leaves the reporting total incomplete', (tester) async {
      final ledger = MemoryLedger();
      await ledger.account(
        tester,
        'Cash',
        opening: baht(1000),
        mode: SelectionMode.full,
      );
      await ledger.account(
        tester,
        'Dollar wallet',
        type: AccountType.eWallet,
        opening: Money(usd, minorUnits: 10000),
        mode: SelectionMode.full,
      );
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, '1,000.00 THB'), findsOneWidget);
      expect(_inCard(OverviewKeys.wealth, '100.00 USD'), findsOneWidget);
      expect(
        _inCard(
          OverviewKeys.wealth,
          en.reportingIncomplete('THB', 'Apr 1, 2026', 'USD'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a new commit updates the open overview', (tester) async {
      final ledger = MemoryLedger();
      await ledger.account(
        tester,
        'Cash',
        opening: baht(40000),
        mode: SelectionMode.full,
      );
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, '40,000.00 THB'), findsOneWidget);
      await ledger.account(
        tester,
        'Fund',
        opening: baht(120000),
        mode: SelectionMode.full,
      );
      await pumpUntil(
        tester,
        () => _inCard(
          OverviewKeys.wealth,
          '160,000.00 THB',
        ).evaluate().isNotEmpty,
      );
      expect(find.byKey(OverviewKeys.pending), findsNothing);
    });

    testWidgets('the as-of date rolls over at local midnight while open', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await ledger.account(
        tester,
        'Cash',
        opening: baht(40000),
        date: CalendarDate(2026, 3, 1),
        mode: SelectionMode.full,
      );
      await _showOverview(tester, ledger);
      expect(find.text(en.overviewAsOf('Apr 1, 2026')), findsOneWidget);

      // Midnight passes; an income dated the new day is posted.
      ledger.clock.today_ = CalendarDate(2026, 4, 2);
      await _entry(
        tester,
        ledger,
        cash,
        RoutineEntryType.income,
        baht(1000),
        CalendarDate(2026, 4, 2),
      );
      // Still showing 1 April's figures until the day check runs.
      expect(_inCard(OverviewKeys.wealth, '40,000.00 THB'), findsOneWidget);
      await tester.pump(const Duration(minutes: 1));
      await pumpUntil(
        tester,
        () => find.text(en.overviewAsOf('Apr 2, 2026')).evaluate().isNotEmpty,
      );
      await pumpUntil(
        tester,
        () =>
            _inCard(OverviewKeys.wealth, '41,000.00 THB').evaluate().isNotEmpty,
      );
    });

    testWidgets('a locked dataset shows unavailable, never zeros', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      await ledger.account(tester, 'Cash', opening: baht(40000));
      ledger.lock();
      await _showOverview(tester, ledger);
      expect(find.text(en.storageReadFailed), findsOneWidget);
      expect(find.textContaining('THB'), findsNothing);
    });

    testWidgets('figures kept after a read failure lose their complete '
        'marks', (tester) async {
      final ledger = MemoryLedger();
      await ledger.account(
        tester,
        'Cash',
        opening: baht(40000),
        date: CalendarDate(2026, 3, 1),
        mode: SelectionMode.full,
      );
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, en.wealthComplete), findsOneWidget);
      expect(
        _inCard(OverviewKeys.selected, en.selectedComplete),
        findsOneWidget,
      );

      // The next read (here: the midnight rollover) fails.
      ledger.lock();
      ledger.clock.today_ = CalendarDate(2026, 4, 2);
      await tester.pump(const Duration(minutes: 1));
      await pumpUntil(
        tester,
        () => find.text(en.storageReadFailed).evaluate().isNotEmpty,
      );
      expect(_inCard(OverviewKeys.wealth, '40,000.00 THB'), findsOneWidget);
      expect(find.text(en.wealthComplete), findsNothing);
      expect(find.text(en.selectedComplete), findsNothing);
      expect(find.text(en.overviewFiguresNotConfirmed), findsNWidgets(2));
      expect(find.byIcon(Icons.check_circle_outline), findsNothing);
      // The kept figures are marked as updating, announced when shown.
      expect(
        find.ancestor(
          of: find.byKey(OverviewKeys.pending),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && (w.properties.liveRegion ?? false),
          ),
        ),
        findsOneWidget,
      );
    });

    for (final locale in const [Locale('en'), Locale('th')]) {
      testWidgets('${locale.languageCode}: no obligation status or '
          'eligibility wording on the overview', (tester) async {
        final l10n = locale.languageCode == 'th' ? th : en;
        final ledger = MemoryLedger();
        await _story1(tester, ledger, investments: SelectionMode.undecided);
        await _showOverview(tester, ledger, locale: locale);
        expect(find.text(l10n.selectedLabel), findsOneWidget);
        final forbidden = RegExp(
          r'nisab|hawl|haul|due|eligib|obligat|นิศอบ|นิสาบ|ฮาวล์|ถึงกำหนด|ครบรอบ',
          caseSensitive: false,
        );
        for (final text in visibleTexts(tester)) {
          expect(forbidden.hasMatch(text), isFalse, reason: text);
        }
      });
    }
  });

  group('portfolio representation', () {
    testWidgets('before a choice the group is not counted and totals are '
        'incomplete', (tester) async {
      final ledger = MemoryLedger();
      await _portfolio(tester, ledger);
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, en.noAmountKnown), findsOneWidget);
      expect(
        _inCardContaining(OverviewKeys.wealth, en.issueRepresentationNotChosen),
        findsOneWidget,
      );
      expect(find.textContaining(en.notCountedText), findsNWidgets(3));
    });

    testWidgets('100,000 total vs 60,000 + 40,000 holdings counts 100,000 '
        'in either view, chosen and switched in the editor', (tester) async {
      final ledger = MemoryLedger();
      final (_, holdingA, _, group) = await _portfolio(tester, ledger);
      await _showGroups(tester, ledger);
      await _tap(
        tester,
        find.byKey(AggregationKeys.representation(group, Representation.total)),
      );
      await _tap(tester, find.byKey(AggregationKeys.save(group)));
      await ledger.run(tester, () async {});
      await pumpUntil(
        tester,
        () => find
            .text(
              en.representationActive(en.representationTotal, 'Apr 1, 2026'),
            )
            .evaluate()
            .isNotEmpty,
      );

      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, '100,000.00 THB'), findsOneWidget);
      expect(_inCard(OverviewKeys.selected, '100,000.00 THB'), findsOneWidget);
      expect(find.textContaining(en.alternativeText), findsNWidgets(2));
      final holdingRow = find.byKey(OverviewKeys.account(holdingA));
      expect(
        find.descendant(
          of: holdingRow,
          matching: find.text(en.alternativeText),
        ),
        findsOneWidget,
      );

      // A later switch to the holdings reconciles (equal values).
      ledger.clock.today_ = CalendarDate(2026, 4, 2);
      await _showGroups(tester, ledger);
      await _tap(
        tester,
        find.byKey(
          AggregationKeys.representation(group, Representation.holdings),
        ),
      );
      await _tap(tester, find.byKey(AggregationKeys.save(group)));
      await ledger.run(tester, () async {});
      await pumpUntil(
        tester,
        () => find
            .text(
              en.representationActive(en.representationHoldings, 'Apr 2, 2026'),
            )
            .evaluate()
            .isNotEmpty,
      );
      await _showOverview(tester, ledger);
      expect(_inCard(OverviewKeys.wealth, '100,000.00 THB'), findsOneWidget);
      expect(find.textContaining(en.alternativeText), findsOneWidget);
    });

    testWidgets('a mismatched 110,000 portfolio blocks the switch until the '
        'difference is explained', (tester) async {
      final ledger = MemoryLedger();
      final (_, holdingA, _, group) = await _portfolio(
        tester,
        ledger,
        total: 110000,
      );
      await ledger.choose(tester, group, Representation.total, _march2);
      await _showGroups(tester, ledger);
      await _tap(
        tester,
        find.byKey(
          AggregationKeys.representation(group, Representation.holdings),
        ),
      );
      await _tap(tester, find.byKey(AggregationKeys.save(group)));
      await ledger.run(tester, () async {});
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text(
          en.switchMismatch(
            'Mar 31, 2026',
            '110,000.00 THB',
            '100,000.00 THB',
            '10,000.00 THB',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining(en.issueRepresentationSwitchUnreconciled),
        findsOneWidget,
      );
      var s = await ledger.snapshot(tester);
      expect(s.context.aggregationRevisions, hasLength(1));

      // A reason is required with the explained adjustment.
      await _tap(
        tester,
        find.byKey(AggregationKeys.adjustAccount(group, holdingA)),
      );
      await tester.enterText(
        find.byKey(AggregationKeys.adjustAmount(group)),
        '10000',
      );
      await _tap(tester, find.byKey(AggregationKeys.save(group)));
      expect(find.text(en.fieldRequired), findsOneWidget);

      await tester.enterText(
        find.byKey(AggregationKeys.adjustReason(group)),
        'Synthetic holding value not yet recorded',
      );
      await _tap(tester, find.byKey(AggregationKeys.save(group)));
      await ledger.run(tester, () async {});
      await tester.pump(const Duration(milliseconds: 100));
      s = await ledger.snapshot(tester);
      expect(s.context.aggregationRevisions, hasLength(2));
      final adjustment =
          s.context.aggregationRevisions.last.reconciliation!.adjustment!;
      expect(adjustment.accountId, holdingA);
      expect(adjustment.amount, baht(10000));
    });

    testWidgets('a group is declared explicitly in the editor', (tester) async {
      final ledger = MemoryLedger();
      final p = await ledger.account(
        tester,
        'Portfolio',
        type: AccountType.investment,
        opening: baht(100),
      );
      final a = await ledger.account(
        tester,
        'Holding A',
        type: AccountType.investment,
        opening: baht(100),
      );
      await _showGroups(tester, ledger);
      expect(find.text(en.groupsEmpty), findsOneWidget);
      await _tap(tester, find.byKey(AggregationKeys.total(p)));
      await _tap(tester, find.byKey(AggregationKeys.holding(a)));
      await _tap(tester, find.byKey(AggregationKeys.createGroup));
      await ledger.run(tester, () async {});
      await tester.pump(const Duration(milliseconds: 100));
      final s = await ledger.snapshot(tester);
      final group = s.context.groups.single;
      expect(group.totalAccountId, p);
      expect(group.holdingAccountIds, [a]);
      expect(find.text(en.groupName('Portfolio')), findsOneWidget);
      expect(find.text(en.representationNone), findsOneWidget);
    });
  });

  group('accessibility', () {
    testWidgets('headings and non-colour status cues', (tester) async {
      final semantics = tester.ensureSemantics();
      final ledger = MemoryLedger();
      await _story1(tester, ledger, investments: SelectionMode.undecided);
      await _showOverview(tester, ledger);
      for (final heading in [
        en.overviewTitle,
        en.wealthHeading,
        en.selectedHeading,
      ]) {
        expect(
          tester.getSemantics(find.text(heading)),
          isSemantics(isHeader: true),
          reason: heading,
        );
      }
      expect(find.byIcon(Icons.warning_amber_outlined), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('frequent shortcuts stack at large Thai text sizes', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final ledger = MemoryLedger();
      final activated = <Key>[];
      await pumpRoute(
        tester,
        (_) => Scaffold(
          body: SingleChildScrollView(
            child: OverviewScreen(
              service: ledger.service,
              clock: ledger.clock,
              onManageAccounts: () {},
              onPortfolioGroups: () {},
              onHistory: () => activated.add(OverviewKeys.history),
              onInbox: () => activated.add(OverviewKeys.inbox),
            ),
          ),
        ),
        locale: const Locale('th'),
      );
      await pumpUntil(
        tester,
        () => find.byKey(OverviewKeys.wealth).evaluate().isNotEmpty,
      );
      final history = find.byKey(OverviewKeys.history);
      final inbox = find.byKey(OverviewKeys.inbox);
      expect(tester.getTopLeft(history).dy, tester.getTopLeft(inbox).dy);

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(history).dy,
        lessThan(tester.getTopLeft(inbox).dy),
      );
      expect(tester.takeException(), isNull);

      await _tap(tester, history);
      await _tap(tester, inbox);
      expect(activated, [OverviewKeys.history, OverviewKeys.inbox]);
    });

    for (final locale in const [Locale('en'), Locale('th')]) {
      for (final scale in const [2.0, 3.2]) {
        testWidgets('${locale.languageCode} at $scale: overview and groups '
            'fit a small phone', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          addTearDown(tester.view.reset);
          final ledger = MemoryLedger();
          final (_, _, _, group) = await _portfolio(
            tester,
            ledger,
            total: 110000,
          );
          await ledger.choose(tester, group, Representation.total, _march2);
          await ledger.account(
            tester,
            'Dollar wallet with a long synthetic name',
            type: AccountType.eWallet,
            opening: Money(usd, minorUnits: 10000),
            mode: SelectionMode.undecided,
          );
          await _showOverview(tester, ledger, locale: locale);
          expect(tester.takeException(), isNull);

          await _showGroups(tester, ledger, locale: locale);
          await _tap(
            tester,
            find.byKey(
              AggregationKeys.representation(group, Representation.holdings),
            ),
          );
          await _tap(tester, find.byKey(AggregationKeys.save(group)));
          await ledger.run(tester, () async {});
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            find.byKey(AggregationKeys.adjustAmount(group)),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  test('the selected-amount label is exact and translated', () {
    expect(en.selectedLabel, 'Based on the assets and amounts you selected.');
    expect(th.selectedLabel, isNot(en.selectedLabel));
    expect(th.selectedLabel.trim(), isNotEmpty);
  });
}
