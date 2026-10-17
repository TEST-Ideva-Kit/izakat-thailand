/// Editable entry templates and drafts.
///
/// A template only prefills drafts, and a draft never affects balances: it is
/// not an operation revision. An occurrence that arrives becomes a draft the
/// user can change, confirm or dismiss; nothing is posted automatically.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import 'entries.dart';
import 'ledger_command.dart';
import 'ledger_models.dart';

/// Repeats on [dayOfMonth] each month from [startsOn]; a day past the end of
/// a shorter month falls on that month's last day.
final class MonthlyRecurrence {
  const MonthlyRecurrence({
    required this.dayOfMonth,
    required this.startsOn,
    this.endsOn,
  });

  final int dayOfMonth;
  final CalendarDate startsOn;
  final CalendarDate? endsOn;

  bool get isValid =>
      dayOfMonth >= 1 &&
      dayOfMonth <= 31 &&
      (endsOn == null || !endsOn!.isBefore(startsOn));
}

/// Reusable default fields for routine income or expense entries.
final class EntryTemplate {
  const EntryTemplate._({
    required this.id,
    required this.name,
    required this.type,
    this.accountId,
    this.amount,
    this.categoryId,
    this.note,
    this.recurrence,
  });

  final String id;
  final String name;
  final RoutineEntryType type;
  final AccountId? accountId;
  final Money? amount;
  final String? categoryId;
  final String? note;
  final MonthlyRecurrence? recurrence;

  /// A changed template; drafts already created and posted entries keep
  /// their own values.
  EntryTemplate edit({
    String? name,
    AccountId? accountId,
    Money? amount,
    String? categoryId,
    String? note,
    MonthlyRecurrence? recurrence,
  }) => EntryTemplate._(
    id: id,
    name: name ?? this.name,
    type: type,
    accountId: accountId ?? this.accountId,
    amount: amount ?? this.amount,
    categoryId: categoryId ?? this.categoryId,
    note: note ?? this.note,
    recurrence: recurrence ?? this.recurrence,
  );
}

/// Validates a template. Only income and expense templates are supported;
/// refunds and reversals always need an explicit original.
Validated<EntryTemplate> validateTemplate({
  required String id,
  required String name,
  required RoutineEntryType type,
  AccountId? accountId,
  Money? amount,
  String? categoryId,
  String? note,
  MonthlyRecurrence? recurrence,
}) {
  final errors = <FieldError>[];
  if (!isValidStableId(id)) {
    errors.add(const FieldError('id', FieldErrorCode.invalidStableId));
  }
  if (name.trim().isEmpty) {
    errors.add(const FieldError('name', FieldErrorCode.required));
  }
  if (type != RoutineEntryType.income && type != RoutineEntryType.expense) {
    errors.add(const FieldError('type', FieldErrorCode.notAllowedForMode));
  }
  if (amount != null && !amount.isPositive) {
    errors.add(const FieldError('amount', FieldErrorCode.mustBePositive));
  }
  if (recurrence != null && !recurrence.isValid) {
    errors.add(
      const FieldError('recurrence', FieldErrorCode.invalidRecurrence),
    );
  }
  if (errors.isNotEmpty) return Invalid(errors);
  return Valid(
    EntryTemplate._(
      id: id,
      name: name.trim(),
      type: type,
      accountId: accountId,
      amount: amount,
      categoryId: categoryId,
      note: note,
      recurrence: recurrence,
    ),
  );
}

/// One dated occurrence of a recurring template.
final class TemplateOccurrence {
  const TemplateOccurrence({required this.templateId, required this.date});

  final String templateId;
  final CalendarDate date;

  /// Stable identity so an occurrence is drafted or dismissed only once.
  String get id => '$templateId@${date.toIso()}';
}

CalendarDate _clampedDate(int year, int month, int dayOfMonth) {
  for (var d = dayOfMonth; d >= 28; d--) {
    final date = CalendarDate.tryCreate(year, month, d);
    if (date != null) return date;
  }
  return CalendarDate(year, month, dayOfMonth);
}

