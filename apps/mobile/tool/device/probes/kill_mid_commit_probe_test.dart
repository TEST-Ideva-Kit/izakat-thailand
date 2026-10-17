// Device probe for real process death mid-commit (T021 / ACC-08 on a
// device). Driven by tool/device/android_kill_mid_commit.sh; not part of any
// default test run. Synthetic data only; prints non-financial markers.
//
// Phase "arm" (once per scenario/point):
//   creates (or reuses) a probe dataset in app-private storage with platform
//   secure storage, seeds it, submits the scenario command and parks at the
//   fault point after printing `IZK-AT:<point>`. The script then kills the
//   app process (am force-stop / kill -9).
// Phase "verify":
//   reopens the dataset through the production bootstrap and opener and
//   checks integrity, old-or-new state, receipt-first retry and a second
//   retry, prints `IZK-VERIFY PASS ...` or fails; then deletes the probe
//   dataset through the production deletion state machine.
//
// flutter drive --profile --driver=test_driver/integration_test.dart \
//   --target=tool/device/probes/kill_mid_commit_probe_test.dart \
//   --dart-define=IZK_PHASE=arm --dart-define=IZK_SCENARIO=insert \
//   --dart-define=IZK_POINT=betweenLegs -d <device>
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../test/support/crash_scenarios.dart';

const String _phase = String.fromEnvironment('IZK_PHASE');
const String _scenario = String.fromEnvironment(
  'IZK_SCENARIO',
  defaultValue: 'insert',
);
const String _point = String.fromEnvironment('IZK_POINT');

void _say(String line) => debugPrint('IZK-$line');

/// Starts from a clean slate like the other device suites: removes the probe
/// directory and every app-owned dataset key (key aliases are device-wide,
/// so a leftover key would read as an orphan key). Test devices only: this
/// also makes any other dataset on the device unreadable.
Future<void> _freshProbeState(Directory dir) async {
  if (await dir.exists()) await dir.delete(recursive: true);
  final all = await datasetSecureStorage.readAll();
  for (final alias in all.keys) {
    if (alias.startsWith(datasetKeyAliasPrefix)) {
      await datasetSecureStorage.delete(key: alias);
    }
  }
}

Future<DatasetBootstrap> _bootstrap() async {
  final support = await getApplicationSupportDirectory();
  final files = IoDatasetFileSystem(
    Directory(p.join(support.path, 'izk_kill_probe')),
  );
  return DatasetBootstrap(files: files, keyStore: SecureKeyStore());
}

Future<LedgerDatabase> _database(DatasetOpen open) async {
  final db = LedgerDatabase(
    open.connection.connection,
    identity: LedgerDatasetIdentity(
      open.identity.datasetId,
      open.identity.generation,
    ),
    clock: crashClock,
  );
  final outcome = await db.verifyOpen();
  expect(outcome, LedgerOpenOutcome.ready, reason: 'schema checks');
  return db;
}

Future<void> _arm(FaultPoint point) async {
  final support = await getApplicationSupportDirectory();
  await _freshProbeState(Directory(p.join(support.path, 'izk_kill_probe')));
  final bootstrap = await _bootstrap();
  var state = await bootstrap.open();
  if (state is DatasetEmpty) state = await bootstrap.createDataset();
  expect(state, isA<DatasetOpen>(), reason: '$state');
  final db = await _database(state as DatasetOpen);
  final revision = (await db.select(db.datasetMeta).getSingle()).ledgerRevision;
  expect(revision, 0, reason: 'run verify (it deletes) before arming again');
  await seedCrashLedger(LedgerRepository(db));
  _say('ARMED scenario=$_scenario point=${point.name}');
  final repository = LedgerRepository(
    db,
    faultInjector: (at, id) async {
      if (at != point) return;
      _say('AT:${at.name}');
      // Parked: the host script kills the process here.
      await Completer<void>().future;
    },
  );
  await submitCrashCommand(repository, crashCommand(_scenario));
  fail('the fault point was never reached');
}

Future<void> _verify(FaultPoint point) async {
  final bootstrap = await _bootstrap();
  final state = await bootstrap.open();
  expect(state, isA<DatasetOpen>(), reason: '$state');
  final open = state as DatasetOpen;
  final db = await _database(open);
  final check = await db.customSelect('PRAGMA integrity_check').get();
  expect(check.single.data.values.first, 'ok');
  expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);

  final survived = (await db.select(db.datasetMeta).getSingle()).ledgerRevision;
  final committedFirst = point == FaultPoint.afterCommitBeforeAck;
  expect(
    survived,
    committedFirst ? crashSeedRevision + 1 : crashSeedRevision,
    reason: 'old state before COMMIT, new state after it',
  );
  final command = crashCommand(_scenario);
  final partial = await db
      .customSelect(
        'SELECT count(*) AS c FROM operation_revisions WHERE command_id = ?',
        variables: [Variable.withString(command.id.value)],
      )
      .getSingle();
  expect(partial.read<int>('c'), committedFirst ? 1 : 0, reason: 'no partial');

  final repository = LedgerRepository(db);
  final retry = await submitCrashCommand(repository, command);
  expect(
    retry,
    committedFirst ? isA<AlreadyCommitted>() : isA<Committed>(),
    reason: '$retry',
  );
  expect(
    await submitCrashCommand(repository, command),
    isA<AlreadyCommitted>(),
  );
  final finalRevision =
      (await db.select(db.datasetMeta).getSingle()).ledgerRevision;
  expect(finalRevision, crashSeedRevision + 1);
  _say(
    'VERIFY PASS scenario=$_scenario point=${point.name} '
    'survived=r$survived final=r$finalRevision',
  );

  await db.close();
  await bootstrap.close();
  final support = await getApplicationSupportDirectory();
  final files = IoDatasetFileSystem(
    Directory(p.join(support.path, 'izk_kill_probe')),
  );
  final outcome = await DatasetDeletion(
    files: files,
    keyStore: SecureKeyStore(),
  ).deleteLocalDataset(DeletionConfirmation(open.identity));
  expect(outcome, DeletionOutcome.complete);
  _say('CLEANED');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('kill-mid-commit probe ($_phase)', (tester) async {
    final point = FaultPoint.values.byName(_point);
    await tester.runAsync(() async {
      switch (_phase) {
        case 'arm':
          await _arm(point);
        case 'verify':
          await _verify(point);
        default:
          fail('set --dart-define=IZK_PHASE=arm|verify');
      }
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
