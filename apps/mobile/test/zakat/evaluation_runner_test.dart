// 004 T013, final review F6: the evaluation runner. A change that arrives
// while a run is failing is not lost: the runner publishes the failure and
// then runs again for the newer state. Pure, synthetic data only; the
// policy is UNAPPROVED and every result is provisional.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/zakat/application/evaluation_runner.dart';
import 'package:mobile/features/zakat/application/policy_input_assembler.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import 'support/planning_ledger.dart';

void main() {
  final history = (LedgerBuilder()..account('bank'))
    ..opening('o', 'bank', 10000000, dateOnlyOn('2026-01-05'));
  final snapshot = history.history('2026-01-10');
  final key = EvaluationKey(
    ledgerRevision: snapshot.revision,
    planningRevision: 0,
    policyId: provisional2026_1.id,
    asOf: snapshot.asOf,
  );
  EvaluationRun run() => EvaluationRun(
    key,
    evaluationTask(
      history: snapshot,
      inputs: const PlanningInputs(),
      policy: provisional2026_1,
      planningRevision: 0,
      savedAnniversaries: const {},
    ),
  );

  for (final (failing, code) in [
    ('read', PlanningUnavailableCode.storageUnavailable),
    ('evaluation', PlanningUnavailableCode.evaluationFailed),
    ('key', PlanningUnavailableCode.storageUnavailable),
  ]) {
    test('a change during a failed $failing runs again instead of being '
        'dropped', () async {
      final changes = StreamController<Object?>.broadcast();
      addTearDown(changes.close);
      final states = <PlanningEvaluationState>[];
      var attempt = 0;

      /// The first attempt sees a commit, then fails at [failing].
      Future<void> commitThenFail(String step) async {
        if (failing != step || attempt > 1) return;
        changes.add(null);
        await Future<void>.delayed(Duration.zero);
        throw StateError('simulated $step failure');
      }

      final runner = EvaluationRunner(
        read: () async {
          attempt++;
          await commitThenFail('read');
          return run();
        },
        currentKey: () async {
          await commitThenFail('key');
          return key;
        },
        changes: [changes.stream],
        executor: <T>(T Function() task) async {
          await commitThenFail('evaluation');
          return task();
        },
        emit: states.add,
      );
      addTearDown(runner.close);
      runner.start();
      await runner.idle;

      expect(attempt, 2, reason: 'the change after the failure is evaluated');
      expect(
        states.whereType<PlanningEvaluationUnavailable>().single.code,
        code,
      );
      expect(states.last, isA<PlanningEvaluationReady>());
      expect(runner.current, isNotNull);
    });
  }
}
