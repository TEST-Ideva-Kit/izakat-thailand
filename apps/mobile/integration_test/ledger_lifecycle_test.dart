// T035: one offline end-to-end ledger journey across all five stories, on
// a real encrypted dataset in app-private storage with platform secure
// storage, with a cold reopen between phases. Each phase first re-checks
// everything committed before it, so nothing depends on in-memory state.
// Synthetic data only.
//
// Two ways to run it:
//
// * In one process (default): every phase ends by backgrounding (the
//   privacy cover closes the dataset), dropping the app and launching a new
//   one over the same files and keys.
//     flutter test integration_test/ledger_lifecycle_test.dart -d <device>
//
// * One phase per process with an OS force-stop in between (the real
//   "force-stop/reopen" evidence): tool/device/android_lifecycle_journey.sh
//   runs phases 1-5 then 6 (final check and clean-up) with
//   --dart-define=IZK_LIFECYCLE_PHASE=<n> --no-uninstall and
//   `adb shell am force-stop` between them, in airplane mode.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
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
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/sales.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/templates.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/shell_screens.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/presentation_harness.dart';
import 'support/device_app.dart';

/// 0 runs every phase in one process; 1-5 run one phase (after checking
/// the earlier ones); 6 checks everything and removes the dataset.
const int _onlyPhase = int.fromEnvironment('IZK_LIFECYCLE_PHASE');
const int _phases = 5;

const AccountId _cash = AccountId('lc_cash');
const AccountId _fund = AccountId('lc_fund');
const AccountId _stocks = AccountId('lc_stocks');
final CalendarDate _asOf = CalendarDate(2026, 3, 31);
const String _draftId = 'lc_draft_pasted';

CalendarDate _march(int day) => CalendarDate(2026, 3, day);

/// Stable command IDs: a re-run of a phase is a retry, never a duplicate.
Future<CommandResult> _send(
  DeviceApp device,
  String commandId,
  CommandPayload payload,
) async => device.service.submit(
  LedgerCommand(
    id: CommandId(commandId),
    expectedRevision: await device.service.currentRevision(),
    payload: payload,
  ),
);

Future<void> _ok(DeviceApp device, String id, CommandPayload payload) async {
  final result = await _send(device, id, payload);
  expect(
    result,
    anyOf(isA<Committed>(), isA<AlreadyCommitted>()),
    reason: '$id: ${result.runtimeType}',
  );
}

Future<Money> _balance(DeviceApp device, AccountId id) async =>
    ((await device.service.readLedgerView(asOf: _asOf)).account(id)!.balance
            as KnownBalance)
        .amount;

Future<OverviewView> _overview(DeviceApp device) async =>
    (await device.service
            .watchOverview(
              OverviewQuery(
                asOf: _asOf,
                reportingCurrency: thb,
                cashFlowFrom: _march(1),
              ),
            )
            .firstWhere((s) => !s.pending))
        .view;

Future<void> _wealthCard(WidgetTester tester, String amount) => until(
  tester,
  () => has(
    find.descendant(
      of: find.byKey(OverviewKeys.wealth),
      matching: find.textContaining(amount),
    ),
  ),
);

// ---------------------------------------------------------------------------
// Phases

