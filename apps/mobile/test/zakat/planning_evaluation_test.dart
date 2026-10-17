// 004 T007: the planning evaluation, display status and timeline model
// (ACC-03 at the domain level; RES-01, RES-02, HWL-01 to HWL-08). Fixtures
// are executed through the ledger history, the assembler and the 003
// evaluator. Synthetic data; the policy is UNAPPROVED.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/policy_evaluator.dart';
import 'package:mobile/features/zakat/application/policy_input_assembler.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import 'support/fixture_loader.dart' as fx;
import 'support/planning_ledger.dart';

PlanningEvaluation evaluateFixture(
  fx.Json document,
  String id, {
  void Function(LedgerBuilder ledger)? change,
  Set<CalendarDate> saved = const {},
  int? seed,
}) {
  final fixture = fx.fixtureById(document, id);
  final ledger = fixtureLedger(fixture);
  change?.call(ledger);
  final asOf = (fixture['asOf']! as fx.Json)['gregorian']! as String;
  return evaluatePlanning(
    assemblePolicyInput(
      ledger.history(asOf, seed: seed),
      planning: PlanningInputs(benchmarks: fixturePrices(document, fixture)),
    ),
    planningRevision: 4,
    savedAnniversaries: saved,
  );
}

String describe(PlanningEvaluation v) => [
  v.ledgerRevision,
  v.planningRevision,
  v.asOf,
  v.policyId,
  v.policyStatus.name,
  v.policyStatusCode?.name,
  v.displayStatus.name,
  v.evidence?.name,
  v.reasons.map((r) => r.name).join(','),
  v.inputIssues.join(','),
  _amount(v.base),
  v.threshold?.minorUnits,
  for (final p in v.points)
    '${p.date} ${_amount(p.base)} ${p.threshold?.minorUnits} '
        '${p.benchmarkDate} ${p.benchmarkAgeDays} ${p.classification.name} '
        '${p.transition?.name} ${p.reasons.map((r) => r.name)}',
  for (final e in v.events)
    '${e.kind.name} ${e.date} ${e.evidence?.name} ${e.reasons}',
  for (final t in v.tasks) '${t.kind.name} ${t.anniversary}',
].join('\n');

String _amount(AmountView a) => switch (a) {
  KnownAmount(:final amount) => 'known ${amount.minorUnits}',
  SubtotalAmount(:final knownSubtotal, :final unconverted) =>
    'subtotal ${knownSubtotal.minorUnits} $unconverted',
  UnknownAmount() => 'unknown',
};

