// T015 (005): bootstrap marker format 2 and the resumable, journalled
// restore swap over real SQLite3MultipleCiphers files on the host (fake key
// store). Termination is injected after S0–S5 and after every rename,
// including sidecars, and again inside the resume; every relaunch ends with
// exactly the old dataset or exactly the restored one, never empty or
// mixed, with no orphan key or staging. Device force-stop runs are deferred
// (T018). Synthetic data only.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/data/restore_swap.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;

import '../support/recovery_harness.dart';
import '../support/storage_fakes.dart';

const _id = '0123456789abcdef0123456789abcdef';
const _newId = 'fedcba9876543210fedcba9876543210';
const _restoreId = '00112233445566778899aabbccddeeff';

DatasetMarker _marker({
  DatasetLifecycle lifecycle = DatasetLifecycle.ready,
  RestoreJournal? restore,
  CleanupJournal? cleanup,
}) => DatasetMarker(
  datasetId: _id,
  generation: 1,
  lifecycle: lifecycle,
  restore: restore,
  cleanup: cleanup,
);

const _journal = RestoreJournal(
  restoreId: _restoreId,
  newDatasetId: _newId,
  phase: RestorePhase.prepared,
);

/// Kind of resume action a relaunch took, from the step names it reported.
String _resumeKind(List<String> steps) {
  if (steps.any((s) => s.startsWith('rollback:move'))) return 'rollbackMove';
  if (steps.any((s) => s.startsWith('rollback:'))) return 'rollback';
  if (steps.contains('s4')) return 'forward';
  if (steps.any((s) => s.startsWith('s5:'))) return 'cleanup';
  return 'none';
}

