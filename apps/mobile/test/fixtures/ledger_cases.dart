// Shared synthetic ledger fixtures. All accounts, amounts and dates are
// invented test data; nothing here is a real person's financial record.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/sales.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;
final Currency usd = CurrencyRegistry.bundled.lookup('USD')!;

/// Whole baht as THB minor units.
Money baht(int whole) => Money(thb, minorUnits: whole * 100);

/// Whole US dollars as USD minor units.
Money dollars(int whole) => Money(usd, minorUnits: whole * 100);

CalendarDate day(int m, int d) => CalendarDate(2026, m, d);

const String bangkok = 'Asia/Bangkok';

EffectiveDate on(int m, int d) => EffectiveDate.dateOnly(
  date: day(m, d),
  timeZoneId: bangkok,
  source: DateEvidenceSource.userEntered,
);

/// A confirmed Bangkok (UTC+7) instant.
EffectiveDate at(int m, int d, int hour, [int minute = 0]) =>
    EffectiveDate.instant(
      date: day(m, d),
      time: LocalTime.tryCreate(hour, minute)!,
      utcOffsetMinutes: 7 * 60,
      timeZoneId: bangkok,
      source: DateEvidenceSource.userEntered,
    )!;

final DateTime auditTime = DateTime.utc(2026, 10, 1);

T valid<T>(Validated<T> result) => switch (result) {
  Valid<T>(:final value) => value,
  Invalid<T>(:final errors) => fail('expected valid, got $errors'),
};

Account account(String id, {String type = 'bank', String currency = 'THB'}) =>
    valid(
      validateNewAccount(
        id: AccountId(id),
        name: 'Synthetic $id',
        typeCode: type,
        currencyCode: currency,
      ),
    );

Movement move(Account a, int whole, MovementRole role) =>
    Movement(accountId: a.id, amount: baht(whole), role: role);

OperationRevision op(
  String id,
  EffectiveDate date,
  List<Movement> movements, {
  int revision = 1,
  EntryType type = EntryType.expense,
  RecordState state = RecordState.confirmed,
}) => OperationRevision(
  operationId: OperationId(id),
  revision: revision,
  parentRevision: revision > 1 ? revision - 1 : null,
  commandId: CommandId('cmd-$id-$revision'),
  type: type,
  state: state,
  effectiveDate: date,
  movements: movements,
  source: EntrySource.manual,
  recordedAtUtc: auditTime,
);

/// A confirmed opening value dated [date] (default 1 January 2026).
OperationRevision opening(Account a, Money amount, {EffectiveDate? date}) =>
    OperationRevision(
      operationId: OperationId('open-${a.id.value}'),
      revision: 1,
      commandId: CommandId('cmd-open-${a.id.value}'),
      type: EntryType.opening,
      state: RecordState.confirmed,
      effectiveDate: date ?? on(1, 1),
      movements: [valid(openingMovement(a, amount))],
      source: EntrySource.manual,
      recordedAtUtc: auditTime,
    );

LedgerContext context(
  List<Account> accounts,
  List<OperationRevision> revisions, {
  CalendarDate? today,
  List<AggregationGroup> groups = const [],
  List<AggregationRevision> aggregationRevisions = const [],
}) => LedgerContext(
  accounts: accounts,
  revisions: revisions,
  today: today ?? day(6, 30),
  recordedAtUtc: auditTime,
  groups: groups,
  aggregationRevisions: aggregationRevisions,
);

LedgerCommand command(String id, CommandPayload payload, {int revision = 0}) =>
    LedgerCommand(
      id: CommandId(id),
      expectedRevision: LedgerRevision(revision),
      payload: payload,
    );

List<OperationRevision> planned(CommandPlan plan) => switch (plan) {
  PlannedRevisions(:final revisions) => revisions,
  PlanRejected(:final result) => fail('expected a plan, got $result'),
};

OperationRevision plannedOne(CommandPlan plan) => planned(plan).single;

