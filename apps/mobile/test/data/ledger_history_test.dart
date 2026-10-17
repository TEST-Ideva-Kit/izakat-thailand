// 004 T003: the read-only ledger history read model, read through
// `LedgerService.readHistorySnapshot` from a real encrypted database seeded
// with the 002 story operations (openings, income, expenses, corrections,
// voids, transfers, an untracked transfer, a valuation, selections, a
// representation switch and FX evidence). Synthetic data only.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/crypto/sha256.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';
import '../support/ledger_harness.dart';
import '../support/service_harness.dart';

void main() {
  late TempDataset ds;
  late TestStore store;
  late LedgerService service;

  setUp(() async {
    ds = await TempDataset.create('izakat_t003_');
    store = TestStore(ds);
    await store.open();
    service = LedgerService(
      store: store,
      clock: FixedClock(),
      ids: CounterIds(),
    );
  });

  tearDown(() async {
    await store.close();
    await ds.delete();
  });

  Future<void> ok(CommandPayload payload, {String? id}) async {
    final result = await service.submit(
      LedgerCommand(
        id: CommandId(id ?? service.newId()),
        expectedRevision: await service.currentRevision(),
        payload: payload,
      ),
    );
    expect(result, isA<Committed>(), reason: describeResult(result));
  }

  Future<void> account(String id, String type, {String currency = 'THB'}) => ok(
    CreateAccountPayload(
      accountId: AccountId(id),
      name: 'Synthetic $id',
      typeCode: type,
      currencyCode: currency,
    ),
  );

  Future<void> opening(String id, Money amount) => ok(
    OpeningPayload(
      accountId: AccountId(id),
      amount: amount,
      effectiveDate: on(3, 1),
    ),
    id: 'open_$id',
  );

  EntryPayload entry(RoutineEntryType type, String id, int whole, int d) =>
      EntryPayload(
        type: type,
        accountId: AccountId(id),
        amount: baht(whole),
        effectiveDate: on(3, d),
      );

  /// The 002 story operations used by every test below.
  Future<void> seed() async {
    await account('cash', 'cash');
    await account('bank', 'bank');
    await account('fund', 'investment');
    await account('usd', 'bank', currency: 'USD');
    for (final id in ['port', 'h1', 'h2']) {
      await account(id, 'investment');
    }
    await opening('cash', baht(40000));
    await opening('bank', baht(100000));
    await opening('fund', baht(125000));
    await opening('usd', dollars(1000));
    await opening('port', baht(100000));
    await opening('h1', baht(60000));
    await opening('h2', baht(40000));
    await ok(
      ConfirmSelectionPayload(
        selectionId: 'sel_cash',
        accountId: const AccountId('cash'),
        effectiveDate: on(3, 2),
        mode: SelectionMode.specified,
        specifiedAmount: baht(10000),
      ),
    );
    await ok(
      ConfirmSelectionPayload(
        selectionId: 'sel_bank',
        accountId: const AccountId('bank'),
        effectiveDate: on(3, 2),
        mode: SelectionMode.full,
      ),
    );
    await ok(
      ConfigureAggregationPayload(
        groupId: 'grp',
        totalAccountId: const AccountId('port'),
        holdingAccountIds: const [AccountId('h1'), AccountId('h2')],
      ),
    );
    await ok(
      SwitchAggregationPayload(
        revisionId: 'agg1',
        groupId: 'grp',
        effectiveDate: day(3, 2),
        representation: Representation.total,
      ),
    );
    await ok(
      SwitchAggregationPayload(
        revisionId: 'agg2',
        groupId: 'grp',
        effectiveDate: day(3, 10),
        representation: Representation.holdings,
      ),
    );
    await ok(
      RecordFxEvidencePayload(
        evidenceId: 'fx_usd',
        baseCode: 'USD',
        quoteCode: 'THB',
        quotePerBase: Ratio.ints(35, 1),
        asOf: day(3, 1),
        source: 'Synthetic bank board',
      ),
    );
    await ok(
      RecordFxEvidencePayload(
        evidenceId: 'fx_late',
        baseCode: 'USD',
        quoteCode: 'THB',
        quotePerBase: Ratio.ints(36, 1),
        asOf: day(3, 25),
        source: 'Synthetic bank board',
      ),
    );
    await ok(entry(RoutineEntryType.income, 'bank', 5000, 5), id: 'salary');
    await ok(entry(RoutineEntryType.expense, 'cash', 200, 6), id: 'lunch');
    await ok(
      ReviseOperationPayload(
        operationId: const OperationId('lunch'),
        baseRevision: 1,
        reason: 'Was 250',
        replacement: entry(RoutineEntryType.expense, 'cash', 250, 6),
      ),
    );
    await ok(entry(RoutineEntryType.expense, 'cash', 100, 7), id: 'coffee');
    await ok(
      const VoidOperationPayload(
        operationId: OperationId('coffee'),
        baseRevision: 1,
        reason: 'Entered twice',
      ),
    );
    await ok(
      ObservationPayload(
        accountId: const AccountId('fund'),
        target: baht(128000),
        kind: ObservationKind.valuation,
        effectiveDate: on(3, 12),
      ),
      id: 'val',
    );
    await ok(
      TransferPayload(
        source: const TrackedEndpoint(AccountId('bank')),
        destination: const UntrackedEndpoint('Synthetic other bank'),
        sourceAmount: baht(1000),
        effectiveDate: on(3, 18),
      ),
      id: 'away',
    );
    await ok(
      TransferPayload(
        source: const TrackedEndpoint(AccountId('bank')),
        destination: const TrackedEndpoint(AccountId('fund')),
        sourceAmount: baht(5000),
        effectiveDate: on(3, 20),
      ),
      id: 'dca',
    );
    await ok(entry(RoutineEntryType.income, 'bank', 700, 25), id: 'late');
    // A saved draft is never part of the confirmed history.
    final draft = service.newEntryDraft(RoutineEntryType.expense);
    expect(await service.saveDraft(draft), DraftSaveResult.saved);
  }

  Future<String> fileHash() async {
    final digests = <String>[];
    for (final path in [ds.path, '${ds.path}-wal']) {
      final file = File(path);
      digests.add(
        file.existsSync() ? sha256Hex(await file.readAsBytes()) : '-',
      );
    }
    return digests.join('|');
  }

  test('is stamped with the ledger revision it was read at', () async {
    await seed();
    final revision = await service.currentRevision();
    final history = await service.readHistorySnapshot(asOf: day(3, 22));
    expect(history.revision, revision);
    expect(history.asOf, day(3, 22));
  });

  test(
    'returns active revisions only, dated on or before the as-of date, '
    'with revision counts, kinds, movements, roles and date evidence',
    () async {
      await seed();
      final history = await service.readHistorySnapshot(asOf: day(3, 22));
      final ids = [for (final o in history.operations) o.id.value];
      expect(ids, isNot(contains('coffee')), reason: 'voided');
      expect(
        ids,
        isNot(contains('late')),
        reason: 'dated after the as-of date',
      );
      expect(ids, containsAll(['salary', 'lunch', 'val', 'away', 'dca']));
      // Ordered by effective date, then operation ID.
      final keys = [
        for (final o in history.operations)
          '${o.effectiveDate.date.toIso()}|${o.id.value}',
      ];
      expect(keys, [...keys]..sort());

      final lunch = history.operation(const OperationId('lunch'))!;
      expect(lunch.revisionCount, 2);
      expect(lunch.isCorrected, isTrue);
      expect(lunch.active.revision, 2);
      expect(lunch.active.isActive, isTrue);
      expect(lunch.originKind, OperationKind.postExpense);
      expect(lunch.activeKind, OperationKind.reviseOperation);
      expect(lunch.active.movements.single.amount, baht(-250));
      expect(lunch.active.movements.single.role, MovementRole.expense);
      expect(lunch.effectiveDate.date, day(3, 6));
      expect(lunch.effectiveDate.timeZoneId, bangkok);
      expect(lunch.effectiveDate.precision, TimePrecision.dateOnly);

      final salary = history.operation(const OperationId('salary'))!;
      expect(salary.revisionCount, 1);
      expect(salary.originKind, OperationKind.postIncome);
      expect(salary.active.movements.single.role, MovementRole.income);

      final opening = history.operation(const OperationId('open_cash'))!;
      expect(opening.originKind, OperationKind.recordOpening);
      expect(opening.active.movements.single.role, MovementRole.opening);
    },
  );

  test('returns transfer details, including an untracked endpoint', () async {
    await seed();
    final history = await service.readHistorySnapshot(asOf: day(3, 22));
    final dca = history.operation(const OperationId('dca'))!;
    expect(dca.originKind, OperationKind.transfer);
    expect(dca.active.transfer!.isComplete, isTrue);
    expect(
      dca.active.transfer!.destination,
      const TrackedEndpoint(AccountId('fund')),
    );
    expect(dca.active.movements.map((m) => m.role).toSet(), {
      MovementRole.principal,
    });
    final away = history.operation(const OperationId('away'))!;
    expect(away.active.transfer!.isComplete, isFalse);
    expect(away.active.transfer!.destination, isA<UntrackedEndpoint>());
  });

  test(
    'returns observation targets with replay-derived adjustments: a '
    'valuation replaces the balance (125,000 -> 128,000 gives +3,000)',
    () async {
      await seed();
      final history = await service.readHistorySnapshot(asOf: day(3, 22));
      final val = history.operation(const OperationId('val'))!;
      expect(val.originKind, OperationKind.confirmObservation);
      expect(val.active.observation!.target, baht(128000));
      expect(val.adjustment, isNotNull);
      expect(val.adjustment!.resolved, isTrue);
      expect(val.adjustment!.coveredBalance, baht(125000));
      expect(val.adjustment!.delta, baht(3000));
      // The balance follows the target, not target plus history.
      final fund = history.balanceAt(const AccountId('fund'), day(3, 12));
      expect((fund as KnownBalance).amount, baht(128000));
      final later = history.balanceAt(const AccountId('fund'), day(3, 22));
      expect((later as KnownBalance).amount, baht(133000));
    },
  );

  test('returns selection revisions with fingerprints, dated aggregation '
      'representations, active FX evidence and open review items', () async {
    await seed();
    final history = await service.readHistorySnapshot(asOf: day(3, 22));
    final cash = history.selections[const AccountId('cash')]!;
    expect(cash.single.mode, SelectionMode.specified);
    expect(cash.single.fingerprint, isNotNull);
    expect(cash.single.fingerprint!.ownedMinorUnits, baht(40000).minorUnits);
    expect(
      history.selections[const AccountId('bank')]!.single.mode,
      SelectionMode.full,
    );

    expect(history.groups.single.id, 'grp');
    expect(
      [
        for (final r in history.representations)
          '${r.effectiveDate.toIso()}:${r.representation.name}',
      ],
      ['2026-03-02:total', '2026-03-10:holdings'],
    );

    expect([for (final r in history.fxEvidence) r.id], ['fx_usd']);

    final codes = {for (final i in history.reviewItems) i.code};
    // The cash amount was specified before the corrected lunch expense.
    expect(codes, contains(ReviewIssueCode.staleSelection));
    // The untracked endpoint leaves whole wealth incomplete.
    expect(codes, contains(ReviewIssueCode.incompleteTransfer));
    final stale = history.reviewItems.firstWhere(
      (i) => i.code == ReviewIssueCode.staleSelection,
    );
    expect(stale.subjects, ['cash']);
  });

  test('excludes drafts and everything dated after the as-of date', () async {
    await seed();
    expect((await service.readDrafts()).drafts, hasLength(1));
    final early = await service.readHistorySnapshot(asOf: day(3, 9));
    final ids = [for (final o in early.operations) o.id.value];
    expect(ids, isNot(contains('val')));
    expect(ids, isNot(contains('dca')));
    expect(
      [for (final r in early.representations) r.id],
      ['agg1'],
      reason: 'the holdings switch is dated 3/10',
    );
    expect(early.selections[const AccountId('cash')], isNotNull);
    final none = await service.readHistorySnapshot(asOf: day(3, 1));
    expect(none.selections, isEmpty, reason: 'selections start on 3/2');
    for (final o in early.operations) {
      expect(o.effectiveDate.date.isAfter(day(3, 9)), isFalse);
    }
    // A later as-of read narrowed to an earlier date equals a direct read.
    final narrowed = (await service.readHistorySnapshot(asOf: day(3, 22)))
        .atDate(day(3, 9));
    expect(narrowed.revision, early.revision);
    expect([for (final o in narrowed.operations) o.id.value], ids);
    expect(
      [for (final r in narrowed.fxEvidence) r.id],
      [for (final r in early.fxEvidence) r.id],
    );
  });

  test('makes no write: ledger revision and file hash unchanged', () async {
    await seed();
    await store.close();
    await store.open();
    final revision = await service.currentRevision();
    final before = await fileHash();
    for (final asOf in [day(3, 1), day(3, 9), day(3, 22), day(4, 1)]) {
      await service.readHistorySnapshot(asOf: asOf);
    }
    expect(await service.currentRevision(), revision);
    expect(await fileHash(), before);
  });

  test('reads in one transaction: a concurrent commit is either wholly '
      'included or wholly absent', () async {
    await seed();
    final base = await service.currentRevision();
    final read = service.readHistorySnapshot(asOf: day(3, 31));
    final write = service.submit(
      LedgerCommand(
        id: const CommandId('race'),
        expectedRevision: base,
        payload: entry(RoutineEntryType.income, 'cash', 10, 30),
      ),
    );
    final history = await read;
    expect(await write, isA<Committed>());
    final hasRace = history.operation(const OperationId('race')) != null;
    expect(history.revision, hasRace ? base.next() : base);
  });

  test('a future as-of date is rejected and a locked store is '
      'unavailable', () async {
    await seed();
    await expectLater(
      service.readHistorySnapshot(asOf: day(4, 2)),
      throwsArgumentError,
    );
    final session = store.session;
    store.session = null;
    await expectLater(
      service.readHistorySnapshot(asOf: day(3, 22)),
      throwsA(isA<LedgerStoreUnavailable>()),
    );
    store.session = session;
  });
}
