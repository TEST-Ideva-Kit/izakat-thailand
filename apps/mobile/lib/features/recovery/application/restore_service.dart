/// The restore service (005 plan "Restore design"; FR-016 to FR-019).
///
/// 1. Stage: a verified outbox container (or, after T029, an imported
///    stream) is copied into `staging/<restoreId>/` and validated (V1–V7).
///    The manifest summary is shown; nothing else is decrypted for display.
/// 2. Replace: only with a [ReplaceConfirmation] of that staged restore. An
///    unavailable dataset also needs the 002 reset confirmation for its
///    identity. The swap runs under the storage lifecycle's lock and the
///    bootstrap lock; backgrounding before S0 cancels, after S0 the swap
///    completes (or resumes at the next launch) and the lifecycle then
///    locks.
///
/// A failed replace leaves the old dataset live. Before S0 the caller
/// discards the staged copy; after S0 the swap's rollback (resumed at the
/// next launch if interrupted) removes staging. Stage again to retry.
library;

import '../../../platform/dataset_bootstrap.dart';
import '../../../platform/dataset_deletion.dart';
import '../data/outbox_store.dart';
import '../data/restore_stager.dart';
import '../data/restore_swap.dart';
import '../domain/passphrase_policy.dart';

export '../data/restore_swap.dart'
    show
        RestoreCompleted,
        RestoreFailed,
        RestoreRefusal,
        RestoreRefused,
        RestoreReplaceResult;

/// The user's explicit "Replace my current records" for one staged restore.
final class ReplaceConfirmation {
  const ReplaceConfirmation(this.staged);

  final StagedRestore staged;
}

/// What the storage lifecycle tells a replacement running under its lock.
final class ReplacementContext {
  const ReplacementContext({
    required this.owner,
    required this.quiesce,
    required this.datasetOpen,
    required this.datasetUnavailable,
  });

  /// The bootstrap whose lock the swap holds.
  final DatasetBootstrap owner;

  /// Withdraws and closes the live session (swap step S1).
  final Future<void> Function() quiesce;

  /// A ledger session is open.
  final bool datasetOpen;

  /// The dataset exists but cannot be opened (reset confirmation needed).
  final bool datasetUnavailable;
}

/// Runs a dataset replacement exclusively and reopens afterwards
/// (implemented by `StorageLifecycle`).
abstract interface class DatasetReplacementHost {
  Future<RestoreReplaceResult> replaceDataset(
    Future<RestoreReplaceResult> Function(ReplacementContext context) body,
  );
}

class RestoreService {
  RestoreService({
    required this._host,
    required this._stager,
    required this._swap,
    required this._outbox,
  });

  final DatasetReplacementHost _host;
  final RestoreStager _stager;
  final RestoreSwap _swap;
  final OutboxStore _outbox;

  /// Verified backups available to restore on this install.
  Future<List<OutboxEntry>> backups() => _outbox.list();

  /// Stages and validates the outbox container [name] with [key].
  Future<StageResult> stageFromOutbox(String name, PassphraseKey key) =>
      _stager.stageFile(_outbox.fileFor(name).path, key);

  /// Stages and validates a container read from [bytes].
  Future<StageResult> stageFromStream(
    Stream<List<int>> bytes,
    PassphraseKey key,
  ) => _stager.stage(bytes, key);

  /// Removes a staged restore the user did not confirm.
  Future<void> discard(StagedRestore staged) => _stager.discard(staged);

  /// Replaces the current dataset with [staged]. [key] stays owned by the
  /// caller. [reset] is required when the dataset is unavailable.
  Future<RestoreReplaceResult> replace(
    StagedRestore staged,
    PassphraseKey key,
    ReplaceConfirmation confirmation, {
    DeletionConfirmation? reset,
  }) async {
    if (!identical(confirmation.staged, staged)) {
      return const RestoreRefused(RestoreRefusal.notConfirmed);
    }
    return _host.replaceDataset((context) async {
      if (context.datasetUnavailable) {
        if (reset == null) {
          return const RestoreRefused(RestoreRefusal.resetConfirmationRequired);
        }
      } else if (!context.datasetOpen) {
        // Backgrounded, locked or closed before S0.
        return const RestoreRefused(RestoreRefusal.cancelled);
      }
      return _swap.replace(
        staged,
        key,
        owner: context.owner,
        quiesce: context.quiesce,
        expectedIdentity: reset?.identity,
      );
    });
  }
}
