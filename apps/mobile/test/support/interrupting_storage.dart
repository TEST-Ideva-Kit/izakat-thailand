import 'dart:typed_data';

import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';

import 'storage_fakes.dart';

/// Counts destructive storage operations across a real file system and key
/// store, and throws [SimulatedInterruption] instead of performing the
/// [interruptAt]-th one (1-based). Models the process stopping at that
/// boundary: everything before it persisted, nothing after it ran.
class DestructiveStepCounter {
  int? interruptAt;
  int count = 0;
  final List<String> steps = [];

  void step(String name) {
    count++;
    if (count == interruptAt) throw const SimulatedInterruption();
    steps.add(name);
  }
}

class InterruptingDatasetFileSystem implements DatasetFileSystem {
  InterruptingDatasetFileSystem(this.inner, this.counter);

  final DatasetFileSystem inner;
  final DestructiveStepCounter counter;

  @override
  String get databasePath => inner.databasePath;

  @override
  String get directoryPath => inner.directoryPath;

  @override
  Future<MarkerReadResult> readMarker() => inner.readMarker();

  @override
  Future<DatabaseFiles> databaseFiles() => inner.databaseFiles();

  @override
  Future<List<String>> datasetEntries() => inner.datasetEntries();

  @override
  Future<void> writeMarker(String contents) {
    counter.step('marker:${DatasetMarker.decode(contents)?.lifecycle.name}');
    return inner.writeMarker(contents);
  }

  @override
  Future<void> deleteEntry(String name) {
    counter.step('delete:$name');
    return inner.deleteEntry(name);
  }

  @override
  Future<void> deleteMarker() {
    counter.step('marker:delete');
    return inner.deleteMarker();
  }
}

class InterruptingKeyStore implements KeyStore {
  InterruptingKeyStore(this.inner, this.counter);

  final KeyStore inner;
  final DestructiveStepCounter counter;

  @override
  Future<KeyReadResult> read(String alias) => inner.read(alias);

  @override
  Future<KeyWriteResult> write(String alias, Uint8List key) =>
      inner.write(alias, key);

  @override
  Future<KeyAliasListResult> listDatasetAliases() => inner.listDatasetAliases();

  @override
  Future<KeyDeleteResult> delete(String alias) {
    counter.step('key:delete');
    return inner.delete(alias);
  }
}
