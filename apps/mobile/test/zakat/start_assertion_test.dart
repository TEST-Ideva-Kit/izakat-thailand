// 004 T006: start-date assertion rules (ACC-04; HWL-02, HWL-09, CAL-01 to
// CAL-03). Synthetic data; the policy is UNAPPROVED, so an asserted start
// is user-attested and every result is provisional.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/policy_input_assembler.dart';
import 'package:mobile/features/zakat/application/start_assertions.dart';
import 'package:mobile/features/zakat/domain/hawl_evaluator.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

import 'support/fixture_loader.dart' as fx;
import 'support/planning_ledger.dart';

final CalendarDate today = d('2026-10-17');

AssertionCheck assertStart({
  String id = 'a1',
  AssertionKind kind = AssertionKind.exactDate,
  EnteredDate? start,
  EnteredDate? end,
  AssertionEvidenceSource? source = AssertionEvidenceSource.recollection,
  String reason = 'I recall reaching the amount then',
  List<StartAssertionRecord> history = const [],
  String? priorId,
}) => validateStartAssertion(
  id: id,
  kind: kind,
  start: start ?? GregorianEntry(d('2025-11-20')),
  end: end,
  evidenceSource: source,
  reason: reason,
  today: today,
  history: history,
  priorId: priorId,
);

StartAssertionRecord accepted(AssertionCheck check) => switch (check) {
  AssertionAccepted(:final record) => record,
  final other => fail('expected accepted, got $other'),
};

List<FieldError> rejected(AssertionCheck check) => switch (check) {
  AssertionRejected(:final errors) => errors,
  final other => fail('expected field errors, got $other'),
};

HijriDate hijri(String iso) => HijriDate.tryParseIso(iso)!;

PolicyResult evaluate(
  fx.Json document,
  String fixtureId,
  List<StartAssertionRecord> assertions,
) {
  final fixture = fx.fixtureById(document, fixtureId);
  final asOf = (fixture['asOf']! as fx.Json)['gregorian']! as String;
  final assembled = assemblePolicyInput(
    fixtureLedger(fixture).history(asOf),
    planning: PlanningInputs(
      benchmarks: fixturePrices(document, fixture),
      assertion: evaluatorAssertion(assertions),
    ),
  ) as AssembledPolicyInput;
  return switch (evaluatePolicy(assembled.input)) {
    PolicyEvaluated(:final result) => result,
    PolicyEvaluationFailed(:final error) => fail('failed: $error'),
  };
}

