// Host state-machine tests for T003 using fake key store, file system and
// opener. Native encryption is covered by test/data and integration_test.
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';

import '../support/storage_fakes.dart';

const _id = '0123456789abcdef0123456789abcdef';

String _markerJson(
  DatasetLifecycle lifecycle, {
  String id = _id,
  int generation = 1,
}) => DatasetMarker(
  datasetId: id,
  generation: generation,
  lifecycle: lifecycle,
).encode();

class _Exclusion implements BackupExclusion {
  _Exclusion(this.excluded);

  bool excluded;
  int calls = 0;

  @override
  Future<bool> datasetDirectoryExcluded() async {
    calls++;
    return excluded;
  }
}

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

  /// A fresh bootstrap models a new process over the same persisted state.
  DatasetBootstrap bootstrap({Random? random, BackupExclusion? exclusion}) =>
      DatasetBootstrap(
        files: files,
        keyStore: keys,
        opener: opener,
        secureRandom: random,
        backupExclusion: exclusion ?? _Exclusion(true),
      );

  /// Persisted state used to prove nothing was replaced or removed.
  String snapshot() =>
      '${files.marker}|${files.files}|${opener.fileKey}|'
      '${keys.keys.map((alias, key) => MapEntry(alias, key.toList()))}';

  /// Seeds a ready dataset with a known key and encrypted file.
  Uint8List seedReady() {
    final key = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    files.marker = _markerJson(DatasetLifecycle.ready);
    files.files = DatabaseFiles.present;
    keys.keys[datasetKeyAlias(_id, 1)] = Uint8List.fromList(key);
    opener.fileKey = Uint8List.fromList(key);
    return key;
  }
}

/// Asserts the outcome is unavailable for [reason] and persisted state is
/// byte-for-byte preserved, with no key material in its description.
Future<void> _expectPreservedUnavailable(
  _Harness h,
  Future<DatasetState> Function() action,
  DatasetUnavailableReason reason,
) async {
  final before = h.snapshot();
  final eventsBefore = h.events.log.length;
  final state = await action();
  expect(state, isA<DatasetUnavailable>());
  expect((state as DatasetUnavailable).reason, reason);
  expect(h.snapshot(), before, reason: 'dataset must be preserved');
  expect(h.events.log.skip(eventsBefore), isEmpty, reason: 'no writes');
  for (final key in h.keys.keys.values) {
    expect(state.toString(), isNot(contains(encodeDatasetKey(key))));
  }
}

