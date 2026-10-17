/// The revision-bound, off-UI-isolate planning evaluation runner (004
/// T013, FR-011; plan "Adapter and evaluation").
///
/// It follows the 002 projection runner idea. Each run reads its inputs in
/// one transaction, keyed by (ledger revision, planning revision, policy
/// ID, as-of date), and evaluates them on another isolate (`Isolate.run`).
/// A result is published only if its key is still current when the run
/// ends; otherwise it is discarded and the evaluation runs again, so no
/// published view mixes revisions. While a run is pending the previous
/// view is shown as `updating`. A failed read is `storageUnavailable`; an
/// evaluator exception is `evaluationFailed` (no retry loop: only a later
/// commit, including one during the failed run, starts another run). States
/// carry codes only, never amounts or platform text. Pure Dart: no Flutter,
/// database or network.
library;

import 'dart:async';
import 'dart:isolate';

import '../../../core/time/effective_date.dart';
import '../../ledger/application/ledger_history.dart';
import '../../ledger/domain/ledger_models.dart';
import '../domain/policy_version.dart';
import 'planning_models.dart';
import 'policy_evaluator.dart';
import 'policy_input_assembler.dart';

/// Runs one pure task, normally on another isolate.
typedef EvaluationExecutor = Future<T> Function<T>(T Function() task);

/// The production executor: `Isolate.run`, off the calling (UI) isolate.
Future<T> isolateExecutor<T>(T Function() task) => Isolate.run(task);

/// Why a planning read or evaluation is unavailable. Non-financial codes.
enum PlanningUnavailableCode {
  /// The dataset is locked, closed or failed.
  storageUnavailable,

  /// The availability guard disables planning in this build.
  disabledUnapprovedPolicy,

  /// The evaluation threw; the ledger keeps working.
  evaluationFailed,

  /// The requested planning record does not exist.
  notFound,
}

/// What an evaluation was computed from.
final class EvaluationKey {
  const EvaluationKey({
    required this.ledgerRevision,
    required this.planningRevision,
    required this.policyId,
    required this.asOf,
  });

  final LedgerRevision ledgerRevision;
  final int planningRevision;
  final String policyId;
  final CalendarDate asOf;

  @override
  bool operator ==(Object other) =>
      other is EvaluationKey &&
      other.ledgerRevision == ledgerRevision &&
      other.planningRevision == planningRevision &&
      other.policyId == policyId &&
      other.asOf == asOf;

  @override
  int get hashCode =>
      Object.hash(ledgerRevision, planningRevision, policyId, asOf);
}

sealed class PlanningEvaluationState {
  const PlanningEvaluationState();
}

/// A view stamped with the revisions, policy and as-of date it was
/// evaluated at.
final class PlanningEvaluationReady extends PlanningEvaluationState {
  const PlanningEvaluationReady(this.view);

  final PlanningEvaluation view;
}

/// A run is pending; [previous] (if any) is shown with an indicator.
final class PlanningEvaluationUpdating extends PlanningEvaluationState {
  const PlanningEvaluationUpdating(this.previous);

  final PlanningEvaluation? previous;
}

final class PlanningEvaluationUnavailable extends PlanningEvaluationState {
  const PlanningEvaluationUnavailable(this.code);

  final PlanningUnavailableCode code;
}

/// One run: the key its inputs were read at and the pure task.
final class EvaluationRun {
  const EvaluationRun(this.key, this.task);

  final EvaluationKey key;
  final PlanningEvaluation Function() task;
}

/// The pure evaluation task of one consistent read. A top-level function,
/// so the closure sent to another isolate captures only these values.
PlanningEvaluation Function() evaluationTask({
  required LedgerHistorySnapshot history,
  required PlanningInputs inputs,
  required PolicyVersion policy,
  required int planningRevision,
  required Set<CalendarDate> savedAnniversaries,
}) =>
    () => evaluatePlanning(
      assemblePolicyInput(history, planning: inputs),
      policy: policy,
      planningRevision: planningRevision,
      savedAnniversaries: savedAnniversaries,
    );

class EvaluationRunner {
  EvaluationRunner({
    required this._read,
    required this._currentKey,
    required Iterable<Stream<Object?>> changes,
    required EvaluationExecutor executor,
    required this._emit,
  }) : _changes = List.unmodifiable(changes),
       _execute = executor;

  final Future<EvaluationRun> Function() _read;
  final Future<EvaluationKey> Function() _currentKey;
  final List<Stream<Object?>> _changes;
  final EvaluationExecutor _execute;
  final void Function(PlanningEvaluationState state) _emit;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  PlanningEvaluation? _current;
  PlanningEvaluationState? _last;
  bool _dirty = false;
  bool _closed = false;
  Future<void> _running = Future<void>.value();
  bool _isRunning = false;

  /// The last published view.
  PlanningEvaluation? get current => _current;

  /// Completes when no run is in progress.
  Future<void> get idle => _running;

  void start() {
    for (final stream in _changes) {
      _subscriptions.add(stream.listen((_) => _schedule()));
    }
    _schedule();
  }

  Future<void> close() async {
    _closed = true;
    for (final s in _subscriptions) {
      await s.cancel();
    }
    _subscriptions.clear();
    await _running;
  }

  void _publish(PlanningEvaluationState state) {
    if (_closed) return;
    _last = state;
    _emit(state);
  }

  void _schedule() {
    if (_closed) return;
    _dirty = true;
    if (_isRunning) return;
    _isRunning = true;
    _running = _loop().whenComplete(() => _isRunning = false);
  }

  Future<void> _loop() async {
    while (_dirty && !_closed) {
      _dirty = false;
      if (_last is! PlanningEvaluationUpdating) {
        _publish(PlanningEvaluationUpdating(_current));
      }
      final EvaluationRun run;
      try {
        run = await _read();
      } on Object {
        _publish(
          const PlanningEvaluationUnavailable(
            PlanningUnavailableCode.storageUnavailable,
          ),
        );
        // Ends the loop unless a commit arrived during the failed run.
        continue;
      }
      if (_dirty) continue;
      final PlanningEvaluation view;
      try {
        view = await _execute(run.task);
      } on Object {
        _publish(
          const PlanningEvaluationUnavailable(
            PlanningUnavailableCode.evaluationFailed,
          ),
        );
        continue;
      }
      final EvaluationKey now;
      try {
        now = await _currentKey();
      } on Object {
        _publish(
          const PlanningEvaluationUnavailable(
            PlanningUnavailableCode.storageUnavailable,
          ),
        );
        continue;
      }
      if (_dirty || now != run.key) {
        // Stale: a commit happened during the run. Discard and run again.
        _dirty = true;
        continue;
      }
      _current = view;
      _publish(PlanningEvaluationReady(view));
    }
  }
}
