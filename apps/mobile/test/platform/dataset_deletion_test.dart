// Host state-machine tests for T005 scoped deletion and unavailable-dataset
// reset, using fake key store, file system and opener. Real files are covered
// by test/data/dataset_deletion_io_test.dart and integration_test.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/key_store.dart';

import '../support/storage_fakes.dart';

const _id = '0123456789abcdef0123456789abcdef';
const _otherId = 'fedcba9876543210fedcba9876543210';
const _identity = DatasetIdentity(_id, 1);
const _confirm = DeletionConfirmation(_identity);

String _markerJson(
  DatasetLifecycle lifecycle, {
  String id = _id,
  int generation = 1,
}) => DatasetMarker(
  datasetId: id,
  generation: generation,
  lifecycle: lifecycle,
).encode();

class _Harness {
  _Harness() {
    files = FakeDatasetFileSystem(events);
    keys = FakeKeyStore(events);
    opener = FakeOpener(events, files);
  }

  final StorageEvents events = StorageEvents();
  late final FakeDatasetFileSystem files;
  late final FakeKeyStore keys;
  late final FakeOpener opener;

  DatasetBootstrap bootstrap() =>
      DatasetBootstrap(files: files, keyStore: keys, opener: opener);

  /// A fresh instance models a new process over the same persisted state.
  DatasetDeletion deletion() => DatasetDeletion(files: files, keyStore: keys);

  String snapshot() =>
      '${files.marker}|${files.files}|${files.extraEntries.toList()..sort()}|'
      '${keys.keys.map((alias, key) => MapEntry(alias, key.toList()))}';

  /// Seeds a ready dataset with DB, journal/WAL/SHM sidecars and its key.
  void seedReady({String id = _id}) {
    final key = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    files.marker = _markerJson(DatasetLifecycle.ready, id: id);
    files.files = DatabaseFiles.present;
    files.extraEntries.addAll([
      'ledger.db-wal',
      'ledger.db-shm',
      'ledger.db-journal',
    ]);
    keys.keys[datasetKeyAlias(id, 1)] = Uint8List.fromList(key);
    opener.fileKey = Uint8List.fromList(key);
  }

  Future<DatasetDeletionToken> token() async {
    final inspection = await deletion().inspect();
    expect(inspection.token, isNotNull, reason: '${inspection.state}');
    return inspection.token!;
  }

  void expectNothingRemains() {
    expect(files.marker, isNull);
    expect(files.files, DatabaseFiles.none);
    expect(files.extraEntries, isEmpty);
    expect(keys.keys, isEmpty);
  }
}

/// Asserts [action] returns [outcome] without any write or open.
Future<void> _expectPreserved(
  _Harness h,
  Future<DeletionOutcome> Function() action,
  DeletionOutcome outcome,
) async {
  final before = h.snapshot();
  final events = h.events.log.length;
  final opens = h.opener.modes.length;
  expect(await action(), outcome);
  expect(h.snapshot(), before, reason: 'dataset must be preserved');
  expect(h.events.log.skip(events), isEmpty, reason: 'no writes');
  expect(h.opener.modes.length, opens, reason: 'database never opened');
}

