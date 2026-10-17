// Real-file harness for the 005 backup and restore suites (T013–T016): an
// app-private dataset directory under a temporary root, the production
// bootstrap, deletion and storage lifecycle over real SQLite3MultipleCiphers
// files, a fake key store and the real LedgerService. A "launch" builds new
// objects over the same persisted files and keys, modelling a new process.
// Synthetic data only.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/crypto/sha256.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/templates.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/outbox_store.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/data/restore_swap.dart';
import 'package:mobile/features/recovery/domain/backup_container.dart';
import 'package:mobile/features/recovery/domain/passphrase_policy.dart';
import 'package:mobile/features/zakat/application/policy_evaluator.dart'
    show knownPolicies;
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../fixtures/ledger_cases.dart';
import 'ledger_harness.dart';
import 'service_harness.dart';
import 'storage_fakes.dart';

/// Markers written into the synthetic dataset; none may appear in a backup
/// container, a staging file or an error.
const String recoveryAccountMarker = 'SYNTHETIC-T013-ACCOUNT-7d2a';
const String recoveryNoteMarker = 'SYNTHETIC-T013-NOTE-4e19';
const String recoveryCategoryMarker = 'SYNTHETIC-T013-CATEGORY-b803';
const String recoveryTemplateMarker = 'SYNTHETIC-T013-TEMPLATE-61c0';
const String recoveryDraftMarker = 'SYNTHETIC-T013-DRAFT-0f5e';
const List<String> recoveryMarkers = [
  recoveryAccountMarker,
  recoveryNoteMarker,
  recoveryCategoryMarker,
  recoveryTemplateMarker,
  recoveryDraftMarker,
  'SYNTHETIC-T013',
];

const String testPassphrase = 'synthetic backup passphrase 1';
const String otherPassphrase = 'synthetic backup passphrase 2';
const String testAppVersion = '1.0.0+1';

/// Backup tests that only exercise procedure boundaries use the smallest
/// accepted iteration count to keep the suites fast. The default
/// (600,000) is asserted separately.
const int fastKdfIter = minKdfIter;

class AlwaysExcluded implements BackupExclusion {
  const AlwaysExcluded();

  @override
  Future<bool> datasetDirectoryExcluded() async => true;
}

PassphraseKey newPassphraseKey([String text = testPassphrase]) =>
    switch (validateNewPassphrase(text, confirmation: text)) {
      PassphraseAccepted(:final key) => key,
      final PassphraseRejected rejected => throw StateError('$rejected'),
    };

PassphraseKey restoreKey([String text = testPassphrase]) =>
    switch (restorePassphraseKey(text)) {
      PassphraseAccepted(:final key) => key,
      final PassphraseRejected rejected => throw StateError('$rejected'),
    };

