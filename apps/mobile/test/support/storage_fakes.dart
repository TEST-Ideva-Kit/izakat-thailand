import 'package:drift/drift.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';

/// Shared, ordered log of storage side effects across the fakes.
class StorageEvents {
  final List<String> log = [];
}

/// Thrown by a fake to simulate the process stopping at a storage boundary.
class SimulatedInterruption implements Exception {
  const SimulatedInterruption();
}

class FakeDatasetFileSystem implements DatasetFileSystem {
  FakeDatasetFileSystem(this.events);

  final StorageEvents events;
  String? marker;
  DatabaseFiles files = DatabaseFiles.none;
  bool failReads = false;
  bool failFileChecks = false;

  /// Entries besides `ledger.db` (sidecars, temp files) in the directory.
  final Set<String> extraEntries = {};

  /// Throws on the n-th marker write (1-based); null never throws.
  int? interruptOnMarkerWrite;
  int _markerWrites = 0;

  /// Throws on the n-th entry deletion (1-based); null never throws.
  int? interruptOnEntryDelete;
  int _entryDeletes = 0;
  bool interruptOnMarkerDelete = false;

  @override
  String get directoryPath => '/private/izakat_dataset';

  @override
  String get databasePath => '$directoryPath/ledger.db';

  @override
  Future<MarkerReadResult> readMarker() async {
    if (failReads) throw const DatasetIoException();
    final text = marker;
    return text == null ? const MarkerMissing() : MarkerText(text);
  }

  @override
  Future<void> writeMarker(String contents) async {
    _markerWrites++;
    if (_markerWrites == interruptOnMarkerWrite) {
      throw const SimulatedInterruption();
    }
    final state = DatasetMarker.decode(contents)!.lifecycle.name;
    events.log.add('marker:$state');
    marker = contents;
  }

  @override
  Future<DatabaseFiles> databaseFiles() async {
    if (failFileChecks) throw const DatasetIoException();
    if (extraEntries.any((name) => name.startsWith('ledger.db-'))) {
      return DatabaseFiles.present;
    }
    return files;
  }

  @override
  Future<List<String>> datasetEntries() async {
    if (failFileChecks) throw const DatasetIoException();
    return [if (files != DatabaseFiles.none) 'ledger.db', ...extraEntries];
  }

  @override
  Future<void> deleteEntry(String name) async {
    _entryDeletes++;
    if (_entryDeletes == interruptOnEntryDelete) {
      throw const SimulatedInterruption();
    }
    events.log.add('delete:$name');
    if (name == 'ledger.db') {
      files = DatabaseFiles.none;
    } else {
      extraEntries.remove(name);
    }
    afterEntryDelete?.call();
  }

  /// Runs after each successful entry deletion, e.g. to swap the marker.
  void Function()? afterEntryDelete;

  @override
  Future<void> deleteMarker() async {
    if (interruptOnMarkerDelete) throw const SimulatedInterruption();
    events.log.add('marker:delete');
    marker = null;
  }
}

class FakeKeyStore implements KeyStore {
  FakeKeyStore(this.events);

  final StorageEvents events;
  final Map<String, Uint8List> keys = {};
  KeyReadResult? forcedRead;
  KeyAliasListResult? forcedList;
  bool interruptOnWrite = false;
  bool interruptOnDelete = false;
  KeyDeleteResult? forcedDelete;

  @override
  Future<KeyReadResult> read(String alias) async {
    final forced = forcedRead;
    if (forced != null) return forced;
    final key = keys[alias];
    return key == null
        ? const KeyAbsent()
        : KeyPresent(Uint8List.fromList(key));
  }

  @override
  Future<KeyWriteResult> write(String alias, Uint8List key) async {
    if (interruptOnWrite) throw const SimulatedInterruption();
    events.log.add('key:write');
    keys[alias] = Uint8List.fromList(key);
    return KeyWriteResult.written;
  }

  @override
  Future<KeyAliasListResult> listDatasetAliases() async =>
      forcedList ?? KeyAliases(keys.keys.toSet());

  @override
  Future<KeyDeleteResult> delete(String alias) async {
    if (interruptOnDelete) throw const SimulatedInterruption();
    final forced = forcedDelete;
    if (forced != null) return forced;
    events.log.add('key:delete');
    keys.remove(alias);
    return KeyDeleteResult.deleted;
  }
}

/// Opener that models an encrypted file: it records the key the file was
/// created with and only accepts that key afterwards.
class FakeOpener implements EncryptedDatabaseOpener {
  FakeOpener(this.events, this.files);

  final StorageEvents events;
  final FakeDatasetFileSystem files;
  Uint8List? fileKey;
  EncryptedOpenFailure? forcedFailure;
  bool interruptAfterCreate = false;
  final List<EncryptedOpenMode> modes = [];

  @override
  Future<EncryptedOpenResult> open(
    String path,
    Uint8List key,
    EncryptedOpenMode mode,
  ) async {
    modes.add(mode);
    final forced = forcedFailure;
    if (forced != null) return EncryptedOpenFailed(forced);
    if (mode == EncryptedOpenMode.openExisting &&
        files.files == DatabaseFiles.none) {
      return const EncryptedOpenFailed(EncryptedOpenFailure.databaseMissing);
    }
    // A file removed by deletion no longer carries its old key.
    final existing = files.files == DatabaseFiles.none ? null : fileKey;
    if (existing == null) {
      if (mode == EncryptedOpenMode.openExisting) {
        return const EncryptedOpenFailed(EncryptedOpenFailure.databaseCorrupt);
      }
      fileKey = Uint8List.fromList(key);
      files.files = DatabaseFiles.present;
      events.log.add('db:create');
      if (interruptAfterCreate) throw const SimulatedInterruption();
    } else if (!_same(existing, key)) {
      return const EncryptedOpenFailed(EncryptedOpenFailure.decryptionFailed);
    }
    events.log.add('db:open');
    return EncryptedOpenSuccess(fakeConnection(path));
  }

  static bool _same(Uint8List a, Uint8List b) =>
      a.length == b.length &&
      Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);
}

/// A connection object that is never used for queries by the fakes.
EncryptedLedgerConnection fakeConnection(String path) =>
    EncryptedLedgerConnection.forTesting(
      path,
      DatabaseConnection(_UnusedExecutor()),
    );

class _UnusedExecutor extends QueryExecutor {
  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  @override
  QueryExecutor beginExclusive() =>
      throw StateError('bootstrap tests never start exclusive blocks');

  @override
  TransactionExecutor beginTransaction() =>
      throw StateError('bootstrap tests never start transactions');

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) async => true;

  @override
  Future<void> runBatched(BatchedStatements statements) async {}

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) async {}

  @override
  Future<int> runDelete(String statement, List<Object?> args) async => 0;

  @override
  Future<int> runInsert(String statement, List<Object?> args) async => 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) async => const [];

  @override
  Future<int> runUpdate(String statement, List<Object?> args) async => 0;
}
