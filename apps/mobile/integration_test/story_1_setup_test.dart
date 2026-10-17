// T025: Story 1 verified independently on a device through the same service
// and screens the app uses, over a real encrypted dataset in app-private
// storage with platform secure storage. Offline (no network is used),
// including a cold relaunch. Only Story 1 screens (setup, account,
// selection, overview, portfolio groups) are driven; entries and switches
// that other stories own are posted through the service. Synthetic data.
//
// Run: flutter test integration_test/story_1_setup_test.dart -d <device>
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/presentation/account_screen.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/selection_editor.dart';
import 'package:mobile/features/ledger/presentation/setup_screen.dart';
import 'package:mobile/features/ledger/presentation/shell_screens.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/presentation_harness.dart';
import 'support/device_app.dart';

final CalendarDate _march1 = CalendarDate(2026, 3, 1);

Future<void> _addAccount(
  WidgetTester tester, {
  required String name,
  required AccountType type,
  required String owned,
  required SelectionMode mode,
  String? subtype,
}) async {
  await tapWhenShown(tester, find.byKey(SetupKeys.addAccount));
  await enterWhenShown(tester, AccountFormKeys.name, name);
  await tapWhenShown(tester, find.byKey(AccountFormKeys.type(type)));
  if (subtype != null) {
    await enterWhenShown(tester, AccountFormKeys.subtype, subtype);
  }
  await enterWhenShown(tester, AccountFormKeys.owned, owned);
  await tapWhenShown(tester, find.byKey(AccountFormKeys.mode(mode)));
  await tapWhenShown(tester, find.byKey(AccountFormKeys.save));
  await until(tester, () => !has(find.byType(AccountScreen)));
  await until(tester, () => has(find.widgetWithText(ListTile, name)));
}

