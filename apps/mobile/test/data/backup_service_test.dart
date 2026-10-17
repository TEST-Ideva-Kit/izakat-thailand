// T013 (005): encrypted backup writer and service over real
// SQLite3MultipleCiphers files on the host. The snapshot runs under the
// ledger write gate; the container is verified (restore validation V1–V7)
// before it gets its final name; termination after every step leaves the
// live dataset unchanged and only `.part`/staging leftovers that the launch
// sweep removes. Device force-stop runs are deferred (T018). Synthetic data
// only.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/data/outbox_store.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/domain/backup_container.dart';
import 'package:mobile/features/recovery/domain/backup_manifest.dart';
import 'package:mobile/features/recovery/domain/recovery_outcomes.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;

import '../fixtures/ledger_cases.dart';
import '../fixtures/performance_seed.dart';
import '../support/performance_probe.dart' show bulkLoad;
import '../support/recovery_harness.dart';
import '../support/storage_fakes.dart';

final class RecordingHistory implements BackupHistoryLog {
  final List<BackupHistoryEntry> entries = [];

  @override
  Future<void> record(BackupHistoryEntry entry) async => entries.add(entry);
}

/// Steps after which the backup service calls its hook, in order.
const List<String> backupSteps = [
  'snapshot',
  'payload',
  'container',
  'verify',
  'rename',
  'history',
];