CommandResult rejected(CommandPlan plan) => switch (plan) {
  PlannedRevisions(:final revisions) => fail(
    'expected rejection, got ${revisions.map((r) => r.revisionToken)}',
  ),
  PlanRejected(:final result) => result,
};

List<FieldError> fieldErrors(CommandPlan plan) => switch (rejected(plan)) {
  ValidationFailed(:final errors) => errors,
  final other => fail('expected validation errors, got $other'),
};

List<ReviewIssue> reviewIssues(CommandPlan plan) => switch (rejected(plan)) {
  NeedsReview(:final issues) => issues,
  final other => fail('expected review, got $other'),
};

List<ReviewIssueCode> issueCodes(CommandPlan plan) =>
    reviewIssues(plan).map((i) => i.code).toList();

Money knownAmount(AccountBalance balance) => switch (balance) {
  KnownBalance(:final amount) => amount,
  UnknownBalance(:final reason) => fail('expected known, got ${reason.name}'),
};

// ---------------------------------------------------------------------------
// Deterministic seeded generation for invariant suites (T015).
// ---------------------------------------------------------------------------

/// Fixed seeds exercised on every run. Recorded in
/// specs/002-core-ledger/validation/domain.md.
const List<int> fixedSeeds = [
  1, 2, 3, 5, 8, 13, 21, 34, 55, 89, //
  144, 233, 377, 610, 987, 1597, 2584, 4181, 6765, 10946, //
  20260411, 424242, 777, 31337, 99991,
];

/// Seeds that once failed an invariant. Append a failing seed here (never
/// remove one) so the regression is replayed on every run.
const List<int> regressionSeeds = [];

/// Every seed the invariant suites run.
List<int> get invariantSeeds => [...fixedSeeds, ...regressionSeeds];

/// xorshift32: a tiny deterministic generator with no package dependency.
/// The same seed yields the same sequence on every platform the VM runs on.
final class SeededRandom {
  SeededRandom(int seed)
    : _state = (seed & 0xFFFFFFFF) == 0 ? 0x9E3779B9 : seed & 0xFFFFFFFF;

  int _state;

  int nextUint32() {
    var x = _state;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _state = x & 0xFFFFFFFF;
    return _state;
  }

  /// A value in [0, max).
  int nextInt(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max');
    return nextUint32() % max;
  }

  bool chance(int percent) => nextInt(100) < percent;

  T pick<T>(List<T> items) => items[nextInt(items.length)];

  /// Fisher–Yates shuffle into a new list.
  List<T> shuffled<T>(List<T> items) {
    final result = [...items];
    for (var i = result.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = result[i];
      result[i] = result[j];
      result[j] = tmp;
    }
    return result;
  }
}

/// A synthetic ledger built only from admitted commands.
final class GeneratedLedger {
  GeneratedLedger({
    required this.seed,
    required this.accounts,
    required this.history,
    required this.accepted,
    required this.rejected,
    required this.acceptedByKind,
    required this.rejectedByCode,
  });

  final int seed;
  final List<Account> accounts;

  /// Whole history, including superseded revisions.
  final List<OperationRevision> history;
  final int accepted;
  final int rejected;

  /// Admitted commands per generated step kind.
  final Map<String, int> acceptedByKind;

  /// Rejections per field-error or review-issue code name.
  final Map<String, int> rejectedByCode;

  List<OperationRevision> get current => currentRevisions(history);

  LedgerReplay replay([List<OperationRevision>? revisions]) =>
      LedgerReplay.run(accounts: accounts, revisions: revisions ?? history);

  LedgerContext get ctx => context(accounts, history);
}

/// Today for generated ledgers; every generated date is on or before it.
final CalendarDate generatedToday = day(6, 30);

/// The generated wallet account opens later, so earlier postings to it
/// exercise the before-opening review path.
final EffectiveDate generatedWalletOpening = on(3, 15);

