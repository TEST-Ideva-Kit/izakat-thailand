// Service-level harness shared by the service contract and read API suites:
// a deterministic clock and ID generator, and a session over a real
// encrypted file whose session is null while "locked". Synthetic data only.
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';

import '../fixtures/ledger_cases.dart';
import 'ledger_harness.dart';

final class FixedClock implements Clock {
  @override
  DateTime nowUtc() => fixedClock();

  @override
  CalendarDate today() => testToday;

  @override
  String get timeZoneId => bangkok;
}

final class CounterIds implements IdGenerator {
  int next = 0;

  @override
  String newId() => 'id${(next++).toString().padLeft(4, '0')}';
}

/// Opens a session over a real encrypted file; [session] is null while
/// "locked".
final class TestStore implements LedgerStoreAccess {
  TestStore(this.ds, {this.plan = LedgerMigrationPlan.current});

  final TempDataset ds;

  /// The schema plan the file is opened under (older-schema fixtures).
  final LedgerMigrationPlan plan;
  OpenLedger? _ledger;

  OpenLedger get ledger => _ledger!;
  FaultInjector? faults;

  @override
  LedgerSession? session;

  Future<void> open() async {
    _ledger = (await ds.open(plan: plan))!;
    final repo = LedgerRepository(
      _ledger!.db,
      faultInjector: (p, id) => faults?.call(p, id),
    );
    session = LedgerSession(
      repository: repo,
      queries: LedgerQueries(repo),
      drafts: DraftRepository(repo),
      clock: FixedClock(),
    );
  }

  Future<void> close() async {
    final s = session;
    session = null;
    await s?.close();
    await _ledger?.close();
    _ledger = null;
  }
}
