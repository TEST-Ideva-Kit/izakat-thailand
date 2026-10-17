/// Absolute valuation and reconciliation observations and their coverage.
///
/// An observation records a new owned total at a point in time; its
/// adjustment is derived later from the covered history, so it is never a
/// deposit or cash income. Same-day movements whose order is not known from
/// confirmed instants must be explicitly included or excluded. Coverage
/// claims form a graph of before/after edges that must be acyclic and
/// consistent with known dates and instants; transfers are indivisible nodes.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'aggregation.dart';
import 'ledger_command.dart';
import 'ledger_models.dart';

/// Canonical fields of a coverage choice, in a stable order.
List<Object?> coverageFields(ObservationCoverage coverage) => [
  [for (final id in coverage.included) id.value]..sort(),
  [for (final id in coverage.excluded) id.value]..sort(),
  coverage.priorObservation?.value,
];

/// Payload confirming an observed absolute owned value.
final class ObservationPayload extends CommandPayload {
  ObservationPayload({
    required this.accountId,
    required this.target,
    required ObservationKind kind,
    required this.effectiveDate,
    ObservationCoverage? coverage,
    this.reason,
    this.note,
  }) : observationKind = kind,
       coverage = coverage ?? ObservationCoverage();

  final AccountId accountId;

  /// The absolute owned value; zero is a deliberate value.
  final Money target;
  final ObservationKind observationKind;
  final EffectiveDate effectiveDate;
  final ObservationCoverage coverage;

  /// Required for a reconciliation; optional for a valuation.
  final String? reason;
  final String? note;

  @override
  OperationKind get kind => OperationKind.confirmObservation;

  @override
  List<Object?> get canonicalFields => [
    accountId.value,
    target,
    observationKind,
    effectiveDate,
    coverageFields(coverage),
    reason,
    note,
  ];
}

/// Coverage may name operations that move [accountId] (its opening
/// included) or IDs of commands not yet posted; never [self] or an
/// operation of another account, which analysis and replay would ignore.
List<FieldError> coverageLinkErrors(
  ObservationCoverage coverage,
  AccountId accountId,
  OperationId self,
  LedgerContext context,
) {
  for (final id in [...coverage.included, ...coverage.excluded]) {
    final listed = context.tipOf(id);
    if (id == self) {
      return const [FieldError('coverage', FieldErrorCode.invalidLink)];
    }
    if (listed == null || !listed.isActive) continue;
    if (!touchesAccount(listed, accountId)) {
      return const [FieldError('coverage', FieldErrorCode.invalidLink)];
    }
  }
  return const [];
}

/// Validates a new observation.
CommandPlan planObservation(LedgerCommand command, LedgerContext context) {
  final payload = command.payload;
  if (payload is! ObservationPayload) {
    throw ArgumentError.value(payload.kind, 'command', 'not an observation');
  }
  return buildObservationRevision(
    payload,
    context,
    RevisionTarget.newOperation(command),
  );
}

