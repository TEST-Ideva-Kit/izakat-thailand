/// Start-date assertion rules (004 T006, FR-009, FR-010; HWL-02, HWL-09,
/// CAL-01 to CAL-03).
///
/// A user may state when the selected amount first reached nisab: an exact
/// date or a range, entered in Gregorian or Hijri, with an evidence source
/// and a reason. Both calendar forms and the convention ID are stored.
/// Revisions are append-only chains; a withdrawal is a revision too. Only
/// the active exact-date assertion reaches the 003 evaluator, as a
/// user-attested start; a range is shown with a provisional anniversary
/// window only (D-05). An assertion never filters ledger facts, so it can
/// never erase a recorded interruption, and no start is ever defaulted to
/// a first record or an opening date. Pure Dart.
library;

import '../../../core/time/effective_date.dart';
import '../../ledger/domain/ledger_models.dart';
import '../domain/hijri_calendar.dart';
import '../domain/policy_input.dart';
import 'planning_models.dart';

enum AssertionKind { exactDate, dateRange }

enum EnteredCalendar { gregorian, hijri }

enum AssertionEvidenceSource { recordedEvidence, recollection, estimate }

enum AssertionState { active, withdrawn }

/// A date as the user entered it.
sealed class EnteredDate {
  const EnteredDate();
}

final class GregorianEntry extends EnteredDate {
  const GregorianEntry(this.date);

  final CalendarDate date;

  @override
  String toString() => 'GregorianEntry($date)';
}

final class HijriEntry extends EnteredDate {
  const HijriEntry(this.date);

  final HijriDate date;

  @override
  String toString() => 'HijriEntry($date)';
}

/// One immutable assertion revision.
final class StartAssertionRecord {
  const StartAssertionRecord({
    required this.id,
    required this.priorId,
    required this.state,
    required this.kind,
    required this.start,
    required this.end,
    required this.enteredCalendar,
    required this.enteredHijriStart,
    required this.enteredHijriEnd,
    required this.evidenceSource,
    required this.reason,
  });

  final String id;

  /// The revision this one revises or withdraws.
  final String? priorId;
  final AssertionState state;
  final AssertionKind kind;
  final PlanningDate start;

  /// Set only for a range.
  final PlanningDate? end;
  final EnteredCalendar enteredCalendar;

  /// The Hijri text the user entered, when entered in Hijri.
  final HijriDate? enteredHijriStart;
  final HijriDate? enteredHijriEnd;
  final AssertionEvidenceSource evidenceSource;
  final String reason;

  CalendarDate get startDate => start.gregorian;

  CalendarDate? get endDate => end?.gregorian;

  String get conventionId => start.conventionId;
}

/// Outcome of validating an assertion, a revision or a withdrawal.
sealed class AssertionCheck {
  const AssertionCheck();
}

final class AssertionAccepted extends AssertionCheck {
  const AssertionAccepted(this.record);

  final StartAssertionRecord record;
}

final class AssertionRejected extends AssertionCheck {
  const AssertionRejected(this.errors);

  final List<FieldError> errors;

  @override
  String toString() => 'AssertionRejected($errors)';
}

/// A date outside the 003 supported range (`dateOutOfRange`); nothing is
/// clamped or extrapolated.
final class AssertionOutOfRange extends AssertionCheck {
  const AssertionOutOfRange(this.issue);

  final PlanningInputIssue issue;

  @override
  String toString() => 'AssertionOutOfRange($issue)';
}

/// The current head of each chain: records no other record names as prior.
List<StartAssertionRecord> _heads(List<StartAssertionRecord> history) {
  final named = {for (final r in history) ?r.priorId};
  return [
    for (final r in history)
      if (!named.contains(r.id)) r,
  ];
}

/// The active assertion (the head of the active chain), if any.
StartAssertionRecord? activeStartAssertion(List<StartAssertionRecord> history) {
  for (final head in _heads(history)) {
    if (head.state == AssertionState.active) return head;
  }
  return null;
}

/// The revision chain ending at [headId], oldest first.
List<StartAssertionRecord> startAssertionChain(
  List<StartAssertionRecord> history,
  String headId,
) {
  final byId = {for (final r in history) r.id: r};
  final chain = <StartAssertionRecord>[];
  String? next = headId;
  while (next != null && byId.containsKey(next)) {
    final record = byId[next]!;
    chain.insert(0, record);
    next = record.priorId;
  }
  return chain;
}

/// The 003 evaluator input: only an active exact-date assertion (FR-010).
StartAssertion? evaluatorAssertion(List<StartAssertionRecord> history) {
  final active = activeStartAssertion(history);
  if (active == null || active.kind != AssertionKind.exactDate) return null;
  return StartAssertion(
    id: 'assert:${active.id}',
    date: active.startDate,
    source: active.evidenceSource.name,
    reason: active.reason,
  );
}

/// A projected anniversary window: always provisional (D-05).
final class AnniversaryWindow {
  const AnniversaryWindow(this.from, this.to);

  final PlanningDate from;
  final PlanningDate to;

  bool get isProvisional => true;
}

