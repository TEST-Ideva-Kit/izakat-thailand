import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;

import '../features/ledger/data/encrypted_connection.dart';
import 'dataset_bootstrap.dart';
import 'key_store.dart';

/// Result of a confirmed deletion or unavailable-dataset reset.
enum DeletionOutcome {
  /// Database files, sidecars, temporary files, the key and the marker were
  /// removed and their absence was verified. No replacement was created.
  complete,

  /// Deletion started but did not finish. The marker stays `deletionPending`
  /// and normal opening is refused; retry with a fresh or the same token.
  deletionPending,

  /// The token, confirmation or marker identity did not match. Nothing was
  /// removed by the step that detected the conflict.
  recoveryConflict,

  /// Storage could not be read before any destructive step.
  storageUnavailable,
}

/// What [DatasetDeletion.inspect] found, without opening the database.
enum DatasetInspectionState {
  /// No marker, dataset files or app-owned dataset keys exist.
  empty,

  /// A valid marker identity exists. The token addresses exactly it.
  identified,

  /// A previous confirmed deletion was interrupted. Resume with the token.
  deletionPending,

  /// Only app-owned dataset keys of the strict alias shape exist: no marker,
  /// no dataset files. Typical after an iOS reinstall (the Keychain
  /// survives) or a key delete that did not reach disk on Android. An
  /// explicit confirmed [DatasetDeletion.resetOrphanKeys] removes exactly
  /// those keys; nothing is opened.
  orphanKeys,

  /// Files or keys exist without a valid marker identity. No token is
  /// issued, so in-app reset is refused and recovery assistance is needed.
  identityConflict,

  /// The marker, directory or key store could not be read.
  storageUnavailable,
}

/// Opaque identity token bound to the marker's dataset ID and generation,
/// the fixed app-private directory, the derived key alias and, during a
/// restore (005 marker format 2), the journal's second key alias.
final class DatasetDeletionToken {
  const DatasetDeletionToken._(
    this._datasetId,
    this._generation,
    this._directoryPath,
    this._keyAlias, [
    this._journalKeyAlias,
  ]);

  /// Builds arbitrary (including forged or stale) tokens for rejection tests.
  @visibleForTesting
  const DatasetDeletionToken.forTesting({
    required String datasetId,
    required int generation,
    required String directoryPath,
    required String keyAlias,
    String? journalKeyAlias,
  }) : this._(datasetId, generation, directoryPath, keyAlias, journalKeyAlias);

  final String _datasetId;
  final int _generation;
  final String _directoryPath;
  final String _keyAlias;

  /// The restored dataset's key (restore journal) or the retired key
  /// (cleanup journal): a pending restore's other identity.
  final String? _journalKeyAlias;

  DatasetIdentity get identity => DatasetIdentity(_datasetId, _generation);

  @override
  String toString() => 'DatasetDeletionToken(<opaque>)';
}

/// Records the user's explicit in-app confirmation to delete [identity].
final class DeletionConfirmation {
  const DeletionConfirmation(this.identity);

  final DatasetIdentity identity;
}

/// Opaque set of orphan key aliases observed by [DatasetDeletion.inspect].
final class OrphanKeyToken {
  OrphanKeyToken._(Set<String> aliases) : _aliases = Set.unmodifiable(aliases);

  final Set<String> _aliases;

  /// How many keys a reset would remove (non-identifying).
  int get count => _aliases.length;

  @override
  String toString() => 'OrphanKeyToken(<opaque>)';
}

/// The user's explicit in-app confirmation to remove the orphan keys of
/// [token].
final class OrphanKeyConfirmation {
  const OrphanKeyConfirmation(this.token);

  final OrphanKeyToken token;
}

final class DatasetInspection {
  const DatasetInspection(this.state, [this.token, this.orphanKeys]);

  final DatasetInspectionState state;

  /// Present only for [DatasetInspectionState.identified] and
  /// [DatasetInspectionState.deletionPending].
  final DatasetDeletionToken? token;

  /// Present only for [DatasetInspectionState.orphanKeys].
  final OrphanKeyToken? orphanKeys;
}