/// Builds an observation revision for [target]. Unresolved, cyclic or
/// contradictory coverage keeps it a draft for review.
CommandPlan buildObservationRevision(
  ObservationPayload payload,
  LedgerContext context,
  RevisionTarget target,
) {
  final account = context.accounts[payload.accountId];
  if (account == null) {
    return rejectFields([
      const FieldError('accountId', FieldErrorCode.unknownAccount),
    ]);
  }
  if (payload.target.currency != account.currency) {
    return rejectFields([
      const FieldError('target', FieldErrorCode.currencyMismatch),
    ]);
  }
  if (payload.target.isNegative) {
    return rejectFields([
      const FieldError('target', FieldErrorCode.mustBeNonNegative),
    ]);
  }
  final reason = (payload.reason ?? target.reason)?.trim();
  final isReconciliation =
      payload.observationKind == ObservationKind.reconciliation;
  if (isReconciliation && (reason == null || reason.isEmpty)) {
    return rejectFields([const FieldError('reason', FieldErrorCode.required)]);
  }
  final date = checkPostingDate(payload.effectiveDate, today: context.today);
  if (date is DraftOnlyDate) return rejectForReview(date.issues);
  final posting = checkPostingTarget(
    accountId: account.id,
    effectiveDate: payload.effectiveDate.date,
    groups: context.groups,
    aggregationRevisions: context.aggregationRevisions,
  );
  if (posting is PostingBlocked) return rejectForReview([posting.issue]);
  final links = coverageLinkErrors(
    payload.coverage,
    account.id,
    target.operationId,
    context,
  );
  if (links.isNotEmpty) return rejectFields(links);

  final revision = OperationRevision(
    operationId: target.operationId,
    revision: target.revision,
    parentRevision: target.parentRevision,
    commandId: target.commandId,
    type: isReconciliation ? EntryType.reconciliation : EntryType.valuation,
    state: RecordState.confirmed,
    effectiveDate: payload.effectiveDate,
    movements: const [],
    source: EntrySource.manual,
    recordedAtUtc: context.recordedAtUtc,
    note: payload.note,
    reason: reason == null || reason.isEmpty ? null : reason,
    observation: ObservationDetails(
      accountId: account.id,
      target: payload.target,
      kind: payload.observationKind,
      coverage: payload.coverage,
    ),
  );
  final issues = coverageIssuesFor(revision, context);
  if (issues.isNotEmpty) return rejectForReview(issues);
  return PlannedRevisions([revision]);
}

/// Coverage problems of [proposed] once it replaces its operation's current
/// revision. Empty when the coverage cut is fully resolved.
List<ReviewIssue> coverageIssuesFor(
  OperationRevision proposed,
  LedgerContext context,
) =>
    analyzeCoverage(currentRevisions([...context.revisions, proposed]))
        .issuesFor(proposed.operationId);

/// Whether [revision] has movements on [accountId].
bool touchesAccount(OperationRevision revision, AccountId accountId) =>
    revision.movements.any((m) => m.accountId == accountId);

/// Whether [movement] (an operation with movements on the observed account)
/// happened before the observation [observed]. Own movements of an
/// observation's revision happen after it.
bool happensBefore(OperationRevision movement, OperationRevision observed) {
  if (movement.operationId == observed.operationId) return false;
  final coverage = observed.observation!.coverage;
  if (coverage.included.contains(movement.operationId)) return true;
  if (coverage.excluded.contains(movement.operationId)) return false;
  return compareChronology(movement.effectiveDate, observed.effectiveDate) ==
      ChronologyRelation.before;
}

typedef _DayKey = (AccountId, CalendarDate);

/// Coverage problems of every active observation, plus the explicit order of
/// same-day observations of one account.
final class CoverageAnalysis {
  CoverageAnalysis._(this._issues, this._order);

  final Map<OperationId, List<ReviewIssue>> _issues;
  final Map<_DayKey, List<OperationRevision>> _order;

  List<ReviewIssue> issuesFor(OperationId observation) =>
      _issues[observation] ?? const [];

  bool isResolved(OperationId observation) => issuesFor(observation).isEmpty;

  /// Every problem, ordered by observation ID.
  List<ReviewIssue> get issues {
    final ids = _issues.keys.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return [for (final id in ids) ..._issues[id]!];
  }

  /// Same-day observations of [accountId] on [date] in their confirmed
  /// order; meaningful only when all of them are resolved.
  List<OperationRevision> observationsOn(
    AccountId accountId,
    CalendarDate date,
  ) => _order[(accountId, date)] ?? const [];
}