bool containsBytes(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

/// One app installation: a dataset directory, its key store and the objects
/// of the current "process".
final class RecoveryHarness {
  RecoveryHarness._(this.root, this.keyStore);

  static Future<RecoveryHarness> create() async => RecoveryHarness._(
    await Directory.systemTemp.createTemp('izakat_005_'),
    FakeKeyStore(StorageEvents()),
  );

  final Directory root;
  final FakeKeyStore keyStore;

  late final IoDatasetFileSystem files = IoDatasetFileSystem(
    Directory(p.join(root.path, IoDatasetFileSystem.directoryName)),
  );

  late RestoreSwap swap;
  late DatasetBootstrap bootstrap;
  late DatasetDeletion deletion;
  late StorageLifecycle lifecycle;
  late LedgerService service;
  final FixedClock clock = FixedClock();

  String get datasetDir => files.directoryPath;

  /// Builds the objects of a new process over the same files and keys.
  void launch({
    Future<void> Function(String step)? swapStep,
    LedgerMigrationPlan plan = LedgerMigrationPlan.current,
  }) {
    swap = RestoreSwap(
      files: files,
      keyStore: keyStore,
      plan: plan,
      clock: clock.nowUtc,
      onStep: swapStep,
    );
    bootstrap = DatasetBootstrap(
      files: files,
      keyStore: keyStore,
      backupExclusion: const AlwaysExcluded(),
      maintenance: swap,
    );
    deletion = DatasetDeletion(files: files, keyStore: keyStore);
    lifecycle = StorageLifecycle(
      bootstrap: bootstrap,
      deletion: deletion,
      clock: clock,
      plan: plan,
    );
    // Random IDs: a relaunch must never reuse a command ID.
    service = LedgerService(
      store: lifecycle,
      clock: clock,
      ids: SecureIdGenerator(),
    );
  }

  BackupService backupService({
    int kdfIter = fastKdfIter,
    BackupHistoryLog? history,
    Future<void> Function(String step)? onStep,
  }) => BackupService(
    store: lifecycle,
    files: files,
    keyStore: keyStore,
    clock: clock,
    appVersion: testAppVersion,
    history: history,
    kdfIter: kdfIter,
    onStep: onStep,
  );

  RestoreStager stager({
    int? currentSchemaVersion,
    int minimumSchemaVersion = 1,
    Future<void> Function(String step)? onStep,
  }) => RestoreStager(
    datasetDirectory: datasetDir,
    currentSchemaVersion:
        currentSchemaVersion ?? LedgerMigrationPlan.current.targetVersion,
    minimumSchemaVersion: minimumSchemaVersion,
    // The policies this build implements (004), as restore will be wired.
    knownPolicyIds: knownPolicies.keys.toSet(),
    onStep: onStep,
  );

  RestoreService restoreService({RestoreStager? stager}) => RestoreService(
    host: lifecycle,
    stager: stager ?? this.stager(),
    swap: swap,
    outbox: outbox,
  );

  OutboxStore get outbox => OutboxStore(datasetDir);

  Future<CommandResult> send(CommandPayload payload, {String? id}) async =>
      service.submit(
        LedgerCommand(
          id: CommandId(id ?? service.newId()),
          expectedRevision: await service.currentRevision(),
          payload: payload,
        ),
      );

  Future<void> ok(CommandPayload payload, {String? id}) async {
    final result = await send(payload, id: id);
    expect(result, isA<Committed>(), reason: describeResult(result));
  }

  /// Creates the dataset and a 002 fixture: accounts, an opening, entries,
  /// a category, a template, a draft and a setting, each carrying a marker.
  Future<void> seed({int entries = 24}) async {
    launch();
    expect((await lifecycle.createDataset()).phase, StoragePhase.open);
    await ok(
      const CreateAccountPayload(
        accountId: AccountId('cash'),
        name: '$recoveryAccountMarker cash',
        typeCode: 'cash',
        currencyCode: 'THB',
      ),
    );
    await ok(
      const CreateAccountPayload(
        accountId: AccountId('bank'),
        name: 'Synthetic bank',
        typeCode: 'bank',
        currencyCode: 'THB',
      ),
    );
    await ok(
      OpeningPayload(
        accountId: const AccountId('cash'),
        amount: baht(40000),
        effectiveDate: on(1, 1),
      ),
    );
    for (var i = 0; i < entries; i++) {
      await ok(
        EntryPayload(
          type: i.isEven ? RoutineEntryType.income : RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(100 + i),
          effectiveDate: on(3, 1 + i % 28),
          note: '$recoveryNoteMarker #$i',
        ),
      );
    }
    expect(
      await service.saveCategory(id: 'cat_food', name: recoveryCategoryMarker),
      LocalWriteResult.saved,
    );
    final template = (validateTemplate(
      id: 'tpl_synthetic',
      name: recoveryTemplateMarker,
      type: RoutineEntryType.expense,
      accountId: const AccountId('cash'),
      amount: baht(55),
      categoryId: 'cat_food',
    ) as Valid<EntryTemplate>).value;
    expect(await service.saveTemplate(template), LocalWriteResult.saved);
    final draft = service.newEntryDraft(
      RoutineEntryType.expense,
      recentAccount: const AccountId('cash'),
    );
    final body = draft.body as EntryDraftBody;
    expect(
      await service.saveDraft(
        LedgerDraft(
          id: draft.id,
          commandId: draft.commandId,
          body: EntryDraftBody(
            body.draft.edit(amount: baht(321), note: recoveryDraftMarker),
          ),
          createdAtUtc: draft.createdAtUtc,
          updatedAtUtc: draft.updatedAtUtc,
        ),
      ),
      DraftSaveResult.saved,
    );
    expect(
      await service.writeSetting(LocalSetting.language, 'th'),
      LocalWriteResult.saved,
    );
  }

  /// The marker currently on disk.
  Future<DatasetMarker?> marker() async => switch (await files.readMarker()) {
    MarkerText(:final text) => DatasetMarker.decode(text),
    MarkerMissing() => null,
  };

  /// Every row of every table of the live file, opened read-only with the
  /// key of the marker on disk.
  Future<Map<String, List<String>>> dumpLive() async {
    final current = (await marker())!;
    return dumpFile(files.databasePath, keyStore.keys[current.keyAlias]!);
  }

  /// SHA-256 of the live database file bytes.
  String liveHash() => sha256Hex(File(files.databasePath).readAsBytesSync());

  /// Relative paths of every file and directory under [relative] (sorted).
  List<String> listUnder(String relative) {
    final dir = Directory(p.join(datasetDir, relative));
    if (!dir.existsSync()) return const [];
    return [
      for (final e in dir.listSync(recursive: true, followLinks: false))
        p.relative(e.path, from: dir.path),
    ]..sort();
  }

  /// Copies the persisted state (files and keys) into a new installation.
  Future<RecoveryHarness> clone() async {
    final copy = await RecoveryHarness.create();
    final result = await Process.run('cp', [
      '-R',
      datasetDir,
      p.join(copy.root.path, IoDatasetFileSystem.directoryName),
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    for (final entry in keyStore.keys.entries) {
      copy.keyStore.keys[entry.key] = entry.value;
    }
    return copy;
  }

  Future<void> dispose() async {
    try {
      await lifecycle.background();
    } on Object {
      // Not launched, or already closed.
    }
    if (await root.exists()) await root.delete(recursive: true);
  }
}

/// Every row of every user table of an encrypted ledger file, sorted.
Map<String, List<String>> dumpFile(String path, List<int> key) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    db.execute("PRAGMA cipher = 'chacha20'");
    db.execute(
      "PRAGMA hexkey = '${encodeDatasetKey(Uint8List.fromList(key))}'",
    );
    final tables = [
      for (final row in db.select(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT "
        "LIKE 'sqlite_%' ORDER BY name",
      ))
        row['name'] as String,
    ];
    return {
      for (final table in tables)
        table: [for (final row in db.select('SELECT * FROM "$table"')) '$row']
          ..sort(),
    };
  } finally {
    db.close();
  }
}