/// Story 1: accounts, ownership-derived opening and dated selections.
Future<void> _phase1(WidgetTester tester, DeviceApp device) async {
  for (final (id, type) in [
    (_cash, AccountType.cash),
    (_fund, AccountType.investment),
    (_stocks, AccountType.investment),
  ]) {
    await _ok(
      device,
      'p1_create_${id.value}',
      CreateAccountPayload(
        accountId: id,
        name: 'Synthetic ${id.value}',
        typeCode: type.name,
        currencyCode: 'THB',
      ),
    );
  }
  await _ok(
    device,
    'p1_open_cash',
    OpeningPayload(
      accountId: _cash,
      amount: baht(40000),
      effectiveDate: on(_march(1)),
    ),
  );
  await _ok(
    device,
    'p1_open_fund',
    ConfirmOwnershipPayload(
      opening: OpeningPayload(
        accountId: _fund,
        amount: baht(120000),
        effectiveDate: on(_march(1)),
      ),
      wholeValue: baht(240000),
      share: Ratio.ints(1, 2),
    ),
  );
  await _ok(
    device,
    'p1_open_stocks',
    OpeningPayload(
      accountId: _stocks,
      amount: baht(9000),
      effectiveDate: on(_march(1)),
    ),
  );
  for (final (id, mode, amount) in [
    (_cash, SelectionMode.full, null),
    (_fund, SelectionMode.specified, baht(80000)),
    (_stocks, SelectionMode.excluded, null),
  ]) {
    await _ok(
      device,
      'p1_select_${id.value}',
      ConfirmSelectionPayload(
        selectionId: 'p1_sel_${id.value}',
        accountId: id,
        effectiveDate: on(_march(1)),
        mode: mode,
        specifiedAmount: amount,
      ),
    );
  }
  await _wealthCard(tester, '169,000.00 THB');
}

/// Story 2: categorised income and expense, a linked refund, an identical
/// retry, and an encrypted draft with unconfirmed pasted date text.
Future<void> _phase2(WidgetTester tester, DeviceApp device) async {
  for (final (id, name) in [('salary', 'Salary'), ('food', 'Food')]) {
    expect(
      await device.service.saveCategory(id: 'lc_$id', name: 'Synthetic $name'),
      LocalWriteResult.saved,
    );
  }
  final bonus = EntryPayload(
    type: RoutineEntryType.income,
    accountId: _cash,
    amount: baht(300000),
    effectiveDate: on(_march(5)),
    categoryId: 'lc_salary',
    note: 'Synthetic bonus',
  );
  await _ok(device, 'p2_bonus', bonus);
  // The identical retry returns the receipt; one entry exists.
  expect(await _send(device, 'p2_bonus', bonus), isA<AlreadyCommitted>());
  await _ok(
    device,
    'p2_lunch',
    EntryPayload(
      type: RoutineEntryType.expense,
      accountId: _cash,
      amount: baht(200),
      effectiveDate: on(_march(6)),
      categoryId: 'lc_food',
      note: 'Synthetic lunch',
    ),
  );
  await _ok(
    device,
    'p2_refund',
    EntryPayload(
      type: RoutineEntryType.refund,
      accountId: _cash,
      amount: baht(200),
      effectiveDate: on(_march(7)),
      linkedOperationId: const OperationId('p2_lunch'),
    ),
  );
  final fresh = device.service.newEntryDraft(
    RoutineEntryType.expense,
    recentAccount: _cash,
  );
  final pasted = parseDateText('03/04/2026') as DateRequiresConfirmation;
  expect(
    await device.service.saveDraft(
      LedgerDraft(
        id: _draftId,
        commandId: CommandId('${_draftId}_cmd'),
        body: EntryDraftBody(
          EntryDraft.restore(
            id: _draftId,
            commandId: CommandId('${_draftId}_cmd'),
            type: RoutineEntryType.expense,
            date: (fresh.body as EntryDraftBody).draft.date,
            timeZoneId: (fresh.body as EntryDraftBody).draft.timeZoneId,
            dateSource: DateEvidenceSource.quickEntryDefault,
            source: EntrySource.pasted,
            accountId: _cash,
            amount: baht(75),
          ),
          pendingDateText: pasted.originalText,
          pendingCandidates: pasted.candidates,
        ),
        createdAtUtc: device.clock.nowUtc(),
        updatedAtUtc: device.clock.nowUtc(),
      ),
    ),
    DraftSaveResult.saved,
  );
  await _wealthCard(tester, '469,000.00 THB');
}

