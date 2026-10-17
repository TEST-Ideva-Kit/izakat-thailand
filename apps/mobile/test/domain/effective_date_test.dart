// Synthetic date-evidence and command/result fixtures.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;
const String bangkok = 'Asia/Bangkok';

final class _ExpensePayload extends CommandPayload {
  const _ExpensePayload({
    required this.accountId,
    required this.amount,
    required this.date,
  });

  final AccountId accountId;
  final Money amount;
  final EffectiveDate date;

  @override
  OperationKind get kind => OperationKind.postExpense;

  @override
  List<Object?> get canonicalFields => [accountId.value, amount, date];
}

EffectiveDate dateOnly(int y, int m, int d) => EffectiveDate.dateOnly(
  date: CalendarDate(y, m, d),
  timeZoneId: bangkok,
  source: DateEvidenceSource.userEntered,
);

List<CalendarDate> candidateDates(DateParseResult result) => switch (result) {
  DateRequiresConfirmation(:final candidates) =>
    candidates.map((c) => c.date).toList(),
  _ => fail('expected confirmation, got $result'),
};

void main() {
  group('calendar dates', () {
    test('validate real Gregorian dates only', () {
      expect(CalendarDate.tryCreate(2024, 2, 29), isNotNull);
      expect(CalendarDate.tryCreate(2026, 2, 29), isNull);
      expect(CalendarDate.tryCreate(2026, 4, 31), isNull);
      expect(CalendarDate.tryCreate(2026, 13, 1), isNull);
      expect(CalendarDate.tryParseIso('2026-03-04'), CalendarDate(2026, 3, 4));
      expect(CalendarDate.tryParseIso('2026-3-4'), isNull);
      expect(CalendarDate(2026, 3, 4).toIso(), '2026-03-04');
    });
  });

  group('pasted date parsing', () {
    test('03/04/2026 requires an explicit choice of March 4 or April 3', () {
      final parsed = parseDateText(
        '03/04/2026',
        localeSuggestion: DateFieldOrder.dayMonthYear,
      );
      expect(candidateDates(parsed), [
        CalendarDate(2026, 4, 3),
        CalendarDate(2026, 3, 4),
      ]);
      final pending = parsed as DateRequiresConfirmation;
      // Locale only suggests a candidate; it is never a confirmation.
      expect(pending.suggested!.date, CalendarDate(2026, 4, 3));

      final decision = decidePostingDate(
        parsed,
        today: CalendarDate(2026, 10, 10),
        timeZoneId: bangkok,
        source: DateEvidenceSource.pasted,
      );
      final draft = decision as DraftOnlyDate;
      expect(draft.issues.single.code, ReviewIssueCode.ambiguousDate);
      expect(draft.toCommandResult(), isA<NeedsReview>());

      final march4 = pending.candidates.firstWhere(
        (c) => c.interpretation.order == DateFieldOrder.monthDayYear,
      );
      final confirmed = confirmDateCandidate(pending, march4);
      expect(confirmed.candidate.date, CalendarDate(2026, 3, 4));
      final posted = decidePostingDate(
        confirmed,
        today: CalendarDate(2026, 10, 10),
        timeZoneId: bangkok,
        source: DateEvidenceSource.pasted,
      );
      final effective = (posted as PostableDate).effectiveDate;
      expect(effective.date, CalendarDate(2026, 3, 4));
      expect(effective.interpretation!.originalText, '03/04/2026');
      expect(effective.interpretation!.order, DateFieldOrder.monthDayYear);
      expect(effective.source, DateEvidenceSource.pasted);
    });

    test('confirming a value that is not a candidate is rejected', () {
      final pending = parseDateText('03/04/2026') as DateRequiresConfirmation;
      final foreign = DateCandidate(
        date: CalendarDate(2026, 5, 5),
        interpretation: const DateInterpretation(
          calendar: DateCalendar.gregorian,
          order: DateFieldOrder.dayMonthYear,
          originalText: '05/05/2026',
        ),
      );
      expect(() => confirmDateCandidate(pending, foreign), throwsArgumentError);
    });

    test('a single valid reading resolves without guessing', () {
      final parsed = parseDateText('13/04/2026') as DateResolved;
      expect(parsed.candidate.date, CalendarDate(2026, 4, 13));
      expect(
        parsed.candidate.interpretation.order,
        DateFieldOrder.dayMonthYear,
      );
      final iso = parseDateText('2026-03-04') as DateResolved;
      expect(iso.candidate.date, CalendarDate(2026, 3, 4));
      final same = parseDateText('04.04.2026') as DateResolved;
      expect(same.candidate.date, CalendarDate(2026, 4, 4));
    });

    test('invalid dates are rejected and cannot post', () {
      for (final text in ['31/02/2026', '00/01/2026', '2026-02-30']) {
        final parsed = parseDateText(text);
        expect(parsed, isA<DateInvalid>(), reason: text);
        expect(
          (parsed as DateInvalid).reason,
          DateInvalidReason.notACalendarDate,
        );
        final decision = decidePostingDate(
          parsed,
          today: CalendarDate(2026, 10, 10),
          timeZoneId: bangkok,
          source: DateEvidenceSource.pasted,
        );
        expect(decision, isA<RejectedDate>());
        expect(
          (decision as RejectedDate).toCommandResult(),
          isA<ValidationFailed>(),
        );
      }
      for (final text in ['', 'tomorrow', '3/4/26', '03/04-2026', '2026/3']) {
        expect(
          (parseDateText(text) as DateInvalid).reason,
          DateInvalidReason.unrecognizedFormat,
          reason: text,
        );
      }
    });

    test('explicit Buddhist Era input converts and retains its convention', () {
      final parsed = parseDateText(
        '2569-03-04',
        calendar: DateCalendar.buddhistEra,
      ) as DateResolved;
      expect(parsed.candidate.date, CalendarDate(2026, 3, 4));
      expect(
        parsed.candidate.interpretation.calendar,
        DateCalendar.buddhistEra,
      );
      expect(parsed.candidate.interpretation.originalText, '2569-03-04');

      final thai = parseDateText(
        '13/04/2569',
        calendar: DateCalendar.buddhistEra,
      ) as DateResolved;
      expect(thai.candidate.date, CalendarDate(2026, 4, 13));
    });

    test(
      'an unlabelled Buddhist-Era-like year needs calendar confirmation',
      () {
        final parsed = parseDateText('2569-03-04');
        final pending = parsed as DateRequiresConfirmation;
        expect(pending.candidates.map((c) => c.interpretation.calendar), [
          DateCalendar.buddhistEra,
          DateCalendar.gregorian,
        ]);
        expect(candidateDates(parsed), [
          CalendarDate(2026, 3, 4),
          CalendarDate(2569, 3, 4),
        ]);
      },
    );

    test('Buddhist Era leap day follows the converted Gregorian year', () {
      // 2567 BE = 2024 CE (leap year); 2568 BE = 2025 CE (not leap).
      expect(
        (parseDateText(
          '29/02/2567',
          calendar: DateCalendar.buddhistEra,
        ) as DateResolved).candidate.date,
        CalendarDate(2024, 2, 29),
      );
      expect(
        parseDateText('29/02/2568', calendar: DateCalendar.buddhistEra),
        isA<DateInvalid>(),
      );
    });
  });

  group('effective date evidence', () {
    test('date-only evidence has no invented instant or time', () {
      final date = dateOnly(2026, 3, 4);
      expect(date.precision, TimePrecision.dateOnly);
      expect(date.instantUtc, isNull);
      expect(date.localTime, isNull);
      expect(date.utcOffsetMinutes, isNull);
      expect(date.timeZoneId, bangkok);
    });

    test('instant evidence keeps local date, local time and UTC instant', () {
      final late = EffectiveDate.instant(
        date: CalendarDate(2026, 3, 4),
        time: LocalTime.tryCreate(23, 30)!,
        utcOffsetMinutes: 7 * 60,
        timeZoneId: bangkok,
        source: DateEvidenceSource.userEntered,
      )!;
      expect(late.precision, TimePrecision.instant);
      expect(late.instantUtc, DateTime.utc(2026, 3, 4, 16, 30));
      // A later device time zone (e.g. New York) never rewrites the date.
      expect(late.date, CalendarDate(2026, 3, 4));
      expect(late.isFutureOn(CalendarDate(2026, 3, 4)), isFalse);
      expect(
        EffectiveDate.instant(
          date: CalendarDate(2026, 3, 4),
          time: LocalTime.tryCreate(1, 0)!,
          utcOffsetMinutes: 19 * 60,
          timeZoneId: bangkok,
          source: DateEvidenceSource.userEntered,
        ),
        isNull,
      );
      expect(LocalTime.tryCreate(24, 0), isNull);
    });

    test('date-only entries on one day have unknown order', () {
      expect(
        compareChronology(dateOnly(2026, 3, 4), dateOnly(2026, 3, 4)),
        ChronologyRelation.unknownOrder,
      );
      expect(
        compareChronology(dateOnly(2026, 3, 3), dateOnly(2026, 3, 4)),
        ChronologyRelation.before,
      );
      final morning = EffectiveDate.instant(
        date: CalendarDate(2026, 3, 4),
        time: LocalTime.tryCreate(9, 0)!,
        utcOffsetMinutes: 420,
        timeZoneId: bangkok,
        source: DateEvidenceSource.userEntered,
      )!;
      final evening = EffectiveDate.instant(
        date: CalendarDate(2026, 3, 4),
        time: LocalTime.tryCreate(18, 0)!,
        utcOffsetMinutes: 420,
        timeZoneId: bangkok,
        source: DateEvidenceSource.userEntered,
      )!;
      expect(compareChronology(morning, evening), ChronologyRelation.before);
      expect(compareChronology(evening, morning), ChronologyRelation.after);
      expect(
        compareChronology(morning, morning),
        ChronologyRelation.simultaneous,
      );
      expect(
        compareChronology(morning, dateOnly(2026, 3, 4)),
        ChronologyRelation.unknownOrder,
      );
    });

    test('audit time never orders transactions; display order is stable', () {
      OperationRevision op(String id, EffectiveDate date, DateTime recorded) =>
          OperationRevision(
            operationId: OperationId(id),
            revision: 1,
            commandId: CommandId('cmd-$id'),
            type: EntryType.expense,
            state: RecordState.confirmed,
            effectiveDate: date,
            movements: [
              Movement(
                accountId: const AccountId('cash'),
                amount: Money(thb, minorUnits: -100),
                role: MovementRole.expense,
              ),
            ],
            source: EntrySource.manual,
            recordedAtUtc: recorded,
          );

      final ops = [
        op('op-b', dateOnly(2026, 3, 4), DateTime.utc(2026, 3, 1)),
        op('op-c', dateOnly(2026, 3, 3), DateTime.utc(2026, 3, 9)),
        op('op-a', dateOnly(2026, 3, 4), DateTime.utc(2026, 3, 8)),
      ];
      final sorted = [...ops]..sort(compareOperationsForDisplay);
      expect(sorted.map((o) => o.operationId.value), ['op-c', 'op-a', 'op-b']);
      expect(
        compareChronology(ops[0].effectiveDate, ops[2].effectiveDate),
        ChronologyRelation.unknownOrder,
      );
    });

    test('future entries stay drafts', () {
      final decision = checkPostingDate(
        dateOnly(2026, 10, 11),
        today: CalendarDate(2026, 10, 10),
      );
      expect(
        (decision as DraftOnlyDate).issues.single.code,
        ReviewIssueCode.futureDate,
      );
      expect(
        checkPostingDate(
          dateOnly(2026, 10, 10),
          today: CalendarDate(2026, 10, 10),
        ),
        isA<PostableDate>(),
      );
    });
  });

  group('command and result models', () {
    test('operation kinds are explicit and include every contract variant', () {
      expect(
        OperationKind.values.map((k) => k.name),
        containsAll([
          'createAccount',
          'updateAccount',
          'archiveAccount',
          'recordOpening',
          'postIncome',
          'postExpense',
          'postRefund',
          'postReversal',
          'transfer',
          'resolveTransfer',
          'confirmObservation',
          'confirmSelection',
          'confirmOwnership',
          'configureAggregation',
          'switchAggregation',
          'reviseOperation',
          'voidOperation',
        ]),
      );
      expect(EntryType.values.map((t) => t.name), [
        'opening',
        'income',
        'expense',
        'transfer',
        'refund',
        'reversal',
        'valuation',
        'reconciliation',
        'ownershipAdjustment',
      ]);
    });

    test('stable IDs are opaque tokens', () {
      expect(isValidStableId('acct_7f3a-91'), isTrue);
      expect(isValidStableId(''), isFalse);
      expect(isValidStableId('has space'), isFalse);
      expect(isValidStableId('x' * 65), isFalse);
    });

    test('revisions advance explicitly', () {
      expect(LedgerRevision.initial.value, 0);
      expect(LedgerRevision.initial.next(), LedgerRevision(1));
      expect(() => LedgerRevision(-1), throwsArgumentError);
    });

    final payload = _ExpensePayload(
      accountId: const AccountId('cash'),
      amount: Money(thb, minorUnits: 20000),
      date: dateOnly(2026, 3, 4),
    );
    final command = LedgerCommand(
      id: const CommandId('cmd-1'),
      expectedRevision: LedgerRevision(5),
      payload: payload,
    );
    final receipt = CommandReceipt(
      commandId: const CommandId('cmd-1'),
      payloadDigest: command.payloadDigest,
      operationIds: const [OperationId('op-1')],
      resultingRevision: LedgerRevision(6),
    );

    test('a new command at the current revision proceeds', () {
      expect(
        preflight(
          command,
          existingReceipt: null,
          currentRevision: LedgerRevision(5),
        ),
        isA<ProceedWithCommand>(),
      );
    });

    test('a stale expected revision returns a reload conflict', () {
      final decision = preflight(
        command,
        existingReceipt: null,
        currentRevision: LedgerRevision(7),
      ) as RespondWith;
      expect(
        (decision.result as Conflict).reason,
        ConflictReason.staleRevision,
      );
    });

    test('an identical retry returns its receipt despite a stale revision', () {
      final decision = preflight(
        command,
        existingReceipt: receipt,
        currentRevision: LedgerRevision(9),
      ) as RespondWith;
      final already = decision.result as AlreadyCommitted;
      expect(already.receipt.operationIds, [const OperationId('op-1')]);
    });

    test('reusing a command ID with another payload conflicts', () {
      final changed = LedgerCommand(
        id: const CommandId('cmd-1'),
        expectedRevision: LedgerRevision(5),
        payload: _ExpensePayload(
          accountId: const AccountId('cash'),
          amount: Money(thb, minorUnits: 20001),
          date: dateOnly(2026, 3, 4),
        ),
      );
      expect(changed.payloadDigest, isNot(command.payloadDigest));
      final decision = preflight(
        changed,
        existingReceipt: receipt,
        currentRevision: LedgerRevision(6),
      ) as RespondWith;
      expect(
        (decision.result as Conflict).reason,
        ConflictReason.commandIdReused,
      );
    });

    test(
      'an intentional identical purchase with a new ID is not deduplicated',
      () {
        final second = LedgerCommand(
          id: const CommandId('cmd-2'),
          expectedRevision: LedgerRevision(6),
          payload: payload,
        );
        expect(second.payloadDigest, command.payloadDigest);
        expect(
          preflight(
            second,
            existingReceipt: null,
            currentRevision: LedgerRevision(6),
          ),
          isA<ProceedWithCommand>(),
        );
      },
    );

    test('canonical digest is deterministic and unambiguous', () {
      expect(canonicalEncode(['ab', 'c']), isNot(canonicalEncode(['a', 'bc'])));
      expect(canonicalEncode([null]), isNot(canonicalEncode(['n'])));
      expect(
        canonicalEncode(Money(thb, minorUnits: 1)),
        canonicalEncode(Money(thb, minorUnits: 1)),
      );
      expect(() => canonicalEncode(DateTime.utc(2026)), throwsArgumentError);
      expect(() => canonicalEncode(1.5), throwsArgumentError);
    });

    test('results are typed and never partial', () {
      final results = <CommandResult>[
        Committed(receipt),
        AlreadyCommitted(receipt),
        const NeedsReview([ReviewIssue(ReviewIssueCode.ambiguousDate)]),
        const ValidationFailed([FieldError('amount', FieldErrorCode.required)]),
        const Conflict(ConflictReason.staleRevision),
        const StorageUnavailable(),
      ];
      final labels = results.map(
        (r) => switch (r) {
          Committed() => 'committed',
          AlreadyCommitted() => 'alreadyCommitted',
          NeedsReview() => 'needsReview',
          ValidationFailed() => 'validationError',
          Conflict() => 'conflict',
          StorageUnavailable() => 'storageUnavailable',
        },
      );
      expect(labels.toSet(), hasLength(6));
    });
  });
}
