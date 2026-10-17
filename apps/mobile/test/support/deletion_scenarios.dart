// T005 deletion scenarios over real files and the real SQLite3MultipleCiphers
// opener. Shared by the host suite (fake key store) and the device suite
// (platform secure storage). Synthetic data only.
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;

import 'interrupting_storage.dart';
import 'posix_mode.dart';

const String deletionSyntheticMarker = 'SYNTHETIC-T005-MARKER-c41e';

class _ProbeDatabase extends GeneratedDatabase {
  _ProbeDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => customStatement(
      'CREATE TABLE synthetic_probe (id INTEGER PRIMARY KEY, label TEXT)',
    ),
  );

  Future<void> insertSynthetic(int count) => transaction(() async {
    for (var i = 0; i < count; i++) {
      await customInsert(
        'INSERT INTO synthetic_probe (label) VALUES (?)',
        variables: [
          Variable.withString('$deletionSyntheticMarker-$i-${'x' * 120}'),
        ],
      );
    }
  });

  Future<int> count() async {
    final row = await customSelect('SELECT count(*) AS c FROM synthetic_probe')
        .getSingle();
    return row.read<int>('c');
  }
}

/// Registers one scenario. Host suites pass `test`; device suites wrap
/// `testWidgets` with `tester.runAsync`.
typedef DefineScenario = void Function(
  String name,
  Future<void> Function() body,
);

