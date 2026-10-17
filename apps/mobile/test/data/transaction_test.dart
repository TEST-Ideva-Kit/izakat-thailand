// T017: serialized atomic submissions and durable receipts on real
// SQLite3MultipleCiphers files (host). Failure injection here is in-process
// (the hook throws inside the transaction); process death is covered by
// test/data/crash_recovery_test.dart. Synthetic data only.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/projection_runner.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/sales.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';
import '../support/ledger_harness.dart';

final class _Injected implements Exception {
  const _Injected();
}

TransferPayload dca(int whole, {int? fee, int day = 10}) => TransferPayload(
  source: const TrackedEndpoint(AccountId('bank')),
  destination: const TrackedEndpoint(AccountId('fund')),
  sourceAmount: baht(whole),
  effectiveDate: on(3, day),
  fee: fee == null ? null : baht(fee),
);

EntryPayload expense(int whole, {int d = 12}) => EntryPayload(
  type: RoutineEntryType.expense,
  accountId: const AccountId('cash'),
  amount: baht(whole),
  effectiveDate: on(3, d),
);

Future<void> seed(LedgerRepository repo) async {
  // Revisions may reference only existing category labels (foreign key).
  await DraftRepository(repo)
      .saveCategory('groceries', 'Synthetic groceries', fixedClock());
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
}

