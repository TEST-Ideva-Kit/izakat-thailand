// T028: Story 2 verified independently on a device. Story 1 accounts are
// seeded through the service (test fixture); entries, refunds, history
// filters and drafts are driven through the app screens over a real
// encrypted dataset in app-private storage with platform secure storage,
// offline, including a cold relaunch. Synthetic data only.
//
// Run: flutter test integration_test/story_2_entries_test.dart -d <device>
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/templates.dart';
import 'package:mobile/features/ledger/presentation/entry_screen.dart';
import 'package:mobile/features/ledger/presentation/history_screen.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/refund_editor.dart';
import 'package:mobile/features/ledger/presentation/shell_screens.dart';
import 'package:mobile/features/ledger/presentation/templates_screen.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/presentation_harness.dart';
import 'support/device_app.dart';

final CalendarDate _march1 = CalendarDate(2026, 3, 1);

Future<void> _post(
  WidgetTester tester, {
  required RoutineEntryType type,
  required AccountId account,
  required String amount,
  String? note,
}) async {
  await tapWhenShown(tester, find.byKey(OverviewKeys.newEntry));
  await tapWhenShown(tester, find.byKey(EntryKeys.type(type)));
  await tapWhenShown(tester, find.byKey(EntryKeys.account(account)));
  await enterWhenShown(tester, EntryKeys.amount, amount);
  if (note != null) await enterWhenShown(tester, EntryKeys.note, note);
  await tapWhenShown(tester, find.byKey(EntryKeys.post));
  await until(tester, () => !has(find.byType(EntryScreen)));
}

Future<void> _wealth(WidgetTester tester, String amount) =>
    until(tester, () => has(inCard(OverviewKeys.wealth, amount)));

int _historyCards() => find
    .byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('history-entry-'),
    )
    .evaluate()
    .length;