/// The anniversaries of both ends of [record] (one date for an exact
/// assertion), or null beyond the calendar range.
AnniversaryWindow? anniversaryWindow(StartAssertionRecord record) {
  PlanningDate? anniversary(PlanningDate date) =>
      switch (dualDateOfHijri(anniversaryOf(date.hijri))) {
        CalendarOk(:final value) => PlanningDate.of(value),
        CalendarOutOfRange() => null,
      };
  final from = anniversary(record.start);
  final to = anniversary(record.end ?? record.start);
  if (from == null || to == null) return null;
  return AnniversaryWindow(from, to);
}

/// Converts an entry to both calendars; null outside the range.
PlanningDate? _resolve(EnteredDate entry) => switch (entry) {
  GregorianEntry(:final date) => PlanningDate.tryOf(date),
  HijriEntry(:final date) => switch (dualDateOfHijri(date)) {
    CalendarOk(:final value) => PlanningDate.of(value),
    CalendarOutOfRange() => null,
  },
};

/// Validates a new assertion ([priorId] null, allowed only when no
/// assertion is active) or a revision of the active one.
AssertionCheck validateStartAssertion({
  required String id,
  required AssertionKind kind,
  required EnteredDate? start,
  required EnteredDate? end,
  required AssertionEvidenceSource? evidenceSource,
  required String reason,
  required CalendarDate today,
  List<StartAssertionRecord> history = const [],
  String? priorId,
}) {
  final errors = <FieldError>[];
  if (!isValidStableId(id) || history.any((r) => r.id == id)) {
    errors.add(const FieldError('id', FieldErrorCode.invalidStableId));
  }
  final active = activeStartAssertion(history);
  if (priorId == null && active != null) {
    errors.add(const FieldError('priorId', FieldErrorCode.required));
  } else if (priorId != null && active?.id != priorId) {
    errors.add(const FieldError('priorId', FieldErrorCode.invalidLink));
  }

  PlanningDate? from;
  PlanningDate? to;
  if (start == null) {
    errors.add(const FieldError('start', FieldErrorCode.required));
  } else {
    from = _resolve(start);
    if (from == null) {
      return AssertionOutOfRange(
        PlanningInputIssue(PlanningInputIssueCode.dateOutOfRange, [
          id,
          'start',
        ]),
      );
    }
    if (from.gregorian.isAfter(today)) {
      errors.add(const FieldError('start', FieldErrorCode.invalidDate));
    }
  }
  switch (kind) {
    case AssertionKind.exactDate:
      if (end != null) {
        errors.add(const FieldError('end', FieldErrorCode.notAllowedForMode));
      }
    case AssertionKind.dateRange:
      if (end == null) {
        errors.add(const FieldError('end', FieldErrorCode.required));
      } else {
        to = _resolve(end);
        if (to == null) {
          return AssertionOutOfRange(
            PlanningInputIssue(PlanningInputIssueCode.dateOutOfRange, [
              id,
              'end',
            ]),
          );
        }
        if (to.gregorian.isAfter(today) ||
            (from != null && to.gregorian.isBefore(from.gregorian))) {
          errors.add(const FieldError('end', FieldErrorCode.invalidDate));
        }
      }
  }
  if (evidenceSource == null) {
    errors.add(const FieldError('evidenceSource', FieldErrorCode.required));
  }
  final trimmed = reason.trim();
  if (trimmed.isEmpty) {
    errors.add(const FieldError('reason', FieldErrorCode.required));
  }
  if (errors.isNotEmpty) return AssertionRejected(List.unmodifiable(errors));

  final hijri = start is HijriEntry;
  return AssertionAccepted(
    StartAssertionRecord(
      id: id,
      priorId: priorId,
      state: AssertionState.active,
      kind: kind,
      start: from!,
      end: to,
      enteredCalendar: hijri
          ? EnteredCalendar.hijri
          : EnteredCalendar.gregorian,
      enteredHijriStart: hijri ? start.date : null,
      enteredHijriEnd: end is HijriEntry ? end.date : null,
      evidenceSource: evidenceSource!,
      reason: trimmed,
    ),
  );
}

/// Withdraws the active assertion [priorId] with a reason. The withdrawn
/// revision keeps the prior's dates; every earlier version stays.
AssertionCheck withdrawStartAssertion({
  required String id,
  required String priorId,
  required String reason,
  required List<StartAssertionRecord> history,
}) {
  final active = activeStartAssertion(history);
  final errors = <FieldError>[
    if (!isValidStableId(id) || history.any((r) => r.id == id))
      const FieldError('id', FieldErrorCode.invalidStableId),
    if (active?.id != priorId)
      const FieldError('priorId', FieldErrorCode.invalidLink),
    if (reason.trim().isEmpty)
      const FieldError('reason', FieldErrorCode.required),
  ];
  if (errors.isNotEmpty) return AssertionRejected(errors);
  final prior = active!;
  return AssertionAccepted(
    StartAssertionRecord(
      id: id,
      priorId: priorId,
      state: AssertionState.withdrawn,
      kind: prior.kind,
      start: prior.start,
      end: prior.end,
      enteredCalendar: prior.enteredCalendar,
      enteredHijriStart: prior.enteredHijriStart,
      enteredHijriEnd: prior.enteredHijriEnd,
      evidenceSource: prior.evidenceSource,
      reason: reason.trim(),
    ),
  );
}