void main() {
  late TempDataset ds;
  late OpenLedger ledger;
  late LedgerRepository repo;
  FaultInjector? faults;

  setUp(() async {
    ds = await TempDataset.create();
    ledger = await ds.openReady();
    faults = null;
    repo = LedgerRepository(
      ledger.db,
      faultInjector: (point, id) => faults?.call(point, id),
    );
    await seed(repo);
  });

  tearDown(() async {
    await ledger.close();
    await ds.delete();
  });

  LedgerCommand cmd(String id, CommandPayload payload, int expected) =>
      LedgerCommand(
        id: CommandId(id),
        expectedRevision: LedgerRevision(expected),
        payload: payload,
      );

  group('receipts and revision checks', () {
    test('receipt lookup comes before the expected-revision check', () async {
      final first = cmd('cmd_dca', dca(5000, fee: 50), 4);
      final committed = await repo.run(first);
      expect(committed, isA<Committed>());
      await repo.commit('cmd_lunch', expense(200));
      final before = await dumpTables(ledger.db);

      // Same ID and payload, now two revisions stale: the saved receipt.
      final retry = await repo.run(first);
      expect(retry, isA<AlreadyCommitted>());
      final receipt = (retry as AlreadyCommitted).receipt;
      final original = (committed as Committed).receipt;
      expect(receipt.resultingRevision, original.resultingRevision);
      expect(receipt.payloadDigest, original.payloadDigest);
      expect(receipt.operationIds, [const OperationId('cmd_dca')]);
      expect(await dumpTables(ledger.db), before);
    });

    test('a changed payload under a used ID is a conflict', () async {
      await repo.run(cmd('cmd_dca', dca(5000), 4));
      final before = await dumpTables(ledger.db);
      final changed = await repo.run(cmd('cmd_dca', dca(5001), 5));
      expect(changed, isA<Conflict>());
      expect((changed as Conflict).reason, ConflictReason.commandIdReused);
      expect(await dumpTables(ledger.db), before);
    });

    test('a new command with a stale expected revision is rejected', () async {
      await repo.commit('cmd_lunch', expense(200));
      final before = await dumpTables(ledger.db);
      final stale = await repo.run(cmd('cmd_dca', dca(5000), 4));
      expect(stale, isA<Conflict>());
      expect((stale as Conflict).reason, ConflictReason.staleRevision);
      expect(await dumpTables(ledger.db), before);
    });

    test('identical content under new command IDs stays distinct', () async {
      await repo.commit('cmd_coffee_1', expense(85));
      await repo.commit('cmd_coffee_2', expense(85));
      final s = await repo.snapshotNow();
      expect(s.context.tipOf(const OperationId('cmd_coffee_1')), isNotNull);
      expect(s.context.tipOf(const OperationId('cmd_coffee_2')), isNotNull);
      expect(knownBalance(s, 'cash', day(3, 31)), baht(40000 - 170));
    });

    test('rejected plans write nothing and keep the revision', () async {
      final before = await dumpTables(ledger.db);
      final negative = await repo.run(cmd('cmd_big', expense(50000), 4));
      expect(negative, isA<NeedsReview>());
      final invalid = await repo.run(
        cmd(
          'cmd_same',
          TransferPayload(
            source: const TrackedEndpoint(AccountId('bank')),
            destination: const TrackedEndpoint(AccountId('bank')),
            sourceAmount: baht(1),
            effectiveDate: on(3, 5),
          ),
          4,
        ),
      );
      expect(invalid, isA<ValidationFailed>());
      expect(await dumpTables(ledger.db), before);
      expect((await repo.currentRevision()).value, 4);
    });
  });

  group('atomic bundles', () {
    test(
      'a transfer with a fee commits both legs, the fee and the receipt',
      () async {
        final receipt = await repo.commit('cmd_dca', dca(5000, fee: 50));
        expect(receipt.resultingRevision.value, 5);
        final s = await repo.snapshotNow();
        expect(knownBalance(s, 'bank', day(3, 31)), baht(300000 - 5050));
        expect(knownBalance(s, 'fund', day(3, 31)), baht(125000));
        final rows = await ledger.db
            .customSelect(
              "SELECT role, amount_minor FROM movements WHERE operation_id = "
              "'cmd_dca' ORDER BY position",
            )
            .get();
        expect(
          [for (final r in rows) r.read<String>('role')],
          ['principal', 'principal', 'fee'],
        );
      },
    );

    test('edit and void change every leg together and keep history', () async {
      await repo.commit('cmd_dca', dca(5000, fee: 50));
      await repo.commit(
        'cmd_fix',
        ReviseOperationPayload(
          operationId: const OperationId('cmd_dca'),
          baseRevision: 1,
          reason: 'Amount typo',
          replacement: dca(6000, fee: 25),
        ),
      );
      var s = await repo.snapshotNow();
      expect(knownBalance(s, 'bank', day(3, 31)), baht(300000 - 6025));
      expect(knownBalance(s, 'fund', day(3, 31)), baht(126000));
      await repo.commit(
        'cmd_void',
        const VoidOperationPayload(
          operationId: OperationId('cmd_dca'),
          baseRevision: 2,
          reason: 'Never happened',
        ),
      );
      s = await repo.snapshotNow();
      expect(knownBalance(s, 'bank', day(3, 31)), baht(300000));
      expect(knownBalance(s, 'fund', day(3, 31)), baht(120000));
      final trail = auditTrail(
        const OperationId('cmd_dca'),
        s.context.revisions,
      );
      expect(
        [for (final r in trail) r.state],
        [RecordState.confirmed, RecordState.confirmed, RecordState.voided],
      );
      expect(trail[0].transfer!.sourceAmount, baht(5000));
      expect(trail[1].reason, 'Amount typo');
    });

    test(
      'a sale bundle commits observation, transfer and fee together',
      () async {
        await repo.commit('cmd_dca', dca(5000));
        await repo.commit(
          'cmd_sale',
          SalePayload(
            saleKind: SaleKind.full,
            investmentAccountId: const AccountId('fund'),
            cashAccountId: const AccountId('bank'),
            recordedPreSaleBalance: baht(125000),
            grossProceeds: baht(130000),
            fee: baht(100),
            effectiveDate: on(3, 20),
          ),
        );
        final s = await repo.snapshotNow();
        expect(knownBalance(s, 'fund', day(3, 31)), baht(0));
        expect(
          knownBalance(s, 'bank', day(3, 31)),
          baht(300000 - 5000 + 129900),
        );
        final sale = s.context.tipOf(const OperationId('cmd_sale'))!;
        expect(sale.observation!.target, baht(130000));
        expect(sale.transfer!.sale!.grossProceeds, baht(130000));
      },
    );

    test('decoded revisions round-trip every stored field', () async {
      await repo.commit(
        'cmd_pasted',
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(300),
          effectiveDate: at(3, 12, 14, 30),
          source: EntrySource.pasted,
          categoryId: 'groceries',
          note: 'Synthetic note',
        ),
      );
      final s = await repo.snapshotNow();
      final r = s.context.tipOf(const OperationId('cmd_pasted'))!;
      expect(r.effectiveDate, at(3, 12, 14, 30));
      expect(r.source, EntrySource.pasted);
      expect(r.categoryId, 'groceries');
      expect(r.note, 'Synthetic note');
      expect(r.recordedAtUtc, fixedClock());
    });
  });

  group('failure injection (in-process, rolls back)', () {
    final scenarios = <String, CommandPayload Function()>{
      'insert': () => dca(7000, fee: 30),
      'edit': () => ReviseOperationPayload(
        operationId: const OperationId('cmd_dca'),
        baseRevision: 1,
        reason: 'Correct amount',
        replacement: dca(4000, fee: 20),
      ),
      'void': () => const VoidOperationPayload(
        operationId: OperationId('cmd_dca'),
        baseRevision: 1,
        reason: 'Duplicate',
      ),
    };

    for (final MapEntry(key: name, value: payload) in scenarios.entries) {
      for (final point in FaultPoint.values) {
        test('$name: failure at ${point.name}', () async {
          await repo.commit('cmd_dca', dca(5000, fee: 50));
          await repo.commit('cmd_lunch', expense(120));
          final before = await dumpTables(ledger.db);
          final command = cmd('cmd_$name', payload(), 6);
          faults = (p, id) {
            if (p == point && id == command.id) throw const _Injected();
          };
          final events = <LedgerRevision>[];
          final sub = repo.commits.listen(events.add);
          if (point == FaultPoint.afterCommitBeforeAck) {
            // The commit happened; only the acknowledgement was lost.
            await expectLater(repo.run(command), throwsA(isA<_Injected>()));
            expect(events, [LedgerRevision(7)]);
            expect(await dumpTables(ledger.db), isNot(before));
          } else {
            expect(await repo.run(command), isA<StorageUnavailable>());
            expect(events, isEmpty);
            expect(await dumpTables(ledger.db), before);
          }
          faults = null;
          // A retry with the same ID and the old expected revision.
          final retry = await repo.run(command);
          expect(
            retry,
            point == FaultPoint.afterCommitBeforeAck
                ? isA<AlreadyCommitted>()
                : isA<Committed>(),
          );
          final receipt = switch (retry) {
            Committed(:final receipt) ||
            AlreadyCommitted(:final receipt) => receipt,
            _ => fail('unexpected ${describeResult(retry)}'),
          };
          expect(receipt.resultingRevision.value, 7);
          expect(await repo.run(command), isA<AlreadyCommitted>());
          expect((await repo.currentRevision()).value, 7);
          await sub.cancel();
        });
      }
    }
  });

  group('serialization', () {
    test('concurrent submitters serialize into contiguous revisions', () async {
      Future<CommandResult> submitWithReload(int i) async {
        while (true) {
          final result = await repo.run(
            cmd(
              'cmd_c$i',
              expense(10 + i),
              (await repo.currentRevision()).value,
            ),
          );
          if (result is Conflict &&
              result.reason == ConflictReason.staleRevision) {
            continue;
          }
          return result;
        }
      }

      final results = await Future.wait([
        for (var i = 0; i < 12; i++) submitWithReload(i),
      ]);
      final revisions = [
        for (final r in results)
          (r as Committed).receipt.resultingRevision.value,
      ]..sort();
      expect(revisions, [for (var v = 5; v <= 16; v++) v]);
      final s = await repo.snapshotNow();
      final spent = [for (var i = 0; i < 12; i++) 10 + i]
          .reduce((a, b) => a + b);
      expect(knownBalance(s, 'cash', day(3, 31)), baht(40000 - spent));
    });

    test('concurrent identical retries commit exactly once', () async {
      final command = cmd('cmd_dca', dca(5000, fee: 50), 4);
      final results = await Future.wait([
        for (var i = 0; i < 6; i++) repo.run(command),
      ]);
      expect(results.whereType<Committed>(), hasLength(1));
      expect(results.whereType<AlreadyCommitted>(), hasLength(5));
      final s = await repo.snapshotNow();
      expect(knownBalance(s, 'fund', day(3, 31)), baht(125000));
    });

    test(
      'concurrent new commands at one revision: one wins, others stale',
      () async {
        final results = await Future.wait([
          for (var i = 0; i < 5; i++) repo.run(cmd('cmd_s$i', expense(5), 4)),
        ]);
        expect(results.whereType<Committed>(), hasLength(1));
        expect(
          results.whereType<Conflict>().map((c) => c.reason),
          everyElement(ConflictReason.staleRevision),
        );
      },
    );

    test('no success or notification is visible before commit', () async {
      final events = <LedgerRevision>[];
      final sub = repo.commits.listen(events.add);
      final reachedEnd = Completer<void>();
      final release = Completer<void>();
      faults = (point, id) async {
        if (point == FaultPoint.afterReceiptBeforeCommit) {
          reachedEnd.complete();
          await release.future;
        }
      };
      var resolved = false;
      final pending = repo
          .run(cmd('cmd_dca', dca(5000), 4))
          .whenComplete(() => resolved = true);
      await reachedEnd.future;
      // Inside the transaction: receipt and bump written, not committed.
      final reader = repo.currentRevision();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(resolved, isFalse);
      expect(events, isEmpty);
      release.complete();
      expect(await pending, isA<Committed>());
      expect(events, [LedgerRevision(5)]);
      expect((await reader).value, 5, reason: 'reads queue behind the write');
      await sub.cancel();
    });

    test('quiesce waits for the in-flight commit, then refuses work', () async {
      final hold = Completer<void>();
      faults = (point, id) async {
        if (point == FaultPoint.beforeReceipt) await hold.future;
      };
      final pending = repo.run(cmd('cmd_dca', dca(5000), 4));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      var quiesced = false;
      final quiescing = repo.quiesce().then((_) => quiesced = true);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(quiesced, isFalse);
      expect(
        await repo.run(cmd('cmd_after', expense(1), 5)),
        isA<StorageUnavailable>(),
      );
      hold.complete();
      expect(await pending, isA<Committed>());
      await quiescing;
      final fresh = LedgerRepository(ledger.db);
      expect((await fresh.currentRevision()).value, 5);
    });
  });

  group('projection invalidation and drafts commit with the command', () {
    test('affected projections go stale only on commit', () async {
      final s = await repo.snapshotNow();
      final published = await repo.publishProjection(
        ProjectionRows(
          asOf: day(3, 31),
          balances: {
            for (final id in ['cash', 'bank', 'fund'])
              AccountId(id): balanceOf(s, id, day(3, 31)),
          },
          issues: const [],
        ),
        s.revision,
      );
      expect(published, isTrue);
      faults = (point, id) {
        if (point == FaultPoint.afterReceiptBeforeCommit) {
          throw const _Injected();
        }
      };
      await repo.run(cmd('cmd_lunch', expense(120), 4));
      Future<Map<String, bool>> staleness() async => {
        for (final row
            in await ledger.db.select(ledger.db.balanceProjection).get())
          row.accountId: row.stale,
      };
      expect(await staleness(), {'cash': false, 'bank': false, 'fund': false});
      faults = null;
      await repo.run(cmd('cmd_lunch', expense(120), 4));
      expect(await staleness(), {'cash': true, 'bank': false, 'fund': false});
    });

    test('a stale input revision is never published', () async {
      final s = await repo.snapshotNow();
      await repo.commit('cmd_lunch', expense(120));
      final published = await repo.publishProjection(
        ProjectionRows(asOf: day(3, 31), balances: const {}, issues: const []),
        s.revision,
      );
      expect(published, isFalse);
    });

    test('the draft is removed only when its command commits', () async {
      await ledger.db
          .into(ledger.db.drafts)
          .insert(
            DraftsCompanion.insert(
              id: 'draft_1',
              commandId: 'cmd_lunch',
              kind: 'command',
              formatVersion: 1,
              body: '{}',
              missingFields: '',
              reviewCodes: '',
              createdAtUtc: 1,
              updatedAtUtc: 1,
            ),
          );
      faults = (point, id) {
        if (point == FaultPoint.beforeReceipt) throw const _Injected();
      };
      final command = cmd('cmd_lunch', expense(120), 4);
      expect(
        await repo.run(command, clearDraftId: 'draft_1'),
        isA<StorageUnavailable>(),
      );
      expect(await ledger.db.select(ledger.db.drafts).get(), hasLength(1));
      faults = null;
      expect(
        await repo.run(command, clearDraftId: 'draft_1'),
        isA<Committed>(),
      );
      expect(await ledger.db.select(ledger.db.drafts).get(), isEmpty);
    });
  });

  group('Phase 3 review: committed history is sealed', () {
    Future<void> rejected(String sql) async {
      await expectLater(
        ledger.db.customStatement(sql),
        throwsA(anything),
        reason: sql,
      );
    }

    test('a committed revision accepts no new child rows', () async {
      await repo.commit('cmd_dca', dca(5000, fee: 50));
      final before = await dumpTables(ledger.db);
      await rejected(
        'INSERT INTO movements (operation_id, revision, position, account_id, '
        "amount_minor, amount_currency, role) VALUES ('open_bank', 1, 1, "
        "'bank', 99900, 'THB:2:1', 'opening')",
      );
      await rejected(
        'INSERT INTO observation_coverage (operation_id, revision, scope, '
        "disposition, position, covered_operation_id) VALUES ('open_bank', 1, "
        "'opening', 'included', 0, 'cmd_dca')",
      );
      await rejected(
        'INSERT INTO observations (operation_id, revision, account_id, '
        "target_minor, target_currency, kind) VALUES ('open_bank', 1, 'bank', "
        "1, 'THB:2:1', 'valuation')",
      );
      await rejected(
        'INSERT INTO ownership_evidence (operation_id, revision, account_id, '
        'whole_minor, whole_currency, share_numerator, share_denominator, '
        'owned_minor, owned_currency, exact_numerator, exact_denominator, '
        "was_rounded) VALUES ('open_bank', 1, 'bank', 1, 'THB:2:1', '1', '1', "
        "1, 'THB:2:1', '1', '1', 0)",
      );
      await rejected(
        'INSERT INTO transfer_details (operation_id, revision, '
        'source_account_id, destination_account_id, is_complete, '
        'source_amount_minor, source_amount_currency, destination_amount_minor, '
        "destination_amount_currency) VALUES ('open_bank', 1, 'bank', 'cash', "
        "1, 1, 'THB:2:1', 1, 'THB:2:1')",
      );
      expect(await dumpTables(ledger.db), before);
    });

    test(
      'account state cannot change without a new account revision',
      () async {
        await rejected(
          "UPDATE accounts SET name = 'Tampered' WHERE id = 'bank'",
        );
        await rejected("UPDATE accounts SET archived = 1 WHERE id = 'bank'");
        await rejected(
          "UPDATE accounts SET ticker_label = 'X' WHERE id = 'fund'",
        );
      },
    );

    test(
      'the snapshot cross-checks accounts against their revision row',
      () async {
        // Written through exclusive(): an unknown write drops the decoded
        // snapshot cache, so the next read decodes (and cross-checks) rows.
        await repo.exclusive((db) async {
          await db.customStatement('DROP TRIGGER accounts_pointer_update');
          await db.customStatement(
            "UPDATE accounts SET name = 'Tampered' WHERE id = 'bank'",
          );
        });
        await expectLater(
          repo.snapshotNow(),
          throwsA(isA<LedgerStorageFailure>()),
        );
      },
    );
  });

  group('Phase 3 review: projection rows are scoped per as-of date', () {
    test(
      'publishing one date keeps another; the reader reports both',
      () async {
        final s = await repo.snapshotNow();
        Future<bool> publish(CalendarDate asOf) => repo.publishProjection(
          ProjectionRows(
            asOf: asOf,
            balances: {
              for (final id in ['cash', 'bank'])
                AccountId(id): balanceOf(s, id, asOf),
            },
            issues: const [
              ReviewIssue(ReviewIssueCode.missingSelection, ['x']),
            ],
          ),
          s.revision,
        );
        expect(await publish(day(3, 15)), isTrue);
        expect(await publish(day(3, 31)), isTrue);
        final queries = LedgerQueries(repo);
        final mid = (await queries.publishedProjection(day(3, 15)))!;
        final end = (await queries.publishedProjection(day(3, 31)))!;
        expect(mid.inputRevision, s.revision);
        expect(end.balances.keys, {
          const AccountId('cash'),
          const AccountId('bank'),
        });
        expect(mid.issues.single.code, ReviewIssueCode.missingSelection);
        expect(mid.stale, isFalse);
        expect(await queries.publishedProjection(day(3, 1)), isNull);
        await repo.commit('cmd_lunch', expense(120));
        expect((await queries.publishedProjection(day(3, 31)))!.stale, isTrue);
      },
    );
  });

  group('Phase 3 re-review: projection cache', () {
    test('an undecodable cached projection row reads as no projection', () async {
      await ledger.db.customStatement(
        'INSERT INTO balance_projection (account_id, as_of, input_revision, '
        "stale, known, unknown_reason) VALUES ('cash', '2026-03-31', 4, 0, 0, "
        "'retiredReason')",
      );
      final queries = LedgerQueries(repo);
      expect(await queries.publishedProjection(day(3, 31)), isNull);
      expect(repo.isOpen, isTrue);
      expect((await repo.currentRevision()).value, 4);
    });

    test(
      'same-date overviews in other currencies publish identical rows',
      () async {
        Future<List<String>> rows() async => [
          for (final r
              in await ledger.db
                  .customSelect(
                    'SELECT account_id, input_revision, known, balance_minor '
                    'FROM balance_projection ORDER BY account_id',
                  )
                  .get())
            r.data.toString(),
          for (final r
              in await ledger.db
                  .customSelect(
                    'SELECT code, subjects FROM review_items ORDER BY id',
                  )
                  .get())
            r.data.toString(),
        ];
        final runners = [
          for (final currency in [thb, usd])
            ProjectionRunner(
              repository: repo,
              query: OverviewQuery(
                asOf: day(3, 31),
                reportingCurrency: currency,
              ),
              today: () => testToday,
              nowUtc: fixedClock,
            ),
        ];
        await runners[0].start();
        final first = await rows();
        await runners[1].start();
        expect(await rows(), first);
        for (final r in runners) {
          await r.close();
        }
      },
    );
  });

  test('tampering behind the repository is caught by the next full load '
      '(snapshot cache)', () async {
    await repo.snapshotNow(); // decoded and cached
    await ledger.db.customStatement('DROP TRIGGER accounts_pointer_update');
    await ledger.db.customStatement(
      "UPDATE accounts SET name = 'Tampered' WHERE id = 'bank'",
    );
    // Same session: the validated decode is reused (nothing wrote through
    // the repository). A fresh load, as after reopen, decodes and refuses.
    await expectLater(
      LedgerRepository(ledger.db).snapshotNow(),
      throwsA(isA<LedgerStorageFailure>()),
    );
  });

  test('a write queued behind a commit is never hidden by the advanced '
      'cache (performance review)', () async {
    await repo.snapshotNow(); // cache populated
    final committing = repo.run(cmd('cmd_lunch', expense(120), 4));
    // Queued right behind the submission; writes ledger rows the cache
    // cannot know about.
    final tampering = repo.exclusive((db) async {
      await db.customStatement('DROP TRIGGER accounts_pointer_update');
      await db.customStatement(
        "UPDATE accounts SET name = 'Tampered' WHERE id = 'bank'",
      );
    });
    expect(await committing, isA<Committed>());
    await tampering;
    await expectLater(
      repo.snapshotNow(),
      throwsA(isA<LedgerStorageFailure>()),
      reason: 'the read must decode the rows written after the commit',
    );
  });
}