void main() {
  final document = fx.loadFixtureDocument();

  group('validation', () {
    test('an exact date validates and is stored in both calendars with the '
        'convention ID', () {
      final r = accepted(assertStart());
      expect(r.kind, AssertionKind.exactDate);
      expect(r.state, AssertionState.active);
      expect(r.startDate, d('2025-11-20'));
      expect(r.start.hijri, hijri('1447-05-29'));
      expect(r.start.conventionId, 'tabular-civil-2026.1');
      expect(r.enteredCalendar, EnteredCalendar.gregorian);
      expect(r.end, isNull);
    });

    test('the Hijri entry 1447-05-29 is stored as 2025-11-20', () {
      final r = accepted(assertStart(start: HijriEntry(hijri('1447-05-29'))));
      expect(r.startDate, d('2025-11-20'));
      expect(r.enteredCalendar, EnteredCalendar.hijri);
      expect(r.enteredHijriStart, hijri('1447-05-29'));
      expect(r.conventionId, tabularCivilConvention);
    });

    test('a range needs start <= end <= today', () {
      final r = accepted(
        assertStart(
          kind: AssertionKind.dateRange,
          start: GregorianEntry(d('2025-11-01')),
          end: GregorianEntry(d('2025-11-30')),
          source: AssertionEvidenceSource.estimate,
        ),
      );
      expect(r.endDate, d('2025-11-30'));
      expect(
        rejected(
          assertStart(
            kind: AssertionKind.dateRange,
            start: GregorianEntry(d('2025-11-30')),
            end: GregorianEntry(d('2025-11-01')),
          ),
        ),
        [const FieldError('end', FieldErrorCode.invalidDate)],
      );
      expect(
        rejected(
          assertStart(
            kind: AssertionKind.dateRange,
            start: GregorianEntry(d('2026-10-01')),
            end: GregorianEntry(d('2026-10-18')),
          ),
        ),
        [const FieldError('end', FieldErrorCode.invalidDate)],
      );
      expect(rejected(assertStart(kind: AssertionKind.dateRange)), [
        const FieldError('end', FieldErrorCode.required),
      ]);
      expect(rejected(assertStart(end: GregorianEntry(d('2025-11-30')))), [
        const FieldError('end', FieldErrorCode.notAllowedForMode),
      ]);
      expect(rejected(assertStart(start: GregorianEntry(d('2026-10-18')))), [
        const FieldError('start', FieldErrorCode.invalidDate),
      ]);
    });

    test('a reason and an evidence source are required', () {
      expect(rejected(assertStart(reason: '  ')), [
        const FieldError('reason', FieldErrorCode.required),
      ]);
      expect(rejected(assertStart(source: null)), [
        const FieldError('evidenceSource', FieldErrorCode.required),
      ]);
    });

    test('out-of-range dates give dateOutOfRange', () {
      for (final start in [
        GregorianEntry(d('1899-12-31')),
        HijriEntry(hijri('1300-01-01')),
      ]) {
        final check = assertStart(start: start);
        expect(check, isA<AssertionOutOfRange>(), reason: '$start');
        expect(
          (check as AssertionOutOfRange).issue.code,
          PlanningInputIssueCode.dateOutOfRange,
        );
      }
    });
  });

  group('history: revise and withdraw', () {
    test('revise and withdraw keep every prior version', () {
      final a1 = accepted(assertStart());
      expect(rejected(assertStart(id: 'a2', history: [a1])), [
        const FieldError('priorId', FieldErrorCode.required),
      ], reason: 'an active assertion is revised, not duplicated');
      final a2 = accepted(
        assertStart(
          id: 'a2',
          start: GregorianEntry(d('2025-11-25')),
          history: [a1],
          priorId: 'a1',
        ),
      );
      expect(
        rejected(assertStart(id: 'a3', history: [a1, a2], priorId: 'a1')),
        [const FieldError('priorId', FieldErrorCode.invalidLink)],
        reason: 'only the current version can be revised',
      );
      final w = accepted(
        withdrawStartAssertion(
          id: 'a3',
          priorId: 'a2',
          reason: 'Not sure any more',
          history: [a1, a2],
        ),
      );
      final history = [a1, a2, w];
      expect(w.state, AssertionState.withdrawn);
      expect(w.priorId, 'a2');
      expect(activeStartAssertion(history), isNull);
      expect(evaluatorAssertion(history), isNull);
      expect(startAssertionChain(history, 'a3').map((r) => r.id), [
        'a1',
        'a2',
        'a3',
      ]);
      // After a withdrawal a new assertion may start a new chain.
      final a4 = accepted(assertStart(id: 'a4', history: history));
      expect(activeStartAssertion([...history, a4])!.id, 'a4');
    });

    test('only the active exact-date assertion reaches the evaluator', () {
      final exact = accepted(assertStart());
      expect(evaluatorAssertion([exact])!.date, d('2025-11-20'));
      expect(evaluatorAssertion([exact])!.source, 'recollection');
      final range = accepted(
        assertStart(
          id: 'r1',
          kind: AssertionKind.dateRange,
          start: GregorianEntry(d('2025-11-01')),
          end: GregorianEntry(d('2025-11-30')),
        ),
      );
      expect(evaluatorAssertion([range]), isNull);
      expect(evaluatorAssertion(const []), isNull);
    });
  });

  group('evaluation', () {
    test('FX-05: startUnknown without an assertion; hawlRunning, '
        'userAttested and anniversary 2026-11-10 with it', () {
      final without = evaluate(document, 'FX-05', const []);
      expect(without.status, ZakatStatus.needsReview);
      expect(without.reasons, [ReviewReason.startUnknown]);
      expect(without.hawlStart, isNull, reason: 'no default start');

      final fixture = fx.fixtureById(document, 'FX-05');
      final variant = (fixture['variants']! as List).single as fx.Json;
      final asserted = accepted(
        assertStart(start: HijriEntry(hijri('1447-05-29'))),
      );
      final result = evaluate(document, 'FX-05', [asserted]);
      fx.expectResult(result, variant['expected']! as fx.Json, 'FX-05 var');
      expect(result.status, ZakatStatus.hawlRunning);
      expect(result.evidence, EvidenceQuality.userAttested);
      expect(result.anniversary!.gregorian, d('2026-11-10'));
      expect(result.isCertified, isFalse);
    });

    test('no default start ever equals the first record or the opening '
        'date', () {
      for (final id in ['FX-05', 'FX-01', 'FX-11', 'FX-14']) {
        final fixture = fx.fixtureById(document, id);
        final opening = ((fixture['events']! as List).first as fx.Json)['date'];
        final result = evaluate(document, id, const []);
        expect(result.hawlStart?.gregorian.toIso(), isNot(opening), reason: id);
      }
    });

    test('a contradicting recorded below-nisab point gives '
        'assertionConflict and both stay visible', () {
      final asserted = accepted(
        assertStart(start: GregorianEntry(d('2025-01-01'))),
      );
      final result = evaluate(document, 'FX-06', [asserted]);
      expect(result.status, ZakatStatus.needsReview);
      expect(result.reasons, contains(ReviewReason.assertionConflict));
      expect(activeStartAssertion([asserted])!.id, 'a1');
      final below = result.timeline.firstWhere(
        (p) => p.date.gregorian == d('2025-01-05'),
      );
      expect(below.classification, Classification.below);
    });

    test('a range keeps startUnknown and yields a provisional anniversary '
        'window from anniversaryOf on both ends', () {
      final range = accepted(
        assertStart(
          kind: AssertionKind.dateRange,
          start: GregorianEntry(d('2025-11-01')),
          end: GregorianEntry(d('2025-11-30')),
          source: AssertionEvidenceSource.estimate,
        ),
      );
      final result = evaluate(document, 'FX-05', [range]);
      expect(result.reasons, [ReviewReason.startUnknown]);
      final window = anniversaryWindow(range)!;
      expect(window.from.hijri, anniversaryOf(range.start.hijri));
      expect(window.to.hijri, anniversaryOf(range.end!.hijri));
      expect(window.from.gregorian.isBefore(window.to.gregorian), isTrue);
      expect(window.isProvisional, isTrue);
      expect(window.from.conventionId, tabularCivilConvention);
    });

    test('withdrawing an assertion never removes a recorded interruption, '
        'and planning never filters ledger facts', () {
      final fixture = fx.fixtureById(document, 'FX-06');
      final ledger = fixtureLedger(fixture);
      final a1 = accepted(assertStart(start: GregorianEntry(d('2025-01-01'))));
      final w = accepted(
        withdrawStartAssertion(
          id: 'a2',
          priorId: 'a1',
          reason: 'Entered by mistake',
          history: [a1],
        ),
      );
      List<String> facts(List<StartAssertionRecord> history) => [
        for (final m in (assemblePolicyInput(
          ledger.history('2025-08-01'),
          planning: PlanningInputs(assertion: evaluatorAssertion(history)),
        ) as AssembledPolicyInput).input.movements)
          '${m.id} ${m.kind.name}',
      ];
      expect(facts([a1]), facts(const []));
      expect(facts([a1, w]), facts(const []));

      final withdrawn = evaluate(document, 'FX-06', [a1, w]);
      expect(withdrawn.interruptedOn!.gregorian, d('2025-06-15'));
      expect(withdrawn.hawlStart!.gregorian, d('2025-08-01'));
    });
  });
}
