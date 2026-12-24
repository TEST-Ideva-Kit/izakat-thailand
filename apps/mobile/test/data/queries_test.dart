// T018: revision-bound queries and projection publication over a real
// encrypted database (host). Synthetic data only.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/projection_runner.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';
import '../support/ledger_harness.dart';

TransferPayload dca(int whole, int d) => TransferPayload(
  source: const TrackedEndpoint(AccountId('bank')),
  destination: const TrackedEndpoint(AccountId('fund')),
  sourceAmount: baht(whole),
  effectiveDate: on(3, d),
);

void main() {
  late TempDataset ds;
  late OpenLedger ledger;
  late LedgerRepository repo;
  late LedgerQueries queries;

  setUp(() async {
    ds = await TempDataset.create();
    ledger = await ds.openReady();
    repo = LedgerRepository(ledger.db);
    queries = LedgerQueries(repo);
    await repo.commit(
      'cmd_accounts',
      TestAccountsPayload([
        account('cash', type: 'cash'),
        account('bank'),
        account('fund', type: 'investment'),
      ]),
    );
    for (final (id, amount) in [
      ('cash', 40000),
      ('bank', 300000),
      ('fund', 120000),
    ]) {
      await repo.commit(
        'open_$id',
        OpeningPayload(
          accountId: AccountId(id),
          amount: baht(amount),
          effectiveDate: on(3, 1),
        ),
      );
    }
  });

  tearDown(() async {
    await ledger.close();
    await ds.delete();
  });

  Future<void> seedHistory() async {
    for (final id in ['salary', 'food', 'transport']) {
      await DraftRepository(repo)
          .saveCategory(id, 'Synthetic $id', fixedClock());
    }
    await repo.commit(
      'e_bonus',
      EntryPayload(
        type: RoutineEntryType.income,
        accountId: const AccountId('cash'),
        amount: baht(300000),
        effectiveDate: on(3, 5),
        categoryId: 'salary',
      ),
    );
    await repo.commit(
      'e_lunch',
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: baht(200),
        effectiveDate: at(3, 5, 12),
        categoryId: 'food',
      ),
    );
    await repo.commit(
      'e_taxi',
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: baht(150),
        effectiveDate: on(3, 8),
        categoryId: 'transport',
      ),
    );
    await repo.commit('t_dca', dca(5000, 10));
    await repo.commit(
      'e_wrong',
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('bank'),
        amount: baht(999),
        effectiveDate: on(3, 12),
        categoryId: 'food',
      ),
    );
    await repo.commit(
      'v_wrong',
      const VoidOperationPayload(
        operationId: OperationId('e_wrong'),
        baseRevision: 1,
        reason: 'Entered twice',
      ),
    );
  }

  List<String> ids(HistoryResult result) => [
    for (final r in (result as HistoryPage).entries) r.operationId.value,
  ];

  group('filtered history', () {
    setUp(seedHistory);

    test('stable display order: date, known instant, then ID', () async {
      final page = await queries.history(HistoryFilter());
      expect(ids(page), [
        'open_bank',
        'open_cash',
        'open_fund',
        'e_lunch',
        'e_bonus',
        'e_taxi',
        't_dca',
      ]);
    });

    test(
      'newest-first history limits after ordering and pages backwards',
      () async {
        final filter = HistoryFilter(newestFirst: true);
        final first = await queries.history(filter, pageSize: 3) as HistoryPage;
        expect(ids(first), ['t_dca', 'e_taxi', 'e_lunch']);

        final second = await queries.history(
          filter,
          cursor: first.next,
          pageSize: 3,
        ) as HistoryPage;
        expect(ids(second), ['e_bonus', 'open_fund', 'open_cash']);
      },
    );

    test('filters by date, account, type and category', () async {
      expect(
        ids(
          await queries.history(HistoryFilter(from: day(3, 5), to: day(3, 8))),
        ),
        ['e_lunch', 'e_bonus', 'e_taxi'],
      );
      expect(
        ids(
          await queries.history(
            HistoryFilter(accountIds: {const AccountId('fund')}),
          ),
        ),
        ['open_fund', 't_dca'],
      );
      expect(
        ids(await queries.history(HistoryFilter(types: {EntryType.expense}))),
        ['e_lunch', 'e_taxi'],
      );
      expect(ids(await queries.history(HistoryFilter(categoryIds: {'food'}))), [
        'e_lunch',
      ]);
      expect(
        ids(
          await queries.history(
            HistoryFilter(categoryIds: {'food'}, includeVoided: true),
          ),
        ),
        ['e_lunch', 'e_wrong'],
      );
    });

    test('pagination is bound to the revision it started at', () async {
      final first = await queries.history(HistoryFilter(), pageSize: 3);
      expect(ids(first), ['open_bank', 'open_cash', 'open_fund']);
      final cursor = (first as HistoryPage).next!;
      final second = await queries.history(
        HistoryFilter(),
        cursor: cursor,
        pageSize: 3,
      );
      expect(ids(second), ['e_lunch', 'e_bonus', 'e_taxi']);

      await repo.commit(
        'e_new',
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(10),
          effectiveDate: on(3, 2),
        ),
      );
      final stale = await queries.history(
        HistoryFilter(),
        cursor: (second as HistoryPage).next,
        pageSize: 3,
      );
      expect(stale, isA<HistoryRevisionChanged>());
      expect(
        (stale as HistoryRevisionChanged).current.value,
        first.revision.value + 1,
      );
      final refreshed = await queries.history(HistoryFilter(), pageSize: 10);
      expect(ids(refreshed), contains('e_new'));
      expect((refreshed as HistoryPage).revision, stale.current);
    });

    test('a cursor cannot be reused with another filter', () async {
      final first = await queries.history(HistoryFilter(), pageSize: 2);
      final other = await queries.history(
        HistoryFilter(types: {EntryType.expense}),
        cursor: (first as HistoryPage).next,
      );
      expect(other, isA<HistoryRevisionChanged>());
    });

    test(
      'as-of balances follow effective dates, never insertion order',
      () async {
        final (r1, early) = await queries.balanceAsOf(
          const AccountId('cash'),
          day(3, 4),
          today: testToday,
          recordedAtUtc: fixedClock(),
        );
        expect((early as KnownBalance).amount, baht(40000));
        final (_, later) = await queries.balanceAsOf(
          const AccountId('cash'),
          day(3, 31),
          today: testToday,
          recordedAtUtc: fixedClock(),
        );
        expect((later as KnownBalance).amount, baht(40000 + 300000 - 350));
        final (_, before) = await queries.balanceAsOf(
          const AccountId('cash'),
          day(2, 28),
          today: testToday,
          recordedAtUtc: fixedClock(),
        );
        expect(
          before,
          isA<UnknownBalance>(),
          reason: 'no opening yet: unknown',
        );
        expect(r1.value, greaterThan(0));
      },
    );
  });

  group('overview totals stay explicit about gaps', () {
    test('an account without an opening is unknown, never zero', () async {
      await repo.commit(
        'cmd_wallet',
        TestAccountsPayload([account('wallet', type: 'eWallet')]),
      );
      final view = await queries.overview(
        OverviewQuery(asOf: day(3, 31), reportingCurrency: thb),
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      expect(view.balances[const AccountId('wallet')], isA<UnknownBalance>());
      expect(view.wealthComplete, isFalse);
      expect(
        view.aggregate.wealthIssues.map((i) => i.code),
        contains(ReviewIssueCode.unknownBalance),
      );
      expect(view.aggregate.recordedWealth['THB'], baht(460000));
    });

    test(
      'missing dated FX keeps currencies apart and the total incomplete',
      () async {
        await repo.commit(
          'cmd_usd',
          TestAccountsPayload([
            account('usd_wallet', type: 'eWallet', currency: 'USD'),
          ]),
        );
        await repo.commit(
          'open_usd',
          OpeningPayload(
            accountId: const AccountId('usd_wallet'),
            amount: dollars(100),
            effectiveDate: on(3, 1),
          ),
        );
        var view = await queries.overview(
          OverviewQuery(asOf: day(3, 15), reportingCurrency: thb),
          today: testToday,
          recordedAtUtc: fixedClock(),
        );
        expect(view.aggregate.recordedWealth['USD'], dollars(100));
        expect(view.aggregate.recordedWealth['THB'], baht(460000));
        final incomplete = view.reportingWealth as IncompleteReportingTotal;
        expect(incomplete.missingCurrencies, ['USD']);
        expect(incomplete.convertedKnownSubtotal, baht(460000));
        expect(view.wealthComplete, isFalse);

        // A cross-currency transfer dated 03-15 implies an exact rate for that
        // date only (3,500 THB for 100 USD = 35 THB/USD).
        await repo.commit(
          't_fx',
          TransferPayload(
            source: const TrackedEndpoint(AccountId('bank')),
            destination: const TrackedEndpoint(AccountId('usd_wallet')),
            sourceAmount: baht(3500),
            destinationAmount: dollars(100),
            effectiveDate: on(3, 15),
          ),
        );
        view = await queries.overview(
          OverviewQuery(asOf: day(3, 15), reportingCurrency: thb),
          today: testToday,
          recordedAtUtc: fixedClock(),
        );
        final complete = view.reportingWealth as CompleteReportingTotal;
        expect(complete.total, baht(460000 - 3500 + 7000));
        final nextDay = await queries.overview(
          OverviewQuery(asOf: day(3, 16), reportingCurrency: thb),
          today: testToday,
          recordedAtUtc: fixedClock(),
        );
        expect(
          nextDay.reportingWealth,
          isA<IncompleteReportingTotal>(),
          reason: 'no carry-forward of a dated rate',
        );
      },
    );

    test('an untracked endpoint flags whole wealth incomplete', () async {
      await repo.commit(
        't_out',
        TransferPayload(
          source: const TrackedEndpoint(AccountId('bank')),
          destination: const UntrackedEndpoint('Other own account'),
          sourceAmount: baht(1000),
          effectiveDate: on(3, 6),
        ),
      );
      final view = await queries.overview(
        OverviewQuery(asOf: day(3, 31), reportingCurrency: thb),
        today: testToday,
        recordedAtUtc: fixedClock(),
      );
      expect(
        view.aggregate.wealthIssues.map((i) => i.code),
        contains(ReviewIssueCode.incompleteTransfer),
      );
      expect(view.wealthComplete, isFalse);
    });
  });

  group('projection publication', () {
    ProjectionRunner runner({
      Future<void> Function(LedgerRevision)? beforePublish,
    }) => ProjectionRunner(
      repository: repo,
      query: OverviewQuery(asOf: day(3, 31), reportingCurrency: thb),
      today: () => testToday,
      nowUtc: fixedClock,
      beforePublish: beforePublish,
    );

    Future<Set<int>> publishedRevisions() async => {
      for (final row
          in await ledger.db.select(ledger.db.balanceProjection).get())
        row.inputRevision,
    };

    test(
      'last-known totals carry pending status until the replay lands',
      () async {
        final r = runner();
        await r.start();
        final initial = r.latest!;
        expect(initial.pending, isFalse);
        expect(
          initial.view.balances[const AccountId('cash')],
          isA<KnownBalance>(),
        );
        final states = <OverviewState>[];
        final sub = r.states.listen(states.add);
        await Future<void>.delayed(Duration.zero);
        states.clear();

        await repo.commit(
          'e_lunch',
          EntryPayload(
            type: RoutineEntryType.expense,
            accountId: const AccountId('cash'),
            amount: baht(200),
            effectiveDate: on(3, 5),
          ),
        );
        await r.idle;
        await Future<void>.delayed(Duration.zero);
        expect(states.first.pending, isTrue);
        expect(states.first.revision, initial.revision);
        expect(
          (states.first.view.balances[const AccountId('cash')] as KnownBalance)
              .amount,
          baht(40000),
          reason: 'old totals stay readable, marked pending',
        );
        expect(states.last.pending, isFalse);
        expect(states.last.revision.value, initial.revision.value + 1);
        expect(
          (states.last.view.balances[const AccountId('cash')] as KnownBalance)
              .amount,
          baht(39800),
        );
        await sub.cancel();
        await r.close();
      },
    );

    test(
      'a replay raced by a newer commit is discarded, then rebuilt',
      () async {
        var raced = false;
        late ProjectionRunner r;
        r = runner(
          beforePublish: (input) async {
            if (raced) return;
            raced = true;
            await repo.commit(
              'e_race',
              EntryPayload(
                type: RoutineEntryType.expense,
                accountId: const AccountId('cash'),
                amount: baht(1),
                effectiveDate: on(3, 6),
              ),
            );
          },
        );
        await r.start();
        await r.idle;
        expect(r.discardedStale, 1);
        final current = await repo.currentRevision();
        expect(r.latest!.revision, current);
        expect(r.latest!.pending, isFalse);
        expect(
          (r.latest!.view.balances[const AccountId('cash')] as KnownBalance)
              .amount,
          baht(39999),
        );
        expect(await publishedRevisions(), {current.value});
        await r.close();
      },
    );

    test(
      'published rows belong to one revision; stale rows are flagged',
      () async {
        final r = runner();
        await r.start();
        expect(await publishedRevisions(), {
          (await repo.currentRevision()).value,
        });
        await r.close();
        // Without a runner, a commit only marks affected rows stale.
        await repo.commit(
          'e_lunch',
          EntryPayload(
            type: RoutineEntryType.expense,
            accountId: const AccountId('cash'),
            amount: baht(200),
            effectiveDate: on(3, 5),
          ),
        );
        final rows = await ledger.db.select(ledger.db.balanceProjection).get();
        expect(
          {for (final row in rows) row.accountId: row.stale},
          {'cash': true, 'bank': false, 'fund': false},
        );
      },
    );

    test(
      'cancelling every listener does not cancel a committed replay',
      () async {
        final r = runner();
        await r.start();
        final sub = r.states.listen((_) {});
        await repo.commit('t_dca', dca(5000, 10));
        await sub.cancel(); // navigation away
        await r.idle;
        final current = await repo.currentRevision();
        expect(r.latest!.revision, current);
        expect(await publishedRevisions(), {current.value});
        await r.close();
        expect(r.latest, isNull, reason: 'close clears the cached view');
      },
    );
  });

  test('a listener never misses a state emitted right after it subscribes '
      '(review)', () async {
    final commits = StreamController<LedgerRevision>.broadcast(sync: true);
    final controlled = _ControlledRepository(ledger.db, commits);
    final r = ProjectionRunner(
      repository: controlled,
      query: OverviewQuery(asOf: day(3, 31), reportingCurrency: thb),
      today: () => testToday,
      nowUtc: fixedClock,
    );
    await r.start();
    final initial = r.latest!;
    final events = <OverviewState>[];
    final sub = r.states.listen(events.add);
    commits.add(LedgerRevision(initial.revision.value + 50)); // synchronous
    await r.idle;
    await pumpEventQueue();
    expect(events.first.revision, initial.revision);
    expect(events.first.pending, isFalse);
    expect(events[1].revision, initial.revision, reason: 'pending marker');
    expect(events[1].pending, isTrue);
    await sub.cancel();
    await r.close();
    await commits.close();
  });

  test(
    'a failed rebuild is reported to listeners as a typed error (review)',
    () async {
      final r = ProjectionRunner(
        repository: repo,
        query: OverviewQuery(asOf: day(3, 31), reportingCurrency: thb),
        today: () => testToday,
        nowUtc: fixedClock,
      );
      await r.start();
      // Through exclusive(), which drops the decoded snapshot cache.
      await repo.exclusive((db) async {
        await db.customStatement('DROP TRIGGER operation_revisions_no_update');
        await db.customStatement(
          "UPDATE operation_revisions SET display_key = 'x' "
          "WHERE operation_id = 'open_cash'",
        );
      });
      final errors = <Object>[];
      final sub = r.states.listen((_) {}, onError: errors.add);
      await r.start();
      await pumpEventQueue();
      expect(errors.single, isA<LedgerStorageFailure>());
      expect(errors.single.toString(), isNot(contains('open_cash')));
      await sub.cancel();
      await r.close();
    },
  );
}

/// A repository whose commit notifications the test drives directly.
class _ControlledRepository extends LedgerRepository {
  _ControlledRepository(super.db, this._controlled);

  final StreamController<LedgerRevision> _controlled;

  @override
  Stream<LedgerRevision> get commits => _controlled.stream;
}
