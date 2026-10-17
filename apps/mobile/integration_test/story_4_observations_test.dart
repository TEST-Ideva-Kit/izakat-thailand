// T032: Story 4 verified independently on a device. Accounts, a DCA and a
// stale specified selection are seeded through the service (test
// fixture); the valuation, both sales and the uncertain-coverage
// observation are driven through the app screens over a real encrypted
// dataset in app-private storage with platform secure storage, offline,
// including a cold relaunch. The synthetic "today" moves forward between
// steps (31 March, 1 April, 2 April). Synthetic data only.
//
// Run: flutter test integration_test/story_4_observations_test.dart -d <device>
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/projection_runner.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/ledger/presentation/observation_screen.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/sale_screen.dart';
import 'package:mobile/features/ledger/presentation/selection_review.dart';
import 'package:mobile/features/ledger/presentation/shell_screens.dart';
import 'package:mobile/features/ledger/presentation/templates_screen.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/presentation_harness.dart';
import 'support/device_app.dart';

final CalendarDate _march1 = CalendarDate(2026, 3, 1);

Future<void> _wealth(WidgetTester tester, String amount) =>
    until(tester, () => has(inCard(OverviewKeys.wealth, amount)));

Future<Money> _balance(DeviceApp device, AccountId id) async {
  final view = await device.service.readLedgerView(asOf: device.clock.today());
  return (view.account(id)!.balance as KnownBalance).amount;
}

Future<OverviewState> _overview(DeviceApp device) => device.service
    .watchOverview(
      OverviewQuery(
        asOf: device.clock.today(),
        reportingCurrency: thb,
        cashFlowFrom: _march1,
      ),
    )
    .firstWhere((s) => !s.pending);

