import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/daily/application/day_groups.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';

import '../support/presentation_harness.dart';

void main() {
  testWidgets('recent activity follows the ledger and omits opening balances', (
    tester,
  ) async {
    final ledger = MemoryLedger();
    final cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(500),
      date: addDays(ledger.today, -1),
    );
    await pumpRoute(
      tester,
      (_) => Scaffold(
        body: SingleChildScrollView(
          child: OverviewScreen(
            service: ledger.service,
            clock: ledger.clock,
            onManageAccounts: () {},
            onPortfolioGroups: () {},
            onHistory: () {},
          ),
        ),
      ),
    );
    await pumpUntil(
      tester,
      () => find.text(en.homeEmptyActivity).evaluate().isNotEmpty,
    );
    await ledger.submit(
      tester,
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: cash,
        amount: baht(35),
        effectiveDate: on(ledger.today),
        note: 'Synthetic lunch',
      ),
    );
    await pumpUntil(
      tester,
      () => find.textContaining('Synthetic lunch').evaluate().isNotEmpty,
    );
    expect(find.text(en.homeEmptyActivity), findsNothing);
    expect(find.text('-35.00 THB'), findsOneWidget);
  });

  testWidgets('recent activity shows the latest effective date first', (
    tester,
  ) async {
    final ledger = MemoryLedger();
    final cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(500),
      date: addDays(ledger.today, -3),
    );
    for (final (date, note) in [
      (addDays(ledger.today, -2), 'Synthetic older'),
      (addDays(ledger.today, -1), 'Synthetic newer'),
      (ledger.today, 'Synthetic latest'),
    ]) {
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: cash,
          amount: baht(1),
          effectiveDate: on(date),
          note: note,
        ),
      );
    }
    await pumpRoute(
      tester,
      (_) => Scaffold(
        body: SingleChildScrollView(
          child: OverviewScreen(
            service: ledger.service,
            clock: ledger.clock,
            onManageAccounts: () {},
            onPortfolioGroups: () {},
            onHistory: () {},
          ),
        ),
      ),
    );
    await pumpUntil(
      tester,
      () => find.textContaining('Synthetic latest').evaluate().isNotEmpty,
    );
    expect(
      tester.getTopLeft(find.textContaining('Synthetic latest')).dy,
      lessThan(tester.getTopLeft(find.textContaining('Synthetic older')).dy),
    );
  });
}