/// Conservation of a ledger's current state, with every term explicit:
/// closing balances - openings == net income - net expense + transfer
/// principal (non-zero only for untracked endpoints) + derived valuation
/// adjustments after each account's opening - movements already included in
/// a later opening.
/// Returns null when it holds, else a description of the difference.
String? conservationGap(
  List<Account> accounts,
  List<OperationRevision> history,
) {
  final current = currentRevisions(history).where((r) => r.isActive).toList();
  final replay = LedgerReplay.run(accounts: accounts, revisions: history);
  final openingOf = {
    for (final r in current)
      for (final m in r.movements)
        if (m.role == MovementRole.opening) m.accountId: r,
  };
  var closing = BigInt.zero;
  for (final a in accounts) {
    final balance = replay.balanceAt(a.id, generatedToday);
    if (balance is! KnownBalance) return '${a.id.value} unknown';
    closing += balance.amount.wideMinorUnits;
  }
  var openings = BigInt.zero;
  var principal = BigInt.zero;
  for (final r in current) {
    for (final m in r.movements) {
      if (m.role == MovementRole.opening) openings += m.amount.wideMinorUnits;
      if (m.role == MovementRole.principal) {
        principal += m.amount.wideMinorUnits;
      }
    }
  }
  final flow = cashFlow(
    revisions: current,
    groups: const [],
    aggregationRevisions: const [],
    from: CalendarDate(2026, 1, 1),
    to: generatedToday,
  );
  if (!flow.complete) return 'cash flow incomplete: ${flow.issues}';
  BigInt thbOf(Map<String, Money> m) => m['THB']?.wideMinorUnits ?? BigInt.zero;
  // Adjustments of observations before an opening are superseded by it.
  final byId = {for (final r in current) r.operationId: r};
  final deltas = replay.adjustments.fold(BigInt.zero, (t, a) {
    final opening = openingOf[a.accountId];
    final observed = byId[a.observationId];
    if (opening != null &&
        observed != null &&
        openingOrder(a.observationId, observed.effectiveDate, opening) ==
            OpeningOrder.before) {
      return t;
    }
    return t + (a.delta?.wideMinorUnits ?? BigInt.zero);
  });
  // Computed independently of replay from the ordering rule, so a wrong
  // absorption inside replay shows up as a gap.
  var absorbed = BigInt.zero;
  for (final r in current) {
    for (final entry in openingOf.entries) {
      final opening = entry.value;
      if (r.operationId == opening.operationId ||
          openingOrder(r.operationId, r.effectiveDate, opening) !=
              OpeningOrder.before) {
        continue;
      }
      for (final m in r.movements) {
        if (m.accountId == entry.key && m.role != MovementRole.opening) {
          absorbed += m.amount.wideMinorUnits;
        }
      }
    }
  }
  final expected =
      thbOf(flow.netIncome) -
      thbOf(flow.netExpense) +
      principal +
      deltas -
      absorbed;
  final actual = closing - openings;
  return actual == expected ? null : 'actual $actual expected $expected';
}

