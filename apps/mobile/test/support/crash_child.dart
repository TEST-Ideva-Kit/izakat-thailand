// T021 child process: opens the encrypted ledger and submits one command,
// stopping forever at the requested fault point so the parent can SIGKILL
// it there. Pure Dart (`dart run test/support/crash_child.dart <args>`).
//
// Args: <dbPath> <keyHex> <scenario> <point>
// Protocol on stdout: `CIPHER:<active cipher>` and `OPEN` once the schema
// checks passed, `AT:<point>`
// when parked at the fault point. The parent kills the process after
// `AT:`. Nothing financial and no key is ever printed.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';

import 'crash_scenarios.dart';

final RegExp _hexKey = RegExp(r'^[0-9a-f]{64}$');

Future<void> main(List<String> args) async {
  if (args.length != 4 || !_hexKey.hasMatch(args[1])) {
    stderr.writeln('usage error');
    exit(64);
  }
  final [path, key, scenario, pointName] = args;
  final point = FaultPoint.values.byName(pointName);
  // Same cipher configuration as NativeEncryptedDatabaseOpener; the parent
  // re-verifies with the production opener when it reopens the file.
  final executor = NativeDatabase(
    File(path),
    setup: (db) {
      db.execute("PRAGMA cipher = 'chacha20'");
      db.execute("PRAGMA hexkey = '$key'");
      db.execute('PRAGMA temp_store = MEMORY');
      // A tiny page cache forces dirty pages to spill into the main file
      // before COMMIT, so a kill really leaves a torn file for the journal
      // rollback to repair.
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
  final repository = LedgerRepository(
    db,
    faultInjector: (at, id) async {
      if (at != point) return;
      stdout.writeln('AT:${at.name}');
      await stdout.flush();
      // Parked: the parent kills the process here.
      await Completer<void>().future;
    },
  );
  final result = await submitCrashCommand(repository, crashCommand(scenario));
  stdout.writeln('DONE:${result.runtimeType}');
  await stdout.flush();
  exit(0);
}