void main() {
  late RecoveryHarness seeded;

  setUpAll(() async {
    seeded = await RecoveryHarness.create();
    await seeded.seed();
    await seeded.lifecycle.background();
  });

  tearDownAll(() => seeded.dispose());

  /// A fresh installation with the seeded dataset, open.
  Future<RecoveryHarness> open() async {
    final h = await seeded.clone();
    h.launch();
    expect((await h.lifecycle.start()).phase, StoragePhase.open);
    return h;
  }

  test('writes a verified container at the default kdf_iter; manifest holds '
      'the revision and counts; no marker in its bytes', () async {
    final h = await open();
    addTearDown(h.dispose);
    final dumpBefore = await h.dumpLive();
    final hashBefore = h.liveHash();
    final revision = (await h.service.currentRevision()).value;
    final history = RecordingHistory();
    final stages = <BackupStage>[];

    final key = newPassphraseKey();
    final result = await h
        .backupService(kdfIter: defaultKdfIter, history: history)
        .createBackup(key, onProgress: stages.add);
    expect(result.outcome, BackupOutcome.verified, reason: '$result');
    expect(key.isDisposed, isFalse, reason: 'the caller owns the key');
    key.dispose();
    expect(stages, [
      BackupStage.snapshot,
      BackupStage.container,
      BackupStage.verifying,
      BackupStage.done,
    ]);

    // Only the verified container is in the outbox; the name holds a time.
    expect(result.name, 'izakat-backup-20260401-0900.izkbak');
    expect(h.listUnder('outbox'), [result.name]);
    expect(h.listUnder('staging'), isEmpty);
    final bytes = File(p.join(h.outbox.path, result.name!)).readAsBytesSync();
    final decoded = decodeContainer(bytes);
    expect(decoded, isA<RecoveryOk<DecodedContainer>>());
    final header = (decoded as RecoveryOk<DecodedContainer>).value.header;
    expect(header.kdfIter, defaultKdfIter);
    expect(header.attachmentsPresent, isFalse);
    expect(
      bytes.sublist(backupHeaderLength, backupHeaderLength + 16),
      isNot(utf8.encode('SQLite format 3\u0000')),
    );
    for (final marker in recoveryMarkers) {
      expect(
        containsBytes(bytes, utf8.encode(marker)),
        isFalse,
        reason: marker,
      );
    }

    // The manifest records the snapshot revision and counts.
    final manifest = result.manifest!;
    final marker = (await h.marker())!;
    expect(manifest.ledgerRevision, revision);
    expect(manifest.schemaVersion, LedgerMigrationPlan.current.targetVersion);
    expect(manifest.originDatasetId, marker.datasetId);
    expect(manifest.appVersion, testAppVersion);
    expect(manifest.prototype, isTrue);
    expect(manifest.policyIds, isEmpty);
    expect(manifest.createdAtUtc, DateTime.utc(2026, 4, 1, 9));
    expect(manifestCountTables.keys.toSet(), BackupManifest.recordCountKeys);
    expect(manifest.recordCounts, {
      for (final key in BackupManifest.recordCountKeys)
        if (dumpBefore[manifestCountTables[key]] case final rows?)
          key: rows.length,
    });
    expect(manifest.recordCounts['accounts'], 2);
    expect(manifest.recordCounts['templates'], 1);
    // Schema v2: the 004 tables exist (empty in this ledger-only fixture).
    expect(manifest.recordCounts['assessments'], 0);
    expect(manifest.recordCounts['payments'], 0);

    // Restore validation accepts it with the same manifest.
    final restore = restoreKey();
    final staged = await h.stager().stageFile(
      p.join(h.outbox.path, result.name!),
      restore,
    );
    restore.dispose();
    expect(staged, isA<StageOk>(), reason: '$staged');
    expect((staged as StageOk).staged.manifest.toRows(), manifest.toRows());
    await h.stager().discard(staged.staged);

    // The live dataset was only read.
    expect(h.liveHash(), hashBefore);
    expect(await h.dumpLive(), dumpBefore);

    // History holds codes, numbers and the outbox name only.
    expect(history.entries, hasLength(1));
    final entry = history.entries.single;
    expect(entry.kind, BackupHistoryKind.backup);
    expect(entry.outcome, BackupOutcome.verified);
    expect(entry.containerVersion, backupContainerVersion);
    expect(entry.schemaVersion, LedgerMigrationPlan.current.targetVersion);
    expect(entry.ledgerRevision, revision);
    expect(entry.verifiedAtUtc, isNotNull);
    expect(entry.outboxName, result.name);
    for (final text in ['$entry', '$result']) {
      for (final marker in recoveryMarkers) {
        expect(text, isNot(contains(marker)));
      }
      expect(text, isNot(contains(testPassphrase)));
      expect(text, isNot(contains(h.datasetDir)));
    }
  });

  test('the snapshot is taken under the write gate: a concurrent write '
      'waits and is not in the backup', () async {
    final h = await open();
    addTearDown(h.dispose);
    final revision = await h.service.currentRevision();
    final before = revision.value;
    Future<CommandResult>? write;
    var writeDone = false;

    final key = newPassphraseKey();
    final result = await h
        .backupService(
          onStep: (step) async {
            if (step != 'snapshot') return;
            // A write from the UI, outside the snapshot's transaction.
            write = Zone.root.run<Future<CommandResult>>(
              () => h.service.submit(
                LedgerCommand(
                  id: const CommandId('cmd_concurrent'),
                  expectedRevision: revision,
                  payload: EntryPayload(
                    type: RoutineEntryType.expense,
                    accountId: const AccountId('cash'),
                    amount: baht(7),
                    effectiveDate: on(3, 9),
                  ),
                ),
              ),
            )..whenComplete(() => writeDone = true);
            await Future<void>.delayed(const Duration(milliseconds: 150));
            expect(writeDone, isFalse, reason: 'the write must wait');
          },
        )
        .createBackup(key);
    key.dispose();
    expect(result.outcome, BackupOutcome.verified);
    expect(result.manifest!.ledgerRevision, before);
    expect(await write, isA<Committed>());
    expect((await h.service.currentRevision()).value, before + 1);
  });

  test('retention: at most 3; a 4th needs confirmation and then replaces '
      'the oldest', () async {
    final h = await open();
    addTearDown(h.dispose);
    final service = h.backupService();
    final names = <String>[];
    for (var i = 0; i < maxVerifiedBackups; i++) {
      final key = newPassphraseKey();
      final result = await service.createBackup(key);
      key.dispose();
      expect(result.outcome, BackupOutcome.verified);
      names.add(result.name!);
    }
    expect(names.toSet(), hasLength(3));
    expect([for (final e in await h.outbox.list()) e.name], names);

    final key = newPassphraseKey();
    final refused = await service.createBackup(key);
    expect(refused.outcome, BackupOutcome.retentionLimit);
    expect(h.listUnder('outbox'), [...names]..sort());

    final replaced = await service.createBackup(key, replaceOldest: true);
    key.dispose();
    expect(replaced.outcome, BackupOutcome.verified);
    expect(replaced.removedName, names.first);
    expect(
      [for (final e in await h.outbox.list()) e.name],
      [...names.skip(1), replaced.name],
    );
  });

  // Final review F7.
  test('a failure removing the oldest backup after the new one is verified '
      'still reports verified, with one history row', () async {
    final h = await open();
    addTearDown(h.dispose);
    final names = <String>[];
    for (var i = 0; i < maxVerifiedBackups; i++) {
      final key = newPassphraseKey();
      final result = await h.backupService().createBackup(key);
      key.dispose();
      expect(result.outcome, BackupOutcome.verified);
      names.add(result.name!);
    }
    final history = RecordingHistory();
    final key = newPassphraseKey();
    final result = await h
        .backupService(
          history: history,
          onStep: (step) async {
            if (step != 'history') return;
            // The oldest can no longer be deleted as a file.
            final oldest = h.outbox.fileFor(names.first).path;
            File(oldest).deleteSync();
            Directory(oldest).createSync();
            File(p.join(oldest, 'keep')).writeAsStringSync('x');
          },
        )
        .createBackup(key, replaceOldest: true);
    key.dispose();
    expect(result.outcome, BackupOutcome.verified);
    expect(result.name, isNotNull);
    expect(result.removedName, isNull);
    expect(history.entries.single.outcome, BackupOutcome.verified);
    expect(history.entries.single.outboxName, result.name);
    expect(
      [for (final e in await h.outbox.list()) e.name],
      [...names.skip(1), result.name],
    );
  });

  // Final review F8.
  test('the device key copy is zero-filled when the backup fails before '
      'the snapshot', () async {
    final h = await open();
    addTearDown(h.dispose);
    final keys = _CapturingKeyStore(h.keyStore);
    final service = BackupService(
      store: h.lifecycle,
      files: h.files,
      keyStore: keys,
      clock: h.clock,
      appVersion: testAppVersion,
      kdfIter: fastKdfIter,
    );
    // A disposed passphrase key throws when read, after the device key.
    final key = newPassphraseKey()..dispose();
    final result = await service.createBackup(key);
    expect(result.outcome, isNot(BackupOutcome.verified));
    final deviceKey = keys.handedOut.single;
    expect(deviceKey, isNotEmpty);
    expect(deviceKey.every((b) => b == 0), isTrue);
    expect(h.listUnder('outbox'), isEmpty);
  });

  test('locked or backgrounded: storageUnavailable, nothing written', () async {
    final h = await open();
    addTearDown(h.dispose);
    await h.lifecycle.background();
    final key = newPassphraseKey();
    final result = await h.backupService().createBackup(key);
    key.dispose();
    expect(result.outcome, BackupOutcome.storageUnavailable);
    expect(h.listUnder('outbox'), isEmpty);
  });

  test('backgrounding during a backup cancels it at the next step and '
      'leaves nothing behind', () async {
    final h = await open();
    addTearDown(h.dispose);
    final key = newPassphraseKey();
    final result = await h
        .backupService(
          onStep: (step) async {
            if (step == 'snapshot') unawaited(h.lifecycle.background());
          },
        )
        .createBackup(key);
    key.dispose();
    expect(result.outcome, BackupOutcome.cancelled);
    expect(h.listUnder('outbox'), isEmpty);
    expect(h.listUnder('staging'), isEmpty);
    expect((await h.lifecycle.foreground()).phase, StoragePhase.open);
  });

  for (final step in ['snapshot', 'payload', 'container', 'verify']) {
    test('a user cancel seen after $step (T017) gives cancelled, lists '
        'nothing and keeps the session open', () async {
      final h = await open();
      addTearDown(h.dispose);
      final dumpBefore = await h.dumpLive();
      var cancelled = false;
      final key = newPassphraseKey();
      final result = await h
          .backupService(
            onStep: (s) async {
              if (s == step) cancelled = true;
            },
          )
          .createBackup(key, isCancelled: () => cancelled);
      key.dispose();
      expect(result.outcome, BackupOutcome.cancelled);
      expect(await h.outbox.list(), isEmpty);
      expect(h.listUnder('outbox'), isEmpty);
      expect(h.listUnder('staging'), isEmpty);
      expect(h.lifecycle.status.phase, StoragePhase.open);
      expect(await h.dumpLive(), dumpBefore);
    });
  }

  group('termination after each step', () {
    for (final step in backupSteps) {
      test('killed after $step: live unchanged, no .part listed, the launch '
          'sweep removes leftovers', () async {
        final h = await open();
        addTearDown(h.dispose);
        final dumpBefore = await h.dumpLive();
        final hashBefore = h.liveHash();
        final key = newPassphraseKey();
        await expectLater(
          h
              .backupService(
                onStep: (s) async {
                  if (s == step) throw const SimulatedInterruption();
                },
              )
              .createBackup(key),
          throwsA(isA<SimulatedInterruption>()),
        );
        key.dispose();

        // The process is gone: no cleanup ran. Nothing unverified is listed.
        final listed = [for (final e in await h.outbox.list()) e.name];
        final renamed =
            backupSteps.indexOf(step) >= backupSteps.indexOf('rename');
        expect(listed, renamed ? hasLength(1) : isEmpty);
        expect(listed.where((n) => n.endsWith('.part')), isEmpty);
        if (renamed) {
          final restore = restoreKey();
          final staged = await h.stager().stageFile(
            p.join(h.outbox.path, listed.single),
            restore,
          );
          restore.dispose();
          expect(staged, isA<StageOk>(), reason: '$staged');
          await h.stager().discard((staged as StageOk).staged);
        }

        // Relaunch: the sweep keeps only verified containers.
        await h.lifecycle.background();
        h.launch();
        expect((await h.lifecycle.start()).phase, StoragePhase.open);
        expect(h.listUnder('outbox'), listed);
        expect(h.listUnder('staging'), isEmpty);
        expect(h.liveHash(), hashBefore);
        expect(await h.dumpLive(), dumpBefore);
      });
    }
  });

  test('a storage failure is reported as a code; the live session stays '
      'open', () async {
    final h = await open();
    addTearDown(h.dispose);
    // The outbox cannot be written (read-only directory).
    final outbox = Directory(h.outbox.path)..createSync(recursive: true);
    expect((await Process.run('chmod', ['555', outbox.path])).exitCode, 0);
    addTearDown(() => Process.run('chmod', ['700', outbox.path]));
    final key = newPassphraseKey();
    final history = RecordingHistory();
    final result = await h.backupService(history: history).createBackup(key);
    key.dispose();
    expect(result.outcome, BackupOutcome.ioFailure);
    expect(h.listUnder('outbox'), isEmpty);
    expect(history.entries.single.outcome, BackupOutcome.ioFailure);
    expect(history.entries.single.outboxName, isNull);
    // A failed backup never fails the live dataset.
    expect(h.lifecycle.status.phase, StoragePhase.open);
    expect(h.lifecycle.session!.isOpen, isTrue);
    expect(
      await h.send(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(3),
          effectiveDate: on(3, 4),
        ),
        id: 'cmd_after_failed_backup',
      ),
      isA<Committed>(),
    );
  });

  test('10,000-operation fixture: progress and timing (host)', () async {
    final h = await RecoveryHarness.create();
    addTearDown(h.dispose);
    h.launch();
    expect((await h.lifecycle.createDataset()).phase, StoragePhase.open);
    final seed = buildPerformanceSeed();
    await h.lifecycle.session!.repository.exclusive((db) => bulkLoad(db, seed));
    final stages = <String>[];
    final watch = Stopwatch()..start();
    final key = newPassphraseKey();
    final result = await h
        .backupService(kdfIter: defaultKdfIter)
        .createBackup(
          key,
          onProgress: (s) =>
              stages.add('${s.name}@${watch.elapsedMilliseconds}'),
        );
    key.dispose();
    watch.stop();
    expect(result.outcome, BackupOutcome.verified);
    expect(result.manifest!.recordCounts['operations'], seed.logicalOperations);
    final size = File(p.join(h.outbox.path, result.name!)).lengthSync();
    // ignore: avoid_print
    print(
      'T013 TIMING ${jsonEncode({'operations': seed.logicalOperations, 'containerBytes': size, 'kdfIter': defaultKdfIter, 'totalMs': watch.elapsedMilliseconds, 'stages': stages})}',
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 30)));
  });
}

/// Delegates to [inner] and keeps every key buffer it hands out, so a test
/// can check that the service zero-filled its copy.
final class _CapturingKeyStore implements KeyStore {
  _CapturingKeyStore(this.inner);

  final KeyStore inner;
  final List<Uint8List> handedOut = [];

  @override
  Future<KeyReadResult> read(String alias) async {
    final result = await inner.read(alias);
    if (result is KeyPresent) handedOut.add(result.key);
    return result;
  }

  @override
  Future<KeyWriteResult> write(String alias, Uint8List key) =>
      inner.write(alias, key);

  @override
  Future<KeyAliasListResult> listDatasetAliases() => inner.listDatasetAliases();

  @override
  Future<KeyDeleteResult> delete(String alias) => inner.delete(alias);
}