Future<void> _choose(
  WidgetTester tester,
  String account,
  SelectionMode mode,
) async {
  await tapWhenShown(tester, find.widgetWithText(ListTile, account));
  await tapWhenShown(tester, find.byKey(SelectionEditorKeys.mode(mode)));
  await tapWhenShown(tester, find.byKey(SelectionEditorKeys.save));
  await until(tester, () => !has(find.byType(SelectionEditorScreen)));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late DeviceApp device;

  setUp(() async {
    final support = await getApplicationSupportDirectory();
    root = Directory(p.join(support.path, 't025_story1'));
    if (await root.exists()) await root.delete(recursive: true);
    await root.create(recursive: true);
    await removeAllDatasetKeys();
    device = DeviceApp(
      IoDatasetFileSystem(
        Directory(p.join(root.path, IoDatasetFileSystem.directoryName)),
      ),
      SecureKeyStore(deviceSecureStorage),
    );
  });

  tearDown(() async {
    await device.close();
    if (await root.exists()) await root.delete(recursive: true);
    await removeAllDatasetKeys();
  });

  testWidgets('fresh dataset: 40,000 cash + 120,000 fund + 9,000 stocks, '
      'undecided investments leave 40,000 incomplete, ownership 50% of '
      '100,000 then a 5,000 owned withdrawal is 45,000, and all of it '
      'survives a cold relaunch', (tester) async {
    await launch(tester, device);
    await tapWhenShown(tester, find.byKey(ShellKeys.primaryAction));
    await tapWhenShown(tester, find.byKey(OverviewKeys.manageAccounts));

    await _addAccount(
      tester,
      name: 'Synthetic cash',
      type: AccountType.cash,
      owned: '40,000',
      mode: SelectionMode.full,
    );
    await _addAccount(
      tester,
      name: 'Synthetic fund',
      type: AccountType.investment,
      subtype: 'Synthetic retirement fund',
      owned: '120000',
      mode: SelectionMode.full,
    );
    await _addAccount(
      tester,
      name: 'Synthetic stocks',
      type: AccountType.investment,
      owned: '9000',
      mode: SelectionMode.full,
    );
    await back(tester);
    await until(
      tester,
      () => has(inCard(OverviewKeys.wealth, '169,000.00 THB')),
    );
    expect(inCard(OverviewKeys.selected, '169,000.00 THB'), findsOneWidget);
    expect(inCard(OverviewKeys.selected, en.selectedComplete), findsOneWidget);

    // Investments switched to undecided: 40,000 known, visibly incomplete.
    await tapWhenShown(tester, find.byKey(OverviewKeys.manageAccounts));
    await _choose(tester, 'Synthetic fund', SelectionMode.undecided);
    await _choose(tester, 'Synthetic stocks', SelectionMode.undecided);
    await back(tester);
    await until(
      tester,
      () => has(inCard(OverviewKeys.selected, '40,000.00 THB')),
    );
    expect(
      inCard(OverviewKeys.selected, en.selectedKnownSubtotalLabel),
      findsOneWidget,
    );
    expect(
      inCard(OverviewKeys.selected, en.selectedIncomplete),
      findsOneWidget,
    );
    expect(inCard(OverviewKeys.wealth, '169,000.00 THB'), findsOneWidget);

    // Ownership: 100,000 whole at 50% is confirmed once as 50,000 owned.
    await tapWhenShown(tester, find.byKey(OverviewKeys.manageAccounts));
    await tapWhenShown(tester, find.byKey(SetupKeys.addAccount));
    await enterWhenShown(
      tester,
      AccountFormKeys.name,
      'Synthetic joint savings',
    );
    await tapWhenShown(
      tester,
      find.byKey(AccountFormKeys.type(AccountType.bank)),
    );
    await tapWhenShown(tester, find.byKey(AccountFormKeys.shared));
    await enterWhenShown(tester, AccountFormKeys.whole, '100000');
    await enterWhenShown(tester, AccountFormKeys.share, '50');
    await until(
      tester,
      () => has(find.text(en.derivedOwnedText('50,000.00 THB'))),
    );
    await tapWhenShown(tester, find.byKey(AccountFormKeys.confirmOwned));
    await tapWhenShown(
      tester,
      find.byKey(AccountFormKeys.mode(SelectionMode.full)),
    );
    await tapWhenShown(tester, find.byKey(AccountFormKeys.save));
    await until(tester, () => !has(find.byType(AccountScreen)));

    await back(tester);
    await until(
      tester,
      () => has(inCard(OverviewKeys.wealth, '219,000.00 THB')),
    );
    expect(inCard(OverviewKeys.selected, '90,000.00 THB'), findsOneWidget);

    // The next day, a 5,000 owned withdrawal (posted through the service:
    // Story 2 owns the entry screen) gives 45,000, never 22,500. A same-day
    // movement would first need its order against the opening confirmed.
    final before = await device.service.readLedgerView(
      asOf: device.clock.today(),
    );
    final joint = before.accounts
        .singleWhere((a) => a.account.name == 'Synthetic joint savings')
        .account
        .id;
    final nextDay = CalendarDate(2026, 4, 2);
    device.clock.today_ = nextDay;
    expect(
      await submit(
        device,
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: joint,
          amount: baht(5000),
          effectiveDate: on(nextDay),
        ),
      ),
      isA<Committed>(),
    );
    final after = (await device.service.readLedgerView(asOf: nextDay))
        .account(joint)!;
    expect((after.balance as KnownBalance).amount, baht(45000));
    expect(after.ownership!.share, Ratio.ints(1, 2));
    expect(after.ownership!.wholeValue, baht(100000));

    // Offline cold relaunch.
    await backgroundAndStop(tester, device);
    await launch(tester, device);
    await until(
      tester,
      () => has(inCard(OverviewKeys.wealth, '214,000.00 THB')),
    );
    expect(inCard(OverviewKeys.selected, '85,000.00 THB'), findsOneWidget);
    expect(
      inCard(OverviewKeys.selected, en.selectedIncomplete),
      findsOneWidget,
    );
    await tapWhenShown(tester, find.byKey(OverviewKeys.manageAccounts));
    await until(
      tester,
      () => has(find.widgetWithText(ListTile, 'Synthetic fund')),
    );
    expect(
      find.textContaining(
        en.investmentDescription('Synthetic retirement fund'),
      ),
      findsOneWidget,
    );
    await back(tester);
    await backgroundAndStop(tester, device);
  });

  testWidgets('portfolio fixtures: 100,000 total vs 60,000 + 40,000 counts '
      '100,000 in either view; a 110,000 total blocks the switch until '
      'explained; both survive a cold relaunch', (tester) async {
    await launch(tester, device);
    await tapWhenShown(tester, find.byKey(ShellKeys.primaryAction));
    await until(tester, () => has(find.byKey(OverviewKeys.wealth)));

    final total = await seedAccount(
      device,
      'Synthetic portfolio',
      100000,
      date: _march1,
    );
    final a = await seedAccount(
      device,
      'Synthetic holding A',
      60000,
      date: _march1,
    );
    final b = await seedAccount(
      device,
      'Synthetic holding B',
      40000,
      date: _march1,
    );
    final group = device.service.newId();
    expect(
      await submit(
        device,
        ConfigureAggregationPayload(
          groupId: group,
          totalAccountId: total,
          holdingAccountIds: [a, b],
        ),
      ),
      isA<Committed>(),
    );
    Future<CommandResult> choose(
      String groupId,
      Representation r,
      CalendarDate date, {
      ExplainedAdjustment? adjustment,
    }) => submit(
      device,
      SwitchAggregationPayload(
        revisionId: device.service.newId(),
        groupId: groupId,
        effectiveDate: date,
        representation: r,
        adjustment: adjustment,
        reason: adjustment?.reason,
      ),
    );

    await until(
      tester,
      () => has(
        find.descendant(
          of: find.byKey(OverviewKeys.wealth),
          matching: find.textContaining(en.issueRepresentationNotChosen),
        ),
      ),
    );
    expect(
      await choose(group, Representation.total, CalendarDate(2026, 3, 2)),
      isA<Committed>(),
    );
    await until(
      tester,
      () => has(inCard(OverviewKeys.wealth, '100,000.00 THB')),
    );
    expect(find.textContaining(en.alternativeText), findsNWidgets(2));
    expect(
      await choose(group, Representation.holdings, CalendarDate(2026, 3, 10)),
      isA<Committed>(),
    );
    await until(
      tester,
      () =>
          has(find.textContaining(en.alternativeText)) &&
          find.textContaining(en.alternativeText).evaluate().length == 1,
    );
    expect(inCard(OverviewKeys.wealth, '100,000.00 THB'), findsOneWidget);
    expect(inCard(OverviewKeys.wealth, en.wealthComplete), findsOneWidget);

    // Mismatched 110,000 total against 60,000 + 40,000 holdings.
    final total2 = await seedAccount(
      device,
      'Synthetic portfolio 2',
      110000,
      date: _march1,
    );
    final c = await seedAccount(
      device,
      'Synthetic holding C',
      60000,
      date: _march1,
    );
    final d = await seedAccount(
      device,
      'Synthetic holding D',
      40000,
      date: _march1,
    );
    final group2 = device.service.newId();
    expect(
      await submit(
        device,
        ConfigureAggregationPayload(
          groupId: group2,
          totalAccountId: total2,
          holdingAccountIds: [c, d],
        ),
      ),
      isA<Committed>(),
    );
    expect(
      await choose(group2, Representation.total, CalendarDate(2026, 3, 2)),
      isA<Committed>(),
    );
    final blocked = await choose(
      group2,
      Representation.holdings,
      CalendarDate(2026, 3, 10),
    );
    expect(blocked, isA<NeedsReview>());
    expect(
      (blocked as NeedsReview).issues.map((i) => i.code),
      contains(ReviewIssueCode.representationSwitchUnreconciled),
    );
    expect(
      await choose(
        group2,
        Representation.holdings,
        CalendarDate(2026, 3, 10),
        adjustment: ExplainedAdjustment(
          accountId: c,
          amount: baht(10000),
          reason: 'Synthetic holding value not yet recorded',
        ),
      ),
      isA<Committed>(),
    );
    // The explained +10,000 is posted into the newly active holdings as a
    // reconciliation on the switch date: 100,000 + 110,000.
    await until(
      tester,
      () => has(inCard(OverviewKeys.wealth, '210,000.00 THB')),
    );

    await backgroundAndStop(tester, device);
    await launch(tester, device);
    await until(
      tester,
      () => has(inCard(OverviewKeys.wealth, '210,000.00 THB')),
    );
    expect(inCard(OverviewKeys.wealth, en.wealthComplete), findsOneWidget);
    expect(find.textContaining(en.alternativeText), findsNWidgets(2));
    await backgroundAndStop(tester, device);
  });
}
