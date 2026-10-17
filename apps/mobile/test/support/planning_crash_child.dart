// 004 T012 child process: opens the encrypted ledger and submits the
// combined payment-and-expense command, stopping forever at the requested
// planning or ledger fault point so the parent can SIGKILL it there. Pure
// Dart (`dart run test/support/planning_crash_child.dart <args>`).
//
// Args: <dbPath> <keyHex> <side:point>
// Protocol on stdout: `CIPHER:<active cipher>` and `OPEN` once the schema
// checks passed, `AT:<side:point>` when parked. The parent kills the
// process after `AT:`. Nothing financial and no key is ever printed.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/zakat/data/planning_repository.dart';

import 'crash_scenarios.dart';
import 'planning_crash_scenarios.dart';

final RegExp _hexKey = RegExp(r'^[0-9a-f]{64}$');

Future<void> main(List<String> args) async {
  if (args.length != 3 ||
      !_hexKey.hasMatch(args[1]) ||
      !combinedKillPoints.contains(args[2])) {
    stderr.writeln('usage error');
    exit(64);
  }
  final [path, key, target] = args;
  final executor = NativeDatabase(
    File(path),
    setup: (db) {
      db.execute("PRAGMA cipher = 'chacha20'");
      db.execute("PRAGMA hexkey = '$key'");
      db.execute('PRAGMA temp_store = MEMORY');
      // Forces dirty pages into the main file before COMMIT (torn file).
      db.execute('PRAGMA cache_size = 1');
    },
  );
  final db = LedgerDatabase(
    executor,
    identity: crashIdentity,
    clock: crashClock,
  );
  if (await db.verifyOpen() != LedgerOpenOutcome.ready) {
    stderr.writeln('open failed');
    exit(65);
  }
  final cipher = await db.customSelect('PRAGMA cipher').getSingle();
  stdout.writeln('CIPHER:${cipher.data.values.first}');
  stdout.writeln('OPEN');

  Future<void> park(String reached) async {
    if (reached != target) return;
    stdout.writeln('AT:$reached');
    await stdout.flush();
    // Parked: the parent kills the process here.
    await Completer<void>().future;
  }

  final ledger = LedgerRepository(
    db,
    faultInjector: (at, _) => park('ledger:${at.name}'),
  );
  final planning = PlanningRepository(
    ledger,
    faultInjector: (at, _) => park('planning:${at.name}'),
  );
  final result = await submitCombined(planning);
  stdout.writeln('DONE:${result.runtimeType}');
  await stdout.flush();
  exit(0);
}
