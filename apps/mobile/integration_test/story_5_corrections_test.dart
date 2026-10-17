// T034: Story 5 verified independently on a device. Historical records are
// seeded through the service (test fixture); the backdated correction, the
// void, the covered-transfer correction, the selection revision, the
// ownership change and the archive are driven through the app screens over
// a real encrypted dataset in app-private storage with platform secure
// storage, offline, including a device time-zone change and a cold
// relaunch. Synthetic data only.
//
// Run: flutter test integration_test/story_5_corrections_test.dart -d <device>
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/ledger/presentation/audit_screen.dart';
import 'package:mobile/features/ledger/presentation/correction_screen.dart';
import 'package:mobile/features/ledger/presentation/entry_screen.dart';
import 'package:mobile/features/ledger/presentation/history_screen.dart';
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

CalendarDate _april(int day) => CalendarDate(2026, 4, day);

Future<void> _wealth(WidgetTester tester, String amount) =>
    until(tester, () => has(inCard(OverviewKeys.wealth, amount)));

Future<Money> _balance(DeviceApp device, AccountId id) async {
  final view = await device.service.readLedgerView(asOf: device.clock.today());
  return (view.account(id)!.balance as KnownBalance).amount;
}

Future<List<OperationRevision>> _history(
  DeviceApp device,
  Set<EntryType> types, {
  bool includeVoided = false,
}) async => ((await device.service.queryHistory(
  HistoryFilter(types: types, includeVoided: includeVoided),
)) as HistoryPage).entries;

Future<void> _pickDay(WidgetTester tester, String label, String day) async {
  final tile = find.ancestor(
    of: find.text(label),
    matching: find.byType(ListTile),
  );
  await tapWhenShown(tester, tile.first);
  await tapWhenShown(tester, find.text(day));
  await tapWhenShown(tester, find.text('OK'));
  await until(tester, () => !has(find.text('OK')));
}

/// From the history, opens a record's details and then its correction or
/// void screen.
Future<void> _openFromHistory(
  WidgetTester tester,
  OperationId id,
  Key action,
) async {
  await tapWhenShown(tester, find.byKey(HistoryKeys.details(id)));
  await tapWhenShown(tester, find.byKey(action));
  await until(tester, () => has(find.byType(CorrectionScreen)));
}

