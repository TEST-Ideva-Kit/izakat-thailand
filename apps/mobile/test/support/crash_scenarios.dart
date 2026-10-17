// T021 fixed commands shared by the host crash harness (parent test and the
// killed child process) and the device fault-injection suite. Pure Dart: no
// Flutter or test imports, so `dart run` can load it. Synthetic data only.
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

const LedgerDatasetIdentity crashIdentity = LedgerDatasetIdentity(
  'c0ffee00c0ffee00c0ffee00c0ffee00',
  1,
);

/// Fixed audit time so a clean apply and a retry produce identical rows.
final DateTime crashRecordedAt = DateTime.utc(2026, 4, 1, 9);
final CalendarDate crashToday = CalendarDate(2026, 4, 1);
DateTime crashClock() => crashRecordedAt;

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;
Money _baht(int whole) => Money(_thb, minorUnits: whole * 100);

EffectiveDate _on(int m, int d) => EffectiveDate.dateOnly(
  date: CalendarDate(2026, m, d),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

TransferPayload _dca(int whole, int fee) => TransferPayload(
  source: const TrackedEndpoint(AccountId('bank')),
  destination: const TrackedEndpoint(AccountId('fund')),
  sourceAmount: _baht(whole),
  fee: _baht(fee),
  effectiveDate: _on(3, 10),
);

/// Base ledger: two accounts, openings and one transfer with a fee
/// (operation `t_dca`). Ends at ledger revision 5.
List<(String, CommandPayload)> crashSeed() => [
  (
    'acc_bank',
    const CreateAccountPayload(
      accountId: AccountId('bank'),
      name: 'Synthetic bank',
      typeCode: 'bank',
      currencyCode: 'THB',
    ),
  ),
  (
    'acc_fund',
    const CreateAccountPayload(
      accountId: AccountId('fund'),
      name: 'Synthetic fund',
      typeCode: 'investment',
      currencyCode: 'THB',
    ),
  ),
  (
    'open_bank',
    OpeningPayload(
      accountId: const AccountId('bank'),
      amount: _baht(300000),
      effectiveDate: _on(3, 1),
    ),
  ),
  (
    'open_fund',
    OpeningPayload(
      accountId: const AccountId('fund'),
      amount: _baht(120000),
      effectiveDate: _on(3, 1),
    ),
  ),
  ('t_dca', _dca(5000, 50)),
];

const int crashSeedRevision = 5;

/// The command under test for each scenario, at the seed revision.
LedgerCommand crashCommand(String scenario) => LedgerCommand(
  id: CommandId('crash_$scenario'),
  expectedRevision: LedgerRevision(crashSeedRevision),
  payload: switch (scenario) {
    'insert' => _dca(7000, 30),
    'edit' => ReviseOperationPayload(
      operationId: const OperationId('t_dca'),
      baseRevision: 1,
      reason: 'Correct amount',
      replacement: _dca(4000, 20),
    ),
    'void' => const VoidOperationPayload(
      operationId: OperationId('t_dca'),
      baseRevision: 1,
      reason: 'Duplicate entry',
    ),
    _ => throw ArgumentError.value(scenario, 'scenario'),
  },
);

const List<String> crashScenarios = ['insert', 'edit', 'void'];

/// Submits [command] with the production planner and the fixed clock.
Future<CommandResult> submitCrashCommand(
  LedgerRepository repository,
  LedgerCommand command,
) => repository.submit(
  command,
  planner: (snapshot) => planLedgerCommand(command, snapshot),
  today: crashToday,
  recordedAtUtc: crashRecordedAt,
);

/// Commits the seed; throws if any command does not commit.
Future<void> seedCrashLedger(LedgerRepository repository) async {
  var revision = 0;
  for (final (id, payload) in crashSeed()) {
    final result = await submitCrashCommand(
      repository,
      LedgerCommand(
        id: CommandId(id),
        expectedRevision: LedgerRevision(revision),
        payload: payload,
      ),
    );
    if (result is! Committed) throw StateError('seed $id: $result');
    revision++;
  }
}
