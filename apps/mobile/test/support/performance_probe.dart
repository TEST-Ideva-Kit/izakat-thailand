// T038 early performance probe (ACC-14): loads the deterministic fixture into
// a real encrypted database and times the operations the protocol names.
// Shared by the host test (test/data/performance_probe_test.dart) and the
// device test (integration_test/ledger_performance_test.dart). Synthetic data
// only. Output lines carry timings and counts, never financial content.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_mapping.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';

import '../fixtures/performance_seed.dart';

const LedgerDatasetIdentity perfIdentity = LedgerDatasetIdentity(
  'f00df00df00df00df00df00df00df00d',
  1,
);

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;

final class _ProbeClock implements Clock {
  _ProbeClock(this._today);

  final CalendarDate _today;

  @override
  DateTime nowUtc() => DateTime.utc(2026, 4, 1, 9);

  @override
  CalendarDate today() => _today;

  @override
  String get timeZoneId => 'Asia/Bangkok';
}

final class _Ids implements IdGenerator {
  int _next = 0;

  @override
  String newId() => 'perf${(_next++).toString().padLeft(8, '0')}';
}

final class _Store implements LedgerStoreAccess {
  @override
  LedgerSession? session;
}

/// Timing summary in milliseconds.
final class Timings {
  Timings(this.name, List<double> samples)
    : samples = List.unmodifiable(samples);

  final String name;
  final List<double> samples;

  double _percentile(double p) {
    final sorted = [...samples]..sort();
    final index = ((p / 100) * (sorted.length - 1)).round();
    return sorted[index];
  }

  double get p50 => _percentile(50);
  double get p95 => _percentile(95);
  double get max => samples.reduce((a, b) => a > b ? a : b);

  Map<String, Object> toJson() => {
    'name': name,
    'n': samples.length,
    'p50_ms': double.parse(p50.toStringAsFixed(1)),
    'p95_ms': double.parse(p95.toStringAsFixed(1)),
    'max_ms': double.parse(max.toStringAsFixed(1)),
  };
}

double _ms(Stopwatch s) => s.elapsedMicroseconds / 1000;

Future<T> _timed<T>(List<double> into, Future<T> Function() body) async {
  final s = Stopwatch()..start();
  final result = await body();
  into.add(_ms(s));
  return result;
}

/// Writes the fixture in one transaction with the production row mapping,
/// one receipt and revision bump per command (as the triggers require).
Future<void> bulkLoad(LedgerDatabase db, PerformanceSeed seed) =>
    db.transaction(() async {
      var revision = 0;
      final now = encodeInstant(DateTime.utc(2026, 4, 1, 9));
      void receipt(Batch b, String command, List<String> operations) {
        revision++;
        b.insert(
          db.commandReceipts,
          CommandReceiptsCompanion.insert(
            commandId: command,
            kind: OperationKind.createAccount.name,
            payloadDigest: 'perf-seed-$command',
            resultingRevision: revision,
            committedAtUtc: now,
          ),
        );
        for (var i = 0; i < operations.length; i++) {
          b.insert(
            db.receiptOperations,
            ReceiptOperationsCompanion.insert(
              commandId: command,
              position: i,
              operationId: operations[i],
            ),
          );
        }
        b.customStatement(
          'UPDATE dataset_meta SET ledger_revision = ? WHERE singleton = 1',
          [revision],
        );
      }

      await db.batch((b) {
        // Category labels the fixture's entries reference (foreign key).
        for (var i = 0; i < 12; i++) {
          b.insert(
            db.categories,
            CategoriesCompanion.insert(
              id: 'cat$i',
              name: 'Synthetic category $i',
              archived: false,
              createdAtUtc: now,
            ),
          );
        }
        for (final a in seed.accounts) {
          b.insert(
            db.accountRevisions,
            AccountRevisionsCompanion.insert(
              accountId: a.id.value,
              revision: 1,
              commandId: 'perf_accounts',
              name: a.name,
              type: a.type.name,
              currency: encodeCurrency(a.currency),
              archived: false,
              recordedAtUtc: now,
            ),
          );
          b.insert(
            db.accounts,
            AccountsCompanion.insert(
              id: a.id.value,
              name: a.name,
              type: a.type.name,
              currency: encodeCurrency(a.currency),
              archived: false,
              currentRevision: 1,
            ),
          );
        }
        receipt(b, 'perf_accounts', const []);
      });
      const chunk = 500;
      for (var start = 0; start < seed.revisions.length; start += chunk) {
        final slice = seed.revisions.skip(start).take(chunk);
        await db.batch((b) {
          for (final r in slice) {
            final encoded = encodeRevision(r, pinnedRevision: (_) => null);
            b.insert(db.operationRevisions, encoded.revision);
            for (final m in encoded.movements) {
              b.insert(db.movements, m);
            }
            if (encoded.transfer != null) {
              b.insert(db.transferDetailsTable, encoded.transfer!);
            }
            if (encoded.observation != null) {
              b.insert(db.observations, encoded.observation!);
            }
            for (final c in encoded.coverage) {
              b.insert(db.observationCoverageTable, c);
            }
            if (r.revision == 1) {
              b.insert(
                db.operations,
                OperationsCompanion.insert(
                  id: r.operationId.value,
                  currentRevision: 1,
                ),
              );
            } else {
              b.customStatement(
                'UPDATE operations SET current_revision = ? WHERE id = ?',
                [r.revision, r.operationId.value],
              );
            }
            receipt(b, r.commandId.value, [r.operationId.value]);
          }
        });
      }
    });