void main() {
  final document = fx.loadFixtureDocument();

  group('display status rule', () {
    test('any input issue makes the display Needs review; otherwise the '
        '003 status is shown', () {
      for (final status in ZakatStatus.values) {
        expect(displayStatusOf(status, const []), status);
        expect(
          displayStatusOf(status, const [
            PlanningInputIssue(PlanningInputIssueCode.unmappedOperation),
          ]),
          ZakatStatus.needsReview,
        );
      }
      expect(displayStatusOf(null, const []), ZakatStatus.needsReview);
    });

    test('an input issue keeps the 003 status and reasons (FX-03 with an '
        'unmapped reversal)', () {
      final plain = evaluateFixture(document, 'FX-03');
      expect(plain.policyStatusCode, ZakatStatus.dueProvisional);
      expect(plain.displayStatus, ZakatStatus.dueProvisional);
      expect(plain.inputIssues, isEmpty);

      final issue = evaluateFixture(
        document,
        'FX-03',
        change: (ledger) =>
            ledger.reversal('rev', 'bank', -100, dateOnlyOn('2025-03-01')),
      );
      expect(issue.policyStatusCode, ZakatStatus.dueProvisional);
      expect(issue.reasons, plain.reasons);
      expect(issue.displayStatus, ZakatStatus.needsReview);
      expect(
        issue.inputIssues.map((i) => i.code),
        contains(PlanningInputIssueCode.unmappedOperation),
      );
    });
  });

  group('labels and policy', () {
    test('the three label keys, the policy ID, policyStatus and '
        'isCertified == false are on every view', () {
      for (final f in fx.fixturesOf(document)) {
        final view = evaluateFixture(document, f['id']! as String);
        expect(view.labelKeys, [
          'zakatPlanningSelectedScopeLabel',
          'zakatPlanningProvisionalLabel',
          'zakatPlanningUnapprovedPolicyLabel',
        ]);
        expect(view.selectedScopeLabelKey, 'zakatPlanningSelectedScopeLabel');
        expect(view.provisionalLabelKey, 'zakatPlanningProvisionalLabel');
        expect(
          view.unapprovedPolicyLabelKey,
          'zakatPlanningUnapprovedPolicyLabel',
        );
        expect(view.policyId, 'provisional-2026.1');
        expect(view.policyStatus, PolicyStatus.unapproved);
        expect(view.isCertified, isFalse);
        expect(view.ledgerRevision, LedgerRevision(1));
        expect(view.planningRevision, 4);
      }
    });

    test('the policy registry knows only provisional-2026.1', () {
      expect(policyById('provisional-2026.1'), same(provisional2026_1));
      expect(policyById('approved-2030.1'), isNull);
    });
  });

  group('timeline', () {
    test('FX-06 shows the interruption on 2025-06-15, the new start on '
        '2025-08-01 and no reached old anniversary', () {
      final fixture = fx.fixtureById(document, 'FX-06');
      final hijriOf = {
        for (final p in fixture['expectedTimeline']! as List)
          (p as fx.Json)['gregorian']: p['hijri'],
      };
      final view = evaluateFixture(document, 'FX-06');
      final events = [
        for (final e in view.events)
          '${e.kind.name} ${e.date.gregorian.toIso()}',
      ];
      expect(events, [
        'start 2025-02-01',
        'interruption 2025-06-15',
        'start 2025-08-01',
        'projectedAnniversary 2026-07-22',
      ]);
      for (final e in view.events.take(3)) {
        expect(e.date.hijri.toIso(), hijriOf[e.date.gregorian.toIso()]);
        expect(e.date.conventionId, 'tabular-civil-2026.1');
        expect(e.evidence, EvidenceQuality.supportedByRecords);
      }
      expect(view.events.last.isProvisional, isTrue);
      expect(
        view.events.where(
          (e) => e.kind == PlanningEventKind.reachedAnniversary,
        ),
        isEmpty,
      );
      expect(view.tasks, isEmpty);
      // The interrupted hawl's anniversary is never shown as reached.
      final expected = fixture['expected']! as fx.Json;
      final abandoned = (expected['abandonedAnniversary']! as fx.Json);
      expect(
        events.any((e) => e.endsWith(abandoned['gregorian']! as String)),
        isFalse,
      );
    });

    test('points carry both calendars, base, threshold, benchmark date and '
        'age, classification and reasons', () {
      final fixture = fx.fixtureById(document, 'FX-10');
      final view = evaluateFixture(document, 'FX-10');
      final expected = (fixture['expectedTimeline']! as List).cast<fx.Json>();
      expect(view.points, hasLength(expected.length));
      for (final (i, p) in view.points.indexed) {
        expect(p.date.gregorian.toIso(), expected[i]['gregorian']);
        expect(p.date.hijri.toIso(), expected[i]['hijri']);
        expect(p.classification.name, expected[i]['classification']);
        expect(p.transition?.name, expected[i]['transition']);
        expect(p.threshold?.minorUnits, expected[i]['thresholdMinor']);
        expect(_amount(p.base), 'known ${expected[i]['baseMinor']}');
        expect(p.benchmarkDate, isNotNull);
        expect(p.benchmarkAgeDays, 0);
      }
    });

    test('a reached anniversary without a saved snapshot gives the '
        '"anniversary reached - review values" task', () {
      final view = evaluateFixture(document, 'FX-03');
      expect(
        view.events.map((e) => e.kind),
        contains(PlanningEventKind.reachedAnniversary),
      );
      expect(view.tasks.single.kind, PlanningTaskKind.anniversaryReached);
      expect(view.tasks.single.anniversary.gregorian, d('2026-01-21'));
      expect(view.tasks.single.anniversary.hijri.toIso(), '1447-08-02');
      final saved = evaluateFixture(
        document,
        'FX-03',
        saved: {d('2026-01-21')},
      );
      expect(saved.tasks, isEmpty);
    });

    test('an attested start is a start event with userAttested evidence', () {
      final view = evaluatePlanning(
        assemblePolicyInput(
          fixtureLedger(fx.fixtureById(document, 'FX-05'))
              .history('2026-01-05'),
          planning: PlanningInputs(
            benchmarks: fixturePrices(
              document,
              fx.fixtureById(document, 'FX-05'),
            ),
            assertion: StartAssertion(
              id: 'assert:a1',
              date: d('2025-11-20'),
              source: 'recollection',
              reason: 'Synthetic recollection',
            ),
          ),
        ),
      );
      final start = view.events.firstWhere(
        (e) => e.kind == PlanningEventKind.start,
      );
      expect(start.date.gregorian, d('2025-11-20'));
      expect(start.evidence, EvidenceQuality.userAttested);
      final projected = view.events.firstWhere(
        (e) => e.kind == PlanningEventKind.projectedAnniversary,
      );
      expect(projected.date.gregorian, d('2026-11-10'));
      expect(projected.isProvisional, isTrue);
    });
  });

  group('fixture reasons', () {
    for (final id in ['FX-10', 'FX-14', 'FX-15', 'FX-16']) {
      test('$id shows its reasons and Needs review', () {
        final expected = fx.fixtureById(document, id)['expected']! as fx.Json;
        final view = evaluateFixture(document, id);
        expect(view.displayStatus, ZakatStatus.needsReview);
        expect(view.policyStatusCode!.name, expected['status']);
        expect(view.reasons.map((r) => r.name), expected['reasons']);
        expect(view.evidence!.name, expected['evidence']);
        expect(view.inputIssues, isEmpty);
        final review = view.events.firstWhere(
          (e) => e.kind == PlanningEventKind.review,
        );
        expect(review.reasons, isNotEmpty);
      });
    }

    test('every fixture view matches its expected status and base', () {
      for (final f in fx.fixturesOf(document)) {
        final id = f['id']! as String;
        final expected = f['expected']! as fx.Json;
        final view = evaluateFixture(document, id);
        expect(view.policyStatusCode!.name, expected['status'], reason: id);
        expect(view.displayStatus.name, expected['status'], reason: id);
        final base = expected['selectedBaseMinor'];
        if (base != null) {
          expect(_amount(view.base), 'known $base', reason: id);
        } else {
          expect(view.base, isNot(isA<KnownAmount>()), reason: id);
        }
      }
    });
  });

  group('unknowns and determinism', () {
    test('an unknown 002 balance is never a known base', () {
      final ledger = LedgerBuilder()
        ..account('bank')
        ..account('cash', type: AccountType.cash);
      ledger
        ..opening('o', 'bank', 50000000, dateOnlyOn('2026-01-05'))
        ..income('gift', 'cash', 100000, dateOnlyOn('2026-01-06'))
        ..select('sb', 'bank', '2026-01-05', SelectionMode.full)
        ..select('sc', 'cash', '2026-01-05', SelectionMode.full);
      final view = evaluatePlanning(
        assemblePolicyInput(
          ledger.history('2026-01-10'),
          planning: PlanningInputs(
            benchmarks: fixturePrices(
              document,
              fx.fixtureById(document, 'FX-03'),
            ).where((p) => p.date == d('2026-01-21')).toList(),
          ),
        ),
      );
      expect(view.base, isA<SubtotalAmount>());
      expect(
        (view.base as SubtotalAmount).knownSubtotal,
        satang(50000000),
        reason: 'only the known bank contribution',
      );
      expect(view.displayStatus, ZakatStatus.needsReview);
    });

    test('an unavailable input is Needs review with an unknown base', () {
      final ledger = LedgerBuilder()..account('bank');
      ledger.opening('o', 'bank', 50000000, dateOnlyOn('2026-01-05'));
      final view = evaluatePlanning(
        assemblePolicyInput(
          ledger.history('2026-01-10'),
          asOf: d('2026-01-04'),
        ),
      );
      expect(view.result, isNull);
      expect(view.policyStatusCode, isNull);
      expect(view.displayStatus, ZakatStatus.needsReview);
      expect(view.base, isA<UnknownAmount>());
      expect(view.inputErrors, isNotEmpty);
      expect(view.isCertified, isFalse);
    });

    test('views are deterministic for repeated runs and shuffled input', () {
      for (final f in fx.fixturesOf(document)) {
        final id = f['id']! as String;
        final reference = describe(evaluateFixture(document, id));
        expect(describe(evaluateFixture(document, id)), reference);
        for (final seed in [7, 8]) {
          expect(
            describe(evaluateFixture(document, id, seed: seed)),
            reference,
            reason: '$id seed $seed',
          );
        }
      }
    });
  });
}
