// T021 host crash evidence: real process death mid-transaction.
//
// For each of insert / edit / void and each fault point, a separate Dart
// process (`dart run test/support/crash_child.dart`) opens the encrypted
// database, submits the command and parks at the fault point; this test
// SIGKILLs it there. The file is then reopened with the production opener
// (cipher guard, key, quick_check) and must hold exactly the old state
// (killed before COMMIT) or exactly the new state (killed after COMMIT,
// before the acknowledgement). A retry with the same command ID and the old
// expected revision must then commit once or return the saved receipt.
//
// Limits: host macOS file system, not a device; SIGKILL of a process, not
// power loss (the OS page cache survives). Synthetic data and a synthetic
// test key only.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/platform/key_store.dart';
import 'package:path/path.dart' as p;

import '../support/crash_scenarios.dart';
import '../support/ledger_harness.dart';

Future<OpenLedger> _open(TempDataset ds) async =>
    (await ds.open(key: testKey(9), identity: crashIdentity))!;

Future<void> _integrity(OpenLedger ledger) async {
  final check = await ledger.db.customSelect('PRAGMA integrity_check').get();
  expect(check.single.data.values.first, 'ok');
  expect(
    await ledger.db.customSelect('PRAGMA foreign_key_check').get(),
    isEmpty,
  );
}