/// Analyzes coverage of the active observations among [current] revisions.
CoverageAnalysis analyzeCoverage(Iterable<OperationRevision> current) {
  final active = current.where((r) => r.isActive).toList()
    ..sort((a, b) => a.operationId.value.compareTo(b.operationId.value));
  final byId = {for (final r in active) r.operationId: r};
  final movers = <_DayKey, List<OperationRevision>>{};
  final moversOf = <AccountId, List<OperationRevision>>{};
  final observationsByDay = <_DayKey, List<OperationRevision>>{};
  for (final revision in active) {
    final date = revision.effectiveDate.date;
    for (final accountId in {for (final m in revision.movements) m.accountId}) {
      movers.putIfAbsent((accountId, date), () => []).add(revision);
      moversOf.putIfAbsent(accountId, () => []).add(revision);
    }
    final observed = revision.observation;
    if (observed != null) {
      observationsByDay
          .putIfAbsent((observed.accountId, date), () => [])
          .add(revision);
    }
  }

  final issues = <OperationId, List<ReviewIssue>>{};
  void add(OperationRevision o, ReviewIssue issue) {
    final list = issues.putIfAbsent(o.operationId, () => []);
    if (!list.contains(issue)) list.add(issue);
  }

  // Same-day "before" edges between operation IDs.
  final edges = <String, Set<String>>{};
  void edge(OperationId from, OperationId to) =>
      edges.putIfAbsent(from.value, () => {}).add(to.value);

  // Same-day observation order edges used for explicit chains.
  final chain = <OperationId, Set<OperationId>>{};

  for (final entry in observationsByDay.entries) {
    final (accountId, date) = entry.key;
    for (final o in entry.value) {
      final coverage = o.observation!.coverage;
      ReviewIssue issue(ReviewIssueCode code, OperationId other) =>
          ReviewIssue(code, [o.operationId.value, other.value]);
      final included = coverage.included.toSet();
      final excluded = coverage.excluded.toSet();
      for (final id in included.intersection(excluded)) {
        add(o, issue(ReviewIssueCode.coverageContradiction, id));
      }
      for (final (ids, before) in [(included, true), (excluded, false)]) {
        for (final id in ids) {
          if (included.contains(id) && excluded.contains(id)) continue;
          final r = byId[id];
          if (r == null || r == o || !touchesAccount(r, accountId)) continue;
          final relation = compareChronology(r.effectiveDate, o.effectiveDate);
          final contradicts = before
              ? relation == ChronologyRelation.after
              : relation == ChronologyRelation.before;
          if (contradicts) {
            add(o, issue(ReviewIssueCode.coverageContradiction, id));
          } else if (r.effectiveDate.date == date) {
            before ? edge(id, o.operationId) : edge(o.operationId, id);
          }
        }
      }
      for (final r
          in movers[(accountId, date)] ?? const <OperationRevision>[]) {
        if (r == o ||
            included.contains(r.operationId) ||
            excluded.contains(r.operationId)) {
          continue;
        }
        final relation = compareChronology(r.effectiveDate, o.effectiveDate);
        if (relation == ChronologyRelation.before) {
          edge(r.operationId, o.operationId);
        } else if (relation == ChronologyRelation.after) {
          edge(o.operationId, r.operationId);
        } else {
          add(o, issue(ReviewIssueCode.unresolvedCoverage, r.operationId));
        }
      }
      // Confirmed instants that contradict local-date order (for example a
      // different time zone) cannot be placed silently on either side.
      if (o.effectiveDate.instantUtc != null) {
        for (final r in moversOf[accountId] ?? const <OperationRevision>[]) {
          if (r == o || r.effectiveDate.instantUtc == null) continue;
          final byDate = r.effectiveDate.date.compareTo(date);
          if (byDate == 0) continue;
          final relation = compareChronology(r.effectiveDate, o.effectiveDate);
          if ((byDate < 0 && relation == ChronologyRelation.after) ||
              (byDate > 0 && relation == ChronologyRelation.before)) {
            add(o, issue(ReviewIssueCode.coverageContradiction, r.operationId));
          }
        }
      }
      final prior = coverage.priorObservation;
      if (prior != null) {
        final p = byId[prior];
        final valid =
            p != null &&
            p != o &&
            p.observation?.accountId == accountId &&
            p.effectiveDate.date == date &&
            compareChronology(p.effectiveDate, o.effectiveDate) !=
                ChronologyRelation.after;
        if (valid) {
          edge(prior, o.operationId);
          chain.putIfAbsent(prior, () => {}).add(o.operationId);
        } else {
          add(o, issue(ReviewIssueCode.coverageContradiction, prior));
        }
      }
      for (final p in entry.value) {
        if (p == o) continue;
        final relation = compareChronology(p.effectiveDate, o.effectiveDate);
        if (relation == ChronologyRelation.before) {
          edge(p.operationId, o.operationId);
          chain.putIfAbsent(p.operationId, () => {}).add(o.operationId);
        }
      }
    }
  }

  // Openings: same-day movements of unknown order need explicit coverage,
  // exactly like observations; listed items that contradict chronology are
  // contradictions.
  for (final o in active) {
    for (final accountId in {
      for (final m in o.movements)
        if (m.role == MovementRole.opening) m.accountId,
    }) {
      final coverage = o.openingCoverage;
      for (final r in moversOf[accountId] ?? const <OperationRevision>[]) {
        if (r == o) continue;
        final order = openingOrder(r.operationId, r.effectiveDate, o);
        if (order == OpeningOrder.unknown) {
          final listed =
              coverage != null &&
              (coverage.included.contains(r.operationId) ||
                  coverage.excluded.contains(r.operationId));
          add(
            o,
            ReviewIssue(
              listed
                  ? ReviewIssueCode.coverageContradiction
                  : ReviewIssueCode.unresolvedCoverage,
              [o.operationId.value, r.operationId.value],
            ),
          );
        } else if (r.effectiveDate.date == o.effectiveDate.date) {
          order == OpeningOrder.before
              ? edge(r.operationId, o.operationId)
              : edge(o.operationId, r.operationId);
        }
      }
    }
  }

  bool reaches(OperationId from, OperationId to) {
    final seen = <OperationId>{};
    final stack = [from];
    while (stack.isNotEmpty) {
      final next = stack.removeLast();
      if (next == to) return true;
      if (!seen.add(next)) continue;
      stack.addAll(chain[next] ?? const {});
    }
    return false;
  }

  final order = <_DayKey, List<OperationRevision>>{};
  for (final entry in observationsByDay.entries) {
    final day = entry.value;
    for (final o in day) {
      for (final p in day) {
        if (p == o) continue;
        if (!reaches(p.operationId, o.operationId) &&
            !reaches(o.operationId, p.operationId)) {
          add(
            o,
            ReviewIssue(ReviewIssueCode.unresolvedCoverage, [
              o.operationId.value,
              p.operationId.value,
            ]),
          );
        }
      }
    }
    order[entry.key] = [...day]
      ..sort((a, b) {
        if (reaches(a.operationId, b.operationId)) return -1;
        if (reaches(b.operationId, a.operationId)) return 1;
        return a.operationId.value.compareTo(b.operationId.value);
      });
  }

  for (final component in _cycles(edges)) {
    final subjects = component.toList()..sort();
    for (final id in subjects) {
      final o = byId[OperationId(id)];
      if (o != null && o.observation != null) {
        add(o, ReviewIssue(ReviewIssueCode.coverageCycle, subjects));
      }
    }
  }

  return CoverageAnalysis._(issues, order);
}