/// Scoped, resumable deletion of the single local dataset.
///
/// It never opens or decrypts the database and has no opener dependency.
/// Every destructive step is preceded by a fresh check that the marker still
/// carries the token's identity and is `deletionPending`. Only files inside
/// the fixed dataset directory and the token's key alias are removed.
///
/// Removal means the files and key are unlinked through the platform APIs.
/// It is not a claim of forensic erasure of flash storage.
class DatasetDeletion {
  DatasetDeletion({required this._files, required this._keyStore});

  final DatasetFileSystem _files;
  final KeyStore _keyStore;

  /// Reads the marker, directory listing and key aliases only.
  Future<DatasetInspection> inspect() async {
    final MarkerReadResult read;
    try {
      read = await _files.readMarker();
    } on Object {
      return const DatasetInspection(DatasetInspectionState.storageUnavailable);
    }
    switch (read) {
      case MarkerMissing():
        return _inspectWithoutMarker();
      case MarkerText(:final text):
        final marker = DatasetMarker.decode(text);
        if (marker == null) {
          return const DatasetInspection(
            DatasetInspectionState.identityConflict,
          );
        }
        return DatasetInspection(
          marker.lifecycle == DatasetLifecycle.deletionPending
              ? DatasetInspectionState.deletionPending
              : DatasetInspectionState.identified,
          DatasetDeletionToken._(
            marker.datasetId,
            marker.generation,
            _files.directoryPath,
            marker.keyAlias,
            marker.journalKeyAlias,
          ),
        );
    }
  }

  /// Deletes the current dataset after explicit in-app confirmation.
  /// After the pending marker is written, [quiesce] (for example closing the
  /// ledger session) runs and then [owner] is closed. The whole deletion
  /// holds [owner]'s lock, so no open can interleave with it.
  Future<DeletionOutcome> deleteLocalDataset(
    DeletionConfirmation confirmation, {
    DatasetBootstrap? owner,
    Future<void> Function()? quiesce,
  }) => _withOwner(owner, () async {
    final inspection = await inspect();
    final token = inspection.token;
    if (token == null) {
      return inspection.state == DatasetInspectionState.storageUnavailable
          ? DeletionOutcome.storageUnavailable
          : DeletionOutcome.recoveryConflict;
    }
    return _run(token, confirmation, () async {
      await quiesce?.call();
      await owner?.close();
    });
  });

  /// Resets an unavailable dataset without reading balances or opening the
  /// database. Uses the same state machine as [deleteLocalDataset].
  Future<DeletionOutcome> resetUnavailableDataset(
    DatasetDeletionToken token,
    DeletionConfirmation confirmation, {
    DatasetBootstrap? owner,
  }) => _withOwner(owner, () => _run(token, confirmation, owner?.close));

  /// Removes orphan dataset keys after explicit confirmation. Runs only
  /// while there is no marker, no dataset entry and no database file, and
  /// every listed alias has the strict app-owned dataset shape; it deletes
  /// exactly the inspected aliases (those still present) and verifies their
  /// absence. Re-checks the scope before each deletion. Never opens a
  /// database. Retry with the same token after `deletionPending`.
  Future<DeletionOutcome> resetOrphanKeys(
    OrphanKeyToken token,
    OrphanKeyConfirmation confirmation, {
    DatasetBootstrap? owner,
  }) => _withOwner(owner, () async {
    if (!identical(confirmation.token, token) &&
        !_sameAliases(confirmation.token._aliases, token._aliases)) {
      return DeletionOutcome.recoveryConflict;
    }
    if (token._aliases.isEmpty || !token._aliases.every(isDatasetKeyAlias)) {
      return DeletionOutcome.recoveryConflict;
    }
    for (final alias in token._aliases.toList()..sort()) {
      final scope = await _orphanScope(token);
      if (scope == null) return DeletionOutcome.deletionPending;
      if (!scope) return DeletionOutcome.recoveryConflict;
      try {
        if (await _keyStore.delete(alias) != KeyDeleteResult.deleted) {
          return DeletionOutcome.deletionPending;
        }
      } on Object {
        return DeletionOutcome.deletionPending;
      }
    }
    try {
      for (final alias in token._aliases) {
        if (await _keyStore.read(alias) is! KeyAbsent) {
          return DeletionOutcome.deletionPending;
        }
      }
      final remaining = await _keyStore.listDatasetAliases();
      if (remaining is! KeyAliases ||
          remaining.aliases.any(token._aliases.contains)) {
        return DeletionOutcome.deletionPending;
      }
    } on Object {
      return DeletionOutcome.deletionPending;
    }
    return DeletionOutcome.complete;
  });