/// Builds a random but reproducible THB ledger for [seed]. Every command
/// passes through its planner and [admit]; rejected commands are counted and
/// discarded, exactly like a user's unconfirmed draft. Steps cover entries,
/// linked refunds, transfers with fees, untracked endpoints and their
/// resolution, paired reversals, observations, full and partial sales, and
/// corrections that change type, account, amount or date, plus voids.
/// After every admitted step [onStep] can check invariants.
GeneratedLedger generateLedger(
  int seed, {
  int steps = 40,
  void Function(
    int step,
    List<Account> accounts,
    List<OperationRevision> history,
  )?
  onStep,
}) {
  final rng = SeededRandom(seed);
  final cash = account('g-cash', type: 'cash');
  final bank = account('g-bank');
  final wallet = account('g-wallet', type: 'eWallet');
  final fund = account('g-fund', type: 'investment');
  final accounts = [cash, bank, wallet, fund];
  final history = <OperationRevision>[];
  for (final a in accounts) {
    history.add(
      opening(
        a,
        Money(thb, minorUnits: rng.nextInt(5000000)),
        date: a == wallet ? generatedWalletOpening : null,
      ),
    );
  }
  final observedDays = <(AccountId, CalendarDate)>{};
  final acceptedByKind = <String, int>{};
  final rejectedByCode = <String, int>{};
  var accepted = 0;
  var rejected = 0;

  EffectiveDate randomDate({CalendarDate? notBefore}) {
    CalendarDate date;
    do {
      date = CalendarDate(2026, 2 + rng.nextInt(5), 1 + rng.nextInt(28));
    } while (notBefore != null && date.isBefore(notBefore));
    if (rng.chance(25)) {
      return EffectiveDate.instant(
        date: date,
        time: LocalTime.tryCreate(8 + rng.nextInt(10), 0)!,
        utcOffsetMinutes: 7 * 60,
        timeZoneId: bangkok,
        source: DateEvidenceSource.userEntered,
      )!;
    }
    return EffectiveDate.dateOnly(
      date: date,
      timeZoneId: bangkok,
      source: DateEvidenceSource.userEntered,
    );
  }

  Money randomAmount(int maxMinor) =>
      Money(thb, minorUnits: 1 + rng.nextInt(maxMinor));

  bool collides(Iterable<AccountId> ids, EffectiveDate date) =>
      ids.any((id) => observedDays.contains((id, date.date)));

  List<OperationId> sameDayMovers(
    List<OperationRevision> current,
    Account a,
    EffectiveDate date,
  ) => [
    for (final r in current)
      if (r.effectiveDate.date == date.date &&
          r.movements.any((m) => m.accountId == a.id) &&
          compareChronology(r.effectiveDate, date) !=
              ChronologyRelation.before &&
          compareChronology(r.effectiveDate, date) != ChronologyRelation.after)
        r.operationId,
  ];

  EntryPayload randomEntry(EffectiveDate date) => EntryPayload(
    type: rng.chance(50) ? RoutineEntryType.income : RoutineEntryType.expense,
    accountId: rng.pick(accounts).id,
    amount: randomAmount(800000),
    effectiveDate: date,
  );

  for (var step = 0; step < steps; step++) {
    final ctx = context(accounts, history, today: generatedToday);
    final current = ctx.current.where((r) => r.isActive).toList();
    final id = 'g$seed-$step';
    final roll = rng.nextInt(100);
    String kind;
    CommandPlan? plan;
    if (roll < 30) {
      kind = 'entry';
      final payload = randomEntry(randomDate());
      if (!collides([payload.accountId], payload.effectiveDate)) {
        plan = planEntry(command(id, payload), ctx);
      }
    } else if (roll < 45) {
      kind = 'transfer';
      final from = rng.pick(accounts);
      final to = rng.pick(accounts.where((a) => a != from).toList());
      final date = randomDate();
      final untracked = rng.chance(20);
      final outgoing = rng.chance(50);
      final source = untracked && !outgoing
          ? const UntrackedEndpoint('Synthetic other bank')
          : TrackedEndpoint(from.id) as TransferEndpoint;
      final destination = untracked && outgoing
          ? const UntrackedEndpoint('Synthetic other bank')
          : TrackedEndpoint(to.id) as TransferEndpoint;
      if (untracked) kind = 'untracked';
      if (!collides([from.id, to.id], date)) {
        plan = planTransfer(
          command(
            id,
            TransferPayload(
              source: source,
              destination: destination,
              sourceAmount: randomAmount(1000000),
              fee: rng.chance(30) ? randomAmount(10000) : null,
              feeAccountId: untracked ? (outgoing ? from.id : to.id) : null,
              effectiveDate: date,
              // Sometimes confirm the late wallet opening includes its leg.
              confirmRebaseAccounts: rng.chance(50) ? {wallet.id} : const {},
            ),
          ),
          ctx,
        );
      }
    } else if (roll < 52) {
      kind = 'refund';
      final expenses = current
          .where((r) => r.type == EntryType.expense)
          .toList();
      if (expenses.isNotEmpty) {
        final original = rng.pick(expenses);
        final remaining = remainingReversible(original.operationId, ctx);
        final a = original.movements.single.accountId;
        final date = randomDate(notBefore: original.effectiveDate.date);
        if (remaining != null && remaining.isPositive && !collides([a], date)) {
          plan = planEntry(
            command(
              id,
              EntryPayload(
                type: rng.chance(70)
                    ? RoutineEntryType.refund
                    : RoutineEntryType.reversal,
                accountId: a,
                amount: Money(
                  thb,
                  minorUnits: 1 + rng.nextInt(remaining.minorUnits),
                ),
                effectiveDate: date,
                linkedOperationId: original.operationId,
              ),
            ),
            ctx,
          );
        }
      }
    } else if (roll < 59) {
      kind = 'transferReversal';
      final transfers = current
          .where(
            (r) =>
                r.type == EntryType.transfer &&
                r.transfer != null &&
                r.transfer!.sale == null,
          )
          .toList();
      if (transfers.isNotEmpty) {
        final original = rng.pick(transfers);
        final remaining = remainingTransferPrincipal(original.operationId, ctx);
        final date = randomDate(notBefore: original.effectiveDate.date);
        final touched = original.movements.map((m) => m.accountId);
        if (remaining != null &&
            remaining.isPositive &&
            !collides(touched, date)) {
          plan = planTransferReversal(
            command(
              id,
              TransferReversalPayload(
                originalOperationId: original.operationId,
                amount: Money(
                  thb,
                  minorUnits: 1 + rng.nextInt(remaining.minorUnits),
                ),
                effectiveDate: date,
              ),
            ),
            ctx,
          );
        }
      }
    } else if (roll < 65) {
      kind = 'resolution';
      final open = current
          .where(
            (r) =>
                r.type == EntryType.transfer &&
                r.transfer != null &&
                !r.transfer!.isComplete,
          )
          .toList();
      if (open.isNotEmpty) {
        final transfer = rng.pick(open);
        final tracked = transfer.movements.map((m) => m.accountId).toSet();
        final target = rng.pick(
          accounts.where((a) => !tracked.contains(a.id)).toList(),
        );
        if (!collides([target.id], transfer.effectiveDate)) {
          plan = planResolveTransfer(
            command(
              id,
              ResolveTransferPayload(
                operationId: transfer.operationId,
                baseRevision: transfer.revision,
                accountId: target.id,
                reason: 'Synthetic resolution',
                confirmRebase: rng.chance(60),
              ),
            ),
            ctx,
          );
        }
      }
    } else if (roll < 73) {
      kind = 'observation';
      final a = rng.pick(accounts);
      final date = randomDate();
      if (!observedDays.contains((a.id, date.date))) {
        final balance = LedgerReplay.of(ctx).balanceAt(a.id, date.date);
        if (balance is KnownBalance) {
          final shift = rng.nextInt(400001) - 200000;
          final target = balance.amount.minorUnits + shift;
          plan = planObservation(
            command(
              id,
              ObservationPayload(
                accountId: a.id,
                target: Money(thb, minorUnits: target < 0 ? 0 : target),
                kind: ObservationKind.valuation,
                effectiveDate: date,
                coverage: ObservationCoverage(
                  included: sameDayMovers(current, a, date),
                ),
              ),
            ),
            ctx,
          );
        }
      }
    } else if (roll < 80) {
      kind = 'sale';
      final date = randomDate();
      if (!collides([fund.id, cash.id], date)) {
        final balance = LedgerReplay.of(ctx).balanceAt(fund.id, date.date);
        if (balance is KnownBalance && balance.amount.minorUnits > 1) {
          final preSale = balance.amount;
          final full = rng.chance(40);
          final gross = randomAmount(preSale.minorUnits * 2);
          final fee = rng.chance(50) ? randomAmount(5000) : null;
          plan = planSale(
            command(
              id,
              SalePayload(
                saleKind: full ? SaleKind.full : SaleKind.partial,
                investmentAccountId: fund.id,
                cashAccountId: cash.id,
                recordedPreSaleBalance: preSale,
                removedValue: full
                    ? null
                    : Money(
                        thb,
                        minorUnits: 1 + rng.nextInt(preSale.minorUnits - 1),
                      ),
                grossProceeds: gross,
                fee: fee,
                effectiveDate: date,
                coverage: ObservationCoverage(
                  included: sameDayMovers(current, fund, date),
                ),
              ),
            ),
            ctx,
          );
        }
      }
    } else {
      kind = 'revision';
      final targets = current
          .where((r) => r.type != EntryType.opening)
          .toList();
      if (targets.isNotEmpty) {
        final target = rng.pick(targets);
        CommandPayload payload;
        final isEntry =
            target.type == EntryType.income || target.type == EntryType.expense;
        final isTransfer =
            target.type == EntryType.transfer &&
            target.transfer != null &&
            target.transfer!.sale == null &&
            target.transfer!.isComplete;
        if (rng.chance(40) || !(isEntry || isTransfer)) {
          kind = 'void';
          payload = VoidOperationPayload(
            operationId: target.operationId,
            baseRevision: target.revision,
            reason: 'Synthetic void',
          );
        } else if (isEntry) {
          kind = 'entryCorrection';
          // May change type, account, amount and date.
          final keepDate = rng.chance(50);
          final replacement = randomEntry(
            keepDate ? target.effectiveDate : randomDate(),
          );
          payload = ReviseOperationPayload(
            operationId: target.operationId,
            baseRevision: target.revision,
            reason: 'Synthetic correction',
            replacement: replacement,
          );
        } else {
          kind = 'transferCorrection';
          final details = target.transfer!;
          payload = ReviseOperationPayload(
            operationId: target.operationId,
            baseRevision: target.revision,
            reason: 'Synthetic transfer correction',
            replacement: TransferPayload(
              source: details.source,
              destination: rng.chance(30)
                  ? TrackedEndpoint(
                      rng
                          .pick(
                            accounts
                                .where(
                                  (a) =>
                                      details.source != TrackedEndpoint(a.id),
                                )
                                .toList(),
                          )
                          .id,
                    )
                  : details.destination,
              sourceAmount: randomAmount(1000000),
              effectiveDate: target.effectiveDate,
            ),
          );
        }
        plan = planRevision(command(id, payload), ctx);
      }
    }
    if (plan == null) continue;
    final admitted = admit(plan, ctx);
    switch (admitted) {
      case PlannedRevisions(:final revisions):
        accepted++;
        acceptedByKind[kind] = (acceptedByKind[kind] ?? 0) + 1;
        history.addAll(revisions);
        for (final r in revisions) {
          final observed = r.observation;
          if (observed != null) {
            observedDays.add((observed.accountId, r.effectiveDate.date));
          }
        }
        onStep?.call(step, accounts, List.unmodifiable(history));
      case PlanRejected(:final result):
        rejected++;
        final codes = switch (result) {
          ValidationFailed(:final errors) => errors.map((e) => e.code.name),
          NeedsReview(:final issues) => issues.map((i) => i.code.name),
          final other => [other.runtimeType.toString()],
        };
        for (final code in codes.toSet()) {
          rejectedByCode[code] = (rejectedByCode[code] ?? 0) + 1;
        }
    }
  }
  return GeneratedLedger(
    seed: seed,
    accounts: accounts,
    history: List.unmodifiable(history),
    accepted: accepted,
    rejected: rejected,
    acceptedByKind: acceptedByKind,
    rejectedByCode: rejectedByCode,
  );
}
