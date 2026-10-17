// T020 lifecycle, unavailable-recovery and confirmed-deletion scenarios over
// the real ledger tables, real files and the real SQLite3MultipleCiphers
// opener. Shared by the host suite (fake key store,
// test/data/recovery_test.dart) and the device suite (platform secure
// storage, integration_test/dataset_deletion_test.dart). Synthetic data only.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;

import 'deletion_scenarios.dart' show DefineScenario;
import 'interrupting_storage.dart';
import 'posix_mode.dart';

const String lifecycleSyntheticMarker = 'SYNTHETIC-T020-NOTE-5b2d';

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;
Money _baht(int whole) => Money(_thb, minorUnits: whole * 100);

EffectiveDate _on(int m, int d) => EffectiveDate.dateOnly(
  date: CalendarDate(2026, m, d),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

final class _Clock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 4, 1, 9);

  @override
  CalendarDate today() => CalendarDate(2026, 4, 1);

  @override
  String get timeZoneId => 'Asia/Bangkok';
}

final class _Ids implements IdGenerator {
  int _next = 0;

  @override
  String newId() => 'lc${(_next++).toString().padLeft(6, '0')}';
}

/// A test-only step one version above the shipped schema that fails.
final _failingMigration = LedgerMigrationPlan(
  targetVersion: LedgerMigrationPlan.current.targetVersion + 1,
  steps: {
    ...LedgerMigrationPlan.current.steps,
    LedgerMigrationPlan.current.targetVersion + 1: _failStep,
  },
);

Future<void> _failStep(LedgerDatabase db, Migrator m) async {
  await db.customStatement('CREATE TABLE upgrade_probe (id INTEGER) STRICT');
  throw StateError('simulated failure mid-upgrade');
}

