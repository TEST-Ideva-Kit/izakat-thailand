// T030: Story 3 verified independently on a device. Balances are seeded
// through the service (test fixture); transfers, the incomplete-transfer
// link and exchange rates are driven through the app screens over a real
// encrypted dataset in app-private storage with platform secure storage,
// offline, including a cold relaunch. A correction and a void go through
// the service (Story 5 owns their screens). Synthetic data only.
//
// Run: flutter test integration_test/story_3_transfers_test.dart -d <device>
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/ledger/presentation/fx_editor.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/shell_screens.dart';
import 'package:mobile/features/ledger/presentation/transfer_screen.dart';
import 'package:mobile/features/ledger/presentation/untracked_transfer_review.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/presentation_harness.dart';
import 'support/device_app.dart';

final CalendarDate _march1 = CalendarDate(2026, 3, 1);

/// Fills and confirms the transfer screen. [destination] null is an
/// untracked account named [untrackedLabel].
Future<void> _transfer(
  WidgetTester tester, {
  required AccountId source,
  AccountId? destination,
  String? untrackedLabel,
  required String amount,
  String? received,
  String? fee,
}) async {
  await tapWhenShown(tester, find.byKey(OverviewKeys.transfer));
  await tapWhenShown(tester, find.byKey(TransferKeys.source(source)));
  if (destination != null) {
    await tapWhenShown(
      tester,
      find.byKey(TransferKeys.destination(destination)),
    );
  } else {
    await tapWhenShown(tester, find.byKey(TransferKeys.destinationUntracked));
    await enterWhenShown(tester, TransferKeys.untrackedLabel, untrackedLabel!);
  }
  await enterWhenShown(tester, TransferKeys.sourceAmount, amount);
  if (received != null) {
    await enterWhenShown(tester, TransferKeys.destinationAmount, received);
  }
  if (fee != null) await enterWhenShown(tester, TransferKeys.fee, fee);
  await tapWhenShown(tester, find.byKey(TransferKeys.preview));
  await tapWhenShown(tester, find.byKey(TransferKeys.confirm));
  await until(tester, () => !has(find.byType(TransferScreen)));
}

Future<Money> _balance(DeviceApp device, AccountId id) async =>
    ((await device.service.readLedgerView(asOf: device.clock.today()))
                .account(id)!
                .balance
            as KnownBalance)
        .amount;

Future<List<OperationRevision>> _transfers(DeviceApp device) async =>
    ((await device.service.queryHistory(
      HistoryFilter(types: const {EntryType.transfer}),
    )) as HistoryPage).entries;

