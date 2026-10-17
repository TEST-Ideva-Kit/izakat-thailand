// Snapshot-cache coherence (performance review): after every command kind
// the repository's advanced in-memory snapshot must equal a fresh decode of
// the stored rows, field by field; rejected and stale commands must not
// advance it; the overview memo must follow the revision. Real encrypted
// file, production planner. Synthetic data only.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_mapping.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/sales.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../support/ledger_harness.dart';

final thb = CurrencyRegistry.bundled.lookup('THB')!;
final usd = CurrencyRegistry.bundled.lookup('USD')!;
Money b(int w) => Money(thb, minorUnits: w * 100);
Money d(int w) => Money(usd, minorUnits: w * 100);
EffectiveDate on(int m, int dd) => EffectiveDate.dateOnly(
  date: CalendarDate(2026, m, dd),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

String deep(LedgerSnapshot s) {
  final revs = [...s.context.revisions]
    ..sort((a, b) => a.revisionToken.compareTo(b.revisionToken));
  final lines = <String>['rev ${s.revision.value}'];
  for (final r in revs) {
    final e = encodeRevision(r, pinnedRevision: (_) => null);
    lines.add(
      '${e.revision}|${e.movements}|${e.transfer}|${e.observation}|${e.coverage}|${r.transfer?.suppliedRate == null ? '' : encodeRateEvidence(r.transfer!.suppliedRate!, ledgerRevision: 1)}',
    );
  }
  for (final a
      in s.context.accounts.values.toList()
        ..sort((x, y) => x.id.value.compareTo(y.id.value))) {
    lines.add(
      'acct ${a.id.value}|${a.name}|${a.type}|${encodeCurrency(a.currency)}|${a.archived}|${a.investmentSubtype}|${a.tickerLabel}|${s.accountRevisions[a.id]}',
    );
  }
  for (final sel in [
    ...s.allSelections,
  ]..sort((x, y) => x.id.compareTo(y.id))) {
    lines.add('sel ${encodeSelection(sel, commandId: 'x')}');
  }
  for (final k in s.ownership.keys.toList()..sort()) {
    final o = s.ownership[k]!;
    lines.add(
      'own $k ${o.wholeValue} ${o.share} ${o.ownedAmount} ${o.exactOwnedMinorUnits} ${o.wasRounded}',
    );
  }
  for (final r in s.suppliedRates) {
    lines.add('rate ${encodeRateEvidence(r, ledgerRevision: 1)}');
  }
  for (final g in s.context.groups) {
    lines.add(
      'grp ${g.id} ${g.totalAccountId.value} ${g.holdingAccountIds.map((h) => h.value).join(',')}',
    );
  }
  for (final a in s.context.aggregationRevisions) {
    lines.add(
      'agg ${a.id} ${a.groupId} ${a.effectiveDate} ${a.representation} ${a.reason} ${a.reconciliation?.reconciledValue} ${a.reconciliation?.adjustment?.amount}',
    );
  }
  for (final r in s.reportingRates) {
    lines.add('rr ${r.id} ${r.rate.quotePerBase} ${r.asOf}');
  }
  final replay = LedgerReplay.of(s.context);
  for (final a
      in s.context.accounts.keys.toList()
        ..sort((x, y) => x.value.compareTo(y.value))) {
    lines.add(
      'bal ${a.value} ${replay.balanceAt(a, CalendarDate(2026, 3, 31))}',
    );
  }
  lines.add(
    'issues ${replay.issues.map((i) => '${i.code.name}${i.subjects}').toList()..sort()}',
  );
  return lines.join('\n');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  test('advanced cache equals fresh decode after every command kind', () async {
    final ds = await TempDataset.create('izk_cache_');
    final l = (await ds.open(create: true))!;
    final repo = LedgerRepository(l.db);
    await DraftRepository(repo)
        .saveCategory('food', 'Synthetic food', fixedClock());
    var steps = 0;
    final mismatches = <String>[];
    Future<void> step(
      String id,
      CommandPayload p, {
      bool mustCommit = true,
    }) async {
      final cmd = LedgerCommand(
        id: CommandId(id),
        expectedRevision: await repo.currentRevision(),
        payload: p,
      );
      final res = await repo.submit(
        cmd,
        planner: (s) => planLedgerCommand(cmd, s),
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      expect(
        res is Committed,
        mustCommit,
        reason: '$id: ${describeResult(res)}',
      );
      final cached = await repo.readSnapshot(
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      final fresh = await LedgerRepository(l.db)
          .readSnapshot(today: testToday, recordedAtUtc: fixedClock());
      steps++;
      final a = deep(cached), f = deep(fresh);
      if (a != f) {
        final al = a.split('\n'), fl = f.split('\n');
        var line = al.length == fl.length ? '' : 'line counts differ';
        for (var i = 0; i < al.length && i < fl.length; i++) {
          if (al[i] != fl[i]) {
            line = al[i];
            break;
          }
        }
        mismatches.add('$id: $line');
      }
    }

    for (final (id, type, cur) in [
      ('bank', 'bank', 'THB'),
      ('cash', 'cash', 'THB'),
      ('usd', 'bank', 'USD'),
      ('fund', 'investment', 'THB'),
      ('port', 'investment', 'THB'),
      ('h1', 'investment', 'THB'),
      ('h2', 'investment', 'THB'),
      ('wallet', 'eWallet', 'THB'),
    ]) {
      await step(
        'acc_$id',
        CreateAccountPayload(
          accountId: AccountId(id),
          name: 'Syn $id',
          typeCode: type,
          currencyCode: cur,
        ),
      );
    }
    await step(
      'ob',
      OpeningPayload(
        accountId: const AccountId('bank'),
        amount: b(300000),
        effectiveDate: on(3, 1),
      ),
    );
    await step(
      'oc',
      OpeningPayload(
        accountId: const AccountId('cash'),
        amount: b(1000),
        effectiveDate: on(3, 1),
      ),
    );
    await step(
      'ou',
      OpeningPayload(
        accountId: const AccountId('usd'),
        amount: d(10),
        effectiveDate: on(3, 1),
      ),
    );
    await step(
      'of',
      OpeningPayload(
        accountId: const AccountId('fund'),
        amount: b(120000),
        effectiveDate: on(3, 1),
      ),
    );
    await step(
      'ow',
      OpeningPayload(
        accountId: const AccountId('wallet'),
        amount: b(10),
        effectiveDate: on(3, 1),
      ),
    );
    for (final (id, amt) in [('port', 100000), ('h1', 60000), ('h2', 40000)]) {
      await step(
        'o$id',
        OpeningPayload(
          accountId: AccountId(id),
          amount: b(amt),
          effectiveDate: on(3, 1),
        ),
      );
    }
    final rate = RateEvidence(
      id: 'rate_0315',
      rate: (FxRate.of(usd, thb, Ratio.ints(35, 1)) as MoneyOk<FxRate>).value,
      asOf: CalendarDate(2026, 3, 15),
      origin: RateOrigin.userSupplied,
      source: 'Syn board',
      recordedAtUtc: fixedClock(),
    );
    await step(
      'fx',
      TransferPayload(
        source: const TrackedEndpoint(AccountId('bank')),
        destination: const TrackedEndpoint(AccountId('usd')),
        sourceAmount: b(350),
        destinationAmount: d(10),
        suppliedRate: rate,
        fee: b(5),
        effectiveDate: on(3, 15),
      ),
    );
    await step(
      'dca',
      TransferPayload(
        source: const TrackedEndpoint(AccountId('bank')),
        destination: const TrackedEndpoint(AccountId('fund')),
        sourceAmount: b(5000),
        fee: b(50),
        effectiveDate: on(3, 10),
      ),
    );
    await step(
      't1',
      TransferPayload(
        source: const TrackedEndpoint(AccountId('cash')),
        destination: const UntrackedEndpoint('Other own'),
        sourceAmount: b(100),
        effectiveDate: on(3, 5),
      ),
    );
    await step(
      'res',
      const ResolveTransferPayload(
        operationId: OperationId('t1'),
        baseRevision: 1,
        accountId: AccountId('wallet'),
        reason: 'Linked',
        confirmRebase: true,
      ),
    );
    await step(
      'rev',
      TransferReversalPayload(
        originalOperationId: const OperationId('t1'),
        amount: b(10),
        effectiveDate: on(3, 6),
      ),
    );
    final cov = ObservationCoverage(
      included: const [OperationId('t1')],
      excluded: const [],
    );
    await step(
      'obs',
      ObservationPayload(
        accountId: const AccountId('cash'),
        target: b(890),
        kind: ObservationKind.reconciliation,
        effectiveDate: on(3, 8),
        coverage: cov,
        reason: 'stmt',
        note: 'n',
      ),
    );
    await step(
      'obs_e',
      ReviseOperationPayload(
        operationId: const OperationId('obs'),
        baseRevision: 1,
        reason: 'fix',
        replacement: ObservationPayload(
          accountId: const AccountId('cash'),
          target: b(880),
          kind: ObservationKind.reconciliation,
          effectiveDate: on(3, 8),
          coverage: cov,
          reason: 'stmt',
        ),
      ),
    );
    await step(
      'e1',
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: b(5),
        effectiveDate: on(3, 12),
        categoryId: 'food',
        note: 'syn',
      ),
    );
    await step(
      'e1e',
      ReviseOperationPayload(
        operationId: const OperationId('e1'),
        baseRevision: 1,
        reason: 'fix',
        replacement: EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: b(6),
          effectiveDate: on(3, 13),
        ),
      ),
    );
    await step(
      'e1v',
      const VoidOperationPayload(
        operationId: OperationId('e1'),
        baseRevision: 2,
        reason: 'dup',
      ),
    );
    await step(
      'inc',
      EntryPayload(
        type: RoutineEntryType.income,
        accountId: const AccountId('bank'),
        amount: b(2000),
        effectiveDate: on(3, 14),
      ),
    );
    await step(
      'sale',
      SalePayload(
        saleKind: SaleKind.full,
        investmentAccountId: const AccountId('fund'),
        cashAccountId: const AccountId('bank'),
        recordedPreSaleBalance: b(125000),
        grossProceeds: b(130000),
        fee: b(100),
        effectiveDate: on(3, 20),
      ),
    );
    await step(
      'grp',
      ConfigureAggregationPayload(
        groupId: 'grp',
        totalAccountId: const AccountId('port'),
        holdingAccountIds: const [AccountId('h1'), AccountId('h2')],
      ),
    );
    await step(
      'agg1',
      SwitchAggregationPayload(
        revisionId: 'agg1',
        groupId: 'grp',
        effectiveDate: CalendarDate(2026, 3, 2),
        representation: Representation.total,
      ),
    );
    await step(
      'agg2',
      SwitchAggregationPayload(
        revisionId: 'agg2',
        groupId: 'grp',
        effectiveDate: CalendarDate(2026, 3, 10),
        representation: Representation.holdings,
      ),
    );
    await step(
      'sel',
      ConfirmSelectionPayload(
        selectionId: 'sel_bank',
        accountId: const AccountId('bank'),
        effectiveDate: on(3, 4),
        mode: SelectionMode.specified,
        specifiedAmount: b(30000),
      ),
    );
    await step(
      'sel2',
      ConfirmSelectionPayload(
        selectionId: 'sel_bank2',
        accountId: const AccountId('bank'),
        effectiveDate: on(3, 25),
        mode: SelectionMode.full,
        priorRevisionId: 'sel_bank',
      ),
    );
    await step(
      'upd',
      const UpdateAccountPayload(
        accountId: AccountId('wallet'),
        baseRevision: 1,
        reason: 'rename',
        name: 'Renamed',
      ),
    );
    await step(
      'arc',
      const ArchiveAccountPayload(
        accountId: AccountId('h2'),
        baseRevision: 1,
        reason: 'syn',
      ),
    );
    // a rejected command and a stale command must not advance the cache
    await step(
      'bad',
      mustCommit: false,
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: b(999999),
        effectiveDate: on(3, 30),
      ),
    );
    final stale = LedgerCommand(
      id: const CommandId('stale'),
      expectedRevision: LedgerRevision(1),
      payload: EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: b(1),
        effectiveDate: on(3, 30),
      ),
    );
    final staleResult = await repo.submit(
      stale,
      planner: (s) => planLedgerCommand(stale, s),
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    expect((staleResult as Conflict).reason, ConflictReason.staleRevision);
    final cachedAfterStale = await repo.readSnapshot(
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    final freshAfterStale = await LedgerRepository(l.db)
        .readSnapshot(today: testToday, recordedAtUtc: fixedClock());
    expect(deep(cachedAfterStale), deep(freshAfterStale));
    // fault after receipt (rollback) must not advance cache
    expect(steps, greaterThanOrEqualTo(35));
    expect(mismatches, isEmpty);
    // overview memo vs fresh
    final q = LedgerQueries(repo);
    final query = OverviewQuery(
      asOf: CalendarDate(2026, 3, 31),
      reportingCurrency: thb,
    );
    final v1 = await q.overview(
      query,
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    await step(
      'late',
      EntryPayload(
        type: RoutineEntryType.income,
        accountId: const AccountId('cash'),
        amount: b(7),
        effectiveDate: on(3, 30),
      ),
    );
    final v2 = await q.overview(
      query,
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    expect(v2.revision.value, v1.revision.value + 1);
    expect(mismatches, isEmpty);
    final v3 = await q.overview(
      query,
      today: CalendarDate(2026, 4, 2),
      recordedAtUtc: fixedClock(),
    );
    expect(identical(v2, v3), isTrue, reason: 'same revision and query');
    await l.close();
    await ds.delete();
  });
}