void main() {
  group('inspect (no database open, no writes)', () {
    test('empty when nothing exists', () async {
      final h = _Harness();
      final inspection = await h.deletion().inspect();
      expect(inspection.state, DatasetInspectionState.empty);
      expect(inspection.token, isNull);
    });

    test('identified ready dataset yields a bound token', () async {
      final h = _Harness()..seedReady();
      final before = h.snapshot();
      final inspection = await h.deletion().inspect();
      expect(inspection.state, DatasetInspectionState.identified);
      expect(inspection.token!.identity, _identity);
      expect(inspection.token.toString(), isNot(contains(_id)));
      expect(h.snapshot(), before);
      expect(h.opener.modes, isEmpty);
    });

    test('files or keys without a valid marker issue no token', () async {
      final orphanDb = _Harness()..files.files = DatabaseFiles.present;
      final orphanTemp = _Harness()..files.extraEntries.add('ledger.db-wal');
      // A key next to files is still a conflict. (A key alone is an orphan
      // key with its own confirmed reset; see the security-review group.)
      final orphanKey = _Harness()
        ..files.files = DatabaseFiles.present
        ..keys.keys[datasetKeyAlias(_id, 1)] = Uint8List(32);
      final foreignKey = _Harness()
        ..keys.keys['${datasetKeyAliasPrefix}not-a-dataset'] = Uint8List(32);
      final invalid = _Harness()
        ..seedReady()
        ..files.marker = '{"format":1,"datasetId":"../../etc"}';
      for (final h in [orphanDb, orphanTemp, orphanKey, foreignKey, invalid]) {
        final inspection = await h.deletion().inspect();
        expect(inspection.state, DatasetInspectionState.identityConflict);
        expect(inspection.token, isNull);
      }
    });

    test('unreadable storage is storageUnavailable', () async {
      final reads = _Harness()..files.failReads = true;
      final locked = _Harness()..keys.forcedList = const KeyAliasesLocked();
      for (final h in [reads, locked]) {
        expect(
          (await h.deletion().inspect()).state,
          DatasetInspectionState.storageUnavailable,
        );
      }
    });
  });

  group('normal deletion', () {
    test('removes DB, sidecars, temp files, key and marker in order', () async {
      final h = _Harness()..seedReady();
      final owner = h.bootstrap();
      expect(await owner.open(), isA<DatasetOpen>());
      final opens = h.opener.modes.length;
      h.events.log.clear();

      expect(
        await h.deletion().deleteLocalDataset(_confirm, owner: owner),
        DeletionOutcome.complete,
      );
      expect(h.events.log, [
        'marker:deletionPending',
        'delete:ledger.db',
        'delete:ledger.db-journal',
        'delete:ledger.db-shm',
        'delete:ledger.db-wal',
        'key:delete',
        'marker:delete',
      ]);
      expect(h.opener.modes.length, opens, reason: 'deletion never opens');
      h.expectNothingRemains();
    });

    test('replacement is only a separate explicit create', () async {
      final h = _Harness()..seedReady();
      expect(
        await h.deletion().deleteLocalDataset(_confirm),
        DeletionOutcome.complete,
      );
      expect(await h.bootstrap().open(), isA<DatasetEmpty>());
      h.expectNothingRemains();

      final created = await h.bootstrap().createDataset();
      expect(created, isA<DatasetOpen>());
      expect((created as DatasetOpen).identity.datasetId, isNot(_id));
    });

    test('confirmation for another identity is a conflict', () async {
      final h = _Harness()..seedReady();
      for (final other in const [
        DatasetIdentity(_otherId, 1),
        DatasetIdentity(_id, 2),
      ]) {
        await _expectPreserved(
          h,
          () => h.deletion().deleteLocalDataset(DeletionConfirmation(other)),
          DeletionOutcome.recoveryConflict,
        );
      }
    });

    test('nothing to delete without an identity', () async {
      final h = _Harness()..files.files = DatabaseFiles.present;
      await _expectPreserved(
        h,
        () => h.deletion().deleteLocalDataset(_confirm),
        DeletionOutcome.recoveryConflict,
      );
    });
  });

  group('unavailable-dataset reset without opening the database', () {
    final cases = <String, void Function(_Harness)>{
      'keyAbsent': (h) => h.keys.keys.clear(),
      'keyCorrupt': (h) => h.keys.forcedRead = const KeyCorrupt(),
      'decryptionFailed': (h) => h.opener.fileKey = Uint8List(32),
      'databaseCorrupt': (h) =>
          h.opener.forcedFailure = EncryptedOpenFailure.databaseCorrupt,
      'ioFailure': (h) =>
          h.opener.forcedFailure = EncryptedOpenFailure.ioFailure,
      'databaseMissing': (h) {
        h.files.files = DatabaseFiles.none;
        h.files.extraEntries.clear();
      },
      'interruptedInitialization': (h) =>
          h.files.marker = _markerJson(DatasetLifecycle.initializing),
    };
    for (final entry in cases.entries) {
      test(entry.key, () async {
        final h = _Harness()..seedReady();
        entry.value(h);
        expect(await h.bootstrap().open(), isA<DatasetUnavailable>());
        h.keys.forcedRead = null;
        final opens = h.opener.modes.length;

        final token = await h.token();
        expect(
          await h.deletion().resetUnavailableDataset(token, _confirm),
          DeletionOutcome.complete,
        );
        expect(h.opener.modes.length, opens, reason: 'no open during reset');
        h.expectNothingRemains();
        expect(await h.bootstrap().open(), isA<DatasetEmpty>());
      });
    }

    test('locked key leaves deletionPending, then resumes', () async {
      final h = _Harness()..seedReady();
      final token = await h.token();
      h.keys.forcedDelete = KeyDeleteResult.locked;
      expect(
        await h.deletion().resetUnavailableDataset(token, _confirm),
        DeletionOutcome.deletionPending,
      );
      expect(h.keys.keys, isNotEmpty);
      final state = await h.bootstrap().open();
      expect(
        (state as DatasetUnavailable).reason,
        DatasetUnavailableReason.deletionPending,
      );
      h.keys.forcedDelete = null;
      expect(
        await h.deletion().resetUnavailableDataset(token, _confirm),
        DeletionOutcome.complete,
      );
      h.expectNothingRemains();
    });
  });

  group('token rejection preserves everything', () {
    String dir(_Harness h) => h.files.directoryPath;
    final forged = <String, DatasetDeletionToken Function(_Harness)>{
      'foreign alias': (h) => DatasetDeletionToken.forTesting(
        datasetId: _id,
        generation: 1,
        directoryPath: dir(h),
        keyAlias: 'com.other.app.key',
      ),
      'alias of another generation': (h) => DatasetDeletionToken.forTesting(
        datasetId: _id,
        generation: 1,
        directoryPath: dir(h),
        keyAlias: datasetKeyAlias(_id, 2),
      ),
      'traversal directory': (h) => DatasetDeletionToken.forTesting(
        datasetId: _id,
        generation: 1,
        directoryPath: '${dir(h)}/../other_app',
        keyAlias: datasetKeyAlias(_id, 1),
      ),
      'other directory': (h) => DatasetDeletionToken.forTesting(
        datasetId: _id,
        generation: 1,
        directoryPath: '/private/other_dataset',
        keyAlias: datasetKeyAlias(_id, 1),
      ),
      'relative directory': (h) => DatasetDeletionToken.forTesting(
        datasetId: _id,
        generation: 1,
        directoryPath: 'izakat_dataset',
        keyAlias: datasetKeyAlias(_id, 1),
      ),
      'traversal dataset id': (h) => DatasetDeletionToken.forTesting(
        datasetId: '../../../../etc/passwd',
        generation: 1,
        directoryPath: dir(h),
        keyAlias: datasetKeyAlias('../../../../etc/passwd', 1),
      ),
      'generation zero': (h) => DatasetDeletionToken.forTesting(
        datasetId: _id,
        generation: 0,
        directoryPath: dir(h),
        keyAlias: datasetKeyAlias(_id, 0),
      ),
    };
    for (final entry in forged.entries) {
      test(entry.key, () async {
        final h = _Harness()..seedReady();
        final token = entry.value(h);
        await _expectPreserved(
          h,
          () => h.deletion().resetUnavailableDataset(
            token,
            DeletionConfirmation(token.identity),
          ),
          DeletionOutcome.recoveryConflict,
        );
      });
    }

    test('stale token after the dataset was replaced', () async {
      final h = _Harness()..seedReady();
      final stale = await h.token();
      expect(
        await h.deletion().resetUnavailableDataset(stale, _confirm),
        DeletionOutcome.complete,
      );
      final replacement = await h.bootstrap().createDataset();
      expect(replacement, isA<DatasetOpen>());
      await h.bootstrap().close();
      await _expectPreserved(
        h,
        () => h.deletion().resetUnavailableDataset(stale, _confirm),
        DeletionOutcome.recoveryConflict,
      );
      expect(h.keys.keys, hasLength(1));
    });

    test('inconsistent or changed marker identity', () async {
      final h = _Harness()..seedReady();
      final token = await h.token();
      for (final marker in [
        _markerJson(DatasetLifecycle.ready, generation: 2),
        _markerJson(DatasetLifecycle.deletionPending, id: _otherId),
        _markerJson(DatasetLifecycle.ready).replaceFirst('.g1', '.g9'),
        'not json',
      ]) {
        h.files.marker = marker;
        await _expectPreserved(
          h,
          () => h.deletion().resetUnavailableDataset(token, _confirm),
          DeletionOutcome.recoveryConflict,
        );
      }
    });

    test('missing marker with remnants is a conflict', () async {
      final h = _Harness()..seedReady();
      final token = await h.token();
      h.files.marker = null;
      await _expectPreserved(
        h,
        () => h.deletion().resetUnavailableDataset(token, _confirm),
        DeletionOutcome.recoveryConflict,
      );
    });

    test('marker swapped mid-deletion stops before the next step', () async {
      final h = _Harness()..seedReady();
      final token = await h.token();
      h.files.afterEntryDelete = () {
        h.files.marker = _markerJson(DatasetLifecycle.ready, id: _otherId);
      };
      expect(
        await h.deletion().resetUnavailableDataset(token, _confirm),
        DeletionOutcome.recoveryConflict,
      );
      expect(h.events.log.where((e) => e.startsWith('delete:')), hasLength(1));
      expect(h.keys.keys, isNotEmpty, reason: 'key of the token survives');
      expect(h.files.extraEntries, hasLength(3), reason: 'later entries kept');
    });
  });

  group('interruption at every deletion boundary resumes', () {
    // Boundaries: pending marker write, 4 entry deletions, key, marker.
    final boundaries = <String, void Function(_Harness)>{
      'pending marker write': (h) => h.files.interruptOnMarkerWrite = 1,
      for (var n = 1; n <= 4; n++)
        'entry deletion $n': (h) => h.files.interruptOnEntryDelete = n,
      'key deletion': (h) => h.keys.interruptOnDelete = true,
      'marker deletion': (h) => h.files.interruptOnMarkerDelete = true,
    };
    for (final entry in boundaries.entries) {
      test(entry.key, () async {
        final h = _Harness()..seedReady();
        final token = await h.token();
        entry.value(h);

        final first = await h.deletion().resetUnavailableDataset(
          token,
          _confirm,
        );
        if (entry.key == 'pending marker write') {
          // Nothing destructive happened; the dataset is untouched.
          expect(first, DeletionOutcome.storageUnavailable);
          expect(
            DatasetMarker.decode(h.files.marker!)!.lifecycle,
            DatasetLifecycle.ready,
          );
          expect(h.keys.keys, hasLength(1));
        } else {
          expect(first, DeletionOutcome.deletionPending);
          // A new process refuses normal open and replacement.
          for (final action in [
            (DatasetBootstrap b) => b.open(),
            (DatasetBootstrap b) => b.createDataset(),
            (DatasetBootstrap b) => b.resumeInitialization(),
          ]) {
            final state = await action(h.bootstrap());
            expect(
              (state as DatasetUnavailable).reason,
              DatasetUnavailableReason.deletionPending,
            );
          }
          final inspection = await h.deletion().inspect();
          expect(inspection.state, DatasetInspectionState.deletionPending);
          expect(inspection.token!.identity, _identity);
        }

        h.files
          ..interruptOnMarkerWrite = null
          ..interruptOnEntryDelete = null
          ..interruptOnMarkerDelete = false;
        h.keys.interruptOnDelete = false;
        // Retry with the same token.
        expect(
          await h.deletion().resetUnavailableDataset(token, _confirm),
          DeletionOutcome.complete,
        );
        h.expectNothingRemains();
        expect(h.opener.modes, isEmpty, reason: 'never opened');
        expect(await h.bootstrap().open(), isA<DatasetEmpty>());
      });
    }

    test('lost result after marker removal verifies as complete', () async {
      final h = _Harness()..seedReady();
      final token = await h.token();
      expect(
        await h.deletion().resetUnavailableDataset(token, _confirm),
        DeletionOutcome.complete,
      );
      await _expectPreserved(
        h,
        () => h.deletion().resetUnavailableDataset(token, _confirm),
        DeletionOutcome.complete,
      );
    });

    test(
      'a surviving pending marker never deletes another generation',
      () async {
        final h = _Harness()..seedReady();
        final token = await h.token();
        h.keys.interruptOnDelete = true;
        expect(
          await h.deletion().resetUnavailableDataset(token, _confirm),
          DeletionOutcome.deletionPending,
        );
        // Another generation's key appears (e.g. restored keystore entry).
        final foreign = datasetKeyAlias(_otherId, 1);
        h.keys.keys[foreign] = Uint8List(32);
        h.keys.interruptOnDelete = false;
        expect(
          await h.deletion().resetUnavailableDataset(token, _confirm),
          DeletionOutcome.complete,
        );
        expect(h.keys.keys.keys, [foreign]);
      },
    );
  });

  group('orphan keys and races (security review)', () {
    _Harness orphan([List<String> ids = const [_id]]) {
      final h = _Harness();
      for (final id in ids) {
        h.keys.keys[datasetKeyAlias(id, 1)] = Uint8List(32);
      }
      return h;
    }

    test(
      'keys without marker or files get an explicit, confirmed reset',
      () async {
        final h = orphan([_id, _otherId]);
        expect(
          (await h.bootstrap().open() as DatasetUnavailable).reason,
          DatasetUnavailableReason.orphanKey,
        );
        final inspection = await h.deletion().inspect();
        expect(inspection.state, DatasetInspectionState.orphanKeys);
        expect(inspection.token, isNull);
        final keys = inspection.orphanKeys!;
        expect(keys.count, 2);
        expect(keys.toString(), isNot(contains(_id)));
        expect(
          await h.deletion().resetOrphanKeys(keys, OrphanKeyConfirmation(keys)),
          DeletionOutcome.complete,
        );
        expect(h.keys.keys, isEmpty);
        expect(h.opener.modes, isEmpty, reason: 'no database is opened');
        expect(await h.bootstrap().open(), isA<DatasetEmpty>());
      },
    );

    test('the reset refuses when the scope changed after inspection', () async {
      for (final change in <void Function(_Harness)>[
        (h) => h.files.marker = _markerJson(DatasetLifecycle.initializing),
        (h) => h.files.files = DatabaseFiles.present,
        (h) => h.files.extraEntries.add('ledger.db-wal'),
        (h) => h.keys.keys[datasetKeyAlias(_otherId, 2)] = Uint8List(32),
      ]) {
        final h = orphan();
        final keys = (await h.deletion().inspect()).orphanKeys!;
        change(h);
        final before = h.snapshot();
        expect(
          await h.deletion().resetOrphanKeys(keys, OrphanKeyConfirmation(keys)),
          DeletionOutcome.recoveryConflict,
        );
        expect(h.snapshot(), before);
      }
    });

    test('a confirmation must name the inspected keys', () async {
      final h = orphan();
      final keys = (await h.deletion().inspect()).orphanKeys!;
      final other = (await orphan([_otherId]).deletion().inspect()).orphanKeys!;
      expect(
        await h.deletion().resetOrphanKeys(keys, OrphanKeyConfirmation(other)),
        DeletionOutcome.recoveryConflict,
      );
      expect(h.keys.keys, hasLength(1));
    });

    test(
      'an interrupted orphan-key reset resumes with the same token',
      () async {
        final h = orphan([_id, _otherId]);
        final keys = (await h.deletion().inspect()).orphanKeys!;
        h.keys.forcedDelete = KeyDeleteResult.locked;
        expect(
          await h.deletion().resetOrphanKeys(keys, OrphanKeyConfirmation(keys)),
          DeletionOutcome.deletionPending,
        );
        h.keys.forcedDelete = null;
        h.keys.keys.remove(datasetKeyAlias(_id, 1)); // first delete had landed
        expect(
          await h.deletion().resetOrphanKeys(keys, OrphanKeyConfirmation(keys)),
          DeletionOutcome.complete,
        );
        expect(h.keys.keys, isEmpty);
      },
    );

    test('deletion waits for an in-flight open and then closes it', () async {
      final h = _Harness()..seedReady();
      final gate = Completer<void>();
      final opener = _GatedOpener(h, gate.future);
      final owner = DatasetBootstrap(
        files: h.files,
        keyStore: h.keys,
        opener: opener,
      );
      final opening = owner.open();
      await Future<void>.delayed(Duration.zero);
      final deleting = h.deletion().deleteLocalDataset(_confirm, owner: owner);
      await Future<void>.delayed(Duration.zero);
      gate.complete();
      final opened = await opening;
      expect(await deleting, DeletionOutcome.complete);
      if (opened is DatasetOpen) {
        expect(
          opened.connection.isClosed,
          isTrue,
          reason: 'an open that won the race is quiesced by deletion',
        );
      }
      expect(await owner.open(), isA<DatasetEmpty>());
    });
  });
}

/// Opens the (fake) handle, then blocks until [gate] completes: models an
/// open that verified the database before deletion started.
class _GatedOpener extends FakeOpener {
  _GatedOpener(_Harness h, this.gate) : super(h.events, h.files) {
    fileKey = h.opener.fileKey;
  }

  final Future<void> gate;

  @override
  Future<EncryptedOpenResult> open(
    String path,
    Uint8List key,
    EncryptedOpenMode mode,
  ) async {
    final result = await super.open(path, key, mode);
    await gate;
    return result;
  }
}