  static bool _sameAliases(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  /// True while the orphan scope still holds: no marker, no entries, no
  /// database files, and every present alias belongs to [token]. False is a
  /// conflict; null means storage could not be read.
  Future<bool?> _orphanScope(OrphanKeyToken token) async {
    try {
      if (await _files.readMarker() is! MarkerMissing) return false;
      if ((await _files.datasetEntries()).isNotEmpty) return false;
      if (await _files.databaseFiles() != DatabaseFiles.none) return false;
      final aliases = await _keyStore.listDatasetAliases();
      if (aliases is! KeyAliases) return null;
      return aliases.aliases.every(token._aliases.contains);
    } on Object {
      return null;
    }
  }

  Future<DeletionOutcome> _withOwner(
    DatasetBootstrap? owner,
    Future<DeletionOutcome> Function() body,
  ) => owner == null ? body() : owner.runExclusive(body);

  Future<DeletionOutcome> _run(
    DatasetDeletionToken token,
    DeletionConfirmation confirmation,
    Future<void> Function()? quiesce,
  ) async {
    if (confirmation.identity != token.identity) {
      return DeletionOutcome.recoveryConflict;
    }
    final initial = await _check(token);
    switch (initial) {
      case _CheckFailed(:final outcome):
        return outcome;
      case _MarkerAbsent():
        // Nothing is removed without a marker. A finished deletion whose
        // result was lost verifies as complete; any remnant is a conflict.
        return await _verifiedAbsent(token, markerMustBeAbsent: false)
            ? DeletionOutcome.complete
            : DeletionOutcome.recoveryConflict;
      case _Bound(:final marker):
        if (marker.lifecycle != DatasetLifecycle.deletionPending) {
          try {
            await _files.writeMarker(
              marker.withLifecycle(DatasetLifecycle.deletionPending).encode(),
            );
          } on Object {
            return DeletionOutcome.storageUnavailable;
          }
        }
    }

    try {
      await quiesce?.call();
    } on Object {
      return DeletionOutcome.deletionPending;
    }
    if (NativeEncryptedDatabaseOpener.isOwned(_files.databasePath)) {
      return DeletionOutcome.deletionPending;
    }

    final List<String> entries;
    try {
      entries = [...await _files.datasetEntries()]..sort();
    } on Object {
      return DeletionOutcome.deletionPending;
    }
    for (final name in entries) {
      final conflict = await _recheck(token);
      if (conflict != null) return conflict;
      try {
        await _files.deleteEntry(name);
      } on Object {
        return DeletionOutcome.deletionPending;
      }
    }

    // A pending restore's other identity (restored or retired key) goes
    // with the dataset: both identities' files were entries above.
    for (final alias in [token._keyAlias, ?token._journalKeyAlias]) {
      final beforeKey = await _recheck(token);
      if (beforeKey != null) return beforeKey;
      try {
        if (await _keyStore.delete(alias) != KeyDeleteResult.deleted) {
          return DeletionOutcome.deletionPending;
        }
      } on Object {
        return DeletionOutcome.deletionPending;
      }
    }

    if (!await _verifiedAbsent(token, markerMustBeAbsent: false)) {
      return DeletionOutcome.deletionPending;
    }

    final beforeMarker = await _recheck(token);
    if (beforeMarker != null) return beforeMarker;
    try {
      await _files.deleteMarker();
    } on Object {
      return DeletionOutcome.deletionPending;
    }
    return await _verifiedAbsent(token, markerMustBeAbsent: true)
        ? DeletionOutcome.complete
        : DeletionOutcome.deletionPending;
  }

  /// Null when the marker still carries the token identity and is
  /// `deletionPending`; otherwise the outcome that stops deletion.
  Future<DeletionOutcome?> _recheck(DatasetDeletionToken token) async =>
      switch (await _check(token)) {
        _Bound(:final marker)
            when marker.lifecycle == DatasetLifecycle.deletionPending =>
          null,
        _CheckFailed(outcome: DeletionOutcome.storageUnavailable) =>
          DeletionOutcome.deletionPending,
        _ => DeletionOutcome.recoveryConflict,
      };

  Future<_Check> _check(DatasetDeletionToken token) async {
    if (!_tokenInScope(token)) {
      return const _CheckFailed(DeletionOutcome.recoveryConflict);
    }
    final MarkerReadResult read;
    try {
      read = await _files.readMarker();
    } on Object {
      return const _CheckFailed(DeletionOutcome.storageUnavailable);
    }
    switch (read) {
      case MarkerMissing():
        return const _MarkerAbsent();
      case MarkerText(:final text):
        final marker = DatasetMarker.decode(text);
        if (marker == null ||
            marker.datasetId != token._datasetId ||
            marker.generation != token._generation ||
            marker.keyAlias != token._keyAlias ||
            marker.journalKeyAlias != token._journalKeyAlias) {
          return const _CheckFailed(DeletionOutcome.recoveryConflict);
        }
        return _Bound(marker);
    }
  }

  /// Rejects foreign aliases, malformed identities and any directory other
  /// than this file system's fixed, normalized dataset directory.
  bool _tokenInScope(DatasetDeletionToken token) {
    final dir = token._directoryPath;
    final journalAlias = token._journalKeyAlias;
    return DatasetMarker.isValidDatasetId(token._datasetId) &&
        (journalAlias == null ||
            (isDatasetKeyAlias(journalAlias) &&
                journalAlias != token._keyAlias)) &&
        token._generation >= 1 &&
        token._keyAlias.startsWith(datasetKeyAliasPrefix) &&
        token._keyAlias ==
            datasetKeyAlias(token._datasetId, token._generation) &&
        p.isAbsolute(dir) &&
        p.normalize(dir) == dir &&
        !p.split(dir).contains('..') &&
        dir == _files.directoryPath;
  }

  /// True only when no dataset entry or database file remains, the token's
  /// key reads back absent and is not listed, and (if required) no marker.
  Future<bool> _verifiedAbsent(
    DatasetDeletionToken token, {
    required bool markerMustBeAbsent,
  }) async {
    try {
      if ((await _files.datasetEntries()).isNotEmpty) return false;
      if (await _files.databaseFiles() != DatabaseFiles.none) return false;
      if (markerMustBeAbsent && await _files.readMarker() is! MarkerMissing) {
        return false;
      }
      final owned = [token._keyAlias, ?token._journalKeyAlias];
      for (final alias in owned) {
        if (await _keyStore.read(alias) is! KeyAbsent) return false;
      }
      final aliases = await _keyStore.listDatasetAliases();
      return aliases is KeyAliases && !aliases.aliases.any(owned.contains);
    } on Object {
      return false;
    }
  }

  Future<DatasetInspection> _inspectWithoutMarker() async {
    const conflict = DatasetInspection(DatasetInspectionState.identityConflict);
    const unavailable = DatasetInspection(
      DatasetInspectionState.storageUnavailable,
    );
    try {
      if ((await _files.datasetEntries()).isNotEmpty ||
          await _files.databaseFiles() != DatabaseFiles.none) {
        return conflict;
      }
      return switch (await _keyStore.listDatasetAliases()) {
        KeyAliases(:final aliases) when aliases.isEmpty =>
          const DatasetInspection(DatasetInspectionState.empty),
        KeyAliases(:final aliases) when aliases.every(isDatasetKeyAlias) =>
          DatasetInspection(
            DatasetInspectionState.orphanKeys,
            null,
            OrphanKeyToken._(aliases),
          ),
        KeyAliases() => conflict,
        KeyAliasesLocked() || KeyAliasesFailed() => unavailable,
      };
    } on Object {
      return unavailable;
    }
  }
}

sealed class _Check {
  const _Check();
}

final class _Bound extends _Check {
  const _Bound(this.marker);

  final DatasetMarker marker;
}

final class _MarkerAbsent extends _Check {
  const _MarkerAbsent();
}

final class _CheckFailed extends _Check {
  const _CheckFailed(this.outcome);

  final DeletionOutcome outcome;
}
