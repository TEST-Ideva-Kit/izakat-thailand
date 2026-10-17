// T016 (005): deletion and lifecycle over the new dataset subdirectories
// (`capture_tmp/`, `outbox/`, `outbox/tmp/`, `staging/`) and the marker
// restore/cleanup journal, on real files with a fake key store. Interruption
// at every destructive boundary resumes and verifies absence; deletion during
// a pending restore removes both identities' files and keys; every new path
// stays inside the excluded `izakat_dataset/` directory. Synthetic data only.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/outbox_store.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/data/restore_swap.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:path/path.dart' as p;

import '../support/interrupting_storage.dart';
import '../support/recovery_harness.dart';
import '../support/storage_fakes.dart';

void main() {
  late RecoveryHarness seeded;
  late String backupName;

  setUpAll(() async {
    seeded = await RecoveryHarness.create();
    await seeded.seed();
    final key = newPassphraseKey();
    final backup = await seeded.backupService().createBackup(key);
    key.dispose();
    expect(backup.outcome, BackupOutcome.verified);
    backupName = backup.name!;
    await seeded.lifecycle.background();
  });

  tearDownAll(() => seeded.dispose());

  /// Adds leftovers in every new subdirectory, nested.
  void addLeftovers(RecoveryHarness h) {
    for (final relative in [
      p.join('capture_tmp', 'synthetic.jpg'),
      p.join('outbox', 'tmp', 'synthetic.csv'),
      p.join('outbox', '0123456789abcdef0123456789abcdef.izkbak.part'),
      p.join('staging', '00112233445566778899aabbccddeeff', 'payload.db'),
      p.join('staging', '00112233445566778899aabbccddeeff', 'nested', 'x'),
    ]) {
      File(p.join(h.datasetDir, relative))
        ..createSync(recursive: true)
        ..writeAsStringSync('synthetic leftover');
    }
  }

  Future<void> expectNothingRemains(RecoveryHarness h) async {
    expect(await h.files.readMarker(), isA<MarkerMissing>());
    expect(h.listUnder('.'), isEmpty);
    expect(h.keyStore.keys, isEmpty);
  }

  /// A clone whose restore was killed after [step]: the marker carries a
  /// journal and both identities' files and keys exist.
  Future<RecoveryHarness> pendingRestore(String step) async {
    final h = await seeded.clone();
    h.launch(
      swapStep: (s) async {
        if (s == step) throw const SimulatedInterruption();
      },
    );
    expect((await h.lifecycle.start()).phase, StoragePhase.open);
    final service = h.restoreService();
    final key = restoreKey();
    try {
      final staged =
          (await service.stageFromOutbox(backupName, key) as StageOk).staged;
      await expectLater(
        service.replace(staged, key, ReplaceConfirmation(staged)),
        throwsA(isA<SimulatedInterruption>()),
      );
    } finally {
      key.dispose();
    }
    await h.lifecycle.background();
    expect(h.keyStore.keys, hasLength(2));
    return h;
  }

  test('deletion removes every subdirectory recursively, the key and the '
      'marker', () async {
    final h = await seeded.clone();
    addTearDown(h.dispose);
    addLeftovers(h);
    h.launch();
    expect((await h.lifecycle.start()).phase, StoragePhase.open);
    final identity = h.lifecycle.status.identity!;
    expect(
      await h.lifecycle.deleteDataset(DeletionConfirmation(identity)),
      DeletionOutcome.complete,
    );
    await expectNothingRemains(h);
    expect(h.lifecycle.status.phase, StoragePhase.empty);
  });

  test('interrupted at every destructive boundary, deletion resumes and '
      'verifies absence', () async {
    for (var at = 1; ; at++) {
      final h = await seeded.clone();
      addLeftovers(h);
      final counter = DestructiveStepCounter()..interruptAt = at;
      final deletion = DatasetDeletion(
        files: InterruptingDatasetFileSystem(h.files, counter),
        keyStore: InterruptingKeyStore(h.keyStore, counter),
      );
      final token = (await deletion.inspect()).token!;
      final confirm = DeletionConfirmation(token.identity);
      DeletionOutcome? outcome;
      try {
        outcome = await deletion.resetUnavailableDataset(token, confirm);
      } on SimulatedInterruption {
        outcome = null;
      }
      if (counter.count < at) {
        // Every boundary passed without reaching the interruption.
        expect(outcome, DeletionOutcome.complete);
        await expectNothingRemains(h);
        await h.dispose();
        expect(at, greaterThan(5), reason: 'every boundary was exercised');
        break;
      }
      expect(outcome, isNot(DeletionOutcome.complete));
      // Relaunch: resume with a fresh inspection.
      final again = DatasetDeletion(files: h.files, keyStore: h.keyStore);
      final inspection = await again.inspect();
      if (inspection.state == DatasetInspectionState.empty) {
        await expectNothingRemains(h);
      } else {
        // Interrupted before the pending marker reached disk: identified.
        expect(
          inspection.state,
          isNot(DatasetInspectionState.identityConflict),
        );
        expect(
          await again.resetUnavailableDataset(
            inspection.token!,
            DeletionConfirmation(inspection.token!.identity),
          ),
          DeletionOutcome.complete,
          reason: 'interrupted at $at',
        );
        await expectNothingRemains(h);
      }
      await h.dispose();
    }
  });

  for (final step in ['prepare:copy', 's2:main', 's3', 's4']) {
    test('deletion during a pending restore (killed after $step) removes '
        'both identities\' files and keys', () async {
      final h = await pendingRestore(step);
      addTearDown(h.dispose);
      final marker = (await h.marker())!;
      expect(marker.journalKeyAlias, isNotNull);
      final deletion = DatasetDeletion(files: h.files, keyStore: h.keyStore);
      final inspection = await deletion.inspect();
      expect(inspection.state, DatasetInspectionState.identified);
      expect(
        await deletion.deleteLocalDataset(
          DeletionConfirmation(inspection.token!.identity),
        ),
        DeletionOutcome.complete,
      );
      await expectNothingRemains(h);
    });
  }

  test('deletion during a pending restore resumes after interruption at '
      'every boundary', () async {
    for (var at = 1; ; at++) {
      final h = await pendingRestore('s2:main');
      final counter = DestructiveStepCounter()..interruptAt = at;
      final deletion = DatasetDeletion(
        files: InterruptingDatasetFileSystem(h.files, counter),
        keyStore: InterruptingKeyStore(h.keyStore, counter),
      );
      final token = (await deletion.inspect()).token!;
      try {
        await deletion.deleteLocalDataset(DeletionConfirmation(token.identity));
      } on SimulatedInterruption {
        // The process stopped at this boundary.
      }
      final interrupted = counter.count >= at;
      final again = DatasetDeletion(files: h.files, keyStore: h.keyStore);
      final inspection = await again.inspect();
      if (inspection.token != null) {
        expect(
          await again.deleteLocalDataset(
            DeletionConfirmation(inspection.token!.identity),
          ),
          DeletionOutcome.complete,
          reason: 'interrupted at $at',
        );
      }
      await expectNothingRemains(h);
      await h.dispose();
      if (!interrupted) {
        expect(at, greaterThan(5), reason: 'every boundary was exercised');
        break;
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('a token issued before a restore journal appeared is refused', () async {
    final h = await seeded.clone();
    addTearDown(h.dispose);
    final deletion = DatasetDeletion(files: h.files, keyStore: h.keyStore);
    final token = (await deletion.inspect()).token!;
    final old = (await h.marker())!;
    await h.files.writeMarker(
      DatasetMarker(
        datasetId: old.datasetId,
        generation: old.generation,
        lifecycle: DatasetLifecycle.ready,
        restore: const RestoreJournal(
          restoreId: '00112233445566778899aabbccddeeff',
          newDatasetId: 'fedcba9876543210fedcba9876543210',
          phase: RestorePhase.prepared,
        ),
      ).encode(),
    );
    expect(
      await deletion.resetUnavailableDataset(
        token,
        DeletionConfirmation(token.identity),
      ),
      DeletionOutcome.recoveryConflict,
    );
    expect(File(h.files.databasePath).existsSync(), isTrue);
  });

  test('the launch sweep removes transient leftovers and keeps verified '
      'backups', () async {
    final h = await seeded.clone();
    addTearDown(h.dispose);
    addLeftovers(h);
    h.launch();
    expect((await h.lifecycle.start()).phase, StoragePhase.open);
    expect(h.listUnder('capture_tmp'), isEmpty);
    expect(h.listUnder('staging'), isEmpty);
    expect(h.listUnder('outbox'), [backupName]);
  });

  test('every new path resolves inside izakat_dataset/, which the Android '
      'and iOS backup exclusions cover', () {
    final dataset = seeded.datasetDir;
    expect(p.basename(dataset), IoDatasetFileSystem.directoryName);
    final outbox = OutboxStore(dataset);
    final paths = [
      outbox.path,
      outbox.tmpPath,
      RestoreStager(
        datasetDirectory: dataset,
        currentSchemaVersion: 1,
      ).stagingRoot,
      for (final name in IoDatasetFileSystem.transientDirectoryNames)
        p.join(dataset, name),
      ...RestoreSwap(
        files: seeded.files,
        keyStore: seeded.keyStore,
      ).pathsFor('00112233445566778899aabbccddeeff'),
    ];
    for (final path in paths) {
      expect(p.isWithin(dataset, path), isTrue, reason: path);
      expect(p.normalize(path), path);
    }
    expect(IoDatasetFileSystem.transientDirectoryNames, [
      'capture_tmp',
      'outbox',
      'staging',
    ]);

    final xml = Directory('android/app/src/main/res/xml');
    final backupRules = File(p.join(xml.path, 'backup_rules.xml'))
        .readAsStringSync();
    final extraction = File(p.join(xml.path, 'data_extraction_rules.xml'))
        .readAsStringSync();
    const rule = '<exclude domain="file" path="izakat_dataset" />';
    expect(backupRules, contains(rule));
    expect(rule.allMatches(extraction).length, 2); // cloud and transfer
    final appDelegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(
      appDelegate,
      contains('datasetDirectoryName = "${IoDatasetFileSystem.directoryName}"'),
    );
  });

  group('backgrounding during a restore', () {
    test('before S0 it cancels; nothing is journalled', () async {
      final h = await seeded.clone();
      addTearDown(h.dispose);
      h.launch();
      expect((await h.lifecycle.start()).phase, StoragePhase.open);
      final service = h.restoreService();
      final key = restoreKey();
      final staged =
          (await service.stageFromOutbox(backupName, key) as StageOk).staged;
      unawaited(h.lifecycle.background());
      final result = await service.replace(
        staged,
        key,
        ReplaceConfirmation(staged),
      );
      key.dispose();
      expect((result as RestoreRefused).reason, RestoreRefusal.cancelled);
      expect((await h.marker())!.restore, isNull);
      expect(h.keyStore.keys, hasLength(1));
      await service.discard(staged);
      expect(h.listUnder('staging'), isEmpty);
    });

    test('after S0 it completes the swap, then locks; foreground opens the '
        'restored dataset', () async {
      final h = await seeded.clone();
      addTearDown(h.dispose);
      h.launch(
        swapStep: (s) async {
          if (s == 'prepare:copy') unawaited(h.lifecycle.background());
        },
      );
      expect((await h.lifecycle.start()).phase, StoragePhase.open);
      final old = (await h.marker())!;
      final service = h.restoreService();
      final key = restoreKey();
      final staged =
          (await service.stageFromOutbox(backupName, key) as StageOk).staged;
      final result = await service.replace(
        staged,
        key,
        ReplaceConfirmation(staged),
      );
      key.dispose();
      expect(result, isA<RestoreCompleted>(), reason: '$result');
      // Let the queued background run.
      await h.lifecycle.background();
      expect(h.lifecycle.status.phase, StoragePhase.locked);
      final status = await h.lifecycle.foreground();
      expect(status.phase, StoragePhase.open);
      expect(status.identity!.datasetId, isNot(old.datasetId));
      expect(h.keyStore.keys, hasLength(1));
    });
  });
}
