/// Deterministic balance replay anchored by absolute observations.
///
/// Balances come from opening values plus active movements; a resolved
/// observation re-anchors an account at its target, and its adjustment is
/// derived as `target - covered history`. An unresolved observation makes
/// the account unknown from its date until a later resolved observation;
/// later observations never cure earlier gaps. Same-day date-only items have
/// no intraday order: a closing balance can be known while the intraday
/// minimum is not, so stable IDs never manufacture an overdraft. Results do
/// not depend on input order. Pure Dart: no Flutter, database or network.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'ledger_command.dart';
import 'ledger_models.dart';
import 'observations.dart';

/// The adjustment derived for one observation from its covered history.
final class DerivedAdjustment {
  DerivedAdjustment({
    required this.observationId,
    required this.accountId,
    required this.target,
    required this.resolved,
    required List<String> coveredContributors,
    this.coveredBalance,
    this.delta,
  }) : coveredContributors = List.unmodifiable(coveredContributors);

  final OperationId observationId;
  final AccountId accountId;
  final Money target;

  /// False while coverage is unresolved; no adjustment is claimed then.
  final bool resolved;

  /// The balance of the covered history, or null when it is unknown (the
  /// observation then only anchors later balances).
  final Money? coveredBalance;

  /// `target - coveredBalance`; never cash income.
  final Money? delta;

  /// Revision tokens explaining [coveredBalance].
  final List<String> coveredContributors;
}

/// A movement before an opening value that already includes it. It counts
/// in balances dated before the opening and never again from the opening
/// on.
final class AbsorbedMovement {
  const AbsorbedMovement({
    required this.operationId,
    required this.accountId,
    required this.amount,
    required this.openingId,
  });

  final OperationId operationId;
  final AccountId accountId;

  /// The movement's signed effect that the opening already includes.
  final Money amount;
  final OperationId openingId;
}

final class _Item {
  _Item(this.revision, this.amount, this.openingAmount);

  final OperationRevision revision;

  /// Signed effect of the revision's non-opening movements on the account.
  final BigInt amount;

  /// The opening value it confirms, when it carries one.
  final BigInt? openingAmount;

  bool get opening => openingAmount != null;

  EffectiveDate get date => revision.effectiveDate;
}

final class _Checkpoint {
  _Checkpoint(this.date, this._make);

  final CalendarDate date;
  final AccountBalance Function() _make;

  /// Built on first use: most checkpoints are never queried, and building
  /// the sorted contributor list for each one made replay quadratic.
  late final AccountBalance balance = _make();
}

/// Replay of the current revisions of a ledger.
final class LedgerReplay {
  LedgerReplay._(
    this._checkpoints,
    this._unavailable,
    this._adjustments,
    List<ReviewIssue> issues,
    List<AbsorbedMovement> absorbed,
  ) : issues = List.unmodifiable(issues),
      absorbed = List.unmodifiable(absorbed);

  /// Replays [revisions] (the whole history; superseded revisions are
  /// ignored) for [accounts].
  factory LedgerReplay.run({
    required Iterable<Account> accounts,
    required Iterable<OperationRevision> revisions,
  }) {
    final current = currentRevisions(revisions);
    final active = current.where((r) => r.isActive).toList();
    final coverage = analyzeCoverage(current);
    final checkpoints = <AccountId, List<_Checkpoint>>{};
    final unavailable = <AccountId, UnknownBalanceReason>{};
    final adjustments = <OperationId, DerivedAdjustment>{};
    final balanceIssues = <ReviewIssue>[];
    final absorbed = <AbsorbedMovement>[];
    final sorted = accounts.toList()
      ..sort((a, b) => a.id.value.compareTo(b.id.value));
    // Index once: each account replays only the revisions that move or
    // observe it (input order kept), instead of scanning all of history.
    final byAccount = <AccountId, List<OperationRevision>>{};
    for (final revision in active) {
      final ids = <AccountId>{
        for (final m in revision.movements) m.accountId,
        ?revision.observation?.accountId,
      };
      for (final id in ids) {
        byAccount.putIfAbsent(id, () => []).add(revision);
      }
    }
    for (final account in sorted) {
      _replayAccount(
        account,
        byAccount[account.id] ?? const [],
        coverage,
        checkpoints,
        unavailable,
        adjustments,
        balanceIssues,
        absorbed,
      );
    }
    final replay = LedgerReplay._(checkpoints, unavailable, adjustments, [
      ...coverage.issues,
      ...balanceIssues,
    ], absorbed);
    final basisIssues = replay._basisIssues(active);
    if (basisIssues.isEmpty) return replay;
    return LedgerReplay._(checkpoints, unavailable, adjustments, [
      ...replay.issues,
      ...basisIssues,
    ], absorbed);
  }

