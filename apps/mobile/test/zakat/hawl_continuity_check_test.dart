// Hawl continuity check (skill: .claude/skills/verify-hawl-continuity).
//
// Property: evaluatePolicy never issues an Assessment unless the selected
// base stayed at or above the nisab ceiling at every moment from the hawl
// start through the Hijri anniversary, and the anniversary is one Hijri
// year (353-355 days) after the start, never a Gregorian year.
//
// The oracle below recomputes balances from the raw movements, independently
// of the evaluator. Date-only days with several movements have no known
// order, so the oracle takes the worst order (every decrease first), as the
// policy's CHR-01 requires. Part 1 enumerates every sequence of 5 actions over
// 6 dated slots (bank only); part 2 runs seeded random ledgers with a second
// account, transfers, scope exclusion, untracked transfers and reconciliations.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/hawl_evaluator.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import 'support/fixture_loader.dart';

const int nisab = 34000000; // 85 g x 4,000.00 THB/g, in satang.
const int high = 40000000;
const int low = 10000000;
const int asOfDay = 760; // room for two consecutive hawls

final DateTime _day0 = DateTime.utc(2025, 1, 1);
CalendarDate day(int n) {
  final t = _day0.add(Duration(days: n));
  return CalendarDate(t.year, t.month, t.day);
}

int dayNumber(CalendarDate d) =>
    DateTime.utc(d.year, d.month, d.day).difference(_day0).inDays;