/// Story 3: a DCA with a fee, previewed first; principal is not spending.
Future<void> _phase3(WidgetTester tester, DeviceApp device) async {
  final dca = LedgerCommand(
    id: const CommandId('p3_dca'),
    expectedRevision: await device.service.currentRevision(),
    payload: TransferPayload(
      source: const TrackedEndpoint(_cash),
      destination: const TrackedEndpoint(_fund),
      sourceAmount: baht(5000),
      fee: baht(50),
      effectiveDate: on(_march(10)),
    ),
  );
  final preview = await device.service.previewSubmission(dca);
  if (preview.canSubmit) {
    final cash = preview.selectionChanges.singleWhere(
      (c) => c.accountId == _cash,
    );
    expect((cash.after as SelectedAmount).amount, baht(334950));
    expect(
      preview.selectionChanges.singleWhere((c) => c.accountId == _fund).after,
      isA<StaleSpecified>(),
    );
  }
  expect(
    await device.service.submit(dca),
    anyOf(isA<Committed>(), isA<AlreadyCommitted>()),
  );
  await _wealthCard(tester, '468,950.00 THB');
}

/// Story 4: an absolute valuation including the DCA, reconfirmation of the
/// stale selection, and a full sale at the covered pre-sale balance.
Future<void> _phase4(WidgetTester tester, DeviceApp device) async {
  await _ok(
    device,
    'p4_valuation',
    ObservationPayload(
      accountId: _fund,
      target: baht(128000),
      kind: ObservationKind.valuation,
      effectiveDate: on(_march(20)),
    ),
  );
  final adjustment = (await device.service.readOperation(
    const OperationId('p4_valuation'),
  ))!.adjustment!;
  expect(adjustment.delta, baht(3000));
  await _ok(
    device,
    'p4_reconfirm',
    ConfirmSelectionPayload(
      selectionId: 'p4_sel_fund',
      accountId: _fund,
      effectiveDate: on(_march(20)),
      mode: SelectionMode.specified,
      specifiedAmount: baht(80000),
    ),
  );
  final covered = await device.service.readCoveredBalance(
    accountId: _fund,
    effectiveDate: on(_march(25)),
    pendingCommandId: const CommandId('p4_sale'),
  );
  if ((await device.service.readOperation(const OperationId('p4_sale'))) ==
      null) {
    expect(covered.issues, isEmpty);
    expect((covered.balance as KnownBalance).amount, baht(128000));
  }
  await _ok(
    device,
    'p4_sale',
    SalePayload(
      saleKind: SaleKind.full,
      investmentAccountId: _fund,
      cashAccountId: _cash,
      recordedPreSaleBalance: baht(128000),
      removedValue: baht(128000),
      grossProceeds: baht(130000),
      fee: baht(100),
      effectiveDate: on(_march(25)),
    ),
  );
  await _wealthCard(tester, '473,850.00 THB');
}

/// Story 5: a previewed backdated correction, a void, an account archive
/// and a device time-zone change that rewrites nothing.
Future<void> _phase5(WidgetTester tester, DeviceApp device) async {
  await _ok(
    device,
    'p5_wrong',
    EntryPayload(
      type: RoutineEntryType.expense,
      accountId: _cash,
      amount: baht(1000),
      effectiveDate: on(_march(12)),
      note: 'Synthetic mistyped expense',
    ),
  );
  final wrong = (await device.service.readOperation(
    const OperationId('p5_wrong'),
  ))!;
  if (wrong.active.revision == 1) {
    final fix = LedgerCommand(
      id: const CommandId('p5_fix'),
      expectedRevision: await device.service.currentRevision(),
      payload: ReviseOperationPayload(
        operationId: const OperationId('p5_wrong'),
        baseRevision: 1,
        reason: 'Synthetic: was 900',
        replacement: EntryPayload(
          type: RoutineEntryType.expense,
          accountId: _cash,
          amount: baht(900),
          effectiveDate: on(_march(11)),
          note: 'Synthetic mistyped expense',
        ),
      ),
    );
    final preview = await device.service.previewCorrection(fix);
    expect(preview.canSubmit, isTrue);
    expect(preview.affectedDates, containsAll([_march(11), _march(12)]));
    expect(await device.service.submit(fix), isA<Committed>());
  }
  if ((await device.service.readOperation(const OperationId('p5_wrong')))!
          .active
          .revision ==
      2) {
    await _ok(
      device,
      'p5_void',
      const VoidOperationPayload(
        operationId: OperationId('p5_wrong'),
        baseRevision: 2,
        reason: 'Synthetic: not mine',
      ),
    );
  }
  final stocks = (await device.service.readLedgerView(asOf: _asOf))
      .account(_stocks)!;
  if (!stocks.account.archived) {
    await _ok(
      device,
      'p5_archive',
      ArchiveAccountPayload(
        accountId: _stocks,
        baseRevision: stocks.accountRevision,
        reason: 'Synthetic: no longer used',
      ),
    );
  }
  device.clock.timeZone = 'Europe/London';
  await _wealthCard(tester, '473,850.00 THB');
}