  /// Ownership adjustments whose replayed basis (closing balance of their
  /// date, without their own movement) differs from the confirmed one.
  List<ReviewIssue> _basisIssues(List<OperationRevision> active) {
    final issues = <ReviewIssue>[];
    for (final r in active) {
      final basis = r.adjustmentBasis;
      if (r.type != EntryType.ownershipAdjustment ||
          basis == null ||
          r.movements.length != 1) {
        continue;
      }
      final movement = r.movements.single;
      final closing = balanceAt(movement.accountId, r.effectiveDate.date);
      final matches =
          closing is KnownBalance &&
          closing.amount.currency == basis.currency &&
          closing.amount.wideMinorUnits - movement.amount.wideMinorUnits ==
              basis.wideMinorUnits;
      if (!matches) {
        issues.add(
          ReviewIssue(ReviewIssueCode.ownershipBasisChanged, [
            r.operationId.value,
            movement.accountId.value,
          ]),
        );
      }
    }
    issues.sort((a, b) => a.subjects.first.compareTo(b.subjects.first));
    return issues;
  }

  factory LedgerReplay.of(LedgerContext context) => LedgerReplay.run(
    accounts: context.accounts.values,
    revisions: context.revisions,
  );

  final Map<AccountId, List<_Checkpoint>> _checkpoints;
  final Map<AccountId, UnknownBalanceReason> _unavailable;
  final Map<OperationId, DerivedAdjustment> _adjustments;

  /// Coverage problems, then known negatives and chronology doubts.
  final List<ReviewIssue> issues;

  /// Movements already included in a later opening value, by account.
  final List<AbsorbedMovement> absorbed;

  /// The closing owned balance of [accountId] on [date].
  AccountBalance balanceAt(AccountId accountId, CalendarDate date) {
    final reason = _unavailable[accountId];
    if (reason != null) return UnknownBalance(reason);
    _Checkpoint? latest;
    for (final checkpoint in _checkpoints[accountId] ?? const <_Checkpoint>[]) {
      if (checkpoint.date.isAfter(date)) break;
      latest = checkpoint;
    }
    return latest?.balance ??
        const UnknownBalance(UnknownBalanceReason.noOpeningValue);
  }

  /// Tear-off friendly form for `aggregate(balanceOf: ...)`.
  AccountBalance balanceOf(Account account, CalendarDate date) =>
      balanceAt(account.id, date);

  DerivedAdjustment? adjustmentFor(OperationId observation) =>
      _adjustments[observation];

  /// Every derived adjustment, ordered by observation ID.
  List<DerivedAdjustment> get adjustments {
    final ids = _adjustments.keys.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return [for (final id in ids) _adjustments[id]!];
  }
}

AccountBalance _known(Account account, BigInt value, List<String> tokens) =>
    switch (Money.fromMinor(account.currency, value)) {
      MoneyOk(:final value) => KnownBalance(value, tokens),
      MoneyFailure() => const UnknownBalance(UnknownBalanceReason.overflow),
    };

Money? _money(Account account, BigInt value) =>
    switch (Money.fromMinor(account.currency, value)) {
      MoneyOk(:final value) => value,
      MoneyFailure() => null,
    };

BigInt _sum(Iterable<_Item> items) =>
    items.fold(BigInt.zero, (total, item) => total + item.amount);

/// Whether a segment of same-day items starting at [start] certainly or
/// possibly dips below the floor (zero, or a start already below zero).
/// Date-only items have unknown order; instants are ordered, and equal
/// instants have unknown order among themselves.
({bool known, bool possible}) _segmentRisk(BigInt start, List<_Item> items) {
  final floor = start < BigInt.zero ? start : BigInt.zero;
  var positive = BigInt.zero;
  var negative = BigInt.zero;
  final groups = <DateTime, List<_Item>>{};
  for (final item in items) {
    final instant = item.date.instantUtc;
    if (instant == null) {
      if (item.amount.isNegative) {
        negative += item.amount;
      } else {
        positive += item.amount;
      }
    } else {
      groups.putIfAbsent(instant, () => []).add(item);
    }
  }
  var running = BigInt.zero;
  var worstInstant = BigInt.zero;
  var bestInstant = BigInt.zero;
  for (final instant in groups.keys.toList()..sort()) {
    final group = groups[instant]!;
    final drop = _sum(group.where((i) => i.amount.isNegative));
    if (running + drop < worstInstant) worstInstant = running + drop;
    running += _sum(group);
    if (running < bestInstant) bestInstant = running;
  }
  final closing = start + positive + negative + running;
  final worst = start + negative + worstInstant;
  var best = start + positive + bestInstant;
  if (closing < best) best = closing;
  return (known: best < floor, possible: worst < floor);
}

