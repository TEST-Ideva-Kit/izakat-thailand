// T021 device suite: fault injection, restart and retry on the real
// encrypted ledger in the app-private directory. Synthetic data only.
//
// On a device the faults are IN-PROCESS: the hook throws at the boundary
// (before write, between legs, before receipt, after receipt before commit,
// after commit before ACK), the connection is then closed and the file
// reopened through the production opener, as after a restart. Process
// death mid-transaction is covered on the host by
// test/data/crash_recovery_test.dart (SIGKILL of a child process).
//
// Run: flutter test integration_test/ledger_fault_injection_test.dart -d <id>
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../test/support/crash_scenarios.dart';
import '../test/support/ledger_harness.dart' show dumpTables, describeResult;

final class _Injected implements Exception {
  const _Injected();
}

final class _Ledger {
  _Ledger(this.handle, this.db);

  final EncryptedLedgerConnection handle;
  final LedgerDatabase db;

  Future<void> close() async {
    await db.close();
    await handle.close();
  }
}

Future<_Ledger> _open(String path, Uint8List key) async {
  final result = await const NativeEncryptedDatabaseOpener().open(
    path,
    Uint8List.fromList(key),
    File(path).existsSync()
        ? EncryptedOpenMode.openExisting
        : EncryptedOpenMode.createNew,
  );
  expect(result, isA<EncryptedOpenSuccess>(), reason: '$result');
  final handle = (result as EncryptedOpenSuccess).connection;
  final db = LedgerDatabase(
    handle.connection,
    identity: crashIdentity,
    clock: crashClock,
  );
  expect(await db.verifyOpen(), LedgerOpenOutcome.ready);
  return _Ledger(handle, db);
}

Future<void> _integrity(LedgerDatabase db) async {
  final check = await db.customSelect('PRAGMA integrity_check').get();
  expect(check.single.data.values.first, 'ok');
  expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  Directory? root;
  final key = generateDatasetKey();

  Future<Directory> fresh(String name) async {
    final support = await getApplicationSupportDirectory();
    final base = root = Directory(p.join(support.path, 't021_fault'));
    final dir = Directory(p.join(base.path, name));
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    return dir;
  }

  tearDown(() async {
    final base = root;
    if (base != null && await base.exists()) await base.delete(recursive: true);
  });

  testWidgets('build mode is recorded (non-financial)', (tester) async {
    debugPrint(
      'T021 mode=${kReleaseMode
          ? 'release'
          : kProfileMode
          ? 'profile'
          : 'debug'}'
      ' os=${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
    );
  });

  for (final scenario in crashScenarios) {
    for (final point in FaultPoint.values) {
      testWidgets('$scenario: fault at ${point.name}, restart and retry', (
        tester,
      ) async {
        await tester.runAsync(() async {
          final dir = await fresh('${scenario}_${point.name}');
          final path = p.join(dir.path, 'ledger.db');
          final cleanPath = p.join(dir.path, 'clean.db');
          final command = crashCommand(scenario);

          var ledger = await _open(path, key);
          await seedCrashLedger(LedgerRepository(ledger.db));
          final oldState = await dumpTables(ledger.db);
          await ledger.close();

          await File(path).copy(cleanPath);
          final clean = await _open(cleanPath, key);
          expect(
            await submitCrashCommand(LedgerRepository(clean.db), command),
            isA<Committed>(),
          );
          final newState = await dumpTables(clean.db);
          await clean.close();

          ledger = await _open(path, key);
          final faulty = LedgerRepository(
            ledger.db,
            faultInjector: (at, id) {
              if (at == point) throw const _Injected();
            },
          );
          final committedFirst = point == FaultPoint.afterCommitBeforeAck;
          if (committedFirst) {
            await expectLater(
              submitCrashCommand(faulty, command),
              throwsA(isA<_Injected>()),
            );
          } else {
            expect(
              await submitCrashCommand(faulty, command),
              isA<StorageUnavailable>(),
            );
          }
          await ledger.close();

          // Restart: reopen the encrypted file through the production opener.
          ledger = await _open(path, key);
          await _integrity(ledger.db);
          expect(
            await dumpTables(ledger.db),
            committedFirst ? newState : oldState,
          );
          final repository = LedgerRepository(ledger.db);
          final retry = await submitCrashCommand(repository, command);
          expect(
            retry,
            committedFirst ? isA<AlreadyCommitted>() : isA<Committed>(),
            reason: describeResult(retry),
          );
          expect(await dumpTables(ledger.db), newState);
          expect(
            await submitCrashCommand(repository, command),
            isA<AlreadyCommitted>(),
          );
          await ledger.close();
        });
      });
    }
  }

  testWidgets('concurrent submitters serialize; identical retries commit '
      'once; identical content under new IDs stays distinct', (tester) async {
    await tester.runAsync(() async {
      final dir = await fresh('concurrency');
      final path = p.join(dir.path, 'ledger.db');
      final ledger = await _open(path, key);
      final repository = LedgerRepository(ledger.db);
      await seedCrashLedger(repository);

      final command = crashCommand('insert');
      final retries = await Future.wait([
        for (var i = 0; i < 6; i++) submitCrashCommand(repository, command),
      ]);
      expect(retries.whereType<Committed>(), hasLength(1));
      expect(retries.whereType<AlreadyCommitted>(), hasLength(5));

      Future<CommandResult> withReload(int i) async {
        while (true) {
          final result = await submitCrashCommand(
            repository,
            LedgerCommand(
              id: CommandId('twin_$i'),
              expectedRevision: await repository.currentRevision(),
              payload: command.payload,
            ),
          );
          if (result is Conflict &&
              result.reason == ConflictReason.staleRevision) {
            continue;
          }
          return result;
        }
      }

      final twins = await Future.wait([
        for (var i = 0; i < 8; i++) withReload(i),
      ]);
      final revisions = [
        for (final r in twins) (r as Committed).receipt.resultingRevision.value,
      ]..sort();
      expect(revisions, [
        for (var v = crashSeedRevision + 2; v <= crashSeedRevision + 9; v++) v,
      ]);
      final snapshot = await repository.readSnapshot(
        today: crashToday,
        recordedAtUtc: crashRecordedAt,
      );
      for (var i = 0; i < 8; i++) {
        expect(snapshot.context.tipOf(OperationId('twin_$i')), isNotNull);
      }
      await _integrity(ledger.db);
      await ledger.close();
    });
  });
}
