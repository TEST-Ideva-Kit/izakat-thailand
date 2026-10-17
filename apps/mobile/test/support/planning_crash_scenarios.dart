// 004 T012 fixed commands shared by the planning crash harness (parent test
// and the killed child process): the combined payment-and-expense command
// on top of the 002 crash seed. Pure Dart: no Flutter or test imports, so
// `dart run` can load it. Synthetic data only.
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/data/planning_repository.dart';

import 'crash_scenarios.dart';

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;

EffectiveDate _paidOn() => EffectiveDate.dateOnly(
  date: CalendarDate(2026, 3, 20),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

/// The 002 expense half (a new operation `crash_pay_expense`).
LedgerCommand combinedExpense() => LedgerCommand(
  id: const CommandId('crash_pay_expense'),
  expectedRevision: LedgerRevision(crashSeedRevision),
  payload: EntryPayload(
    type: RoutineEntryType.expense,
    accountId: const AccountId('bank'),
    amount: Money(_thb, minorUnits: 250000),
    effectiveDate: _paidOn(),
  ),
);

/// The planning half, at planning revision 0.
PlanningCommand combinedPayment() => PlanningCommand(
  id: const CommandId('crash_pay'),
  expectedPlanningRevision: 0,
  payload: RecordPaymentWithExpensePayload(
    paymentId: 'pay_crash',
    amountText: '2500.00',
    currencyCode: 'THB',
    effectiveDate: _paidOn(),
    expenseCommandId: const CommandId('crash_pay_expense'),
  ),
);

/// Submits the combined command with the production planners and the fixed
/// clock.
Future<PlanningCommandResult> submitCombined(PlanningRepository repository) {
  final planning = combinedPayment();
  final expense = combinedExpense();
  return repository.submitWithExpense(
    planning,
    expense,
    planner: (state, ledger) => planPlanningCommand(planning, state, ledger),
    ledgerPlanner: (snapshot) => planLedgerCommand(expense, snapshot),
    today: crashToday,
    recordedAtUtc: crashRecordedAt,
  );
}

/// Where the child parks: before any write, between the 002 and planning
/// parts, before each receipt (002, then planning), before COMMIT and
/// after COMMIT before the acknowledgement. The remaining 002 boundaries
/// (`beforeWrite`, `betweenLegs`, `afterReceiptBeforeCommit`) are covered
/// in-process by `planning_transaction_test.dart`.
const List<String> combinedKillPoints = [
  'planning:beforeWrite',
  'ledger:beforeReceipt',
  'planning:betweenParts',
  'planning:beforeReceipt',
  'planning:afterReceiptBeforeCommit',
  'planning:afterCommitBeforeAck',
];