/// A bank account whose specified 30,000 was confirmed on 1 March; a later
/// expense makes that amount out of date.
Future<AccountId> _staleSavings(DeviceApp device) async {
  final id = AccountId(device.service.newId());
  for (final payload in <CommandPayload>[
    CreateAccountPayload(
      accountId: id,
      name: 'Synthetic savings',
      typeCode: AccountType.bank.name,
      currencyCode: 'THB',
    ),
    OpeningPayload(
      accountId: id,
      amount: baht(100000),
      effectiveDate: on(_march1),
    ),
    ConfirmSelectionPayload(
      selectionId: device.service.newId(),
      accountId: id,
      effectiveDate: on(_march1),
      mode: SelectionMode.specified,
      specifiedAmount: baht(30000),
    ),
    EntryPayload(
      type: RoutineEntryType.expense,
      accountId: id,
      amount: baht(1000),
      effectiveDate: on(CalendarDate(2026, 3, 5)),
    ),
  ]) {
    expect(await submit(device, payload), isA<Committed>());
  }
  return id;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late DeviceApp device;

  setUp(() async {
    final support = await getApplicationSupportDirectory();
    root = Directory(p.join(support.path, 't032_story4'));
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

  testWidgets('a 128,000 total on a 125,000 fund (with its DCA) derives '
      '+3,000; full and partial sales; an uncertain same-day observation '
      'stays unresolved and a stale specified amount stays outside the '
      'subtotal, also after a cold relaunch', (tester) async {
    device.clock.today_ = CalendarDate(2026, 3, 31);
    await launch(tester, device);
    await tapWhenShown(tester, find.byKey(ShellKeys.primaryAction));
    await until(tester, () => has(find.byKey(OverviewKeys.wealth)));

    // Fixture (through the service): cash 40,000, fund 120,000 plus a
    // 5,000 DCA on 15 March (125,000), stocks 100,000 and the stale
    // savings choice.
    final cash = await seedAccount(
      device,
      'Synthetic cash',
      40000,
      date: _march1,
      type: AccountType.cash,
    );
    final fund = await seedAccount(
      device,
      'Synthetic fund',
      120000,
      date: _march1,
    );
    final stocks = await seedAccount(
      device,
      'Synthetic stocks',
      100000,
      date: _march1,
    );
    expect(
      await submit(
        device,
        TransferPayload(
          source: TrackedEndpoint(cash),
          destination: TrackedEndpoint(fund),
          sourceAmount: baht(5000),
          effectiveDate: on(CalendarDate(2026, 3, 15)),
        ),
      ),
      isA<Committed>(),
    );
    final savings = await _staleSavings(device);
    expect(await _balance(device, fund), baht(125000));
    await _wealth(tester, '359,000.00 THB');

    // 31 March: the fund statement says 128,000 in total (the DCA is
    // already in it): the app derives +3,000, not a deposit of 128,000.
    await tapWhenShown(tester, find.byKey(OverviewKeys.observation));
    await tapWhenShown(tester, find.byKey(ObservationKeys.account(fund)));
    await tapWhenShown(
      tester,
      find.byKey(ObservationKeys.kind(ObservationKind.valuation)),
    );
    await enterWhenShown(tester, ObservationKeys.target, '128,000');
    await until(
      tester,
      () => has(
        find.text(
          en.observationLedgerBalance('Mar 31, 2026', '125,000.00 THB'),
        ),
      ),
    );
    await tapWhenShown(tester, find.byKey(ObservationKeys.preview));
    await until(
      tester,
      () => has(find.text(en.observationDerived('3,000.00 THB'))),
    );
    await tapWhenShown(tester, find.byKey(ObservationKeys.confirm));
    await until(tester, () => !has(find.byType(ObservationScreen)));
    await _wealth(tester, '362,000.00 THB');
    final valuation = ((await device.service.queryHistory(
      HistoryFilter(types: const {EntryType.valuation}),
    )) as HistoryPage).entries.single;
    final observed = await device.service.readOperation(valuation.operationId);
    expect(observed!.adjustment!.target, baht(128000));
    expect(observed.adjustment!.delta, baht(3000));
    expect(await _balance(device, fund), baht(128000));
    // Cash is untouched: the target is not a deposit from anywhere.
    expect(await _balance(device, cash), baht(35000));

    // 1 April: the whole fund is sold for 130,000 with a 100 fee.
    device.clock.today_ = CalendarDate(2026, 4, 1);
    await tapWhenShown(tester, find.byKey(OverviewKeys.sale));
    await tapWhenShown(tester, find.byKey(SaleKeys.investment(fund)));
    await tapWhenShown(tester, find.byKey(SaleKeys.cash(cash)));
    await until(
      tester,
      () =>
          has(find.text(en.salePreSaleValue('Apr 1, 2026', '128,000.00 THB'))),
    );
    await enterWhenShown(tester, SaleKeys.gross, '130000');
    await enterWhenShown(tester, SaleKeys.fee, '100');
    await tapWhenShown(tester, find.byKey(SaleKeys.preview));
    await until(
      tester,
      () => has(
        find.text(
          en.previewBalance('Synthetic fund', '128,000.00 THB', '0.00 THB'),
        ),
      ),
    );
    await tapWhenShown(tester, find.byKey(SaleKeys.confirm));
    await until(tester, () => !has(find.byType(SaleScreen)));
    expect(await _balance(device, fund), Money.zero(thb));
    expect(await _balance(device, cash), baht(35000 + 129900));

    // A partial stocks sale needs the removed value: it stays a draft
    // until it is given.
    await tapWhenShown(tester, find.byKey(OverviewKeys.sale));
    await tapWhenShown(tester, find.byKey(SaleKeys.investment(stocks)));
    await tapWhenShown(tester, find.byKey(SaleKeys.cash(cash)));
    await tapWhenShown(tester, find.byKey(SaleKeys.kind(SaleKind.partial)));
    await enterWhenShown(tester, SaleKeys.gross, '22000');
    await enterWhenShown(tester, SaleKeys.fee, '100');
    await tapWhenShown(tester, find.byKey(SaleKeys.confirm));
    await until(
      tester,
      () => has(find.textContaining(en.issueMissingRemovedValue)),
    );
    expect(await _balance(device, stocks), baht(100000));
    expect((await device.service.readDrafts()).drafts, hasLength(1));
    await enterWhenShown(tester, SaleKeys.removed, '20000');
    await tapWhenShown(tester, find.byKey(SaleKeys.confirm));
    await until(tester, () => !has(find.byType(SaleScreen)));
    expect(await _balance(device, stocks), baht(80000));
    expect(await _balance(device, cash), baht(164900 + 21900));
    expect((await device.service.readDrafts()).drafts, isEmpty);

    // 2 April: a DCA into stocks, then a same-day statement whose order
    // against it is unknown: the observation stays an unresolved draft.
    device.clock.today_ = CalendarDate(2026, 4, 2);
    expect(
      await submit(
        device,
        TransferPayload(
          source: TrackedEndpoint(cash),
          destination: TrackedEndpoint(stocks),
          sourceAmount: baht(5000),
          effectiveDate: on(device.clock.today()),
        ),
      ),
      isA<Committed>(),
    );
    await tapWhenShown(tester, find.byKey(OverviewKeys.observation));
    await tapWhenShown(tester, find.byKey(ObservationKeys.account(stocks)));
    await tapWhenShown(
      tester,
      find.byKey(ObservationKeys.kind(ObservationKind.valuation)),
    );
    await enterWhenShown(tester, ObservationKeys.target, '90000');
    await tapWhenShown(tester, find.byKey(ObservationKeys.confirm));
    await until(tester, () => has(find.text(en.coverageHeading)));
    expect(find.textContaining(en.issueUnresolvedCoverage), findsWidgets);
    await back(tester);
    expect(await _balance(device, stocks), baht(85000));
    final unresolved = (await device.service.readDrafts()).drafts.single;
    expect(
      (unresolved.body as CommandDraftBody).payload,
      isA<ObservationPayload>(),
    );

    // Gains and value changes are not income; the only expenses are the
    // savings expense and the two sale fees.
    var state = await _overview(device);
    expect(state.view.cashFlow!.income, isEmpty);
    expect(state.view.cashFlow!.expense['THB'], baht(1200));

    // Offline cold relaunch.
    await backgroundAndStop(tester, device);
    await launch(tester, device);
    await _wealth(tester, '365,800.00 THB');

    // The stale savings choice stays outside the current subtotal:
    // 181,800 cash + 85,000 stocks, not the out-of-date 30,000.
    await until(
      tester,
      () => has(inCard(OverviewKeys.selected, '266,800.00 THB')),
    );
    expect(
      inCard(OverviewKeys.selected, en.selectedIncomplete),
      findsOneWidget,
    );
    state = await _overview(device);
    expect(state.view.aggregate.selectedKnownSubtotal['THB'], baht(266800));
    expect(state.view.aggregate.selectionComplete, isFalse);
    expect(state.view.cashFlow!.income, isEmpty);
    final view = await device.service.readLedgerView(
      asOf: device.clock.today(),
    );
    expect(view.account(savings)!.selectionValue, isA<StaleSpecified>());
    expect(
      (await device.service.readOperation(valuation.operationId))!
          .adjustment!
          .delta,
      baht(3000),
    );

    await tapWhenShown(tester, find.byKey(OverviewKeys.review));
    await until(
      tester,
      () => has(find.byKey(SelectionReviewKeys.row(savings))),
    );
    expect(find.text(en.reviewStaleNotCounted), findsOneWidget);
    await back(tester);

    // The unresolved observation is still a draft and still asks.
    expect((await device.service.readDrafts()).drafts.single.id, unresolved.id);
    await tapWhenShown(tester, find.byKey(OverviewKeys.drafts));
    await tapWhenShown(tester, find.byKey(TemplatesKeys.resume(unresolved.id)));
    await until(tester, () => has(find.byType(ObservationScreen)));
    await tapWhenShown(tester, find.byKey(ObservationKeys.preview));
    await until(tester, () => has(find.text(en.coverageHeading)));
    expect(find.textContaining(en.issueUnresolvedCoverage), findsWidgets);
    await back(tester);
    await back(tester);
    expect(await _balance(device, stocks), baht(85000));
    expect((await device.service.readDrafts()).drafts, hasLength(1));

    // 3 April: a 1,000 DCA into stocks and a full sale the same day. The
    // DCA is marked as after the sale, so the pre-sale value is 85,000 and
    // the DCA stays in the account.
    device.clock.today_ = CalendarDate(2026, 4, 3);
    expect(
      await submit(
        device,
        TransferPayload(
          source: TrackedEndpoint(cash),
          destination: TrackedEndpoint(stocks),
          sourceAmount: baht(1000),
          effectiveDate: on(device.clock.today()),
        ),
      ),
      isA<Committed>(),
    );
    final lateDca = ((await device.service.queryHistory(
      HistoryFilter(
        types: const {EntryType.transfer},
        from: device.clock.today(),
      ),
    )) as HistoryPage).entries.single.operationId;
    await tapWhenShown(tester, find.byKey(OverviewKeys.sale));
    await tapWhenShown(tester, find.byKey(SaleKeys.investment(stocks)));
    await tapWhenShown(tester, find.byKey(SaleKeys.cash(cash)));
    await tapWhenShown(tester, find.byKey(CoverageChooser.excludeKey(lateDca)));
    await until(
      tester,
      () => has(find.text(en.salePreSaleValue('Apr 3, 2026', '85,000.00 THB'))),
    );
    await enterWhenShown(tester, SaleKeys.gross, '86000');
    await tapWhenShown(tester, find.byKey(SaleKeys.preview));
    await tapWhenShown(tester, find.byKey(SaleKeys.confirm));
    await until(tester, () => !has(find.byType(SaleScreen)));
    expect(await _balance(device, stocks), baht(1000));
    expect(await _balance(device, cash), baht(181800 - 1000 + 86000));
    state = await _overview(device);
    expect(state.view.cashFlow!.income, isEmpty);
    await backgroundAndStop(tester, device);
  });
}