/// Strongly connected components with more than one node (Tarjan), visited
/// in sorted order so the result never depends on input order.
List<Set<String>> _cycles(Map<String, Set<String>> edges) {
  final nodes = {...edges.keys, for (final v in edges.values) ...v}.toList()
    ..sort();
  var counter = 0;
  final index = <String, int>{};
  final low = <String, int>{};
  final onStack = <String>{};
  final stack = <String>[];
  final result = <Set<String>>[];

  void visit(String v) {
    index[v] = counter;
    low[v] = counter;
    counter++;
    stack.add(v);
    onStack.add(v);
    for (final w in (edges[v]?.toList() ?? <String>[])..sort()) {
      if (!index.containsKey(w)) {
        visit(w);
        low[v] = low[v]! < low[w]! ? low[v]! : low[w]!;
      } else if (onStack.contains(w)) {
        low[v] = low[v]! < index[w]! ? low[v]! : index[w]!;
      }
    }
    if (low[v] == index[v]) {
      final component = <String>{};
      String w;
      do {
        w = stack.removeLast();
        onStack.remove(w);
        component.add(w);
      } while (w != v);
      if (component.length > 1) result.add(component);
    }
  }

  for (final v in nodes) {
    if (!index.containsKey(v)) visit(v);
  }
  return result;
}