/// Occurrences dated on or before [through] that are not yet [handled]
/// (drafted or dismissed), oldest first.
List<TemplateOccurrence> dueOccurrences(
  EntryTemplate template, {
  required CalendarDate through,
  Set<String> handled = const {},
}) {
  final rule = template.recurrence;
  if (rule == null || !rule.isValid) return const [];
  final result = <TemplateOccurrence>[];
  var year = rule.startsOn.year;
  var month = rule.startsOn.month;
  while (true) {
    final date = _clampedDate(year, month, rule.dayOfMonth);
    if (date.isAfter(through)) break;
    final end = rule.endsOn;
    if (end != null && date.isAfter(end)) break;
    if (!date.isBefore(rule.startsOn)) {
      final occurrence = TemplateOccurrence(
        templateId: template.id,
        date: date,
      );
      if (!handled.contains(occurrence.id)) result.add(occurrence);
    }
    month++;
    if (month > 12) {
      month = 1;
      year++;
    }
  }
  return result;
}

/// An unconfirmed entry. It is never a revision and has no balance effect.
///
/// It holds the full [effectiveDate] evidence: source, precision and, for a
/// typed or pasted date, the original text and the reading the user
/// confirmed, so a resumed draft posts exactly what was confirmed.
final class EntryDraft {
  const EntryDraft._({
    required this.id,
    required this.commandId,
    required this.type,
    required this.effectiveDate,
    required this.source,
    this.accountId,
    this.amount,
    this.categoryId,
    this.note,
    this.templateId,
    this.occurrenceId,
  });

  /// Restores a draft exactly as it was persisted (encrypted draft storage).
  /// Fields are taken as stored, so the stable [commandId] survives reopen.
  /// [interpretation] is the confirmed reading of typed or pasted text;
  /// [localTime] with [utcOffsetMinutes] restores a confirmed instant
  /// (both or neither; an invalid offset throws [ArgumentError]).
  factory EntryDraft.restore({
    required String id,
    required CommandId commandId,
    required RoutineEntryType type,
    required CalendarDate date,
    required String timeZoneId,
    required DateEvidenceSource dateSource,
    required EntrySource source,
    AccountId? accountId,
    Money? amount,
    String? categoryId,
    String? note,
    String? templateId,
    String? occurrenceId,
    DateInterpretation? interpretation,
    LocalTime? localTime,
    int? utcOffsetMinutes,
  }) {
    if ((localTime == null) != (utcOffsetMinutes == null)) {
      throw ArgumentError.value(localTime, 'localTime', 'needs its offset');
    }
    final effectiveDate = localTime == null
        ? EffectiveDate.dateOnly(
            date: date,
            timeZoneId: timeZoneId,
            source: dateSource,
            interpretation: interpretation,
          )
        : EffectiveDate.instant(
                date: date,
                time: localTime,
                utcOffsetMinutes: utcOffsetMinutes!,
                timeZoneId: timeZoneId,
                source: dateSource,
                interpretation: interpretation,
              ) ??
              (throw ArgumentError.value(utcOffsetMinutes, 'utcOffsetMinutes'));
    return EntryDraft._(
      id: id,
      commandId: commandId,
      type: type,
      effectiveDate: effectiveDate,
      source: source,
      accountId: accountId,
      amount: amount,
      categoryId: categoryId,
      note: note,
      templateId: templateId,
      occurrenceId: occurrenceId,
    );
  }

  final String id;

  /// Stable across edits and retries of this draft's submission.
  final CommandId commandId;
  final RoutineEntryType type;
  final AccountId? accountId;
  final Money? amount;

  /// The full date evidence the draft will post with.
  final EffectiveDate effectiveDate;
  final EntrySource source;
  final String? categoryId;
  final String? note;
  final String? templateId;
  final String? occurrenceId;

  CalendarDate get date => effectiveDate.date;
  String get timeZoneId => effectiveDate.timeZoneId;
  DateEvidenceSource get dateSource => effectiveDate.source;

  /// The confirmed reading of typed or pasted date text, if any.
  DateInterpretation? get dateInterpretation => effectiveDate.interpretation;

  /// Fields that must be supplied before the draft can be submitted.
  List<String> get missingFields => [
    if (accountId == null) 'accountId',
    if (amount == null) 'amount',
  ];