/// Runs the child until it reports `AT:<point>`, then SIGKILLs it. Returns
/// the child's protocol lines.
Future<List<String>> _killAt(
  String dbPath,
  String scenario,
  FaultPoint point,
) async {
  final process = await Process.start('dart', [
    'run',
    'test/support/crash_child.dart',
    dbPath,
    encodeDatasetKey(testKey(9)),
    scenario,
    point.name,
  ], workingDirectory: Directory.current.path);
  final reached = Completer<void>();
  final lines = <String>[];
  final sub = process.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen((line) {
        lines.add(line);
        if (line == 'AT:${point.name}' && !reached.isCompleted) {
          reached.complete();
        }
      });
  final stderrDone = process.stderr.drain<void>();
  await reached.future.timeout(
    const Duration(minutes: 2),
    onTimeout: () => fail('child never reached ${point.name}: $lines'),
  );
  expect(process.kill(ProcessSignal.sigkill), isTrue);
  final code = await process.exitCode;
  await sub.cancel();
  await stderrDone;
  expect(code, isNot(0), reason: 'the child was killed, not finished');
  expect(lines, isNot(contains(startsWith('DONE'))));
  expect(lines, contains('CIPHER:chacha20'), reason: 'cipher active in child');
  return lines;
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('the child reports the production cipher', () {
    // Asserted on every kill in _killAt from the child's own PRAGMA cipher.
    expect(ledgerCipherName, 'chacha20');
  });

  for (final scenario in crashScenarios) {
    for (final point in FaultPoint.values) {
      test(
        '$scenario: killed at ${point.name} leaves old-or-new state only',
        () async {
          final base = await TempDataset.create('izakat_t021_');
          final clean = await TempDataset.create('izakat_t021_clean_');
          try {
            var ledger = (await base.open(
              key: testKey(9),
              identity: crashIdentity,
              create: true,
            ))!;
            await seedCrashLedger(LedgerRepository(ledger.db));
            final oldState = await dumpTables(ledger.db);
            await ledger.close();

            // Expected new state: the same command applied cleanly to a copy.
            await File(base.path).copy(clean.path);
            final copy = await _open(clean);
            final command = crashCommand(scenario);
            final cleanResult = await submitCrashCommand(
              LedgerRepository(copy.db),
              command,
            );
            expect(cleanResult, isA<Committed>());
            final newState = await dumpTables(copy.db);
            await copy.close();
            expect(newState, isNot(oldState));

            final preKill = await File(base.path).readAsBytes();
            await _killAt(base.path, scenario, point);
            final torn = await File(base.path).readAsBytes();
            if (point != FaultPoint.beforeWrite) {
              // Pages reached the main file before the kill (cache spill or
              // commit), so the old-state check below proves a real
              // rollback rather than an untouched file.
              expect(
                _sameBytes(torn, preKill),
                isFalse,
                reason: 'main file was written before the kill',
              );
            }

            ledger = await _open(base);
            await _integrity(ledger);
            final survived = await dumpTables(ledger.db);
            final committedBeforeKill =
                point == FaultPoint.afterCommitBeforeAck;
            expect(survived, committedBeforeKill ? newState : oldState);

            final repository = LedgerRepository(ledger.db);
            final retry = await submitCrashCommand(repository, command);
            expect(
              retry,
              committedBeforeKill ? isA<AlreadyCommitted>() : isA<Committed>(),
              reason: describeResult(retry),
            );
            expect(await dumpTables(ledger.db), newState);
            final again = await submitCrashCommand(repository, command);
            expect(again, isA<AlreadyCommitted>());
            expect(
              (again as AlreadyCommitted).receipt.resultingRevision.value,
              crashSeedRevision + 1,
            );

            // A changed payload under the same ID still conflicts.
            final changed = await submitCrashCommand(
              repository,
              LedgerCommand(
                id: command.id,
                expectedRevision: LedgerRevision(crashSeedRevision + 1),
                payload: crashCommand(scenario == 'insert' ? 'void' : 'insert')
                    .payload,
              ),
            );
            expect(
              (changed as Conflict).reason,
              ConflictReason.commandIdReused,
            );
            await ledger.close();
          } finally {
            await base.delete();
            await clean.delete();
          }
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );
    }
  }

  test(
    'identical content under a new ID after recovery stays distinct',
    () async {
      final ds = await TempDataset.create('izakat_t021_ids_');
      try {
        var ledger = (await ds.open(
          key: testKey(9),
          identity: crashIdentity,
          create: true,
        ))!;
        await seedCrashLedger(LedgerRepository(ledger.db));
        await ledger.close();
        await _killAt(ds.path, 'insert', FaultPoint.afterCommitBeforeAck);
        ledger = await _open(ds);
        final repository = LedgerRepository(ledger.db);
        final original = crashCommand('insert');
        final twin = LedgerCommand(
          id: const CommandId('crash_insert_twin'),
          expectedRevision: LedgerRevision(crashSeedRevision + 1),
          payload: original.payload,
        );
        expect(await submitCrashCommand(repository, twin), isA<Committed>());
        final snapshot = await repository.readSnapshot(
          today: crashToday,
          recordedAtUtc: crashRecordedAt,
        );
        expect(
          snapshot.context.tipOf(OperationId(original.id.value)),
          isNotNull,
        );
        expect(
          snapshot.context.tipOf(const OperationId('crash_insert_twin')),
          isNotNull,
        );
        await ledger.close();
      } finally {
        await ds.delete();
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test('journal files left by a kill are rolled back, not trusted', () async {
    final ds = await TempDataset.create('izakat_t021_journal_');
    try {
      final ledger = (await ds.open(
        key: testKey(9),
        identity: crashIdentity,
        create: true,
      ))!;
      await seedCrashLedger(LedgerRepository(ledger.db));
      await ledger.close();
      await _killAt(ds.path, 'insert', FaultPoint.afterReceiptBeforeCommit);
      final leftovers = Directory(ds.dir.path)
          .listSync()
          .map((e) => p.basename(e.path))
          .toList();
      expect(
        leftovers,
        contains('ledger.db-journal'),
        reason: 'a hot rollback journal was left by the kill',
      );
      final reopened = await _open(ds);
      await _integrity(reopened);
      expect(
        (await reopened.db.select(reopened.db.datasetMeta).getSingle())
            .ledgerRevision,
        crashSeedRevision,
      );
      await reopened.close();
    } finally {
      await ds.delete();
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