Future<void> _wealth(WidgetTester tester, String amount) =>
    until(tester, () => has(inCard(OverviewKeys.wealth, amount)));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late DeviceApp device;

  setUp(() async {
    final support = await getApplicationSupportDirectory();
    root = Directory(p.join(support.path, 't030_story3'));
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

  testWidgets('DCA 5,000 gives 335,000/125,000 and 469,000; with a 50 fee '
      '334,950 and 468,950; cross-currency and untracked fixtures; a '
      'correction and a void stay atomic; all survive a cold relaunch', (
    tester,
  ) async {
    await launch(tester, device);
    await tapWhenShown(tester, find.byKey(ShellKeys.primaryAction));
    await until(tester, () => has(find.byKey(OverviewKeys.wealth)));

    final cash = await seedAccount(
      device,
      'Synthetic cash',
      340000,
      date: _march1,
      type: AccountType.cash,
    );
    final fund = await seedAccount(
      device,
      'Synthetic fund',
      120000,
      date: _march1,
    );
    await seedAccount(device, 'Synthetic stocks', 9000, date: _march1);
    await _wealth(tester, '469,000.00 THB');

    // DCA without a fee: principal moves, total unchanged.
    await _transfer(tester, source: cash, destination: fund, amount: '5000');
    await _wealth(tester, '469,000.00 THB');
    expect(await _balance(device, cash), baht(335000));
    expect(await _balance(device, fund), baht(125000));

    // Correcting it to include a 50 fee keeps one operation with both legs
    // and the fee together.
    final dca = (await _transfers(device)).single;
    final corrected = await submit(
      device,
      ReviseOperationPayload(
        operationId: dca.operationId,
        baseRevision: dca.revision,
        reason: 'Synthetic fee was missed',
        replacement: TransferPayload(
          source: TrackedEndpoint(cash),
          destination: TrackedEndpoint(fund),
          sourceAmount: baht(5000),
          effectiveDate: dca.effectiveDate,
          fee: baht(50),
          feeAccountId: cash,
        ),
      ),
    );
    expect(corrected, isA<Committed>());
    await _wealth(tester, '468,950.00 THB');
    expect(await _balance(device, cash), baht(334950));
    expect(await _balance(device, fund), baht(125000));
    expect(await _transfers(device), hasLength(1));

    // Voiding it reverts both legs and the fee at once.
    final current = (await _transfers(device)).single;
    expect(
      await submit(
        device,
        VoidOperationPayload(
          operationId: current.operationId,
          baseRevision: current.revision,
          reason: 'Synthetic duplicate entry',
        ),
      ),
      isA<Committed>(),
    );
    await _wealth(tester, '469,000.00 THB');
    expect(await _balance(device, cash), baht(340000));
    expect(await _balance(device, fund), baht(120000));

    // The DCA with its 50 fee through the screen.
    await _transfer(
      tester,
      source: cash,
      destination: fund,
      amount: '5000',
      fee: '50',
    );
    await _wealth(tester, '468,950.00 THB');
    expect(await _balance(device, cash), baht(334950));
    expect(await _balance(device, fund), baht(125000));

    // Cross-currency: 3,500 THB out, 100 USD in, 10 THB fee.
    final wallet = AccountId(device.service.newId());
    expect(
      await submit(
        device,
        CreateAccountPayload(
          accountId: wallet,
          name: 'Synthetic dollar wallet',
          typeCode: AccountType.eWallet.name,
          currencyCode: 'USD',
        ),
      ),
      isA<Committed>(),
    );
    expect(
      await submit(
        device,
        OpeningPayload(
          accountId: wallet,
          amount: Money(usd, minorUnits: 0),
          effectiveDate: on(_march1),
        ),
      ),
      isA<Committed>(),
    );
    await _transfer(
      tester,
      source: cash,
      destination: wallet,
      amount: '3500',
      received: '100',
      fee: '10',
    );
    await until(tester, () => has(inCard(OverviewKeys.wealth, '100.00 USD')));
    expect(await _balance(device, cash), baht(331440));
    expect(await _balance(device, wallet), Money(usd, minorUnits: 10000));
    // The transfer's own implied rate completes today's THB total.
    await until(
      tester,
      () => has(
        find.descendant(
          of: find.byKey(OverviewKeys.wealth),
          matching: find.textContaining('468,940.00 THB'),
        ),
      ),
    );

    // A different manual rate for the same pair and date cannot override
    // the transfer's own rate: it is flagged for review instead.
    await tapWhenShown(tester, find.byKey(OverviewKeys.fx));
    await tapWhenShown(tester, find.byKey(FxKeys.base('USD')));
    await tapWhenShown(tester, find.byKey(FxKeys.quote('THB')));
    await enterWhenShown(tester, FxKeys.rate, '35.5');
    await enterWhenShown(tester, FxKeys.source, 'Synthetic bank board');
    await tapWhenShown(tester, find.byKey(FxKeys.save));
    await until(tester, () => has(find.textContaining(en.issueConflictingFx)));
    await back(tester);

    // Untracked endpoint: wealth incomplete until the same transfer links.
    await _transfer(
      tester,
      source: cash,
      untrackedLabel: 'Synthetic old bank',
      amount: '2000',
    );
    await until(
      tester,
      () => has(
        find.descendant(
          of: find.byKey(OverviewKeys.wealth),
          matching: find.text(en.wealthIncomplete),
        ),
      ),
    );
    device.clock.today_ = CalendarDate(2026, 4, 2);
    final oldBank = AccountId(device.service.newId());
    expect(
      await submit(
        device,
        CreateAccountPayload(
          accountId: oldBank,
          name: 'Synthetic old bank',
          typeCode: AccountType.bank.name,
          currencyCode: 'THB',
        ),
      ),
      isA<Committed>(),
    );
    expect(
      await submit(
        device,
        OpeningPayload(
          accountId: oldBank,
          amount: baht(7000),
          effectiveDate: on(CalendarDate(2026, 4, 2)),
        ),
      ),
      isA<Committed>(),
    );
    final untracked = (await _transfers(device))
        .singleWhere((t) => !t.transfer!.isComplete);
    final id = untracked.operationId;
    await tapWhenShown(tester, find.byKey(OverviewKeys.untracked));
    await tapWhenShown(tester, find.byKey(UntrackedKeys.account(id, oldBank)));
    await enterWhenShown(tester, UntrackedKeys.reason(id), 'My old account');
    // The preview asks whether the later opening already includes it.
    await tapWhenShown(tester, find.byKey(UntrackedKeys.preview(id)));
    await tapWhenShown(tester, find.byKey(UntrackedKeys.rebase(id)));
    await tapWhenShown(tester, find.byKey(UntrackedKeys.preview(id)));
    await tapWhenShown(tester, find.byKey(UntrackedKeys.link(id)));
    await until(tester, () => has(find.text(en.untrackedEmpty)));
    await back(tester);
    // The opening already included the 2,000: nothing counted twice.
    expect(await _balance(device, oldBank), baht(7000));
    expect(await _balance(device, cash), baht(329440));

    Future<void> checkAll() async {
      expect(await _balance(device, cash), baht(329440));
      expect(await _balance(device, fund), baht(125000));
      expect(await _balance(device, wallet), Money(usd, minorUnits: 10000));
      expect(await _balance(device, oldBank), baht(7000));
      final transfers = await _transfers(device);
      expect(transfers, hasLength(3)); // DCA, cross-currency, linked
      expect(transfers.every((t) => t.transfer!.isComplete), isTrue);
      final fees = [for (final t in transfers) ?t.transfer!.fee];
      expect(fees, unorderedEquals([baht(50), baht(10)]));
    }

    await checkAll();

    // Offline cold relaunch.
    await backgroundAndStop(tester, device);
    await launch(tester, device);
    await until(tester, () => has(find.byKey(OverviewKeys.wealth)));
    await checkAll();
    await backgroundAndStop(tester, device);
  });
}