/// Runs the probe against a fresh database at [path] and returns one JSON
/// report. [log] receives progress lines (no financial content).
Future<Map<String, Object>> runPerformanceProbe({
  required String path,
  required String platform,
  void Function(String line)? log,
  int coldOpens = 10,
  int replays = 5,
  int warm = 30,
}) async {
  final key = Uint8List.fromList(
    List<int>.generate(32, (i) => (i * 13 + 5) & 0xff),
  );
  final seed = buildPerformanceSeed();
  final today = seed.lastDate;
  final clock = _ProbeClock(today);
  final report = <String, Object>{
    'platform': platform,
    'fixture': {
      'seed': performanceSeedValue,
      'accounts': seed.accounts.length,
      'logicalOperations': seed.logicalOperations,
      'revisions': seed.revisionCount,
      'movements': seed.movementCount,
      'transfers': seed.count((r) => r.transfer != null),
      'crossCurrencyTransfers': seed.count(
        (r) => r.transfer?.impliedRate != null,
      ),
      'fees': seed.count(
        (r) => r.movements.any((m) => m.role == MovementRole.fee),
      ),
      'observations': seed.count((r) => r.observation != null),
      'corrections': seed.count((r) => r.revision > 1),
      'voids': seed.count((r) => r.state == RecordState.voided),
    },
  };
  log?.call('fixture ${jsonEncode(report['fixture'])}');

  Future<(EncryptedLedgerConnection, LedgerDatabase)> open() async {
    final result = await const NativeEncryptedDatabaseOpener().open(
      path,
      Uint8List.fromList(key),
      File(path).existsSync()
          ? EncryptedOpenMode.openExisting
          : EncryptedOpenMode.createNew,
    );
    final handle = (result as EncryptedOpenSuccess).connection;
    final db = LedgerDatabase(
      handle.connection,
      identity: perfIdentity,
      clock: clock.nowUtc,
    );
    if (await db.verifyOpen() != LedgerOpenOutcome.ready) {
      throw StateError('probe open failed');
    }
    return (handle, db);
  }

  // Load.
  final load = Stopwatch()..start();
  var (handle, db) = await open();
  await bulkLoad(db, seed);
  report['bulkLoad_ms'] = _ms(load).round();
  report['fileBytes'] = File(path).lengthSync();
  await db.close();
  await handle.close();
  log?.call('loaded in ${report['bulkLoad_ms']} ms');

  final query = OverviewQuery(asOf: today, reportingCurrency: _thb);

  // Cold open: opener (isolate, cipher guard, key, quick_check) + schema
  // checks, then the first full overview (snapshot + replay + aggregate).
  final openTimes = <double>[];
  final firstOverview = <double>[];
  final dashboard = <double>[];
  for (var i = 0; i < coldOpens; i++) {
    final total = Stopwatch()..start();
    (handle, db) = await _timedRecord(openTimes, open);
    final repository = LedgerRepository(db);
    await _timed(
      firstOverview,
      () async => computeOverview(
        await repository.readSnapshot(
          today: today,
          recordedAtUtc: clock.nowUtc(),
        ),
        query,
      ),
    );
    dashboard.add(_ms(total));
    await repository.quiesce();
    await db.close();
    await handle.close();
  }
  log?.call('cold opens done');

  (handle, db) = await open();
  final repository = LedgerRepository(db);
  final store = _Store()
    ..session = LedgerSession(
      repository: repository,
      queries: LedgerQueries(repository),
      drafts: DraftRepository(repository),
      clock: clock,
    );
  final service = LedgerService(store: store, clock: clock, ids: _Ids());

  // Full recalculation and its parts.
  final snapshotTimes = <double>[];
  final replayTimes = <double>[];
  final recalcTimes = <double>[];
  for (var i = 0; i < replays + 1; i++) {
    final s = Stopwatch()..start();
    final snapshot = await repository.readSnapshot(
      today: today,
      recordedAtUtc: clock.nowUtc(),
    );
    final afterRead = _ms(s);
    final r = Stopwatch()..start();
    final replay = LedgerReplay.of(snapshot.context);
    final replayMs = _ms(r);
    computeOverview(snapshot, query);
    if (i == 0) {
      report['replayIssues'] = replay.issues.length;
      continue; // warm-up
    }
    snapshotTimes.add(afterRead);
    replayTimes.add(replayMs);
    recalcTimes.add(_ms(s));
  }
  log?.call('replays done');

  // Full recalculation from disk: a fresh repository (no decoded-snapshot
  // cache) reads, decodes, replays and aggregates, as after a cold start.
  final diskRecalc = <double>[];
  for (var i = 0; i < replays; i++) {
    await _timed(
      diskRecalc,
      () async => computeOverview(
        await LedgerRepository(db)
            .readSnapshot(today: today, recordedAtUtc: clock.nowUtc()),
        query,
      ),
    );
  }

  // Warm overview reads.
  final overviewReads = <double>[];
  for (var i = 0; i < warm; i++) {
    await _timed(
      overviewReads,
      () => store.session!.queries.overview(
        query,
        today: today,
        recordedAtUtc: clock.nowUtc(),
      ),
    );
  }

  // Ordinary entry commits.
  final commits = <double>[];
  final cash = seed.accounts.first.id;
  for (var i = 0; i < warm; i++) {
    final result = await _timed(
      commits,
      () async => service.submit(
        LedgerCommand(
          id: CommandId('perf_commit_$i'),
          expectedRevision: await service.currentRevision(),
          payload: EntryPayload(
            type: RoutineEntryType.expense,
            accountId: cash,
            amount: Money(_thb, minorUnits: 1000 + i),
            effectiveDate: EffectiveDate.dateOnly(
              date: today,
              timeZoneId: 'Asia/Bangkok',
              source: DateEvidenceSource.userEntered,
            ),
          ),
        ),
      ),
    );
    if (result is! Committed) throw StateError('probe commit refused');
  }
  log?.call('commits done');

  // Projection rebuild after a commit (commit -> current published view).
  final runner = store.session!.overview(query);
  await runner.idle;
  final rebuilds = <double>[];
  for (var i = 0; i < replays; i++) {
    final s = Stopwatch()..start();
    await service.submit(
      LedgerCommand(
        id: CommandId('perf_rebuild_$i'),
        expectedRevision: await service.currentRevision(),
        payload: EntryPayload(
          type: RoutineEntryType.expense,
          accountId: cash,
          amount: Money(_thb, minorUnits: 500 + i),
          effectiveDate: EffectiveDate.dateOnly(
            date: today,
            timeZoneId: 'Asia/Bangkok',
            source: DateEvidenceSource.userEntered,
          ),
        ),
      ),
    );
    await runner.idle;
    rebuilds.add(_ms(s));
    final latest = runner.latest!;
    if (latest.pending ||
        latest.revision != await repository.currentRevision()) {
      throw StateError('probe rebuild not current');
    }
  }

  // History pages.
  final historyFirst = <double>[];
  final historyNext = <double>[];
  final historyAccount = <double>[];
  for (var i = 0; i < warm; i++) {
    final page = await _timed(
      historyFirst,
      () => service.queryHistory(HistoryFilter()),
    );
    await _timed(
      historyNext,
      () => service.queryHistory(
        HistoryFilter(),
        cursor: (page as HistoryPage).next,
      ),
    );
    await _timed(
      historyAccount,
      () => service.queryHistory(HistoryFilter(accountIds: {cash})),
    );
  }

  // Correction preview of an early expense (affects much later history).
  final previews = <double>[];
  final target = seed.revisions.firstWhere(
    (r) => r.type == EntryType.expense && r.revision == 1 && r.isActive,
  );
  final snapshot = await repository.readSnapshot(
    today: today,
    recordedAtUtc: clock.nowUtc(),
  );
  final tip = snapshot.context.tipOf(target.operationId)!;
  for (var i = 0; i < replays; i++) {
    await _timed(
      previews,
      () async => service.previewCorrection(
        LedgerCommand(
          id: CommandId('perf_preview_$i'),
          expectedRevision: await service.currentRevision(),
          payload: VoidOperationPayload(
            operationId: tip.operationId,
            baseRevision: tip.revision,
            reason: 'Probe',
          ),
        ),
      ),
    );
  }

  await store.session!.close();
  await db.close();
  await handle.close();

  report['timings'] = [
    for (final t in [
      Timings('coldOpen_openerAndSchema', openTimes),
      Timings('coldOpen_firstOverview', firstOverview),
      Timings('coldOpen_dashboardTotal', dashboard),
      Timings('recalc_snapshotRead', snapshotTimes),
      Timings('recalc_replayOnly', replayTimes),
      Timings('recalc_full_cachedSnapshot', recalcTimes),
      Timings('recalc_full_fromDisk', diskRecalc),
      Timings('warm_overviewRead', overviewReads),
      Timings('commit_entry', commits),
      Timings('projection_rebuildAfterCommit', rebuilds),
      Timings('history_firstPage', historyFirst),
      Timings('history_secondPage', historyNext),
      Timings('history_accountFilter', historyAccount),
      Timings('correction_preview', previews),
    ])
      t.toJson(),
  ];
  return report;
}

Future<T> _timedRecord<T>(List<double> into, Future<T> Function() body) =>
    _timed(into, body);