void defineLifecycleScenarios({
  required DefineScenario define,
  required KeyStore keyStore,
  required Future<Directory> Function() root,
  required Future<void> Function() cleanUp,
}) {
  late IoDatasetFileSystem files;

  Future<void> setUpScenario() async {
    files = IoDatasetFileSystem(Directory(p.join((await root()).path, 'lc')));
  }

  StorageLifecycle lifecycle({
    DatasetFileSystem? deletionFiles,
    KeyStore? deletionKeys,
    LedgerMigrationPlan plan = LedgerMigrationPlan.current,
    FaultInjector? faults,
  }) => StorageLifecycle(
    bootstrap: DatasetBootstrap(files: files, keyStore: keyStore),
    deletion: DatasetDeletion(
      files: deletionFiles ?? files,
      keyStore: deletionKeys ?? keyStore,
    ),
    clock: _Clock(),
    plan: plan,
    faultInjector: faults,
  );

  LedgerService serviceOf(StorageLifecycle lc) =>
      LedgerService(store: lc, clock: _Clock(), ids: _Ids());

  Future<CommandResult> send(
    LedgerService s,
    String id,
    CommandPayload p,
  ) async {
    LedgerRevision expected;
    try {
      expected = await s.currentRevision();
    } on LedgerStoreUnavailable {
      expected = LedgerRevision.initial;
    }
    return s.submit(
      LedgerCommand(id: CommandId(id), expectedRevision: expected, payload: p),
    );
  }

  EntryPayload lunch(int whole, {int day = 5}) => EntryPayload(
    type: RoutineEntryType.expense,
    accountId: const AccountId('cash'),
    amount: _baht(whole),
    effectiveDate: _on(3, day),
    note: lifecycleSyntheticMarker,
  );

  /// Creates a dataset with one account, an opening, one entry and one
  /// saved draft, then backgrounds (closes) it.
  Future<(DatasetIdentity, String)> createSeeded() async {
    final lc = lifecycle();
    final created = await lc.createDataset();
    expect(created.phase, StoragePhase.open, reason: '$created');
    final service = serviceOf(lc);
    expect(
      await send(
        service,
        'acc',
        const CreateAccountPayload(
          accountId: AccountId('cash'),
          name: 'Synthetic cash',
          typeCode: 'cash',
          currencyCode: 'THB',
        ),
      ),
      isA<Committed>(),
    );
    expect(
      await send(
        service,
        'open',
        OpeningPayload(
          accountId: const AccountId('cash'),
          amount: _baht(40000),
          effectiveDate: _on(3, 1),
        ),
      ),
      isA<Committed>(),
    );
    expect(await send(service, 'lunch', lunch(200)), isA<Committed>());
    final draft = service.newEntryDraft(
      RoutineEntryType.expense,
      recentAccount: const AccountId('cash'),
    );
    expect(await service.saveDraft(draft), DraftSaveResult.saved);
    await lc.background();
    return (created.identity!, draft.id);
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

  String alias(DatasetIdentity id) =>
      datasetKeyAlias(id.datasetId, id.generation);

  Future<void> expectRemoved(DatasetIdentity identity) async {
    expect(await files.datasetEntries(), isEmpty);
    expect(await files.readMarker(), isA<MarkerMissing>());
    expect(await files.databaseFiles(), DatabaseFiles.none);
    expect(await keyStore.read(alias(identity)), isA<KeyAbsent>());
    final aliases = await keyStore.listDatasetAliases();
    expect((aliases as KeyAliases).aliases, isNot(contains(alias(identity))));
  }

  /// Asserts the lifecycle is unavailable, the service refuses everything,
  /// no empty dataset or zero total appears and files are byte-identical.
  Future<void> expectUnavailablePreserved(
    StorageLifecycle lc,
    Map<String, List<int>> before, {
    DatasetUnavailableReason? reason,
    LedgerOpenOutcome? schema,
  }) async {
    expect(lc.status.phase, StoragePhase.unavailable, reason: '${lc.status}');
    if (reason != null) expect(lc.status.reason, reason);
    if (schema != null) expect(lc.status.schema, schema);
    expect(lc.session, isNull);
    final service = serviceOf(lc);
    expect(
      await service.submit(
        LedgerCommand(
          id: const CommandId('refused'),
          expectedRevision: LedgerRevision.initial,
          payload: lunch(1),
        ),
      ),
      isA<StorageUnavailable>(),
    );
    await expectLater(
      service.watchOverview(
        OverviewQuery(asOf: CalendarDate(2026, 3, 31), reportingCurrency: _thb),
      ),
      emitsError(isA<LedgerStoreUnavailable>()),
    );
    expect(await snapshot(), before);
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

  scenario('lifecycle: background settles the in-flight write, refuses new '
      'ones and reopens with data and drafts intact', () async {
    final (identity, draftId) = await createSeeded();
    final hold = Completer<void>();
    final reached = Completer<void>();
    final lc = lifecycle(
      faults: (point, id) async {
        if (point == FaultPoint.beforeReceipt && id.value == 'dinner') {
          reached.complete();
          await hold.future;
        }
      },
    );
    expect((await lc.start()).phase, StoragePhase.open);
    final service = serviceOf(lc);
    final inFlight = send(service, 'dinner', lunch(300, day: 6));
    await reached.future;
    final backgrounding = lc.background();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(lc.session, isNull, reason: 'new submissions are refused at once');
    expect(await send(service, 'late', lunch(1)), isA<StorageUnavailable>());
    hold.complete();
    expect(await inFlight, isA<Committed>(), reason: 'settled, not torn');
    await backgrounding;
    expect(lc.status.phase, StoragePhase.locked);

    expect((await lc.foreground()).phase, StoragePhase.open);
    final s = await lc.session!.repository.readSnapshot(
      today: CalendarDate(2026, 4, 1),
      recordedAtUtc: DateTime.utc(2026, 4, 1),
    );
    expect(s.context.tipOf(const OperationId('dinner')), isNotNull);
    expect(s.context.tipOf(const OperationId('late')), isNull);
    expect(await service.loadDraft(draftId), isNotNull);
    expect(lc.status.identity, identity);
    await lc.background();
  });

  scenario('lifecycle: cached views are dropped on background', () async {
    await createSeeded();
    final lc = lifecycle();
    await lc.start();
    final service = serviceOf(lc);
    final query = OverviewQuery(
      asOf: CalendarDate(2026, 3, 31),
      reportingCurrency: _thb,
    );
    final first = await service.watchOverview(query).first;
    expect(first.view.aggregate.recordedWealth['THB'], _baht(40000 - 200));
    final runner = lc.session!.overview(query);
    await lc.background();
    expect(runner.latest, isNull);
    await expectLater(
      service.watchOverview(query),
      emitsError(isA<LedgerStoreUnavailable>()),
    );
  });

  scenario('lifecycle: absent, wrong or corrupt key data and a corrupt '
      'database stay unavailable; files are preserved', () async {
    final (identity, _) = await createSeeded();
    final key = await keyStore.read(alias(identity)) as KeyPresent;
    final original = Uint8List.fromList(key.key);
    final before = await snapshot();

    expect(await keyStore.delete(alias(identity)), KeyDeleteResult.deleted);
    var lc = lifecycle();
    await lc.start();
    await expectUnavailablePreserved(
      lc,
      before,
      reason: DatasetUnavailableReason.keyAbsent,
    );

    final wrong = Uint8List.fromList(original.map((b) => b ^ 0x5a).toList());
    expect(
      await keyStore.write(alias(identity), wrong),
      KeyWriteResult.written,
    );
    lc = lifecycle();
    await lc.start();
    await expectUnavailablePreserved(
      lc,
      before,
      reason: DatasetUnavailableReason.decryptionFailed,
    );

    expect(
      await keyStore.write(alias(identity), original),
      KeyWriteResult.written,
    );
    final dbFile = File(files.databasePath);
    final bytes = await dbFile.readAsBytes();
    expect(bytes.length, greaterThan(4096 * 4));
    final corrupted = Uint8List.fromList(bytes);
    for (var i = 4096 * 3 + 100; i < 4096 * 3 + 400; i++) {
      corrupted[i] ^= 0xff;
    }
    await dbFile.writeAsBytes(corrupted, flush: true);
    final corruptSnapshot = await snapshot();
    lc = lifecycle();
    await lc.start();
    await expectUnavailablePreserved(
      lc,
      corruptSnapshot,
      reason: DatasetUnavailableReason.databaseCorrupt,
    );
    await dbFile.writeAsBytes(bytes, flush: true);
    lc = lifecycle();
    expect((await lc.start()).phase, StoragePhase.open);
    await lc.background();
  });

  scenario('lifecycle: an I/O failure is unavailable and recovers', () async {
    await createSeeded();
    final before = await snapshot();
    expect(setPosixMode(files.databasePath, octal('000')), 0);
    try {
      final lc = lifecycle();
      await lc.start();
      expect(lc.status.phase, StoragePhase.unavailable);
      expect(lc.status.reason, DatasetUnavailableReason.ioFailure);
      expect(lc.session, isNull);
    } finally {
      setPosixMode(files.databasePath, octal('600'));
    }
    expect(await snapshot(), before);
    final lc = lifecycle();
    expect((await lc.start()).phase, StoragePhase.open);
    await lc.background();
  });

  scenario('lifecycle: a failed migration stays unavailable and keeps the '
      'old schema', () async {
    await createSeeded();
    final before = await snapshot();
    final lc = lifecycle(plan: _failingMigration);
    await lc.start();
    await expectUnavailablePreserved(
      lc,
      before,
      schema: LedgerOpenOutcome.migrationFailed,
    );
    final reopened = lifecycle();
    expect((await reopened.start()).phase, StoragePhase.open);
    await reopened.background();
  });

  scenario('lifecycle: confirmed deletion removes tables, drafts, sidecars, '
      'temp files and the key', () async {
    final (identity, _) = await createSeeded();
    for (final name in [
      'ledger.db-journal',
      'ledger.db-wal',
      'ledger.db-shm',
      'ledger.db-mj0a1b2c3d',
    ]) {
      await File(p.join(files.directoryPath, name))
          .writeAsString('$lifecycleSyntheticMarker-$name');
    }
    final lc = lifecycle();
    expect(
      await lc.deleteDataset(DeletionConfirmation(identity)),
      DeletionOutcome.complete,
    );
    await expectRemoved(identity);
    expect(lc.status.phase, StoragePhase.empty);
    expect(lc.session, isNull);
    final fresh = lifecycle();
    expect((await fresh.start()).phase, StoragePhase.empty);
  });

  scenario('lifecycle: deleting an open dataset quiesces it first', () async {
    final (identity, _) = await createSeeded();
    final lc = lifecycle();
    await lc.start();
    final service = serviceOf(lc);
    expect(await send(service, 'more', lunch(5, day: 7)), isA<Committed>());
    expect(
      await lc.deleteDataset(DeletionConfirmation(identity)),
      DeletionOutcome.complete,
    );
    await expectRemoved(identity);
    expect(await send(service, 'after', lunch(1)), isA<StorageUnavailable>());
  });

  scenario('lifecycle: an unavailable dataset is reset without decrypting; '
      'a stale token then fails closed', () async {
    final (identity, _) = await createSeeded();
    final key = await keyStore.read(alias(identity)) as KeyPresent;
    await keyStore.write(
      alias(identity),
      Uint8List.fromList(key.key.map((b) => b ^ 0x11).toList()),
    );
    final lc = lifecycle();
    await lc.start();
    expect(lc.status.reason, DatasetUnavailableReason.decryptionFailed);
    final inspection = await lc.inspect();
    final token = inspection.token!;
    expect(
      await lc.resetUnavailable(token, DeletionConfirmation(identity)),
      DeletionOutcome.complete,
    );
    await expectRemoved(identity);
    expect(lc.status.phase, StoragePhase.empty);

    // A replacement is a separate explicit action.
    final created = await lc.createDataset();
    expect(created.phase, StoragePhase.open);
    expect(created.identity, isNot(identity));
    await lc.background();
    final before = await snapshot();
    expect(
      await lifecycle().resetUnavailable(token, DeletionConfirmation(identity)),
      DeletionOutcome.recoveryConflict,
    );
    expect(await snapshot(), before);
    final reopened = lifecycle();
    expect((await reopened.start()).phase, StoragePhase.open);
    await reopened.background();
  });

  scenario(
    'lifecycle: an interrupted deletion resumes before any open',
    () async {
      final (identity, _) = await createSeeded();
      final counter = DestructiveStepCounter()..interruptAt = 3;
      final interrupted = lifecycle(
        deletionFiles: InterruptingDatasetFileSystem(files, counter),
        deletionKeys: InterruptingKeyStore(keyStore, counter),
      );
      expect(
        await interrupted.deleteDataset(DeletionConfirmation(identity)),
        DeletionOutcome.deletionPending,
      );
      final lc = lifecycle();
      expect((await lc.start()).phase, StoragePhase.deletionPending);
      expect(lc.session, isNull);
      expect((await lc.createDataset()).phase, StoragePhase.deletionPending);
      final inspection = await lc.inspect();
      expect(inspection.state, DatasetInspectionState.deletionPending);
      expect(
        await lc.resetUnavailable(
          inspection.token!,
          DeletionConfirmation(identity),
        ),
        DeletionOutcome.complete,
      );
      await expectRemoved(identity);
    },
  );

  scenario(
    'lifecycle: orphan keys are reset only by explicit confirmation',
    () async {
      final (identity, _) = await createSeeded();
      await files.directory.delete(recursive: true);
      final lc = lifecycle();
      await lc.start();
      expect(lc.status.reason, DatasetUnavailableReason.orphanKey);
      expect(
        (await lc.createDataset()).reason,
        DatasetUnavailableReason.orphanKey,
      );
      final inspection = await lc.inspect();
      final keys = inspection.orphanKeys!;
      expect(
        await lc.resetOrphanKeys(keys, OrphanKeyConfirmation(keys)),
        DeletionOutcome.complete,
      );
      expect(await keyStore.read(alias(identity)), isA<KeyAbsent>());
      expect(lc.status.phase, StoragePhase.empty);
    },
  );

  // Phase 3 review: a refused deletion must not strand an open session.
  scenario(
    'lifecycle: a refused deletion keeps the open dataset usable',
    () async {
      final (identity, _) = await createSeeded();
      final lc = lifecycle();
      expect((await lc.start()).phase, StoragePhase.open);
      final other = DatasetIdentity(
        identity.datasetId.split('').reversed.join(),
        identity.generation,
      );
      expect(
        await lc.deleteDataset(DeletionConfirmation(other)),
        DeletionOutcome.recoveryConflict,
      );
      expect(lc.status.phase, StoragePhase.open);
      expect(lc.session, isNotNull);
      expect((await lc.start()).phase, StoragePhase.open);
      final service = serviceOf(lc);
      expect(await send(service, 'kept', lunch(3, day: 8)), isA<Committed>());
      await lc.background();
      expect((await lc.foreground()).phase, StoragePhase.open);
      await lc.background();
    },
  );

  // Phase 3 review: corruption found after open must reach the lifecycle.
  scenario('lifecycle: corruption found after open makes the dataset '
      'unavailable, with sanitized results', () async {
    await createSeeded();
    final lc = lifecycle();
    await lc.start();
    final service = serviceOf(lc);
    // Simulate on-disk tampering the schema would normally refuse.
    await lc.session!.repository.exclusive((db) async {
      await db.customStatement('DROP TRIGGER operation_revisions_no_update');
      await db.customStatement(
        "UPDATE operation_revisions SET display_key = 'x' "
        "WHERE operation_id = 'lunch'",
      );
    });
    final history = await service.queryHistory(HistoryFilter());
    expect(history, isA<HistoryUnavailable>());
    expect(await send(service, 'after', lunch(1)), isA<StorageUnavailable>());
    for (
      var i = 0;
      i < 200 && lc.status.phase != StoragePhase.unavailable;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(lc.status.phase, StoragePhase.unavailable, reason: '${lc.status}');
    expect(lc.status.reason, DatasetUnavailableReason.databaseCorrupt);
    expect(lc.session, isNull);
    // Reopening never repairs or replaces it: still unavailable.
    final reopened = lifecycle();
    expect((await reopened.start()).phase, StoragePhase.unavailable);
  });

  // Phase 3 re-review: a fatal failure stays reported until an explicit
  // retry; foregrounding alone does not reopen and report open.
  scenario(
    'lifecycle: a fatal read failure sticks until an explicit retry',
    () async {
      await createSeeded();
      final lc = lifecycle();
      await lc.start();
      final service = serviceOf(lc);
      // Tampering detectable only on read: the schema checks still pass.
      await lc.session!.repository.exclusive((db) async {
        await db.customStatement('DROP TRIGGER operation_revisions_no_update');
        await db.customStatement(
          "UPDATE operation_revisions SET display_key = 'x' "
          "WHERE operation_id = 'lunch'",
        );
        await db.customStatement(
          ledgerSchemaTriggers['operation_revisions_no_update']!,
        );
      });
      expect(await send(service, 'after', lunch(1)), isA<StorageUnavailable>());
      for (
        var i = 0;
        i < 200 && lc.status.phase != StoragePhase.unavailable;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(lc.status.reason, DatasetUnavailableReason.databaseCorrupt);
      await lc.background();
      final again = await lc.foreground();
      expect(again.phase, StoragePhase.unavailable, reason: '$again');
      expect(again.reason, DatasetUnavailableReason.databaseCorrupt);
      expect(lc.session, isNull);
      expect(
        (await lc.start()).reason,
        DatasetUnavailableReason.databaseCorrupt,
      );
      // The explicit user retry reopens (the schema checks pass).
      expect((await lc.retryAfterFailure()).phase, StoragePhase.open);
      await lc.background();
    },
  );

  // Final review: an interrupted deletion after a fatal failure reports
  // deletionPending, not the old failure.
  scenario('lifecycle: an interrupted deletion after a fatal failure reports '
      'deletionPending', () async {
    final (identity, _) = await createSeeded();
    final counter = DestructiveStepCounter()..interruptAt = 3;
    final lc = lifecycle(
      deletionFiles: InterruptingDatasetFileSystem(files, counter),
      deletionKeys: InterruptingKeyStore(keyStore, counter),
    );
    await lc.start();
    final service = serviceOf(lc);
    await lc.session!.repository.exclusive((db) async {
      await db.customStatement('DROP TRIGGER operation_revisions_no_update');
      await db.customStatement(
        "UPDATE operation_revisions SET display_key = 'x' "
        "WHERE operation_id = 'lunch'",
      );
      await db.customStatement(
        ledgerSchemaTriggers['operation_revisions_no_update']!,
      );
    });
    expect(await send(service, 'after', lunch(1)), isA<StorageUnavailable>());
    for (
      var i = 0;
      i < 200 && lc.status.phase != StoragePhase.unavailable;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(lc.status.reason, DatasetUnavailableReason.databaseCorrupt);
    expect(
      await lc.deleteDataset(DeletionConfirmation(identity)),
      DeletionOutcome.deletionPending,
    );
    expect(lc.status.phase, StoragePhase.deletionPending);
    expect((await lc.start()).phase, StoragePhase.deletionPending);
    expect((await lc.foreground()).phase, StoragePhase.deletionPending);
  });

  scenario('lifecycle: plaintext is absent from the dataset files', () async {
    await createSeeded();
    final needle = lifecycleSyntheticMarker.codeUnits;
    for (final entry in (await snapshot()).entries) {
      expect(_contains(entry.value, needle), isFalse, reason: entry.key);
    }
  });
}

bool _contains(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}