// ---------------------------------------------------------------------------
// What every phase up to [done] committed, re-read after a cold reopen.

Future<void> _expectCommitted(DeviceApp device, int done) async {
  if (done < 1) return;
  final cash = switch (done) {
    1 => 40000,
    2 => 340000,
    3 => 334950,
    _ => 464850,
  };
  expect(await _balance(device, _cash), baht(cash));
  expect(
    await _balance(device, _fund),
    baht(switch (done) {
      1 || 2 => 120000,
      3 => 125000,
      _ => 0,
    }),
  );
  expect(await _balance(device, _stocks), baht(9000));
  final overview = await _overview(device);
  expect(
    overview.aggregate.recordedWealth['THB'],
    baht(switch (done) {
      1 => 169000,
      2 => 469000,
      3 => 468950,
      _ => 473850,
    }),
  );
  final view = await device.service.readLedgerView(asOf: _asOf);
  expect(view.account(_fund)!.ownership!.share, Ratio.ints(1, 2));

  final flow = overview.cashFlow!;
  if (done >= 2) {
    expect(flow.income['THB'], baht(300000));
    // Fees are expenses; transfer principal, the valuation gain and the
    // sale proceeds never are.
    expect(
      flow.expense['THB'],
      baht(switch (done) {
        2 => 200,
        3 => 250,
        _ => 350,
      }),
    );
    expect(flow.refunds['THB'], baht(200));
    final drafts = await device.service.readDrafts();
    final draft = drafts.drafts.singleWhere((d) => d.id == _draftId);
    final body = draft.body as EntryDraftBody;
    expect(body.pendingDateText, '03/04/2026');
    expect(body.pendingCandidates, hasLength(2));
    expect(draft.missingFields, contains('effectiveDate'));
    // One bonus despite the retry.
    final incomes = await device.service.queryHistory(
      HistoryFilter(types: const {EntryType.income}),
    );
    expect((incomes as HistoryPage).entries, hasLength(1));
  } else {
    expect(flow.income, isEmpty);
  }
  if (done >= 3) {
    final transfers = await device.service.queryHistory(
      HistoryFilter(types: const {EntryType.transfer}),
    );
    final dca = (transfers as HistoryPage).entries.singleWhere(
      (r) => r.operationId == const OperationId('p3_dca'),
    );
    expect(dca.transfer!.fee, baht(50));
    expect(dca.transfer!.isComplete, isTrue);
  }
  if (done >= 4) {
    final valuation = (await device.service.readOperation(
      const OperationId('p4_valuation'),
    ))!;
    expect(valuation.observation!.target, baht(128000));
    expect(valuation.adjustment!.delta, baht(3000));
    final sale = (await device.service.readOperation(
      const OperationId('p4_sale'),
    ))!;
    expect(sale.adjustment!.delta, baht(2000));
    expect(sale.sale!.grossProceeds, baht(130000));
    final fund = view.account(_fund)!;
    expect(fund.governingSelection!.id, 'p4_sel_fund');
  }
  if (done >= 5) {
    final wrong = (await device.service.readOperation(
      const OperationId('p5_wrong'),
    ))!;
    expect(wrong.history.map((r) => r.state), [
      RecordState.confirmed,
      RecordState.confirmed,
      RecordState.voided,
    ]);
    expect(wrong.history.first.amount(_cash), baht(-1000));
    expect(wrong.history[1].reason, 'Synthetic: was 900');
    expect(wrong.history[1].effectiveDate.date, _march(11));
    final stocks = view.account(_stocks)!;
    expect(stocks.account.archived, isTrue);
    expect(
      view.routineAccounts.map((a) => a.account.id),
      isNot(contains(_stocks)),
    );
    final history = await device.service.readAccountHistory(_stocks);
    expect(history.map((r) => r.reason), [null, 'Synthetic: no longer used']);
    // Dates captured in Bangkok stay as they were.
    final bonus = (await device.service.readOperation(
      const OperationId('p2_bonus'),
    ))!.active.effectiveDate;
    expect(bonus.date, _march(5));
    expect(bonus.timeZoneId, 'Asia/Bangkok');
  }
}

