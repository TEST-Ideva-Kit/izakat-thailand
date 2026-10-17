// 004 T022 (ACC-03): every 003 fixture FX-01 to FX-16 and its variants,
// seeded into a fresh encrypted dataset only through `LedgerService`
// commands and the planning service, gives the fixture's status, evidence,
// reasons, dates (Gregorian and Hijri), timeline and amounts. Seeding order
// is shuffled where the ledger allows it, and the result must not change.
// Expected values come only from fixtures.json (read, never copied).
// Synthetic data only; the policy is UNAPPROVED and every result is
// provisional (isCertified false).
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/start_assertions.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';

import 'support/fixture_loader.dart' as fx;
import 'support/ledger_fixture_seeder.dart';
import 'support/planning_ledger.dart' show d, dateOnlyOn, instantOn, satang;

CalendarDate _asOf(fx.Json fixture) =>
    d((fixture['asOf']! as fx.Json)['gregorian']! as String);

/// The evaluation at the fixture's as-of date, checked for the planning
/// invariants every view carries.
Future<PolicyResult> _evaluate(ServiceWorld w, fx.Json fixture) async {
  final timeline = await w.timeline(_asOf(fixture));
  final evaluation = timeline.evaluation;
  expect(evaluation.policyId, 'provisional-2026.1');
  expect(evaluation.isCertified, isFalse);
  expect(evaluation.labelKeys, planningLabelKeys);
  expect(evaluation.inputIssues, isEmpty, reason: '${fixture['id']}');
  expect(evaluation.displayStatus, evaluation.result!.status);
  return evaluation.result!;
}

/// Runs [body] on a fresh dataset whose "today" is the fixture's as-of
/// date, seeded with [fixture] (shuffled by [seed]).
Future<T> _withFixture<T>(
  fx.Json fixture,
  Future<T> Function(ServiceWorld w) body, {
  int? seed,
}) async {
  final w = await ServiceWorld.open(_asOf(fixture));
  try {
    await seedFixture(w, fixture, seed: seed);
    return await body(w);
  } finally {
    await w.dispose();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final document = fx.loadFixtureDocument();
  final fixtures = fx.fixturesOf(document);

  test('every fixture is expressible through 002 commands (none listed as '
      'inexpressible)', () {
    expect(fixtures, hasLength(16));
    for (final fixture in fixtures) {
      for (final raw in fixture['events']! as List) {
        expect(
          {'opening', 'income', 'expense', 'transfer', 'valuation'},
          contains((raw as fx.Json)['kind']),
          reason: '${fixture['id']}',
        );
      }
      expect(fixture['assertions'], isEmpty);
    }
  });

  group('fixtures through LedgerService and the planning service', () {
    for (final fixture in fixtures) {
      final id = fixture['id']! as String;
      test('$id gives the fixture result and timeline, in any seeding '
          'order', () async {
        final canonical = await _withFixture(fixture, (w) async {
          final result = await _evaluate(w, fixture);
          fx.expectResult(result, fixture['expected']! as fx.Json, id);
          fx.expectTimeline(
            result,
            fixture['expectedTimeline']! as List<Object?>,
            id,
          );
          return describeEvaluation(result);
        });
        for (final seed in [1, 2]) {
          final shuffled = await _withFixture(
            fixture,
            (w) async => describeEvaluation(await _evaluate(w, fixture)),
            seed: seed,
          );
          expect(shuffled, canonical, reason: '$id seed $seed');
        }
      });
    }
  });

  group('fixture variants through the services', () {
    test('FX-02 variant: a 002 correction to 3,999,999 income stays below '
        'nisab', () async {
      final fixture = fx.fixtureById(document, 'FX-02');
      final variant = (fixture['variants']! as List).single as fx.Json;
      await _withFixture(fixture, (w) async {
        final income = eventId('FX-02', 1);
        await w.ledgerOk(
          'fx02_fix',
          ReviseOperationPayload(
            operationId: OperationId(income),
            baseRevision: 1,
            reason: 'Synthetic correction',
            replacement: EntryPayload(
              type: RoutineEntryType.income,
              accountId: const AccountId('bank'),
              amount: satang(3999999),
              effectiveDate: dateOnlyOn('2026-03-10'),
            ),
          ),
        );
        fx.expectResult(
          await _evaluate(w, fixture),
          variant['expected']! as fx.Json,
          'FX-02 variant',
        );
      });
    });

    test('FX-05 variant: an asserted start 2025-11-20 (recollection) through '
        'the planning service', () async {
      final fixture = fx.fixtureById(document, 'FX-05');
      final variant = (fixture['variants']! as List).single as fx.Json;
      await _withFixture(fixture, (w) async {
        expect((await _evaluate(w, fixture)).reasons, [
          ReviewReason.startUnknown,
        ]);
        await w.planOk(
          'fx05_assert',
          AssertStartDatePayload(
            assertionId: 'fx05_a1',
            assertionKind: AssertionKind.exactDate,
            start: GregorianEntry(d('2025-11-20')),
            evidenceSource: AssertionEvidenceSource.recollection,
            reason: 'Synthetic recollection',
          ),
        );
        fx.expectResult(
          await _evaluate(w, fixture),
          variant['expected']! as fx.Json,
          'FX-05 variant',
        );
      });
    });

    test('FX-11 variant: a same-date 002 FX record converts the USD', () async {
      final fixture = fx.fixtureById(document, 'FX-11');
      final variant = (fixture['variants']! as List).single as fx.Json;
      await _withFixture(fixture, (w) async {
        for (final step in rateSteps(
          'FX-11',
          variant['fxRates']! as List,
          'vfx',
        )) {
          await step(w);
        }
        fx.expectResult(
          await _evaluate(w, fixture),
          variant['expected']! as fx.Json,
          'FX-11 variant',
        );
      });
    });

    // Variant 0: income 09:00, expense 18:00. Variant 1: expense 09:00,
    // income 18:00 (dips below nisab during the day).
    for (final (index, expenseHour, incomeHour) in [(0, 18, 9), (1, 9, 18)]) {
      test('FX-16 variant $index: 002 corrections give confirmed instants and '
          'the intraday sequence', () async {
        final fixture = fx.fixtureById(document, 'FX-16');
        final variant = (fixture['variants']! as List)[index] as fx.Json;
        await _withFixture(fixture, (w) async {
          for (final (event, type, minor, hour) in [
            (2, RoutineEntryType.expense, 3000000, expenseHour),
            (3, RoutineEntryType.income, 2000000, incomeHour),
          ]) {
            await w.ledgerOk(
              'fx16_fix_$event',
              ReviseOperationPayload(
                operationId: OperationId(eventId('FX-16', event)),
                baseRevision: 1,
                reason: 'Synthetic time added',
                replacement: EntryPayload(
                  type: type,
                  accountId: const AccountId('bank'),
                  amount: satang(minor),
                  effectiveDate: instantOn('2025-06-15', hour),
                ),
              ),
            );
          }
          fx.expectResult(
            await _evaluate(w, fixture),
            variant['expected']! as fx.Json,
            'FX-16 variant $index',
          );
        });
      });
    }
  });
}