void main() {
  group('fresh install', () {
    test('nothing present is empty and open() writes nothing', () async {
      final h = _Harness();
      expect(await h.bootstrap().open(), isA<DatasetEmpty>());
      expect(h.events.log, isEmpty);
    });

    test(
      'creation writes marker before key, key before DB, ready last',
      () async {
        final h = _Harness();
        final state = await h.bootstrap().createDataset();
        expect(state, isA<DatasetOpen>());
        expect(h.events.log, [
          'marker:initializing',
          'key:write',
          'db:create',
          'db:open',
          'marker:ready',
        ]);
        expect(h.opener.modes, [EncryptedOpenMode.createNew]);
        final marker = DatasetMarker.decode(h.files.marker!)!;
        expect(marker.lifecycle, DatasetLifecycle.ready);
        final stored = h.keys.keys[marker.keyAlias]!;
        expect(stored, hasLength(32));
        expect(h.opener.fileKey, stored);
      },
    );

    test('each dataset gets a distinct random key and identity', () async {
      final a = _Harness();
      final b = _Harness();
      await a.bootstrap().createDataset();
      await b.bootstrap().createDataset();
      expect(a.keys.keys.values.single, isNot(b.keys.keys.values.single));
      expect(a.files.marker, isNot(b.files.marker));
    });

    test('generateDatasetKey returns distinct 32-byte keys', () {
      expect(generateDatasetKey(), hasLength(datasetKeyLength));
      expect(generateDatasetKey(), isNot(generateDatasetKey()));
    });
  });

  group('existing dataset keys', () {
    test('right key opens via openExisting', () async {
      final h = _Harness()..seedReady();
      final state = await h.bootstrap().open();
      expect(state, isA<DatasetOpen>());
      expect((state as DatasetOpen).identity, const DatasetIdentity(_id, 1));
      expect(h.opener.modes, [EncryptedOpenMode.openExisting]);
      expect(h.events.log, ['db:open']);
    });

    test('second open in the same owner reuses the one connection', () async {
      final h = _Harness()..seedReady();
      final bootstrap = h.bootstrap();
      final first = await bootstrap.open();
      final second = await bootstrap.open();
      expect(identical(first, second), isTrue);
      expect(h.opener.modes, hasLength(1));
    });

    test('wrong key is unavailable and preserves dataset', () async {
      final h = _Harness()..seedReady();
      h.keys.keys[datasetKeyAlias(_id, 1)] = Uint8List(32);
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().open,
        DatasetUnavailableReason.decryptionFailed,
      );
    });

    test('wrong key is not replaced by createDataset', () async {
      final h = _Harness()..seedReady();
      h.keys.keys[datasetKeyAlias(_id, 1)] = Uint8List(32);
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().createDataset,
        DatasetUnavailableReason.decryptionFailed,
      );
    });

    for (final (name, forced, reason) in [
      ('absent', const KeyAbsent(), DatasetUnavailableReason.keyAbsent),
      ('locked', const KeyLocked(), DatasetUnavailableReason.keyLocked),
      ('corrupt', const KeyCorrupt(), DatasetUnavailableReason.keyCorrupt),
      (
        'failing',
        const KeyStoreFailure(),
        DatasetUnavailableReason.keyStoreFailure,
      ),
    ]) {
      test('$name key is unavailable, distinct and preserving', () async {
        final h = _Harness()..seedReady();
        h.keys.forcedRead = forced;
        await _expectPreservedUnavailable(h, h.bootstrap().open, reason);
        await _expectPreservedUnavailable(
          h,
          h.bootstrap().createDataset,
          reason,
        );
        await _expectPreservedUnavailable(
          h,
          h.bootstrap().resumeInitialization,
          reason,
        );
        expect(h.opener.modes, isEmpty, reason: 'DB never opened');
      });
    }
  });

  group('orphan states', () {
    test('database without marker is orphanDatabase', () async {
      for (final files in [
        DatabaseFiles.present,
        DatabaseFiles.emptyMainOnly,
      ]) {
        final h = _Harness()..files.files = files;
        await _expectPreservedUnavailable(
          h,
          h.bootstrap().open,
          DatasetUnavailableReason.orphanDatabase,
        );
        await _expectPreservedUnavailable(
          h,
          h.bootstrap().createDataset,
          DatasetUnavailableReason.orphanDatabase,
        );
      }
    });

    test('key without marker is orphanKey and is not reused', () async {
      final h = _Harness();
      h.keys.keys[datasetKeyAlias(_id, 1)] = Uint8List(32);
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().open,
        DatasetUnavailableReason.orphanKey,
      );
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().createDataset,
        DatasetUnavailableReason.orphanKey,
      );
    });

    test('locked key listing without marker is keyLocked, not empty', () async {
      final h = _Harness()..keys.forcedList = const KeyAliasesLocked();
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().createDataset,
        DatasetUnavailableReason.keyLocked,
      );
    });

    test('ready marker and key without DB is databaseMissing', () async {
      final h = _Harness()..seedReady();
      h.files.files = DatabaseFiles.none;
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().open,
        DatasetUnavailableReason.databaseMissing,
      );
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().resumeInitialization,
        DatasetUnavailableReason.databaseMissing,
      );
    });
  });

  group('untrusted marker', () {
    final invalid = <String, String>{
      'not json': '{',
      'empty': '',
      'wrong format': _markerJson(DatasetLifecycle.ready)
          .replaceFirst('"format":1', '"format":2'),
      'foreign alias': _markerJson(DatasetLifecycle.ready)
          .replaceFirst('izakat.dataset.key.', 'other.app.key.'),
      'traversal id':
          '{"format":1,"datasetId":"../../etc","generation":1,'
          '"keyAlias":"izakat.dataset.key.../../etc.g1","state":"ready"}',
      'unknown state': _markerJson(DatasetLifecycle.ready)
          .replaceFirst('"ready"', '"deleting"'),
      'generation zero':
          '{"format":1,"datasetId":"$_id","generation":0,'
          '"keyAlias":"izakat.dataset.key.$_id.g0","state":"ready"}',
      'extra field': _markerJson(DatasetLifecycle.ready)
          .replaceFirst('{', '{"balance":0,'),
    };
    invalid.forEach((name, text) {
      test('$name is markerInvalid and preserving', () async {
        final h = _Harness()..seedReady();
        h.files.marker = text;
        await _expectPreservedUnavailable(
          h,
          h.bootstrap().open,
          DatasetUnavailableReason.markerInvalid,
        );
        await _expectPreservedUnavailable(
          h,
          h.bootstrap().createDataset,
          DatasetUnavailableReason.markerInvalid,
        );
        await _expectPreservedUnavailable(
          h,
          h.bootstrap().resumeInitialization,
          DatasetUnavailableReason.markerInvalid,
        );
      });
    });

    test('marker round-trips and contains no key material', () {
      final marker = DatasetMarker(
        datasetId: _id,
        generation: 3,
        lifecycle: DatasetLifecycle.ready,
      );
      final decoded = DatasetMarker.decode(marker.encode())!;
      expect(decoded.keyAlias, 'izakat.dataset.key.$_id.g3');
      expect(marker.encode(), isNot(contains(RegExp('[0-9a-f]{64}'))));
    });
  });

  group('interrupted initialization', () {
    test('stop before marker write leaves nothing and stays empty', () async {
      final h = _Harness()..files.interruptOnMarkerWrite = 1;
      final state = await h.bootstrap().createDataset();
      expect(
        (state as DatasetUnavailable).reason,
        DatasetUnavailableReason.ioFailure,
      );
      expect(await h.bootstrap().open(), isA<DatasetEmpty>());
    });

    test('stop after marker, before key: resume creates key and DB', () async {
      final h = _Harness()..keys.interruptOnWrite = true;
      await h.bootstrap().createDataset();
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().open,
        DatasetUnavailableReason.interruptedInitialization,
      );
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().createDataset,
        DatasetUnavailableReason.interruptedInitialization,
      );
      h.keys.interruptOnWrite = false;
      final resumed = await h.bootstrap().resumeInitialization();
      expect(resumed, isA<DatasetOpen>());
      expect(DatasetMarker.decode(h.files.marker!)!.lifecycle.name, 'ready');
    });

    test('stop after key, before DB: resume reuses the bound key', () async {
      final h = _Harness()
        ..opener.forcedFailure = EncryptedOpenFailure.ioFailure;
      await h.bootstrap().createDataset();
      final alias = DatasetMarker.decode(h.files.marker!)!.keyAlias;
      final key = h.keys.keys[alias]!.toList();
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().open,
        DatasetUnavailableReason.interruptedInitialization,
      );
      h.opener.forcedFailure = null;
      expect(await h.bootstrap().resumeInitialization(), isA<DatasetOpen>());
      expect(h.keys.keys[alias], key);
      expect(h.opener.fileKey, key);
    });

    test('stop after DB creation, before ready marker: resume opens', () async {
      final h = _Harness()..opener.interruptAfterCreate = true;
      final state = await h.bootstrap().createDataset();
      expect(
        (state as DatasetUnavailable).reason,
        DatasetUnavailableReason.ioFailure,
      );
      h.opener.interruptAfterCreate = false;
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().open,
        DatasetUnavailableReason.interruptedInitialization,
      );
      final key = h.opener.fileKey!.toList();
      expect(await h.bootstrap().resumeInitialization(), isA<DatasetOpen>());
      expect(h.opener.fileKey, key);
    });

    test('ready-marker write failure leaves initializing marker', () async {
      final h = _Harness()..files.interruptOnMarkerWrite = 2;
      final state = await h.bootstrap().createDataset();
      expect(
        (state as DatasetUnavailable).reason,
        DatasetUnavailableReason.ioFailure,
      );
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().open,
        DatasetUnavailableReason.interruptedInitialization,
      );
    });

    test('resume never creates a key over existing DB content', () async {
      final h = _Harness();
      h.files.marker = _markerJson(DatasetLifecycle.initializing);
      h.files.files = DatabaseFiles.present;
      h.opener.fileKey = Uint8List.fromList(List.filled(32, 9));
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().resumeInitialization,
        DatasetUnavailableReason.keyAbsent,
      );
    });
  });

  group('corruption and I/O failure', () {
    for (final (failure, reason) in [
      (
        EncryptedOpenFailure.databaseCorrupt,
        DatasetUnavailableReason.databaseCorrupt,
      ),
      (EncryptedOpenFailure.ioFailure, DatasetUnavailableReason.ioFailure),
      (
        EncryptedOpenFailure.cipherUnavailable,
        DatasetUnavailableReason.cipherUnavailable,
      ),
      (EncryptedOpenFailure.alreadyOpen, DatasetUnavailableReason.alreadyOpen),
    ]) {
      test('${failure.name} with valid key preserves dataset', () async {
        final h = _Harness()..seedReady();
        h.opener.forcedFailure = failure;
        await _expectPreservedUnavailable(h, h.bootstrap().open, reason);
        await _expectPreservedUnavailable(
          h,
          h.bootstrap().createDataset,
          reason,
        );
      });
    }

    test('marker read failure is ioFailure, never empty', () async {
      final h = _Harness()..seedReady();
      h.files.failReads = true;
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().createDataset,
        DatasetUnavailableReason.ioFailure,
      );
    });

    test('file check failure is ioFailure, never empty', () async {
      final h = _Harness()..files.failFileChecks = true;
      await _expectPreservedUnavailable(
        h,
        h.bootstrap().createDataset,
        DatasetUnavailableReason.ioFailure,
      );
      final ready = _Harness()..seedReady();
      ready.files.failFileChecks = true;
      await _expectPreservedUnavailable(
        ready,
        ready.bootstrap().open,
        DatasetUnavailableReason.ioFailure,
      );
    });
  });

  group('single flight and backup exclusion (security review)', () {
    test(
      'a double-tapped createDataset creates one dataset and one key',
      () async {
        final h = _Harness();
        final b = h.bootstrap();
        final states = await Future.wait([
          b.createDataset(),
          b.createDataset(),
        ]);
        expect(states[0], isA<DatasetOpen>());
        expect(states[1], isA<DatasetOpen>());
        expect(
          (states[0] as DatasetOpen).identity,
          (states[1] as DatasetOpen).identity,
        );
        expect(h.keys.keys, hasLength(1));
        expect(h.events.log.where((e) => e == 'key:write'), hasLength(1));
      },
    );

    test(
      'concurrent open and create are serialized, never interleaved',
      () async {
        final h = _Harness();
        final b = h.bootstrap();
        final results = await Future.wait([
          b.open(),
          b.createDataset(),
          b.open(),
        ]);
        expect(results[0], isA<DatasetEmpty>());
        expect(results[1], isA<DatasetOpen>());
        // The second open joined the in-flight one (single flight).
        expect(identical(results[0], results[2]), isTrue);
        expect(await b.open(), same(results[1]));
        expect(h.keys.keys, hasLength(1));
      },
    );

    test(
      'creation is refused while backup exclusion is not confirmed',
      () async {
        final h = _Harness();
        final exclusion = _Exclusion(false);
        final state = await h.bootstrap(exclusion: exclusion).createDataset();
        expect(
          (state as DatasetUnavailable).reason,
          DatasetUnavailableReason.ioFailure,
        );
        expect(exclusion.calls, 1);
        expect(h.events.log, isEmpty, reason: 'no marker, key or database');
        exclusion.excluded = true;
        expect(
          await h.bootstrap(exclusion: exclusion).createDataset(),
          isA<DatasetOpen>(),
        );
      },
    );

    test('resuming initialization also requires backup exclusion', () async {
      final h = _Harness();
      h.files.marker = _markerJson(DatasetLifecycle.initializing);
      final before = h.snapshot();
      final state = await h
          .bootstrap(exclusion: _Exclusion(false))
          .resumeInitialization();
      expect(
        (state as DatasetUnavailable).reason,
        DatasetUnavailableReason.ioFailure,
      );
      expect(h.snapshot(), before);
    });
  });
}