/// Running state of one account during replay. Contributor tokens since
/// the last anchor live in an append-only [_trail] shared along the replay;
/// each state sees its own prefix of [_length] tokens, so applying a segment
/// appends instead of copying the whole set.
final class _State {
  _State.unknown(this.reason)
    : known = false,
      balance = BigInt.zero,
      _trail = const [],
      _length = 0;

  _State.known(this.balance, this._trail, this._length)
    : known = true,
      reason = UnknownBalanceReason.noOpeningValue;

  _State.anchored(this.balance, String token)
    : known = true,
      reason = UnknownBalanceReason.noOpeningValue,
      _trail = [token],
      _length = 1;

  final bool known;
  final UnknownBalanceReason reason;
  final BigInt balance;
  final List<String> _trail;
  final int _length;

  /// Sorted distinct revision tokens of this state.
  List<String> get tokens =>
      {for (var i = 0; i < _length; i++) _trail[i]}.toList()..sort();
}

/// Applies one segment of same-day items to [state].
_State _apply(_State state, List<_Item> segment) {
  if (!state.known) return state;
  // Append in place when this state is the trail's latest view; otherwise
  // (an earlier prefix) branch off a copy. Earlier views keep their prefix.
  final trail = state._trail.length == state._length
      ? state._trail
      : state._trail.sublist(0, state._length);
  for (final i in segment) {
    trail.add(i.revision.revisionToken);
  }
  return _State.known(state.balance + _sum(segment), trail, trail.length);
}

/// An observation or opening value that re-anchors a balance within a day.
final class _Anchor {
  const _Anchor(this.revision, {required this.isOpening, required this.value});

  final OperationRevision revision;
  final bool isOpening;
  final BigInt value;
}

