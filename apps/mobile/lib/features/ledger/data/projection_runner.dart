/// Rebuilds and publishes the overview projection after each commit.
///
/// * A rebuild reads one consistent snapshot, computes the overview off the
///   write path, then publishes it only if its input revision is still the
///   current ledger revision. Otherwise the stale result is discarded and the
///   rebuild repeats, so a published view never belongs to an obsolete
///   revision and never mixes revisions.
/// * While rebuilding, the last published view stays readable but is marked
///   pending with its own (older) revision.
/// * Rebuilds are driven by commits, not by listeners: cancelling a
///   subscription (navigating away) never cancels a committed replay.
library;

import 'dart:async';

import '../../../core/time/effective_date.dart';
import '../domain/ledger_models.dart';
import 'ledger_queries.dart';
import 'ledger_repository.dart';

/// The latest overview and whether a newer commit is still being replayed.
final class OverviewState {
  const OverviewState(this.view, {required this.pending});

  /// Every figure belongs to `view.revision`.
  final OverviewView view;

  /// True while a commit newer than `view.revision` is being replayed.
  final bool pending;

  LedgerRevision get revision => view.revision;
}

class ProjectionRunner {
  ProjectionRunner({
    required this._repository,
    required this.query,
    required this._today,
    required this._nowUtc,
    this.beforePublish,
  }) {
    _subscription = _repository.commits.listen(_onCommit);
  }

  final LedgerRepository _repository;
  final OverviewQuery query;
  final CalendarDate Function() _today;
  final DateTime Function() _nowUtc;

  /// Test hook between computing a view and publishing it.
  final Future<void> Function(LedgerRevision input)? beforePublish;

  final StreamController<OverviewState> _states =
      StreamController<OverviewState>.broadcast();
  late final StreamSubscription<LedgerRevision> _subscription;
  OverviewState? _latest;
  LedgerRevision? _newestCommit;
  bool _dirty = false;
  bool _closed = false;
  Future<void>? _running;

  /// Number of computed views discarded because a newer commit landed
  /// before publication.
  int discardedStale = 0;

  /// The last published view, or null before the first publication and
  /// after [close] (caches cleared).
  OverviewState? get latest => _latest;

  /// Emits the latest state to each new listener, then every change. The
  /// listener is subscribed before the latest state is replayed, so no state
  /// emitted in between is lost. A failed rebuild arrives as a
  /// [LedgerStorageFailure] error (sanitized; the last state stays cached).
  Stream<OverviewState> get states {
    late final StreamController<OverviewState> controller;
    StreamSubscription<OverviewState>? subscription;
    controller = StreamController<OverviewState>(
      onListen: () {
        subscription = _states.stream.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
        final current = _latest;
        if (current != null) controller.add(current);
        if (_states.isClosed) controller.close();
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  /// Completes when no rebuild is scheduled or running.
  Future<void> get idle async {
    while (_running != null) {
      await _running;
    }
  }

  /// Builds the first view.
  Future<void> start() {
    _schedule();
    return idle;
  }

  /// Stops rebuilding and drops the cached view (financial UI cache).
  Future<void> close() async {
    _closed = true;
    await _subscription.cancel();
    await idle;
    _latest = null;
    await _states.close();
  }

  void _onCommit(LedgerRevision revision) {
    if (_closed) return;
    final newest = _newestCommit;
    if (newest == null || revision.value > newest.value) {
      _newestCommit = revision;
    }
    final current = _latest;
    if (current != null &&
        current.revision.value < revision.value &&
        !current.pending) {
      _emit(OverviewState(current.view, pending: true));
    }
    _schedule();
  }

  void _schedule() {
    _dirty = true;
    _running ??= _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    while (_dirty && !_closed) {
      _dirty = false;
      final OverviewView view;
      try {
        final snapshot = await _repository.readSnapshot(
          today: _today(),
          recordedAtUtc: _nowUtc(),
        );
        view = computeOverview(snapshot, query);
        await beforePublish?.call(snapshot.revision);
        if (!await _repository.publishProjection(
          view.projectionRows,
          snapshot.revision,
        )) {
          discardedStale++;
          _dirty = true;
          continue;
        }
      } on LedgerStoreClosed {
        // Closing (backgrounded or deleted): the lifecycle reports state.
        return;
      } on Object catch (error) {
        // Keep the last view cached, but tell listeners the rebuild failed.
        // Only a sanitized kind is forwarded, never the raw error.
        if (!_states.isClosed) {
          _states.addError(
            LedgerStorageFailure(
              classifyStorageError(error) ?? LedgerFailureKind.unknown,
            ),
          );
        }
        return;
      }
      if (_closed) return;
      final newest = _newestCommit;
      _emit(
        OverviewState(
          view,
          pending:
              _dirty || (newest != null && newest.value > view.revision.value),
        ),
      );
    }
  }

  void _emit(OverviewState state) {
    _latest = state;
    if (!_states.isClosed) _states.add(state);
  }
}
