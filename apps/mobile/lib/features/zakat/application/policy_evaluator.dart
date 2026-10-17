/// The planning evaluation (004 T007, FR-006 to FR-008).
///
/// [PolicyEvaluator] is a thin wrapper around the 003 entry point
/// `evaluatePolicy`; it is the only planning code that calls 003
/// evaluation. [evaluatePlanning] combines the 003 result, the planning
/// input issues and the display-status rule into a [PlanningEvaluation]
/// with dual-calendar timeline points, events and the "anniversary
/// reached—review values" tasks. Every view is provisional, carries the
/// policy ID, its status and the three label keys, and is never certified.
/// Pure and deterministic.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/ledger_models.dart';
import '../domain/hawl_evaluator.dart';
import '../domain/hijri_calendar.dart';
import '../domain/policy_input.dart';
import '../domain/policy_result.dart';
import '../domain/policy_version.dart';
import 'planning_models.dart';
import 'policy_input_assembler.dart';

/// The policy versions this build implements, by ID.
final Map<String, PolicyVersion> knownPolicies = Map.unmodifiable({
  provisional2026_1.id: provisional2026_1,
});

/// The implemented version [id], or null (`policyUnknownToBuild`).
PolicyVersion? policyById(String id) => knownPolicies[id];

/// Calls the 003 evaluation entry point under one policy version.
final class PolicyEvaluator {
  PolicyEvaluator([PolicyVersion? policy])
    : policy = policy ?? provisional2026_1;

  final PolicyVersion policy;

  PolicyEvaluation evaluate(PolicyInput input) =>
      evaluatePolicy(input, policy: policy);
}

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;

/// Evaluates [assembled] and applies the display rule. [savedAnniversaries]
/// are anniversaries that already have a saved snapshot (no task for them).
PlanningEvaluation evaluatePlanning(
  AssembledInput assembled, {
  PolicyVersion? policy,
  int planningRevision = 0,
  Set<CalendarDate> savedAnniversaries = const {},
}) {
  final evaluator = PolicyEvaluator(policy);
  PlanningEvaluation empty({
    List<PolicyInputError> errors = const [],
    PolicyEvaluationError? failure,
  }) => PlanningEvaluation(
    ledgerRevision: assembled.ledgerRevision,
    planningRevision: planningRevision,
    asOf: assembled.asOf,
    policy: evaluator.policy,
    policyStatusCode: null,
    evidence: null,
    reasons: const [],
    inputIssues: assembled.issues,
    base: const UnknownAmount(),
    threshold: null,
    points: const [],
    events: const [],
    tasks: const [],
    result: null,
    inputErrors: errors,
    failure: failure,
  );

  final PolicyInput input;
  switch (assembled) {
    case PolicyInputUnavailable(:final errors):
      return empty(errors: errors);
    case AssembledPolicyInput(input: final ok):
      input = ok;
  }
  final PolicyResult result;
  switch (evaluator.evaluate(input)) {
    case PolicyEvaluationFailed(:final error):
      return empty(failure: error);
    case PolicyEvaluated(result: final ok):
      result = ok;
  }

  return PlanningEvaluation(
    ledgerRevision: assembled.ledgerRevision,
    planningRevision: planningRevision,
    asOf: assembled.asOf,
    policy: evaluator.policy,
    policyStatusCode: result.status,
    evidence: result.evidence,
    reasons: result.reasons,
    inputIssues: assembled.issues,
    base: baseAtAsOf(result, assembled.unknownBalanceAccounts),
    threshold: result.threshold?.ceiling,
    points: [for (final p in result.timeline) _point(p)],
    events: _events(result),
    tasks: [
      for (final a in result.assessments)
        if (!a.anniversary.gregorian.isAfter(assembled.asOf) &&
            !savedAnniversaries.contains(a.anniversary.gregorian))
          PlanningTask(
            PlanningTaskKind.anniversaryReached,
            PlanningDate.of(a.anniversary),
          ),
    ],
    result: result,
  );
}