/// One generated movement, before it becomes a [MovementFact].
final class Op {
  Op(this.kind, this.amount, {this.account = 'bank', this.to});
  final MovementKind kind;
  final int amount; // flow/transfer amount, or the target balance
  final String account;
  final String? to; // transfer destination
  @override
  String toString() =>
      '${kind.name}${to == null ? '($account' : '($account->$to'} $amount)';
}

/// The movements of one date; [instants] means every one has a known time
/// and they happen in list order.
final class Day {
  Day(this.n, this.ops, {required this.instants});
  final int n;
  final List<Op> ops;
  final bool instants;
  @override
  String toString() =>
      '${day(n).toIso()} ${instants ? 'timed' : 'date-only'} $ops';
}

final class Ledger {
  Ledger(this.days, {this.walletIncluded = true});
  final List<Day> days;
  final bool walletIncluded;
  @override
  String toString() =>
      'wallet ${walletIncluded ? 'included' : 'excluded'}\n  '
      '${days.join('\n  ')}';
}

Map<String, int> _apply(Map<String, int> b, Op op) {
  final next = Map.of(b);
  switch (op.kind) {
    case MovementKind.transfer:
      next[op.account] = (next[op.account] ?? 0) - op.amount;
      next[op.to!] = (next[op.to!] ?? 0) + op.amount;
    case MovementKind.reconciliation || MovementKind.valuation:
      next[op.account] = op.amount;
    default:
      next[op.account] =
          (next[op.account] ?? 0) +
          (op.kind.isDecrease ? -op.amount : op.amount);
  }
  return next;
}

PolicyInput buildInput(Ledger ledger) {
  final movements = <MovementFact>[];
  var seq = 0;
  for (final d in ledger.days) {
    for (var i = 0; i < d.ops.length; i++) {
      final op = d.ops[i];
      final id = 'm${(seq++).toString().padLeft(4, '0')}';
      final eff = d.instants
          ? bangkokInstant(day(d.n), 8 + i)
          : dateOnly(day(d.n));
      movements.add(switch (op.kind) {
        MovementKind.transfer => MovementFact.transfer(
          id: id,
          effective: eff,
          fromAccountId: op.account,
          toAccountId: op.to!,
          amount: baht(op.amount),
        ),
        MovementKind.reconciliation ||
        MovementKind.valuation => MovementFact.target(
          id: id,
          effective: eff,
          kind: op.kind,
          accountId: op.account,
          target: baht(op.amount),
        ),
        _ => MovementFact.flow(
          id: id,
          effective: eff,
          kind: op.kind,
          accountId: op.account,
          amount: baht(op.amount),
        ),
      });
    }
  }
  final result = PolicyInput.validate(
    asOf: day(asOfDay),
    reportingCurrency: thb,
    accounts: [
      PolicyAccount(id: 'bank', type: PolicyAccountType.bank, currency: thb),
      PolicyAccount(id: 'wallet', type: PolicyAccountType.bank, currency: thb),
    ],
    movements: movements,
    selections: [
      PolicySelection(
        id: 's-bank',
        accountId: 'bank',
        effective: day(0),
        mode: SelectionMode.full,
      ),
      PolicySelection(
        id: 's-wallet',
        accountId: 'wallet',
        effective: day(0),
        mode: ledger.walletIncluded
            ? SelectionMode.full
            : SelectionMode.excluded,
      ),
    ],
    benchmarks: [
      for (var n = 0; n <= asOfDay; n += 20)
        BenchmarkPrice.tryCreate(
          date: day(n),
          price: baht(400000),
          unit: BenchmarkUnit.fineGram,
          source: 'synthetic',
          userSupplied: true,
        )!,
    ],
    fxRates: const [],
    assertions: const [],
  );
  return switch (result) {
    PolicyInputOk(:final input) => input,
    PolicyInputRejected(:final errors) => fail(
      'generator built an invalid ledger: ${errors.map((e) => e.code)}'
      '\n$ledger',
    ),
  };
}

/// Assessments issued, and a counterexample description or null when every
/// assessment the evaluator issued for [ledger] satisfies the property.
(int, String?) check(Ledger ledger) {
  final result = switch (evaluatePolicy(buildInput(ledger))) {
    PolicyEvaluated(:final result) => result,
    PolicyEvaluationFailed(:final error) => fail('evaluation failed: $error'),
  };
  int selected(Map<String, int> b) =>
      (b['bank'] ?? 0) + (ledger.walletIncluded ? (b['wallet'] ?? 0) : 0);

  // Lowest selected base during each day (worst order for date-only days)
  // and the closing base.
  final lowest = <int, int>{};
  final closing = <int, int>{};
  var balances = <String, int>{};
  for (final d in ledger.days) {
    var min = selected(balances);
    if (d.instants) {
      for (final op in d.ops) {
        balances = _apply(balances, op);
        min = [min, selected(balances)].reduce(minOf);
      }
    } else {
      var worst = balances;
      for (final op in d.ops.where((o) => !o.kind.isTarget)) {
        final alone = _apply(balances, op);
        if (selected(alone) < selected(balances)) worst = _apply(worst, op);
      }
      for (final op in d.ops) {
        balances = _apply(balances, op);
      }
      min = [selected(worst), selected(balances)].reduce(minOf);
    }
    lowest[d.n] = min;
    closing[d.n] = selected(balances);
  }
  int closingOn(int n) {
    var value = 0;
    for (final k in closing.keys) {
      if (k <= n) value = closing[k]!;
    }
    return value;
  }

  String? problem() {
    for (final a in result.assessments) {
      final s = dayNumber(a.hawlStart.gregorian);
      final e = dayNumber(a.anniversary.gregorian);
      final where =
          'assessment hawlStart ${a.hawlStart.gregorian.toIso()} '
          '(${a.hawlStart.hijri.toIso()}) anniversary '
          '${a.anniversary.gregorian.toIso()} (${a.anniversary.hijri.toIso()})';
      if (e - s < 353 ||
          e - s > 355 ||
          a.anniversary.hijri.year != a.hawlStart.hijri.year + 1 ||
          a.anniversary.hijri.month != a.hawlStart.hijri.month) {
        return '$where: anniversary is ${e - s} days later, not one Hijri year';
      }
      if (closingOn(s) < nisab) {
        return '$where: base ${closingOn(s)} at the end of the start day is '
            'below nisab $nisab';
      }
      for (final n in lowest.keys.where((n) => n > s && n <= e)) {
        if (lowest[n]! < nisab) {
          return '$where: base fell to ${lowest[n]} on ${day(n).toIso()}, '
              'below nisab $nisab, inside the hawl';
        }
      }
      if (a.base.minorUnits != closingOn(e)) {
        return '$where: assessed base ${a.base.minorUnits} != recorded '
            '${closingOn(e)}';
      }
    }
    return null;
  }

  return (result.assessments.length, problem());
}

int minOf(int a, int b) => a < b ? a : b;

/// Part 1 actions, applied to the bank account alone.
enum Action { none, up, down, dip, unordered }

Day? actionDay(Action action, int n, int balance) => switch (action) {
  Action.none => null,
  Action.up => Day(n, [
    Op(MovementKind.income, balance < nisab ? high - balance : 1000000),
  ], instants: false),
  Action.down => Day(n, [
    Op(MovementKind.expense, balance >= nisab ? balance - low : 100),
  ], instants: false),
  // Timed: below nisab and back above within the same day.
  Action.dip => Day(n, [
    if (balance < nisab) Op(MovementKind.income, high - balance),
    Op(MovementKind.expense, high - low),
    Op(MovementKind.income, high - low),
  ], instants: true),
  // Date-only: the same two movements with no known order.
  Action.unordered => Day(n, [
    if (balance < nisab) Op(MovementKind.income, high - balance),
    Op(MovementKind.expense, high - low),
    Op(MovementKind.income, high - low),
  ], instants: false),
};

const List<int> slots = [40, 150, 300, 390, 500, 700];

Ledger exhaustiveCase(int code) {
  final days = [
    Day(0, [Op(MovementKind.opening, low)], instants: false),
  ];
  var balance = low;
  for (final n in slots) {
    final a = Action.values[code % Action.values.length];
    code ~/= Action.values.length;
    final d = actionDay(a, n, balance);
    if (d == null) continue;
    days.add(d);
    for (final op in d.ops) {
      balance = _apply({'bank': balance}, op)['bank']!;
    }
  }
  return Ledger(days);
}

Ledger randomCase(Random r) {
  const flows = [
    MovementKind.income,
    MovementKind.refund,
    MovementKind.expense,
    MovementKind.payment,
    MovementKind.ownershipChange,
    MovementKind.untrackedTransferIn,
    MovementKind.untrackedTransferOut,
  ];
  final days = [
    Day(0, [
      Op(MovementKind.opening, r.nextInt(nisab)),
      if (r.nextBool())
        Op(MovementKind.opening, r.nextInt(nisab), account: 'wallet'),
    ], instants: false),
  ];
  final dates = {
    for (var i = 0; i < 2 + r.nextInt(10); i++) 1 + r.nextInt(asOfDay),
  }.toList()..sort();
  for (final n in dates) {
    if (r.nextInt(8) == 0) {
      days.add(
        Day(n, [
          Op(
            MovementKind.reconciliation,
            r.nextInt(2 * nisab),
            account: r.nextBool() ? 'bank' : 'wallet',
          ),
        ], instants: false),
      );
      continue;
    }
    final ops = <Op>[
      for (var i = 0; i < 1 + r.nextInt(3); i++)
        if (r.nextInt(5) == 0)
          r.nextBool()
              ? Op(MovementKind.transfer, 1 + r.nextInt(nisab), to: 'wallet')
              : Op(
                  MovementKind.transfer,
                  1 + r.nextInt(nisab),
                  account: 'wallet',
                  to: 'bank',
                )
        else
          Op(
            flows[r.nextInt(flows.length)],
            1 + r.nextInt(nisab),
            account: r.nextInt(4) == 0 ? 'wallet' : 'bank',
          ),
    ];
    days.add(Day(n, ops, instants: r.nextBool()));
  }
  return Ledger(days, walletIncluded: r.nextInt(3) != 0);
}

void main() {
  test('the nisab threshold of the generated benchmark is $nisab', () {
    final found = thresholdOn(day(0), [
      BenchmarkPrice.tryCreate(
        date: day(0),
        price: baht(400000),
        unit: BenchmarkUnit.fineGram,
        source: 'synthetic',
        userSupplied: true,
      )!,
    ], provisional2026_1.parameters);
    expect((found as ThresholdFound).threshold.ceiling.minorUnits, nisab);
  });

  test('exhaustive: every sequence of 5 actions on 6 dates', () {
    var assessed = 0;
    final total = pow(Action.values.length, slots.length).toInt();
    for (var code = 0; code < total; code++) {
      final ledger = exhaustiveCase(code);
      final (count, problem) = check(ledger);
      if (problem != null) fail('case $code: $problem\n  $ledger');
      if (count > 0) assessed++;
    }
    // Guard against a vacuous pass: many cases must reach an anniversary.
    expect(assessed, greaterThan(100));
  });

  test('random: 3000 seeded ledgers with two accounts', () {
    var assessed = 0;
    for (var seed = 0; seed < 3000; seed++) {
      final ledger = randomCase(Random(seed));
      final (count, problem) = check(ledger);
      if (problem != null) fail('seed $seed: $problem\n  $ledger');
      if (count > 0) assessed++;
    }
    expect(assessed, greaterThan(30));
  });
}