void _replayAccount(
  Account account,
  List<OperationRevision> active,
  CoverageAnalysis coverage,
  Map<AccountId, List<_Checkpoint>> checkpoints,
  Map<AccountId, UnknownBalanceReason> unavailable,
  Map<OperationId, DerivedAdjustment> adjustments,
  List<ReviewIssue> issues,
  List<AbsorbedMovement> absorbedMovements,
) {
  final collected = <_Item>[];
  final observationDates = <CalendarDate>{};
  for (final revision in active) {
    var amount = BigInt.zero;
    BigInt? openingAmount;
    var touches = false;
    for (final movement in revision.movements) {
      if (movement.accountId != account.id) continue;
      if (movement.amount.currency != account.currency) {
        unavailable[account.id] = UnknownBalanceReason.currencyMismatch;
        return;
      }
      touches = true;
      if (movement.role == MovementRole.opening) {
        openingAmount =
            (openingAmount ?? BigInt.zero) + movement.amount.wideMinorUnits;
      } else {
        amount += movement.amount.wideMinorUnits;
      }
    }
    if (touches) collected.add(_Item(revision, amount, openingAmount));
    if (revision.observation?.accountId == account.id) {
      observationDates.add(revision.effectiveDate.date);
    }
  }

  final openings = collected.where((i) => i.opening).toList();
  if (openings.length > 1) {
    unavailable[account.id] = UnknownBalanceReason.conflictingOpening;
    issues.add(
      ReviewIssue(ReviewIssueCode.conflictingOpening, [
        account.id.value,
        ...openings.map((o) => o.revision.operationId.value).toList()..sort(),
      ]),
    );
    return;
  }
  final opening = openings.isEmpty ? null : openings.single;
  final openingResolved =
      opening == null || coverage.isResolved(opening.revision.operationId);

  // History before the opening stays visible for earlier dates; from the
  // opening on it is already part of the opening value.
  final itemsByDate = <CalendarDate, List<_Item>>{};
  for (final item
      in collected
        ..sort((a, b) => compareOperationsForDisplay(a.revision, b.revision))) {
    if (identical(item, opening)) continue;
    itemsByDate.putIfAbsent(item.date.date, () => []).add(item);
    if (opening != null &&
        openingOrder(item.revision.operationId, item.date, opening.revision) ==
            OpeningOrder.before) {
      final value = _money(account, item.amount);
      if (value != null) {
        absorbedMovements.add(
          AbsorbedMovement(
            operationId: item.revision.operationId,
            accountId: account.id,
            amount: value,
            openingId: opening.revision.operationId,
          ),
        );
      }
    }
  }

  final dates = {
    ...itemsByDate.keys,
    ...observationDates,
    ?opening?.date.date,
  }.toList()..sort();
  final list = checkpoints[account.id] = [];
  var state = _State.unknown(UnknownBalanceReason.noOpeningValue);

  void flag(CalendarDate date, ({bool known, bool possible}) risk) {
    if (!risk.possible) return;
    final issue = ReviewIssue(
      risk.known
          ? ReviewIssueCode.negativeBalance
          : ReviewIssueCode.chronologyUncertain,
      [account.id.value, date.toIso()],
    );
    if (!issues.contains(issue)) issues.add(issue);
  }

  /// Applies [segment] to [from], checking it for negative risk.
  _State step(CalendarDate date, _State from, List<_Item> segment) {
    final next = _apply(from, segment);
    if (from.known) flag(date, _segmentRisk(from.balance, segment));
    return next;
  }

  AccountBalance Function() balanceOf(_State s) =>
      () => s.known
      ? _known(account, s.balance, s.tokens)
      : UnknownBalance(s.reason);

  bool before(_Item item, _Anchor anchor) => anchor.isOpening
      ? openingOrder(item.revision.operationId, item.date, anchor.revision) ==
            OpeningOrder.before
      : happensBefore(item.revision, anchor.revision);

  for (final date in dates) {
    final items = itemsByDate[date] ?? const <_Item>[];
    final observations = coverage.observationsOn(account.id, date);
    final opensToday = opening != null && opening.date.date == date;

    if (observations.any((o) => !coverage.isResolved(o.operationId)) ||
        (opensToday && !openingResolved)) {
      for (final o in observations) {
        adjustments[o.operationId] = DerivedAdjustment(
          observationId: o.operationId,
          accountId: account.id,
          target: o.observation!.target,
          resolved: false,
          coveredContributors: const [],
        );
      }
      state = _State.unknown(UnknownBalanceReason.unresolvedCoverage);
      list.add(_Checkpoint(date, balanceOf(state)));
      continue;
    }

    final anchors = [
      for (final o in observations)
        _Anchor(
          o,
          isOpening: false,
          value: o.observation!.target.wideMinorUnits,
        ),
    ];
    if (opensToday) {
      var position = anchors.length;
      for (var j = 0; j < anchors.length; j++) {
        if (happensBefore(opening.revision, anchors[j].revision)) {
          position = j;
          break;
        }
      }
      anchors.insert(
        position,
        _Anchor(
          opening.revision,
          isOpening: true,
          value: opening.openingAmount!,
        ),
      );
    }

    // Segment j holds items before anchor j (and after j - 1); the last
    // segment holds items after every anchor of the day.
    final segments = List.generate(anchors.length + 1, (_) => <_Item>[]);
    for (final item in items) {
      var position = anchors.length;
      for (var j = 0; j < anchors.length; j++) {
        if (before(item, anchors[j])) {
          position = j;
          break;
        }
      }
      segments[position].add(item);
    }

    for (var j = 0; j < anchors.length; j++) {
      final anchor = anchors[j];
      final covered = step(date, state, segments[j]);
      if (!anchor.isOpening) {
        final o = anchor.revision;
        final target = o.observation!.target;
        adjustments[o.operationId] = DerivedAdjustment(
          observationId: o.operationId,
          accountId: account.id,
          target: target,
          resolved: true,
          coveredBalance: covered.known
              ? _money(account, covered.balance)
              : null,
          delta: covered.known
              ? _money(account, target.wideMinorUnits - covered.balance)
              : null,
          coveredContributors: covered.known ? covered.tokens : const [],
        );
      }
      state = _State.anchored(anchor.value, anchor.revision.revisionToken);
    }
    state = step(date, state, segments.last);
    list.add(_Checkpoint(date, balanceOf(state)));
  }
}

/// Issues that a new posting may not introduce.
const Set<ReviewIssueCode> _blockingCodes = {
  ReviewIssueCode.negativeBalance,
  ReviewIssueCode.chronologyUncertain,
  ReviewIssueCode.unresolvedCoverage,
  ReviewIssueCode.coverageCycle,
  ReviewIssueCode.coverageContradiction,
};

/// Rejects [plan] when its revisions would introduce a known negative
/// balance, a posting valid only under an unconfirmed order, or conflicting
/// observation coverage (for example a same-day movement an observation
/// neither includes nor excludes). Coverage must be made explicit first: the
/// observation can be revised to include or exclude the pending command's
/// operation ID before it is posted. Existing review items elsewhere never
/// block an unrelated posting. Nothing is written either way.
CommandPlan admit(CommandPlan plan, LedgerContext context) {
  if (plan is! PlannedRevisions) return plan;
  final before = LedgerReplay.of(context).issues.toSet();
  final after = LedgerReplay.of(context.withRevisions(plan.revisions));
  final blocking = [
    for (final issue in after.issues)
      if (_blockingCodes.contains(issue.code) && !before.contains(issue)) issue,
  ];
  return blocking.isEmpty ? plan : rejectForReview(blocking);
}