/// The selected base at the as-of date. An account whose 002 balance is
/// unknown there makes it a labelled subtotal of the other contributions,
/// even when the policy input computed a number.
AmountView baseAtAsOf(PolicyResult result, Set<AccountId> unknownBalances) {
  final last = result.timeline.last;
  final unknown = {for (final id in unknownBalances) id.value};
  if (unknown.isEmpty) {
    final base = result.selectedBase;
    return base != null
        ? KnownAmount(base)
        : SubtotalAmount(result.knownSubtotal!, last.unconverted);
  }
  final known = Money.sum(_thb, [
    for (final c in last.contributions)
      if (!unknown.contains(c.accountId)) c.converted,
  ]);
  return switch (known) {
    MoneyOk(:final value) => SubtotalAmount(value, last.unconverted),
    MoneyFailure() => const UnknownAmount(),
  };
}

TimelinePointView _point(TimelinePoint p) => TimelinePointView(
  date: PlanningDate.of(p.date),
  base: p.base != null
      ? KnownAmount(p.base!)
      : SubtotalAmount(p.knownSubtotal!, p.unconverted),
  threshold: p.threshold?.ceiling,
  benchmarkDate: p.threshold?.price.date,
  benchmarkAgeDays: p.threshold?.ageDays,
  classification: p.classification,
  transition: p.transition,
  reasons: p.reasons,
);

List<PlanningEvent> _events(PolicyResult result) {
  final events = <PlanningEvent>[];
  for (final p in result.timeline) {
    final date = PlanningDate.of(p.date);
    switch (p.transition) {
      case PointTransition.start:
        events.add(
          PlanningEvent(
            kind: PlanningEventKind.start,
            date: date,
            evidence: EvidenceQuality.supportedByRecords,
          ),
        );
      case PointTransition.interrupted:
        // Interruptions come from recorded below-nisab points only.
        events.add(
          PlanningEvent(
            kind: PlanningEventKind.interruption,
            date: date,
            evidence: EvidenceQuality.supportedByRecords,
          ),
        );
      case PointTransition.anniversary:
        final assessment = result.assessments
            .where((a) => a.anniversary == p.date)
            .firstOrNull;
        events.add(
          PlanningEvent(
            kind: PlanningEventKind.reachedAnniversary,
            date: date,
            evidence: assessment?.evidence,
            reasons: assessment?.reasons ?? const [],
          ),
        );
      case PointTransition.review:
        events.add(
          PlanningEvent(
            kind: PlanningEventKind.review,
            date: date,
            reasons: p.reasons,
          ),
        );
      case null:
        break;
    }
  }
  bool hasStart(DualDate date) => events.any(
    (e) =>
        e.kind == PlanningEventKind.start && e.date.gregorian == date.gregorian,
  );
  // A user-attested start, or the next hawl started by an anniversary.
  for (final start in [?result.hawlStart, ?result.nextHawlStart]) {
    if (hasStart(start)) continue;
    events.add(
      PlanningEvent(
        kind: PlanningEventKind.start,
        date: PlanningDate.of(start),
        evidence: result.evidence,
      ),
    );
  }
  final DualDate? projected = switch (result.status) {
    ZakatStatus.hawlRunning => result.anniversary,
    ZakatStatus.dueProvisional => _anniversaryOf(result.nextHawlStart),
    _ => null,
  };
  if (projected != null) {
    events.add(
      PlanningEvent(
        kind: PlanningEventKind.projectedAnniversary,
        date: PlanningDate.of(projected),
      ),
    );
  }
  events.sort((a, b) {
    final byDate = a.date.gregorian.compareTo(b.date.gregorian);
    return byDate != 0 ? byDate : a.kind.index.compareTo(b.kind.index);
  });
  return events;
}

DualDate? _anniversaryOf(DualDate? start) {
  if (start == null) return null;
  return switch (dualDateOfHijri(anniversaryOf(start.hijri))) {
    CalendarOk(:final value) => value,
    CalendarOutOfRange() => null,
  };
}