/// Payload confirming an account's opening owned value.
final class OpeningPayload extends CommandPayload {
  OpeningPayload({
    required this.accountId,
    required this.amount,
    required this.effectiveDate,
    ObservationCoverage? coverage,
    this.note,
  }) : coverage = coverage ?? ObservationCoverage();

  final AccountId accountId;
  final Money amount;
  final EffectiveDate effectiveDate;
  final ObservationCoverage coverage;
  final String? note;

  @override
  OperationKind get kind => OperationKind.recordOpening;

  @override
  List<Object?> get canonicalFields => [
    accountId.value,
    amount,
    effectiveDate,
    coverageFields(coverage),
    note,
  ];
}

/// Validates a new opening value.
CommandPlan planOpening(LedgerCommand command, LedgerContext context) {
  final payload = command.payload;
  if (payload is! OpeningPayload) {
    throw ArgumentError.value(payload.kind, 'command', 'not an opening');
  }
  return buildOpeningRevision(
    payload,
    context,
    RevisionTarget.newOperation(command),
  );
}

/// Builds an opening revision for [target]. An account has at most one
/// active opening: a later value change is an ownership adjustment or an
/// observation. Same-day movements of unknown order must be covered.
CommandPlan buildOpeningRevision(
  OpeningPayload payload,
  LedgerContext context,
  RevisionTarget target,
) {
  final account = context.accounts[payload.accountId];
  if (account == null) {
    return rejectFields([
      const FieldError('accountId', FieldErrorCode.unknownAccount),
    ]);
  }
  final movement = openingMovement(account, payload.amount);
  if (movement is Invalid<Movement>) return rejectFields(movement.errors);
  final hasOther = context.current.any(
    (r) =>
        r.isActive &&
        r.operationId != target.operationId &&
        isOpeningOf(r, account.id),
  );
  if (hasOther) {
    return rejectFields([
      const FieldError('accountId', FieldErrorCode.openingExists),
    ]);
  }
  // Coverage may name this account's movements, or IDs of commands not yet
  // posted; never another operation (an observation, another account's
  // movement or an opening), which analysis and replay would ignore.
  for (final id in [
    ...payload.coverage.included,
    ...payload.coverage.excluded,
  ]) {
    final listed = context.tipOf(id);
    if (listed == null || !listed.isActive) continue;
    final valid =
        id != target.operationId &&
        touchesAccount(listed, account.id) &&
        !isOpeningOf(listed, account.id);
    if (!valid) {
      return rejectFields([
        const FieldError('coverage', FieldErrorCode.invalidLink),
      ]);
    }
  }
  final date = checkPostingDate(payload.effectiveDate, today: context.today);
  if (date is DraftOnlyDate) return rejectForReview(date.issues);
  final posting = checkPostingTarget(
    accountId: account.id,
    effectiveDate: payload.effectiveDate.date,
    groups: context.groups,
    aggregationRevisions: context.aggregationRevisions,
  );
  if (posting is PostingBlocked) return rejectForReview([posting.issue]);
  final revision = OperationRevision(
    operationId: target.operationId,
    revision: target.revision,
    parentRevision: target.parentRevision,
    commandId: target.commandId,
    type: EntryType.opening,
    state: RecordState.confirmed,
    effectiveDate: payload.effectiveDate,
    movements: [(movement as Valid<Movement>).value],
    source: EntrySource.manual,
    recordedAtUtc: context.recordedAtUtc,
    note: payload.note,
    reason: target.reason,
    openingCoverage: payload.coverage,
  );
  final issues = coverageIssuesFor(revision, context);
  if (issues.isNotEmpty) return rejectForReview(issues);
  return PlannedRevisions([revision]);
}