Future<void> _previewAndConfirm(WidgetTester tester) async {
  await tapWhenShown(tester, find.byKey(CorrectionKeys.preview));
  await tapWhenShown(tester, find.byKey(CorrectionKeys.confirm));
  await until(tester, () => !has(find.byType(CorrectionScreen)));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late DeviceApp device;

  setUp(() async {
    final support = await getApplicationSupportDirectory();
    root = Directory(p.join(support.path, 't034_story5'));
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

  testWidgets('backdate and void expenses, correct a covered transfer, '
      'revise a selection and ownership, inspect originals, change time '
      'zone and archive; all kept after an offline relaunch', (tester) async {
    device.clock.today_ = _april(30);
    await launch(tester, device);
    await tapWhenShown(tester, find.byKey(ShellKeys.primaryAction));
    await until(tester, () => has(find.byKey(OverviewKeys.wealth)));

    // Fixture (through the service), all in April so the history shows it.
    final cash = await seedAccount(
      device,
      'Synthetic cash',
      40000,
      date: _april(1),
      type: AccountType.cash,
    );
    final fund = await seedAccount(
      device,
      'Synthetic fund',
      100000,
      date: _april(1),
    );
    final wallet = await seedAccount(
      device,
      'Synthetic wallet',
      5000,
      date: _april(1),
      type: AccountType.eWallet,
    );
    final savings = AccountId(device.service.newId());
    for (final payload in <CommandPayload>[
      CreateAccountPayload(
        accountId: savings,
        name: 'Synthetic savings',
        typeCode: AccountType.bank.name,
        currencyCode: 'THB',
      ),
      OpeningPayload(
        accountId: savings,
        amount: baht(100000),
        effectiveDate: on(_april(1)),
      ),
      ConfirmSelectionPayload(
        selectionId: device.service.newId(),
        accountId: savings,
        effectiveDate: on(_april(1)),
        mode: SelectionMode.specified,
        specifiedAmount: baht(30000),
      ),
      TransferPayload(
        source: TrackedEndpoint(cash),
        destination: TrackedEndpoint(fund),
        sourceAmount: baht(10000),
        effectiveDate: on(_april(10)),
      ),
      ObservationPayload(
        accountId: fund,
        target: baht(115000),
        kind: ObservationKind.valuation,
        effectiveDate: on(_april(20)),
      ),
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: cash,
        amount: baht(200),
        effectiveDate: on(_april(20)),
        note: 'Synthetic lunch',
      ),
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: cash,
        amount: baht(500),
        effectiveDate: on(_april(22)),
        note: 'Synthetic duplicate',
      ),
    ]) {
      expect(await submit(device, payload), isA<Committed>());
    }
    final expenses = await _history(device, {EntryType.expense});
    final lunch = expenses.singleWhere((e) => e.note == 'Synthetic lunch');
    final duplicate = expenses.singleWhere(
      (e) => e.note == 'Synthetic duplicate',
    );
    final transfer = (await _history(device, {EntryType.transfer})).single;
    final valuation = (await _history(device, {EntryType.valuation})).single;
    expect(
      (await device.service.readOperation(valuation.operationId))!
          .adjustment!
          .delta,
      baht(5000),
    );
    // 29,300 cash + 115,000 fund + 5,000 wallet + 100,000 savings.
    await _wealth(tester, '249,300.00 THB');

    // Backdate the lunch to 5 April and correct it to 250, with a reason.
    await tapWhenShown(tester, find.byKey(OverviewKeys.history));
    await _openFromHistory(tester, lunch.operationId, AuditKeys.correct);
    await enterWhenShown(tester, CorrectionKeys.amount, '250');
    await _pickDay(tester, en.entryDateLabel, '5');
    await enterWhenShown(tester, CorrectionKeys.reason, 'Receipt said 250');
    await tapWhenShown(tester, find.byKey(CorrectionKeys.preview));
    await until(
      tester,
      () => has(
        find.text(en.previewAffectedFrom('Synthetic cash', 'Apr 5, 2026')),
      ),
    );
    await tapWhenShown(tester, find.byKey(CorrectionKeys.confirm));
    await until(tester, () => !has(find.byType(CorrectionScreen)));
    // The details show both versions; the original is unchanged.
    await until(tester, () => has(find.text(en.auditVersionCorrection('2'))));
    expect(find.text(en.auditVersionOriginal('1')), findsOneWidget);
    expect(find.text(en.auditReason('Receipt said 250')), findsOneWidget);
    await back(tester);

    // Void the duplicate.
    await _openFromHistory(tester, duplicate.operationId, AuditKeys.voidRecord);
    expect(find.text(en.voidExplanation), findsOneWidget);
    await enterWhenShown(tester, CorrectionKeys.reason, 'Entered twice');
    await _previewAndConfirm(tester);
    await until(tester, () => has(find.text(en.auditVoidedState)));
    await back(tester);

    // Correct the covered transfer to 8,000: the 115,000 total stays and
    // its derived adjustment becomes 7,000.
    await _openFromHistory(tester, transfer.operationId, AuditKeys.correct);
    await enterWhenShown(tester, CorrectionKeys.amount, '8000');
    await enterWhenShown(tester, CorrectionKeys.reason, 'Only 8,000 went in');
    await tapWhenShown(tester, find.byKey(CorrectionKeys.preview));
    await until(
      tester,
      () => has(
        find.text(
          en.previewAdjustment(
            '5,000.00 THB',
            '7,000.00 THB',
            '115,000.00 THB',
          ),
        ),
      ),
    );
    await tapWhenShown(tester, find.byKey(CorrectionKeys.confirm));
    await until(tester, () => !has(find.byType(CorrectionScreen)));
    await back(tester);
    await tapWhenShown(
      tester,
      find.byKey(HistoryKeys.details(valuation.operationId)),
    );
    await until(
      tester,
      () => has(find.text(en.auditAdjustment('7,000.00 THB'))),
    );
    expect(find.text(en.auditTarget('115,000.00 THB')), findsWidgets);
    await back(tester);
    await back(tester);

    // Ownership of the savings account changes to 60,000 (dated today),
    // then the counted amount is revised to 20,000 with a reason.
    await tapWhenShown(tester, find.byKey(OverviewKeys.manageAccounts));
    await tapWhenShown(tester, find.byKey(SetupKeys.details(savings)));
    await enterWhenShown(tester, AuditKeys.ownershipAmount, '60,000');
    await enterWhenShown(
      tester,
      AuditKeys.ownershipReason,
      'Shared with partner',
    );
    await tapWhenShown(tester, find.byKey(AuditKeys.ownershipPreview));
    await tapWhenShown(tester, find.byKey(AuditKeys.ownershipSave));
    await until(tester, () => has(find.text(en.ownershipSaved)));
    await tapWhenShown(tester, find.byKey(AuditKeys.editSelection));
    await tapWhenShown(
      tester,
      find.byKey(SelectionEditorKeys.mode(SelectionMode.specified)),
    );
    await enterWhenShown(tester, SelectionEditorKeys.specified, '20,000');
    await enterWhenShown(
      tester,
      SelectionEditorKeys.rationale,
      'After the ownership change',
    );
    await tapWhenShown(tester, find.byKey(SelectionEditorKeys.save));
    await until(tester, () => !has(find.byType(SelectionEditorScreen)));
    await back(tester);

    // Archive the wallet: hidden from new entries, its 5,000 still counts.
    await tapWhenShown(tester, find.byKey(SetupKeys.details(wallet)));
    await tapWhenShown(tester, find.byKey(AuditKeys.archive));
    await enterWhenShown(tester, AuditKeys.archiveReason, 'No longer used');
    await tapWhenShown(tester, find.byKey(AuditKeys.archiveConfirm));
    await until(tester, () => has(find.text(en.accountArchivedState)));
    await back(tester);
    await back(tester);
    // 31,750 cash + 115,000 fund + 5,000 wallet + 60,000 savings.
    await _wealth(tester, '211,750.00 THB');

    // The device time zone changes: recorded dates are not rewritten.
    device.clock.timeZone = 'Europe/London';
    await tapWhenShown(tester, find.byKey(OverviewKeys.newEntry));
    await until(tester, () => has(find.byKey(EntryKeys.post)));
    expect(find.byKey(EntryKeys.account(wallet)), findsNothing);
    await tapWhenShown(tester, find.byKey(EntryKeys.account(cash)));
    await enterWhenShown(tester, EntryKeys.amount, '50');
    await tapWhenShown(tester, find.byKey(EntryKeys.post));
    await until(tester, () => !has(find.byType(EntryScreen)));
    await _wealth(tester, '211,700.00 THB');

    // Offline cold relaunch.
    await backgroundAndStop(tester, device);
    await launch(tester, device);
    await _wealth(tester, '211,700.00 THB');

    // Effective dates and zones are preserved; history counts each record
    // once (the corrected lunch once, the void not at all).
    final lunchAfter = (await device.service.readOperation(lunch.operationId))!;
    expect(lunchAfter.active.effectiveDate.date, _april(5));
    expect(lunchAfter.active.effectiveDate.timeZoneId, 'Asia/Bangkok');
    expect(lunchAfter.history, hasLength(2));
    expect(lunchAfter.history.first.effectiveDate.date, _april(20));
    expect(lunchAfter.history.first.movements.single.amount, baht(-200));
    final active = await _history(device, {EntryType.expense});
    expect(
      active.map((e) => e.movements.single.amount).toList()..sort(),
      [baht(-250), baht(-50)]..sort(),
    );
    expect(
      active
          .singleWhere((e) => e.movements.single.amount == baht(-50))
          .effectiveDate
          .timeZoneId,
      'Europe/London',
    );
    final withVoided = await _history(device, {
      EntryType.expense,
    }, includeVoided: true);
    expect(withVoided, hasLength(3));
    expect(await _balance(device, cash), baht(31700));
    expect(await _balance(device, fund), baht(115000));
    expect(await _balance(device, savings), baht(60000));
    expect(await _balance(device, wallet), baht(5000));
    expect(
      (await device.service.readOperation(valuation.operationId))!
          .adjustment!
          .delta,
      baht(7000),
    );
    final walletHistory = await device.service.readAccountHistory(wallet);
    expect(walletHistory.last.account.archived, isTrue);
    expect(walletHistory.last.reason, 'No longer used');
    final view = await device.service.readLedgerView(
      asOf: device.clock.today(),
    );
    final counted = view.account(savings)!.selectionValue as SelectedAmount;
    expect(counted.amount, baht(20000));

    // The history screen shows the corrected date in the shown range.
    await tapWhenShown(tester, find.byKey(OverviewKeys.history));
    await until(
      tester,
      () => has(find.byKey(HistoryKeys.entry(lunch.operationId))),
    );
    expect(
      find.descendant(
        of: find.byKey(HistoryKeys.entry(lunch.operationId)),
        matching: find.text(
          en.historyEntryTitle(en.entryTypeExpense, 'Apr 5, 2026'),
        ),
      ),
      findsOneWidget,
    );
    expect(find.byKey(HistoryKeys.entry(duplicate.operationId)), findsNothing);
    await back(tester);
    await backgroundAndStop(tester, device);
  });
}