extension on OperationRevision {
  Money amount(AccountId id) =>
      movements.singleWhere((m) => m.accountId == id).amount;
}

final List<Future<void> Function(WidgetTester, DeviceApp)> _phaseBodies = [
  _phase1,
  _phase2,
  _phase3,
  _phase4,
  _phase5,
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late DeviceApp device;

  Future<void> wipe() async {
    if (await root.exists()) await root.delete(recursive: true);
    await removeAllDatasetKeys();
  }

  setUp(() async {
    final support = await getApplicationSupportDirectory();
    root = Directory(p.join(support.path, 't035_lifecycle'));
    if (_onlyPhase <= 1) await wipe();
    await root.create(recursive: true);
    device = DeviceApp(
      IoDatasetFileSystem(
        Directory(p.join(root.path, IoDatasetFileSystem.directoryName)),
      ),
      SecureKeyStore(deviceSecureStorage),
    );
  });

  tearDown(() async {
    await device.close();
    // A per-process phase run keeps the dataset for the next phase.
    if (_onlyPhase == 0 || _onlyPhase > _phases) await wipe();
  });

  /// Launches over the existing files (creating the dataset only in phase
  /// one) and waits for the overview.
  Future<void> open(WidgetTester tester, {required bool create}) async {
    await launch(tester, device);
    if (create) {
      await tapWhenShown(tester, find.byKey(ShellKeys.primaryAction));
    }
    await until(tester, () => has(find.byKey(OverviewKeys.wealth)));
    // Offline: nothing here needs a network; the scope wording stays out.
    for (final banned in ['Nisab', 'Hawl', 'nisab', 'hawl']) {
      expect(find.textContaining(banned), findsNothing);
    }
  }

  if (_onlyPhase == 0) {
    testWidgets('five stories in one offline journey with a cold reopen '
        'after every phase', (tester) async {
      for (var phase = 1; phase <= _phases; phase++) {
        await open(tester, create: phase == 1);
        await _expectCommitted(device, phase - 1);
        await _phaseBodies[phase - 1](tester, device);
        await _expectCommitted(device, phase);
        await backgroundAndStop(tester, device);
      }
      await open(tester, create: false);
      await _expectCommitted(device, _phases);
      await backgroundAndStop(tester, device);
    });
  } else {
    testWidgets('lifecycle phase $_onlyPhase after an OS force-stop', (
      tester,
    ) async {
      final phase = _onlyPhase;
      await open(tester, create: phase == 1);
      await _expectCommitted(device, phase - 1);
      if (phase <= _phases) {
        await _phaseBodies[phase - 1](tester, device);
        await _expectCommitted(device, phase);
      }
      await backgroundAndStop(tester, device);
    });
  }
}
