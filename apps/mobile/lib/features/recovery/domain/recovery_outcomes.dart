/// Restore-validation outcomes (plan "Restore design", V1–V7) and the typed
/// result shared by the recovery domain.
///
/// Outcome codes are non-financial and may appear in the diagnostics
/// allowlist. They never carry a path, passphrase or platform message.
/// Pure Dart: no Flutter, IO or network dependency.
library;

/// The distinct outcome a restore candidate can fail with (FR-016).
enum RecoveryOutcome {
  /// V1: not a JaiZakat backup container.
  notABackup,

  /// V2/V3/V5: damaged or truncated.
  damaged,

  /// V4: the payload does not decrypt with the passphrase.
  wrongPassword,

  /// V2/V6: written by a newer app.
  incompatibleNewer,

  /// V6: a schema older than this build still supports.
  incompatibleOlder,

  /// V2: a container this build cannot read (unknown scheme or KDF).
  incompatibleFormat,

  /// V7: not enough storage.
  storageFull,

  /// V7: another write or read failure.
  ioFailure,
}

/// A typed reason a recovery step was refused, with its user-facing outcome.
abstract interface class RecoveryFailure {
  RecoveryOutcome get outcome;
}

/// Explicit success or typed refusal of a recovery domain step.
sealed class RecoveryResult<T> {
  const RecoveryResult();
}

final class RecoveryOk<T> extends RecoveryResult<T> {
  const RecoveryOk(this.value);

  final T value;
}

final class RecoveryRejected<T> extends RecoveryResult<T> {
  const RecoveryRejected(this.failure);

  final RecoveryFailure failure;

  RecoveryOutcome get outcome => failure.outcome;

  @override
  String toString() => 'RecoveryRejected($failure)';
}