void main() {
  group('marker format 2', () {
    test('format 1 reads as format 2 without a journal and is written as '
        'format 1 while no journal is pending', () {
      const legacy =
          '{"format":1,"datasetId":"$_id","generation":1,'
          '"keyAlias":"izakat.dataset.key.$_id.g1","state":"ready"}';
      final marker = DatasetMarker.decode(legacy)!;
      expect(marker.restore, isNull);
      expect(marker.cleanup, isNull);
      expect(marker.encode(), legacy);
    });

    test('restore and cleanup journals round-trip as format 2', () {
      for (final marker in [
        _marker(restore: _journal),
        _marker(restore: _journal.withPhase(RestorePhase.swapping)),
        _marker(
          cleanup: const CleanupJournal(
            retiredKeyAlias: 'izakat.dataset.key.$_newId.g4',
            restoreId: _restoreId,
          ),
        ),
        _marker(lifecycle: DatasetLifecycle.deletionPending, restore: _journal),
      ]) {
        final text = marker.encode();
        expect(text, contains('"format":2'));
        final decoded = DatasetMarker.decode(text)!;
        expect(decoded.encode(), text);
        expect(decoded.journalKeyAlias, isNotNull);
        expect(text, isNot(contains(RegExp('[0-9a-f]{64}'))));
      }
      expect(
        _marker(restore: _journal).journalKeyAlias,
        'izakat.dataset.key.$_newId.g1',
      );
    });

    test('restore and cleanup together are refused', () {
      expect(
        () => _marker(
          restore: _journal,
          cleanup: const CleanupJournal(
            retiredKeyAlias: 'izakat.dataset.key.$_newId.g1',
            restoreId: _restoreId,
          ),
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    final restoreJson =
        '"restore":{"restoreId":"$_restoreId","newDatasetId":"$_newId",'
        '"newGeneration":1,"newKeyAlias":"izakat.dataset.key.$_newId.g1",'
        '"phase":"prepared"}';
    final cleanupJson =
        '"cleanup":{"retiredKeyAlias":"izakat.dataset.key.$_newId.g1",'
        '"restoreId":"$_restoreId"}';
    String m2(String extra, {String state = 'ready', String format = '2'}) =>
        '{"format":$format,"datasetId":"$_id","generation":1,'
        '"keyAlias":"izakat.dataset.key.$_id.g1","state":"$state",$extra}';

    final invalid = <String, String>{
      'format 2 without a journal':
          '{"format":2,"datasetId":"$_id","generation":1,'
          '"keyAlias":"izakat.dataset.key.$_id.g1","state":"ready"}',
      'format 1 with a journal': m2(restoreJson, format: '1'),
      'newer format 3': m2(restoreJson, format: '3'),
      'restore and cleanup': m2('$restoreJson,$cleanupJson'),
      'journal while initializing': m2(restoreJson, state: 'initializing'),
      'restore traversal ID': m2(
        restoreJson.replaceFirst(_restoreId, '../../../../etc/passwd'),
      ),
      'restore ID uppercase': m2(
        restoreJson.replaceFirst(_restoreId, _restoreId.toUpperCase()),
      ),
      'new dataset equals current': m2(restoreJson.replaceAll(_newId, _id)),
      'new generation 2': m2(
        restoreJson
            .replaceFirst('"newGeneration":1', '"newGeneration":2')
            .replaceFirst('.g1"', '.g2"'),
      ),
      'foreign new key alias': m2(
        restoreJson.replaceFirst('izakat.dataset.key.', 'other.app.key.'),
      ),
      'mismatched new key alias': m2(
        restoreJson.replaceFirst('$_newId.g1', '$_restoreId.g1'),
      ),
      'unknown phase': m2(restoreJson.replaceFirst('prepared', 'done')),
      'extra restore field': m2(
        restoreJson.replaceFirst('{"restoreId"', '{"path":"x","restoreId"'),
      ),
      'foreign retired alias': m2(
        cleanupJson.replaceFirst('izakat.dataset.key.', 'other.app.key.'),
      ),
      'traversal retired alias': m2(
        cleanupJson.replaceFirst('$_newId.g1', '../../keys.g1'),
      ),
      'retired alias is the current alias': m2(
        cleanupJson.replaceFirst(_newId, _id),
      ),
      'extra cleanup field': m2(
        cleanupJson.replaceFirst(
          '{"retiredKeyAlias"',
          '{"x":1,"retiredKeyAlias"',
        ),
      ),
    };
    invalid.forEach((name, text) {
      test('$name is refused', () {
        expect(DatasetMarker.decode(text), isNull, reason: text);
      });
    });

    test('the well-formed fixtures above decode', () {
      expect(DatasetMarker.decode(m2(restoreJson)), isNotNull);
      expect(DatasetMarker.decode(m2(cleanupJson)), isNotNull);
      expect(
        DatasetMarker.decode(m2(cleanupJson, state: 'deletionPending')),
        isNotNull,
      );
    });
  });

  group('resumable swap over real files', () {
    late RecoveryHarness seeded;
    late String backupName;
    late Map<String, List<String>> oldDump;
    late String oldHash;
    late List<String> forwardSteps;

    /// Runs one restore on a clone. [kill] throws at that forward step;
    /// every run creates an empty journal sidecar after S1 so the sidecar
    /// renames are exercised.
    Future<(RecoveryHarness, Object?)> runRestore({
      String? kill,
      List<String>? record,
    }) async {
      final h = await seeded.clone();
      h.launch(
        swapStep: (step) async {
          record?.add(step);
          if (step == 's1') {
            File('${h.files.databasePath}-journal').writeAsBytesSync(const []);
          }
          if (step == kill) throw const SimulatedInterruption();
        },
      );
      expect((await h.lifecycle.start()).phase, StoragePhase.open);
      final service = h.restoreService();
      final key = restoreKey();
      Object? error;
      try {
        final staged = await service.stageFromOutbox(backupName, key);
        final ok = (staged as StageOk).staged;
        final result = await service.replace(ok, key, ReplaceConfirmation(ok));
        expect(result, isA<RestoreCompleted>(), reason: '$result');
      } on SimulatedInterruption catch (e) {
        error = e;
      } finally {
        key.dispose();
      }
      // The process is gone: release its handles without any disk write.
      await h.lifecycle.background();
      return (h, error);
    }

    /// Asserts the relaunched installation holds exactly one complete
    /// dataset, with no orphan key, staging or journal.
    Future<bool> expectSettled(RecoveryHarness h) async {
      final marker = (await h.marker())!;
      expect(marker.restore, isNull);
      expect(marker.cleanup, isNull);
      expect(marker.lifecycle, DatasetLifecycle.ready);
      expect(h.keyStore.keys.keys.toSet(), {marker.keyAlias});
      expect(h.listUnder('staging'), isEmpty);
      expect(h.listUnder('outbox'), [backupName]);
      final restored = marker.datasetId != seededId;
      if (restored) {
        expect(marker.generation, 1);
        final dump = await h.dumpLive();
        expect(_withoutIdentity(dump), _withoutIdentity(oldDump));
        expect(dump['dataset_meta'], isNot(oldDump['dataset_meta']));
      } else {
        expect(await h.dumpLive(), oldDump);
        expect(h.liveHash(), oldHash);
      }
      return restored;
    }

    setUpAll(() async {
      seeded = await RecoveryHarness.create();
      await seeded.seed();
      final key = newPassphraseKey();
      final backup = await seeded.backupService().createBackup(key);
      key.dispose();
      expect(backup.outcome, BackupOutcome.verified);
      backupName = backup.name!;
      oldDump = await seeded.dumpLive();
      await seeded.lifecycle.background();
      oldHash = seeded.liveHash();
      seededId = (await seeded.marker())!.datasetId;

      final steps = <String>[];
      final (h, error) = await runRestore(record: steps);
      expect(error, isNull);
      await h.dispose();
      forwardSteps = steps;
    });

    tearDownAll(() => seeded.dispose());

    test('the forward procedure reports every boundary in order', () {
      expect(forwardSteps, [
        's0',
        'prepare:key',
        'prepare:copy',
        'prepare:verify',
        's1',
        'swapping',
        's2:-journal',
        's2:main',
        's3',
        's4',
        's5:key',
        's5:staging',
        's5:marker',
      ]);
    });

    test('an uninterrupted restore replaces the dataset under a new identity '
        'and key', () async {
      final (h, _) = await runRestore();
      addTearDown(h.dispose);
      h.launch();
      expect((await h.lifecycle.start()).phase, StoragePhase.open);
      expect(await expectSettled(h), isTrue);
    });

    test('killed after every boundary, then relaunched: old or new, never '
        'mixed; every resume-table row is reached', () async {
      final kinds = <String>{};
      for (final step in forwardSteps) {
        final (h, error) = await runRestore(kill: step);
        expect(error, isA<SimulatedInterruption>(), reason: step);
        final resumeSteps = <String>[];
        h.launch(swapStep: (s) async => resumeSteps.add(s));
        final status = await h.lifecycle.start();
        expect(status.phase, StoragePhase.open, reason: '$step: $status');
        final restored = await expectSettled(h);
        final index = forwardSteps.indexOf(step);
        expect(
          restored,
          index >= forwardSteps.indexOf('s3'),
          reason: 'killed after $step',
        );
        final kind = _resumeKind(resumeSteps);
        kinds.add(kind);
        expect(kind, switch (step) {
          's0' ||
          'prepare:key' ||
          'prepare:copy' ||
          'prepare:verify' ||
          's1' => 'rollback',
          'swapping' => 'rollback',
          's2:-journal' => 'rollbackMove',
          's2:main' => 'rollbackMove',
          's3' => 'forward',
          's4' || 's5:key' || 's5:staging' => 'cleanup',
          _ => 'none',
        }, reason: 'killed after $step');
        await h.dispose();
      }
      expect(
        kinds,
        containsAll(['rollback', 'rollbackMove', 'forward', 'cleanup']),
      );
    }, timeout: const Timeout(Duration(minutes: 5)));

    test(
      'killed again inside the resume, then relaunched: still settles',
      () async {
        for (final step in ['s1', 's2:main', 's3', 's5:key']) {
          // Learn the resume steps for this kill point.
          final (probe, _) = await runRestore(kill: step);
          final resumeSteps = <String>[];
          probe.launch(swapStep: (s) async => resumeSteps.add(s));
          await probe.lifecycle.start();
          await probe.dispose();
          expect(resumeSteps, isNotEmpty, reason: step);

          for (final resumeKill in resumeSteps) {
            final (h, _) = await runRestore(kill: step);
            h.launch(
              swapStep: (s) async {
                if (s == resumeKill) throw const SimulatedInterruption();
              },
            );
            final interrupted = await h.lifecycle.start();
            expect(interrupted.phase, isNot(StoragePhase.empty));
            await h.lifecycle.background();
            h.launch();
            final status = await h.lifecycle.start();
            expect(
              status.phase,
              StoragePhase.open,
              reason: '$step then $resumeKill: $status',
            );
            await expectSettled(h);
            await h.dispose();
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    group('inconsistent journal facts: unavailable, nothing touched', () {
      Future<void> expectUntouched(
        Future<void> Function(RecoveryHarness h, DatasetMarker old) arrange,
      ) async {
        final h = await seeded.clone();
        addTearDown(h.dispose);
        final old = (await h.marker())!;
        h.keyStore.keys[datasetKeyAlias(_newId, 1)] = generateDatasetKey();
        await arrange(h, old);
        final markerText = (await h.files.readMarker() as MarkerText).text;
        final listing = h.listUnder('.');
        final keys = Map.of(h.keyStore.keys);

        h.launch();
        final status = await h.lifecycle.start();
        expect(status.phase, StoragePhase.unavailable);
        expect(status.reason, DatasetUnavailableReason.markerInvalid);
        expect((await h.files.readMarker() as MarkerText).text, markerText);
        expect(h.listUnder('.'), listing);
        expect(h.keyStore.keys.keys.toSet(), keys.keys.toSet());
      }

      String staging(RecoveryHarness h, String name) {
        final dir = Directory(p.join(h.datasetDir, 'staging', _restoreId))
          ..createSync(recursive: true);
        return p.join(dir.path, name);
      }

      Future<void> journal(
        RecoveryHarness h,
        DatasetMarker old, {
        RestorePhase? phase,
        bool cleanup = false,
      }) => h.files.writeMarker(
        DatasetMarker(
          datasetId: cleanup ? _newId : old.datasetId,
          generation: 1,
          lifecycle: DatasetLifecycle.ready,
          restore: phase == null
              ? null
              : RestoreJournal(
                  restoreId: _restoreId,
                  newDatasetId: _newId,
                  phase: phase,
                ),
          cleanup: cleanup
              ? CleanupJournal(
                  retiredKeyAlias: old.keyAlias,
                  restoreId: _restoreId,
                )
              : null,
        ).encode(),
      );

      test('prepared without the live file', () async {
        await expectUntouched((h, old) async {
          await journal(h, old, phase: RestorePhase.prepared);
          File(h.files.databasePath).renameSync(staging(h, 'elsewhere.db'));
        });
      });

      test('swapping with only previous.db', () async {
        await expectUntouched((h, old) async {
          await journal(h, old, phase: RestorePhase.swapping);
          File(h.files.databasePath).renameSync(staging(h, 'previous.db'));
        });
      });

      test('swapping with live, previous and restored all present', () async {
        await expectUntouched((h, old) async {
          await journal(h, old, phase: RestorePhase.swapping);
          File(h.files.databasePath).copySync(staging(h, 'previous.db'));
          File(h.files.databasePath).copySync(staging(h, 'restored.db'));
        });
      });

      test('swapping, swapped, but the live file does not open with the new '
          'key', () async {
        await expectUntouched((h, old) async {
          await journal(h, old, phase: RestorePhase.swapping);
          File(h.files.databasePath).copySync(staging(h, 'previous.db'));
        });
      });

      test('cleanup without the live file', () async {
        await expectUntouched((h, old) async {
          await journal(h, old, cleanup: true);
          File(h.files.databasePath).renameSync(staging(h, 'previous.db'));
        });
      });

      test('cleanup while restored.db is still staged', () async {
        await expectUntouched((h, old) async {
          await journal(h, old, cleanup: true);
          File(h.files.databasePath).copySync(staging(h, 'restored.db'));
        });
      });
    });

    test('a bootstrap without restore maintenance never guesses', () async {
      final h = await seeded.clone();
      addTearDown(h.dispose);
      final old = (await h.marker())!;
      await h.files.writeMarker(
        DatasetMarker(
          datasetId: old.datasetId,
          generation: 1,
          lifecycle: DatasetLifecycle.ready,
          restore: _journal,
        ).encode(),
      );
      final bootstrap = DatasetBootstrap(
        files: h.files,
        keyStore: h.keyStore,
        backupExclusion: const AlwaysExcluded(),
      );
      final state = await bootstrap.open();
      expect(
        (state as DatasetUnavailable).reason,
        DatasetUnavailableReason.markerInvalid,
      );
    });

    test('RestoreSwap names only fixed paths inside the dataset directory', () {
      final swap = RestoreSwap(files: seeded.files, keyStore: seeded.keyStore);
      for (final path in swap.pathsFor(_restoreId)) {
        expect(p.isWithin(seeded.datasetDir, path), isTrue, reason: path);
      }
      expect(() => swap.pathsFor('../x'), throwsArgumentError);
    });
  });
}

late String seededId;

/// [dump] without the documented restore differences: the identity row and
/// the provenance row each restore appends (schema v3).
Map<String, List<String>> _withoutIdentity(Map<String, List<String>> dump) => {
  for (final entry in dump.entries)
    if (entry.key != 'dataset_meta' && entry.key != 'restore_provenance')
      entry.key: entry.value,
};
