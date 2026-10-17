// Replay oracle (performance review): the optimized replay must give, for
// every account and date, the same balance and contributors (1) whatever
// the input and query order and (2) as a fresh replay of the history
// truncated at that date. Over every invariant seed and a sample of the
// 10,000-operation performance fixture. Synthetic data only.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/replay.dart';

import '../fixtures/ledger_cases.dart';
import '../fixtures/performance_seed.dart';

String show(AccountBalance b) => switch (b) {
  KnownBalance(:final amount, :final contributors) =>
    'K ${amount.minorUnits} ${contributors.join(",")}',
  UnknownBalance(:final reason) => 'U ${reason.name}',
};

/// Checks: (1) query order independence; (2) same result as a fresh replay
/// of history truncated at the date (no shared trail across dates).
(int, int, int) check(
  List<Account> accounts,
  List<OperationRevision> history,
  List<CalendarDate> dates,
) {
  final r1 = LedgerReplay.run(accounts: accounts, revisions: history);
  final r2 = LedgerReplay.run(
    accounts: accounts,
    revisions: history.reversed.toList(),
  );
  final fwd = <String, String>{};
  for (final d in dates) {
    for (final a in accounts) {
      fwd['${a.id.value}@$d'] = show(r1.balanceAt(a.id, d));
    }
  }
  var orderDiff = 0;
  for (final d in dates.reversed) {
    for (final a in accounts.reversed) {
      if (fwd['${a.id.value}@$d'] != show(r2.balanceAt(a.id, d))) orderDiff++;
    }
  }
  var truncDiff = 0, compared = 0;
  for (final d in dates) {
    final cut = currentRevisions(history)
        .where((r) => !r.effectiveDate.date.isAfter(d))
        .toList();
    final rt = LedgerReplay.run(accounts: accounts, revisions: cut);
    for (final a in accounts) {
      final full = fwd['${a.id.value}@$d']!;
      final t = show(rt.balanceAt(a.id, d));
      compared++;
      if (full != t) truncDiff++;
    }
  }
  return (orderDiff, truncDiff, compared);
}

List<CalendarDate> datesOf(List<OperationRevision> h) =>
    ({for (final r in h) r.effectiveDate.date}.toList()
      ..sort((a, b) => a.compareTo(b)));

void main() {
  test('seeded generator: order-independent and equal to truncated replay', () {
    var o = 0, t = 0, c = 0;
    for (final seed in invariantSeeds) {
      final l = generateLedger(seed);
      final (od, td, n) = check(l.accounts, l.history, datesOf(l.history));
      o += od;
      t += td;
      c += n;
    }
    expect(c, greaterThan(0));
    expect(o, 0, reason: 'query/input order changed a result');
    expect(t, 0, reason: 'differs from a fresh replay of truncated history');
  });
  test('performance fixture sample: same properties at 10,000 operations', () {
    final s = buildPerformanceSeed();
    final all = datesOf(s.revisions);
    final sample = [
      for (var i = 0; i < all.length; i += all.length ~/ 25) all[i],
      all.last,
    ];
    final (od, td, n) = check(s.accounts, s.revisions, sample);
    expect(n, greaterThan(0));
    expect(od, 0);
    expect(td, 0);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