  /// An edited copy. Changing the date records it as user-entered (date
  /// only, no interpretation); use [confirmPastedDate] or
  /// [withEffectiveDate] to keep richer evidence.
  EntryDraft edit({
    AccountId? accountId,
    Money? amount,
    CalendarDate? date,
    String? categoryId,
    bool clearCategory = false,
    String? note,
    RoutineEntryType? type,
  }) => EntryDraft._(
    id: id,
    commandId: commandId,
    type: type ?? this.type,
    accountId: accountId ?? this.accountId,
    amount: amount ?? this.amount,
    effectiveDate: date == null
        ? effectiveDate
        : EffectiveDate.dateOnly(
            date: date,
            timeZoneId: timeZoneId,
            source: DateEvidenceSource.userEntered,
          ),
    source: source,
    categoryId: clearCategory ? null : categoryId ?? this.categoryId,
    note: note ?? this.note,
    templateId: templateId,
    occurrenceId: occurrenceId,
  );

  /// The user's explicit choice of a reading of pasted text: the date is
  /// that candidate's, its source `pasted`, and the original text and
  /// reading are kept (date only, in the draft's time zone).
  EntryDraft confirmPastedDate(DateCandidate candidate) => withEffectiveDate(
    EffectiveDate.dateOnly(
      date: candidate.date,
      timeZoneId: timeZoneId,
      source: DateEvidenceSource.pasted,
      interpretation: candidate.interpretation,
    ),
  );

  /// A copy with [date] as its complete date evidence.
  EntryDraft withEffectiveDate(EffectiveDate date) => EntryDraft._(
    id: id,
    commandId: commandId,
    type: type,
    accountId: accountId,
    amount: amount,
    effectiveDate: date,
    source: source,
    categoryId: categoryId,
    note: note,
    templateId: templateId,
    occurrenceId: occurrenceId,
  );
}

/// A quick-entry draft defaulting to a visible, editable [today] and the
/// most recently used account.
EntryDraft quickEntryDraft({
  required String id,
  required CommandId commandId,
  required RoutineEntryType type,
  required CalendarDate today,
  required String timeZoneId,
  AccountId? recentAccountId,
}) => EntryDraft._(
  id: id,
  commandId: commandId,
  type: type,
  accountId: recentAccountId,
  effectiveDate: EffectiveDate.dateOnly(
    date: today,
    timeZoneId: timeZoneId,
    source: DateEvidenceSource.quickEntryDefault,
  ),
  source: EntrySource.manual,
);

/// A draft prefilled from [template] for one arrived [occurrence].
EntryDraft draftFromOccurrence(
  EntryTemplate template,
  TemplateOccurrence occurrence, {
  required String id,
  required CommandId commandId,
  required String timeZoneId,
}) => EntryDraft._(
  id: id,
  commandId: commandId,
  type: template.type,
  accountId: template.accountId,
  amount: template.amount,
  effectiveDate: EffectiveDate.dateOnly(
    date: occurrence.date,
    timeZoneId: timeZoneId,
    source: DateEvidenceSource.template,
  ),
  source: EntrySource.template,
  categoryId: template.categoryId,
  note: template.note,
  templateId: template.id,
  occurrenceId: occurrence.id,
);

/// Whether a draft can become a command.
sealed class DraftSubmission {
  const DraftSubmission();
}

final class DraftReady extends DraftSubmission {
  const DraftReady(this.command);

  final LedgerCommand command;
}

/// The draft stays a draft; [result] explains what is missing.
final class DraftNotReady extends DraftSubmission {
  const DraftNotReady(this.result);

  final CommandResult result;
}

/// Turns a confirmed draft into a command carrying its stable command ID.
DraftSubmission submitDraft(
  EntryDraft draft, {
  required LedgerRevision expectedRevision,
  required CalendarDate today,
}) {
  final missing = draft.missingFields;
  if (missing.isNotEmpty) {
    return DraftNotReady(
      ValidationFailed([
        for (final field in missing) FieldError(field, FieldErrorCode.required),
      ]),
    );
  }
  final effectiveDate = draft.effectiveDate;
  final posting = checkPostingDate(effectiveDate, today: today);
  if (posting is DraftOnlyDate) return DraftNotReady(posting.toCommandResult());
  return DraftReady(
    LedgerCommand(
      id: draft.commandId,
      expectedRevision: expectedRevision,
      payload: EntryPayload(
        type: draft.type,
        accountId: draft.accountId!,
        amount: draft.amount!,
        effectiveDate: effectiveDate,
        source: draft.source,
        categoryId: draft.categoryId,
        note: draft.note,
      ),
    ),
  );
}