Future<List<OperationRevision>> _expenses(DeviceApp device) async =>
    ((await device.service.queryHistory(
      HistoryFilter(types: const {EntryType.expense}),
    )) as HistoryPage).entries;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late DeviceApp device;

  setUp(() async {
    final support = await getApplicationSupportDirectory();
    root = Directory(p.join(support.path, 't028_story2'));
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

  testWidgets('bonus 300,000 then expense 200 give 469,000 then 468,800; '
      'a 200 refund of 1,000 nets 800; filters, templates, a retried '
      'command and two identical purchases; all survive a cold relaunch', (
    tester,
  ) async {
    await launch(tester, device);
    await tapWhenShown(tester, find.byKey(ShellKeys.primaryAction));
    await until(tester, () => has(find.byKey(OverviewKeys.wealth)));

    // Story 1 accounts (fixture, through the service).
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
    await seedAccount(device, 'Synthetic stocks', 9000, date: _march1);
    await _wealth(tester, '169,000.00 THB');

    // Entries through the quick-entry screen.
    await _post(
      tester,
      type: RoutineEntryType.income,
      account: cash,
      amount: '300,000',
    );
    await _wealth(tester, '469,000.00 THB');
    await _post(
      tester,
      type: RoutineEntryType.expense,
      account: cash,
      amount: '200',
    );
    await _wealth(tester, '468,800.00 THB');
    await _post(
      tester,
      type: RoutineEntryType.expense,
      account: cash,
      amount: '1000',
    );
    await _wealth(tester, '467,800.00 THB');

    // A 200 refund linked to the 1,000 expense, from history.
    final bigExpense = (await _expenses(device))
        .singleWhere((e) => e.movements.single.amount == baht(-1000));
    await tapWhenShown(tester, find.byKey(OverviewKeys.history));
    await tapWhenShown(
      tester,
      find.byKey(HistoryKeys.offset(bigExpense.operationId)),
    );
    await until(
      tester,
      () => has(find.text(en.refundRemaining('1,000.00 THB'))),
    );
    await enterWhenShown(tester, RefundKeys.amount, '200');
    await tapWhenShown(tester, find.byKey(RefundKeys.post));
    await until(tester, () => !has(find.byType(RefundEditorScreen)));
    final original = await device.service.readOperation(bigExpense.operationId);
    expect(original!.remainingReversible, baht(800));
    await until(
      tester,
      () => has(
        find.descendant(
          of: find.byKey(HistoryKeys.summary),
          matching: find.text(
            en.cashFlowLine(en.cashFlowRefunds, '200.00 THB'),
          ),
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(HistoryKeys.summary),
        matching: find.text(
          en.cashFlowLine(en.cashFlowNetExpense, '1,000.00 THB'),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(HistoryKeys.summary),
        matching: find.text(
          en.cashFlowLine(en.cashFlowIncome, '300,000.00 THB'),
        ),
      ),
      findsOneWidget,
    );

    // Filters.
    await tapWhenShown(
      tester,
      find.byKey(HistoryKeys.typeFilter(EntryType.expense)),
    );
    await until(tester, () => _historyCards() == 2);
    await tapWhenShown(tester, find.byKey(HistoryKeys.clear));
    // This month: the fund has no entries (its opening is in March); cash
    // has the bonus, both expenses and the refund.
    await tapWhenShown(tester, find.byKey(HistoryKeys.accountFilter(fund)));
    await until(tester, () => has(find.text(en.historyEmpty)));
    await tapWhenShown(tester, find.byKey(HistoryKeys.accountFilter(fund)));
    await tapWhenShown(tester, find.byKey(HistoryKeys.accountFilter(cash)));
    await until(tester, () => _historyCards() == 4);
    await back(tester);
    await _wealth(tester, '468,000.00 THB');

    // A template prefills drafts only; balances and revision stay.
    final revisionBefore = await device.service.currentRevision();
    expect(
      await device.service.saveTemplate(
        (validateTemplate(
          id: 'tpl_salary',
          name: 'Synthetic salary',
          type: RoutineEntryType.income,
          accountId: cash,
          amount: baht(50000),
          recurrence: MonthlyRecurrence(
            dayOfMonth: 25,
            startsOn: CalendarDate(2026, 2, 25),
          ),
        ) as Valid<EntryTemplate>).value,
      ),
      LocalWriteResult.saved,
    );
    await tapWhenShown(tester, find.byKey(OverviewKeys.drafts));
    await tapWhenShown(
      tester,
      find.byKey(TemplatesKeys.createDraft('tpl_salary@2026-02-25')),
    );
    await tapWhenShown(
      tester,
      find.byKey(TemplatesKeys.dismiss('tpl_salary@2026-03-25')),
    );
    await until(tester, () => has(find.text(en.dueEmpty)));
    await back(tester);
    expect(await device.service.currentRevision(), revisionBefore);
    await _wealth(tester, '468,000.00 THB');

    // An entry interrupted by backgrounding (the dataset closes behind the
    // privacy cover) is saved first and reopens on resume; posting it uses
    // the draft's stable command ID, and a retry of that command is not
    // applied again.
    await tapWhenShown(tester, find.byKey(OverviewKeys.newEntry));
    await tapWhenShown(
      tester,
      find.byKey(EntryKeys.type(RoutineEntryType.expense)),
    );
    await tapWhenShown(tester, find.byKey(EntryKeys.account(cash)));
    await enterWhenShown(tester, EntryKeys.amount, '50');
    await enterWhenShown(tester, EntryKeys.note, 'Synthetic retried purchase');
    await backgroundAndResume(tester, device);
    await until(tester, () => has(find.text('Synthetic retried purchase')));
    expect(find.byType(EntryScreen), findsOneWidget);
    final interrupted = (await device.service.readDrafts()).drafts.singleWhere(
      (d) =>
          d.body is EntryDraftBody &&
          (d.body as EntryDraftBody).draft.note == 'Synthetic retried purchase',
    );
    await tapWhenShown(tester, find.byKey(EntryKeys.post));
    await until(tester, () => !has(find.byType(EntryScreen)));
    final retried = (await _expenses(device))
        .singleWhere((e) => e.commandId == interrupted.commandId);
    expect(retried.movements.single.amount, baht(-50));
    expect(
      await device.service.submit(
        LedgerCommand(
          id: interrupted.commandId,
          expectedRevision: await device.service.currentRevision(),
          payload: EntryPayload(
            type: RoutineEntryType.expense,
            accountId: cash,
            amount: baht(50),
            effectiveDate: retried.effectiveDate,
            note: 'Synthetic retried purchase',
          ),
        ),
      ),
      isA<AlreadyCommitted>(),
    );

    // Two intentional identical purchases, each from its own entry screen,
    // both stay.
    for (var i = 0; i < 2; i++) {
      await _post(
        tester,
        type: RoutineEntryType.expense,
        account: cash,
        amount: '99',
        note: 'Synthetic identical purchase',
      );
    }
    final expenses = await _expenses(device);
    expect(
      expenses.where((e) => e.movements.single.amount == baht(-50)),
      hasLength(1),
    );
    expect(
      expenses.where((e) => e.movements.single.amount == baht(-99)),
      hasLength(2),
    );
    await _wealth(tester, '467,752.00 THB');

    // An unfinished entry is kept as an encrypted draft.
    await tapWhenShown(tester, find.byKey(OverviewKeys.newEntry));
    await tapWhenShown(tester, find.byKey(EntryKeys.account(cash)));
    await enterWhenShown(tester, EntryKeys.amount, '42');
    await tapWhenShown(tester, find.byKey(EntryKeys.keepDraft));
    await until(tester, () => !has(find.byType(EntryScreen)));

    // Offline cold relaunch.
    await backgroundAndStop(tester, device);
    await launch(tester, device);
    await _wealth(tester, '467,752.00 THB');
    final drafts = (await device.service.readDrafts()).drafts;
    expect(drafts, hasLength(2));
    final kept = drafts.singleWhere(
      (d) => (d.body as EntryDraftBody).draft.templateId == null,
    );
    expect(
      (drafts.singleWhere((d) => d != kept).body as EntryDraftBody)
          .draft
          .amount,
      baht(50000),
    );

    // Resume the kept draft and post it.
    await tapWhenShown(tester, find.byKey(OverviewKeys.drafts));
    await tapWhenShown(tester, find.byKey(TemplatesKeys.resume(kept.id)));
    await until(tester, () => has(find.text('42.00')));
    await tapWhenShown(tester, find.byKey(EntryKeys.post));
    await until(tester, () => !has(find.byType(EntryScreen)));
    await back(tester);
    await _wealth(tester, '467,710.00 THB');
    final posted = (await _expenses(device))
        .singleWhere((e) => e.commandId == kept.commandId);
    expect(posted.movements.single.amount, Money(thb, minorUnits: -4200));
    await backgroundAndStop(tester, device);
  });
}