/// Defines the deletion scenarios. [root] returns a fresh, empty directory
/// for each scenario; [cleanUp] removes it and every dataset key afterwards.
void defineDeletionScenarios({
  required DefineScenario define,
  required KeyStore keyStore,
  required Future<Directory> Function() root,
  required Future<void> Function() cleanUp,
}) {
  late IoDatasetFileSystem files;

  Future<void> setUpScenario() async {
    files = IoDatasetFileSystem(Directory(p.join((await root()).path, 'ds')));
  }

  DatasetBootstrap bootstrap() =>
      DatasetBootstrap(files: files, keyStore: keyStore);

  DatasetDeletion deletion([DestructiveStepCounter? counter]) => counter == null
      ? DatasetDeletion(files: files, keyStore: keyStore)
      : DatasetDeletion(
          files: InterruptingDatasetFileSystem(files, counter),
          keyStore: InterruptingKeyStore(keyStore, counter),
        );

  Future<DatasetIdentity> createWithRows(int rows) async {
    final owner = bootstrap();
    final state = await owner.createDataset();
    expect(state, isA<DatasetOpen>(), reason: '$state');
    final open = state as DatasetOpen;
    await _ProbeDatabase(open.connection.connection).insertSynthetic(rows);
    await owner.close();
    return open.identity;
  }

  Future<DatasetDeletionToken> token() async {
    final inspection = await deletion().inspect();
    expect(inspection.token, isNotNull, reason: '${inspection.state}');
    return inspection.token!;
  }

  /// Leftover sidecar/temp names written next to the DB (synthetic bytes).
  /// A stale `dataset.marker.tmp` is not planted: the pending-marker write
  /// reuses that name, so it never survives to the deletion loop.
  Future<void> plantLeftovers() async {
    for (final name in [
      'ledger.db-journal',
      'ledger.db-wal',
      'ledger.db-shm',
      'ledger.db-mj0a1b2c3d',
    ]) {
      await File(p.join(files.directoryPath, name))
          .writeAsString('$deletionSyntheticMarker-$name');
    }
  }

  Future<Map<String, List<int>>> snapshot() async {
    final result = <String, List<int>>{};
    await for (final entity in files.directory.list(followLinks: false)) {
      if (entity is File) {
        result[p.basename(entity.path)] = await entity.readAsBytes();
      }
    }
    return result;
  }

  Future<void> expectRemoved(DatasetIdentity identity) async {
    expect(await files.datasetEntries(), isEmpty);
    expect(await files.readMarker(), isA<MarkerMissing>());
    expect(await files.databaseFiles(), DatabaseFiles.none);
    final alias = datasetKeyAlias(identity.datasetId, identity.generation);
    expect(await keyStore.read(alias), isA<KeyAbsent>());
    final aliases = await keyStore.listDatasetAliases();
    expect((aliases as KeyAliases).aliases, isNot(contains(alias)));
    expect(
      await files.directory.exists(),
      isTrue,
      reason: 'directory (and its backup exclusion) is kept',
    );
  }

  void scenario(String name, Future<void> Function() body) {
    define(name, () async {
      await setUpScenario();
      try {
        await body();
      } finally {
        await cleanUp();
      }
    });
  }

  scenario(
    'normal deletion of an open dataset, then explicit create',
    () async {
      final identity = await createWithRows(50);
      final owner = bootstrap();
      expect(await owner.open(), isA<DatasetOpen>());
      expect(
        await deletion().deleteLocalDataset(
          DeletionConfirmation(identity),
          owner: owner,
        ),
        DeletionOutcome.complete,
      );
      await expectRemoved(identity);
      expect(await bootstrap().open(), isA<DatasetEmpty>());

      final replacement = bootstrap();
      final created = await replacement.createDataset();
      expect(created, isA<DatasetOpen>());
      expect((created as DatasetOpen).identity, isNot(identity));
      expect(await _ProbeDatabase(created.connection.connection).count(), 0);
      await replacement.close();
    },
  );

  scenario('open connection blocks removal until released', () async {
    final identity = await createWithRows(5);
    final owner = bootstrap();
    expect(await owner.open(), isA<DatasetOpen>());
    final before = await File(files.databasePath).readAsBytes();
    expect(
      await deletion().deleteLocalDataset(DeletionConfirmation(identity)),
      DeletionOutcome.deletionPending,
    );
    expect(await File(files.databasePath).readAsBytes(), before);
    final second = await bootstrap().open();
    expect(
      (second as DatasetUnavailable).reason,
      DatasetUnavailableReason.deletionPending,
    );
    await owner.close();
    expect(
      await deletion().resetUnavailableDataset(
        await token(),
        DeletionConfirmation(identity),
      ),
      DeletionOutcome.complete,
    );
    await expectRemoved(identity);
  });

  final unavailable = <String, Future<void> Function(String alias)>{
    'wrong key': (alias) async {
      expect(
        await keyStore.write(alias, Uint8List.fromList(List.filled(32, 7))),
        KeyWriteResult.written,
      );
    },
    'absent key': (alias) async {
      expect(await keyStore.delete(alias), KeyDeleteResult.deleted);
    },
    'valid-key corruption': (alias) async {
      final raf = await File(files.databasePath).open(mode: FileMode.append);
      await raf.setPosition(4096 * 2 + 100);
      await raf.writeFrom(List<int>.filled(64, 0x55));
      await raf.close();
    },
  };
  for (final entry in unavailable.entries) {
    scenario('reset of unavailable dataset (${entry.key})', () async {
      final identity = await createWithRows(100);
      await entry.value(
        datasetKeyAlias(identity.datasetId, identity.generation),
      );
      expect(await bootstrap().open(), isA<DatasetUnavailable>());
      expect(
        NativeEncryptedDatabaseOpener.isOwned(files.databasePath),
        isFalse,
      );

      final outcome = await deletion().resetUnavailableDataset(
        await token(),
        DeletionConfirmation(identity),
      );
      expect(outcome, DeletionOutcome.complete);
      await expectRemoved(identity);
      expect(await bootstrap().open(), isA<DatasetEmpty>());
    });
  }

  scenario('interruption at every file/key/marker boundary resumes', () async {
    // Uninterrupted run records the boundary list.
    var identity = await createWithRows(20);
    await plantLeftovers();
    final reference = DestructiveStepCounter();
    expect(
      await deletion(
        reference,
      ).resetUnavailableDataset(await token(), DeletionConfirmation(identity)),
      DeletionOutcome.complete,
    );
    expect(reference.steps, [
      'marker:deletionPending',
      'delete:ledger.db',
      'delete:ledger.db-journal',
      'delete:ledger.db-mj0a1b2c3d',
      'delete:ledger.db-shm',
      'delete:ledger.db-wal',
      'key:delete',
      'marker:delete',
    ]);
    await expectRemoved(identity);

    for (var n = 1; n <= reference.steps.length; n++) {
      identity = await createWithRows(20);
      await plantLeftovers();
      final before = await snapshot();
      final stopAt = DestructiveStepCounter()..interruptAt = n;
      final datasetToken = await token();
      final first = await deletion(
        stopAt,
      ).resetUnavailableDataset(datasetToken, DeletionConfirmation(identity));
      if (n == 1) {
        expect(first, DeletionOutcome.storageUnavailable, reason: 'step $n');
        expect(await snapshot(), before, reason: 'nothing removed');
      } else {
        expect(first, DeletionOutcome.deletionPending, reason: 'step $n');
        final reopened = await bootstrap().open();
        expect(
          (reopened as DatasetUnavailable).reason,
          DatasetUnavailableReason.deletionPending,
          reason: 'step $n',
        );
        expect(
          await bootstrap().createDataset(),
          isA<DatasetUnavailable>(),
          reason: 'no replacement while pending (step $n)',
        );
        expect(
          (await deletion().inspect()).state,
          DatasetInspectionState.deletionPending,
        );
      }
      // Resume in a "new process" with the same token.
      expect(
        await deletion().resetUnavailableDataset(
          datasetToken,
          DeletionConfirmation(identity),
        ),
        DeletionOutcome.complete,
        reason: 'resume after step $n',
      );
      await expectRemoved(identity);
    }
  });

  scenario('stale token never deletes a replacement generation', () async {
    final first = await createWithRows(3);
    final stale = await token();
    expect(
      await deletion().resetUnavailableDataset(
        stale,
        DeletionConfirmation(first),
      ),
      DeletionOutcome.complete,
    );
    final second = await createWithRows(7);
    final before = await snapshot();
    expect(
      await deletion().resetUnavailableDataset(
        stale,
        DeletionConfirmation(first),
      ),
      DeletionOutcome.recoveryConflict,
    );
    expect(await snapshot(), before);
    final owner = bootstrap();
    final state = await owner.open();
    expect((state as DatasetOpen).identity, second);
    expect(await _ProbeDatabase(state.connection.connection).count(), 7);
    await owner.close();
  });

  scenario('forged, traversal and foreign-alias tokens are rejected', () async {
    final identity = await createWithRows(3);
    final alias = datasetKeyAlias(identity.datasetId, identity.generation);
    final before = await snapshot();
    final forged = [
      DatasetDeletionToken.forTesting(
        datasetId: identity.datasetId,
        generation: identity.generation,
        directoryPath: files.directoryPath,
        keyAlias: 'com.other.app.secret',
      ),
      DatasetDeletionToken.forTesting(
        datasetId: identity.datasetId,
        generation: identity.generation,
        directoryPath: p.join(files.directoryPath, '..', '..'),
        keyAlias: alias,
      ),
      DatasetDeletionToken.forTesting(
        datasetId: identity.datasetId,
        generation: identity.generation,
        directoryPath: '${files.directoryPath}/../ds',
        keyAlias: alias,
      ),
      DatasetDeletionToken.forTesting(
        datasetId: identity.datasetId,
        generation: identity.generation + 1,
        directoryPath: files.directoryPath,
        keyAlias: datasetKeyAlias(identity.datasetId, identity.generation + 1),
      ),
    ];
    for (final token in forged) {
      expect(
        await deletion().resetUnavailableDataset(
          token,
          DeletionConfirmation(token.identity),
        ),
        DeletionOutcome.recoveryConflict,
      );
    }
    expect(await snapshot(), before);
    expect(await keyStore.read(alias), isA<KeyPresent>());
  });

  scenario('missing or inconsistent marker identity preserves files', () async {
    final identity = await createWithRows(3);
    final datasetToken = await token();
    final confirmation = DeletionConfirmation(identity);
    final markerFile = File(
      p.join(files.directoryPath, IoDatasetFileSystem.markerFileName),
    );
    final original = await markerFile.readAsString();

    await markerFile.writeAsString(
      original.replaceFirst('"generation":1', '"generation":2'),
    );
    final before = await snapshot();
    expect(
      await deletion().resetUnavailableDataset(datasetToken, confirmation),
      DeletionOutcome.recoveryConflict,
    );
    expect(await snapshot(), before);

    await markerFile.delete();
    final withoutMarker = await snapshot();
    expect(
      (await deletion().inspect()).state,
      DatasetInspectionState.identityConflict,
    );
    expect(
      await deletion().resetUnavailableDataset(datasetToken, confirmation),
      DeletionOutcome.recoveryConflict,
    );
    expect(await snapshot(), withoutMarker);
    expect(
      await keyStore.read(
        datasetKeyAlias(identity.datasetId, identity.generation),
      ),
      isA<KeyPresent>(),
    );
  });

  scenario(
    'orphan key after reinstall is reset in-app without any database',
    () async {
      final identity = await createWithRows(2);
      // Reinstall: app files are gone while the key survives (iOS Keychain,
      // or an Android write that landed after deletion).
      await files.directory.delete(recursive: true);
      final state = await bootstrap().open();
      expect(
        (state as DatasetUnavailable).reason,
        DatasetUnavailableReason.orphanKey,
      );
      final inspection = await deletion().inspect();
      expect(inspection.state, DatasetInspectionState.orphanKeys);
      final keys = inspection.orphanKeys!;
      expect(
        await deletion().resetOrphanKeys(keys, OrphanKeyConfirmation(keys)),
        DeletionOutcome.complete,
      );
      final alias = datasetKeyAlias(identity.datasetId, identity.generation);
      expect(await keyStore.read(alias), isA<KeyAbsent>());
      final fresh = bootstrap();
      expect(await fresh.open(), isA<DatasetEmpty>());
      final created = await fresh.createDataset();
      expect(created, isA<DatasetOpen>(), reason: '$created');
      expect((created as DatasetOpen).identity, isNot(identity));
      await fresh.close();
    },
  );

  scenario(
    'unwritable directory is storageUnavailable and preserved',
    () async {
      final identity = await createWithRows(3);
      final datasetToken = await token();
      final before = await snapshot();
      expect(setPosixMode(files.directoryPath, octal('500')), 0);
      try {
        expect(
          await deletion().resetUnavailableDataset(
            datasetToken,
            DeletionConfirmation(identity),
          ),
          DeletionOutcome.storageUnavailable,
        );
      } finally {
        setPosixMode(files.directoryPath, octal('700'));
      }
      expect(await snapshot(), before);
      expect(
        await deletion().resetUnavailableDataset(
          datasetToken,
          DeletionConfirmation(identity),
        ),
        DeletionOutcome.complete,
      );
      await expectRemoved(identity);
    },
  );

  scenario('links are removed without following them', () async {
    final identity = await createWithRows(3);
    final outside = File(p.join(files.directory.parent.path, 'outside.txt'));
    await outside.writeAsString(deletionSyntheticMarker);
    await Link(p.join(files.directoryPath, 'ledger.db-link'))
        .create(outside.path);
    final nested = Directory(p.join(files.directoryPath, 'nested'));
    await nested.create();
    await Link(p.join(nested.path, 'up')).create(files.directory.parent.path);

    expect(
      await deletion().resetUnavailableDataset(
        await token(),
        DeletionConfirmation(identity),
      ),
      DeletionOutcome.complete,
    );
    await expectRemoved(identity);
    expect(await outside.readAsString(), deletionSyntheticMarker);
  });

  scenario('entry names outside the directory are refused', () async {
    await createWithRows(1);
    for (final name in [
      '..',
      '.',
      '',
      '../ds',
      'a/b',
      IoDatasetFileSystem.markerFileName,
    ]) {
      await expectLater(
        files.deleteEntry(name),
        throwsA(isA<DatasetIoException>()),
        reason: name,
      );
    }
    expect(await files.readMarker(), isA<MarkerText>());
  });
}
