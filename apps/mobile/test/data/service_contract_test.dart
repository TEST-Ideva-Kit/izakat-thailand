// T019: the LedgerService boundary the UI uses, over a real encrypted
// database with injected Clock and IdGenerator (host). Synthetic data only.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/projection_runner.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/sales.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/templates.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';
import '../support/ledger_harness.dart';
import '../support/service_harness.dart';

void main() {
  late TempDataset ds;
  late TestStore store;
  late LedgerService service;
  late CounterIds ids;

  setUp(() async {
    ds = await TempDataset.create();
    store = TestStore(ds);
    await store.open();
    ids = CounterIds();
    service = LedgerService(store: store, clock: FixedClock(), ids: ids);
  });

  tearDown(() async {
    await store.close();
    await ds.delete();
  });

  Future<CommandResult> send(CommandPayload payload, {String? id}) async =>
      service.submit(
        LedgerCommand(
          id: CommandId(id ?? service.newId()),
          expectedRevision: await service.currentRevision(),
          payload: payload,
        ),
      );

  Future<CommandReceipt> ok(CommandPayload payload, {String? id}) async {
    final result = await send(payload, id: id);
    expect(result, isA<Committed>(), reason: describeResult(result));
    return (result as Committed).receipt;
  }

  Future<void> setUpAccounts() async {
    for (final (id, type) in [
      ('cash', 'cash'),
      ('bank', 'bank'),
      ('fund', 'investment'),
    ]) {
      await ok(
        CreateAccountPayload(
          accountId: AccountId(id),
          name: 'Synthetic $id',
          typeCode: type,
          currencyCode: 'THB',
        ),
      );
    }
    for (final (id, amount) in [
      ('cash', 40000),
      ('fund', 120000),
      ('bank', 9000),
    ]) {
      await ok(
        OpeningPayload(
          accountId: AccountId(id),
          amount: baht(amount),
          effectiveDate: on(3, 1),
        ),
        id: 'open_$id',
      );
    }
  }

  OverviewQuery overviewQuery() => OverviewQuery(
    asOf: day(3, 31),
    reportingCurrency: thb,
    cashFlowFrom: day(3, 1),
  );

  Future<OverviewState> settledOverview() async {
    final runner = store.session!.overview(overviewQuery());
    await runner.idle;
    return runner.latest!;
  }

  group('contracts', () {
    test(
      'submit, overview, history and loadEntry through the service',
      () async {
        await setUpAccounts();
        var state = await settledOverview();
        expect(state.view.aggregate.recordedWealth['THB'], baht(169000));

        await ok(
          EntryPayload(
            type: RoutineEntryType.income,
            accountId: const AccountId('cash'),
            amount: baht(300000),
            effectiveDate: on(3, 5),
          ),
          id: 'bonus',
        );
        await ok(
          EntryPayload(
            type: RoutineEntryType.expense,
            accountId: const AccountId('cash'),
            amount: baht(200),
            effectiveDate: on(3, 6),
          ),
          id: 'lunch',
        );
        state = await settledOverview();
        expect(state.pending, isFalse);
        expect(state.revision, await service.currentRevision());
        expect(state.view.aggregate.recordedWealth['THB'], baht(468800));
        expect(state.view.cashFlow!.income['THB'], baht(300000));
        expect(state.view.cashFlow!.expense['THB'], baht(200));

        final watched = await service.watchOverview(overviewQuery()).first;
        expect(watched.revision, state.revision);

        final history = await service.queryHistory(
          HistoryFilter(types: {EntryType.income, EntryType.expense}),
        );
        expect(
          [
            for (final e in (history as HistoryPage).entries)
              e.operationId.value,
          ],
          ['bonus', 'lunch'],
        );

        await ok(
          ReviseOperationPayload(
            operationId: const OperationId('lunch'),
            baseRevision: 1,
            reason: 'Was 250',
            replacement: EntryPayload(
              type: RoutineEntryType.expense,
              accountId: const AccountId('cash'),
              amount: baht(250),
              effectiveDate: on(3, 6),
            ),
          ),
        );
        final entry = await service.loadEntry(const OperationId('lunch'));
        expect(entry, isA<EntryFound>());
        final found = entry as EntryFound;
        expect(found.active.revision, 2);
        expect(found.history.map((r) => r.movements.single.amount), [
          baht(-200),
          baht(-250),
        ]);
        expect(
          found.active.recordedAtUtc,
          fixedClock(),
          reason: 'injected clock',
        );
        expect(
          await service.loadEntry(const OperationId('nope')),
          isA<EntryNotFound>(),
        );
      },
    );

    test('preview is not a write and revalidates on submit', () async {
      await setUpAccounts();
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(500),
          effectiveDate: on(3, 6),
        ),
        id: 'dinner',
      );
      final at = await service.currentRevision();
      final command = LedgerCommand(
        id: const CommandId('fix_dinner'),
        expectedRevision: at,
        payload: ReviseOperationPayload(
          operationId: const OperationId('dinner'),
          baseRevision: 1,
          reason: 'Was 400',
          replacement: EntryPayload(
            type: RoutineEntryType.expense,
            accountId: const AccountId('cash'),
            amount: baht(400),
            effectiveDate: on(3, 6),
          ),
        ),
      );
      final before = await store.session!.repository.currentRevision();
      final preview = await service.previewCorrection(command);
      expect(preview.canSubmit, isTrue);
      expect(
        preview.affectedAccounts.single.accountId,
        const AccountId('cash'),
      );
      expect(await store.session!.repository.currentRevision(), before);

      // Another change lands first: the reviewed preview is stale.
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('bank'),
          amount: baht(10),
          effectiveDate: on(3, 7),
        ),
      );
      final stale = await service.submit(command);
      expect((stale as Conflict).reason, ConflictReason.staleRevision);
      final again = await service.previewCorrection(command);
      expect(again.canSubmit, isFalse, reason: 'old revision: reload preview');

      final reloaded = LedgerCommand(
        id: command.id,
        expectedRevision: await service.currentRevision(),
        payload: command.payload,
      );
      expect((await service.previewCorrection(reloaded)).canSubmit, isTrue);
      expect(await service.submit(reloaded), isA<Committed>());
    });

    test(
      'account rules: immutable currency, archive keeps the balance',
      () async {
        await setUpAccounts();
        final changed = await send(
          const UpdateAccountPayload(
            accountId: AccountId('cash'),
            baseRevision: 1,
            reason: 'Wrong currency',
            currencyCode: 'USD',
          ),
        );
        expect(
          (changed as ValidationFailed).errors.single.code,
          FieldErrorCode.currencyImmutable,
        );
        await ok(
          const ArchiveAccountPayload(
            accountId: AccountId('bank'),
            baseRevision: 1,
            reason: 'Closed synthetic account',
          ),
        );
        final state = await settledOverview();
        expect(state.view.aggregate.recordedWealth['THB'], baht(169000));
        final stale = await send(
          const ArchiveAccountPayload(
            accountId: AccountId('bank'),
            baseRevision: 1,
            reason: 'again',
            archived: false,
          ),
        );
        expect((stale as Conflict).reason, ConflictReason.staleRevision);
      },
    );

    test('ownership evidence converts once; selections go stale', () async {
      await ok(
        const CreateAccountPayload(
          accountId: AccountId('joint'),
          name: 'Synthetic joint',
          typeCode: 'bank',
          currencyCode: 'THB',
        ),
      );
      await ok(
        ConfirmOwnershipPayload(
          opening: OpeningPayload(
            accountId: const AccountId('joint'),
            amount: baht(50000),
            effectiveDate: on(3, 1),
          ),
          wholeValue: baht(100000),
          share: Ratio.ints(1, 2),
        ),
      );
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('joint'),
          amount: baht(5000),
          effectiveDate: on(3, 3),
        ),
      );
      var state = await settledOverview();
      expect(
        (state.view.balances[const AccountId('joint')] as KnownBalance).amount,
        baht(45000),
      );
      final rows = await store.session!.repository.exclusive(
        (db) => db.select(db.ownershipEvidenceTable).get(),
      );
      expect(rows.single.ownedMinor, baht(50000).minorUnits);

      await ok(
        ConfirmSelectionPayload(
          selectionId: 'sel_joint',
          accountId: const AccountId('joint'),
          effectiveDate: on(3, 4),
          mode: SelectionMode.specified,
          specifiedAmount: baht(30000),
        ),
      );
      state = await settledOverview();
      expect(state.view.aggregate.selectedKnownSubtotal['THB'], baht(30000));
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('joint'),
          amount: baht(1),
          effectiveDate: on(3, 9),
        ),
      );
      state = await settledOverview();
      expect(
        state.view.aggregate.selectionIssues.map((i) => i.code),
        contains(ReviewIssueCode.staleSelection),
      );
      expect(state.view.aggregate.selectedKnownSubtotal['THB'], isNull);
    });

    test('a representation switch needs a matching reconciliation', () async {
      for (final id in ['port', 'h1', 'h2']) {
        await ok(
          CreateAccountPayload(
            accountId: AccountId(id),
            name: 'Synthetic $id',
            typeCode: 'investment',
            currencyCode: 'THB',
          ),
        );
      }
      for (final (id, amount) in [
        ('port', 100000),
        ('h1', 60000),
        ('h2', 40000),
      ]) {
        await ok(
          OpeningPayload(
            accountId: AccountId(id),
            amount: baht(amount),
            effectiveDate: on(3, 1),
          ),
        );
      }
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
      final state = await settledOverview();
      expect(state.view.aggregate.recordedWealth['THB'], baht(100000));
      expect(state.view.aggregate.alternativeAccounts, [
        const AccountId('port'),
      ]);

      await ok(
        EntryPayload(
          type: RoutineEntryType.income,
          accountId: const AccountId('h1'),
          amount: baht(10000),
          effectiveDate: on(3, 12),
        ),
      );
      final mismatch = await send(
        SwitchAggregationPayload(
          revisionId: 'agg3',
          groupId: 'grp',
          effectiveDate: day(3, 20),
          representation: Representation.total,
        ),
      );
      expect(
        (mismatch as NeedsReview).issues.single.code,
        ReviewIssueCode.representationSwitchUnreconciled,
      );
    });

    test('future dates stay drafts; unknown payloads are refused', () async {
      await setUpAccounts();
      final future = await send(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(10),
          effectiveDate: on(4, 2),
        ),
      );
      expect(
        (future as NeedsReview).issues.single.code,
        ReviewIssueCode.futureDate,
      );
      final unknown = await send(TestAccountsPayload([account('x')]));
      expect(unknown, isA<ValidationFailed>());
    });
  });

  group('encrypted drafts', () {
    test('saving a draft changes no revision; failure keeps it; the stable '
        'ID survives reopen and commits once', () async {
      await setUpAccounts();
      final revision = await service.currentRevision();
      final draft = service.newEntryDraft(
        RoutineEntryType.expense,
        recentAccount: const AccountId('cash'),
      );
      final body = draft.body as EntryDraftBody;
      final filled = LedgerDraft(
        id: draft.id,
        commandId: draft.commandId,
        body: EntryDraftBody(
          body.draft.edit(amount: baht(321), date: day(3, 15)),
        ),
        createdAtUtc: draft.createdAtUtc,
        updatedAtUtc: draft.updatedAtUtc,
      );
      expect(await service.saveDraft(filled), DraftSaveResult.saved);
      expect(await service.currentRevision(), revision);

      // Storage fails mid-submit: nothing commits, the draft stays.
      store.faults = (point, id) {
        if (point == FaultPoint.beforeReceipt) throw StateError('disk');
      };
      expect(
        await service.submitDraft(draft.id, expectedRevision: revision),
        isA<StorageUnavailable>(),
      );
      store.faults = null;
      expect(await service.loadDraft(draft.id), isNotNull);

      // Locked / backgrounded: calls are refused; persisted drafts untouched.
      await store.close();
      expect(
        await service.submitDraft(draft.id, expectedRevision: revision),
        isA<StorageUnavailable>(),
      );
      expect(
        await service.saveDraft(filled),
        DraftSaveResult.storageUnavailable,
      );
      await expectLater(
        service.drafts(),
        throwsA(isA<LedgerStoreUnavailable>()),
      );

      await store.open();
      final restored = (await service.loadDraft(draft.id))!;
      expect(restored.commandId, draft.commandId);
      final restoredEntry = (restored.body as EntryDraftBody).draft;
      expect(restoredEntry.amount, baht(321));
      expect(restoredEntry.date, day(3, 15));
      expect(restoredEntry.dateSource, DateEvidenceSource.userEntered);

      final committed = await service.submitDraft(
        draft.id,
        expectedRevision: revision,
      );
      expect(committed, isA<Committed>(), reason: describeResult(committed));
      expect(await service.loadDraft(draft.id), isNull);
      final receipt = (committed as Committed).receipt;
      expect(receipt.operationIds, [OperationId(draft.commandId.value)]);

      // A retry of the same submission (for example after a lost
      // acknowledgement) returns the original receipt, even at a newer
      // revision.
      final command = (submitDraft(
        restoredEntry,
        expectedRevision: revision,
        today: testToday,
      ) as DraftReady).command;
      final retry = await service.submit(command);
      expect(retry, isA<AlreadyCommitted>());
      expect(
        (retry as AlreadyCommitted).receipt.resultingRevision,
        receipt.resultingRevision,
      );
    });

    test('pasted ambiguous date text keeps the draft unsubmittable', () async {
      await setUpAccounts();
      final draft = service.newEntryDraft(
        RoutineEntryType.expense,
        recentAccount: const AccountId('cash'),
      );
      final pending = LedgerDraft(
        id: draft.id,
        commandId: draft.commandId,
        body: EntryDraftBody(
          (draft.body as EntryDraftBody).draft.edit(amount: baht(20)),
          pendingDateText: '03/04/2026',
        ),
        reviewCodes: const [ReviewIssueCode.ambiguousDate],
        createdAtUtc: draft.createdAtUtc,
        updatedAtUtc: draft.updatedAtUtc,
      );
      await service.saveDraft(pending);
      final result = await service.submitDraft(
        draft.id,
        expectedRevision: await service.currentRevision(),
      );
      expect(
        (result as NeedsReview).issues.single.code,
        ReviewIssueCode.ambiguousDate,
      );
      final loaded = (await service.loadDraft(draft.id))!;
      expect((loaded.body as EntryDraftBody).pendingDateText, '03/04/2026');
      expect(loaded.missingFields, ['effectiveDate']);
      expect(loaded.reviewCodes, [ReviewIssueCode.ambiguousDate]);
    });

    test('command drafts round-trip with the same payload digest', () {
      final payloads = <CommandPayload>[
        EntryPayload(
          type: RoutineEntryType.refund,
          accountId: const AccountId('cash'),
          amount: baht(200),
          effectiveDate: at(3, 6, 9, 15),
          source: EntrySource.pasted,
          linkedOperationId: const OperationId('dinner'),
          note: 'Synthetic',
        ),
        TransferPayload(
          source: const TrackedEndpoint(AccountId('bank')),
          destination: const UntrackedEndpoint('Other own account'),
          sourceAmount: baht(3500),
          destinationAmount: dollars(100),
          effectiveDate: on(3, 15),
          fee: baht(10),
          confirmRebaseAccounts: {const AccountId('bank')},
        ),
        TransferReversalPayload(
          originalOperationId: const OperationId('t1'),
          amount: baht(10),
          effectiveDate: on(3, 16),
        ),
        ResolveTransferPayload(
          operationId: const OperationId('t1'),
          baseRevision: 1,
          accountId: const AccountId('wallet'),
          reason: 'Linked',
          counterpartAmount: dollars(100),
          confirmRebase: true,
        ),
        ObservationPayload(
          accountId: const AccountId('fund'),
          target: baht(128000),
          kind: ObservationKind.valuation,
          effectiveDate: on(3, 20),
          coverage: ObservationCoverage(
            included: const [OperationId('a')],
            excluded: const [OperationId('b')],
            priorObservation: const OperationId('c'),
          ),
        ),
        OpeningPayload(
          accountId: const AccountId('cash'),
          amount: baht(0),
          effectiveDate: on(3, 1),
        ),
        SalePayload(
          saleKind: SaleKind.partial,
          investmentAccountId: const AccountId('fund'),
          cashAccountId: const AccountId('bank'),
          recordedPreSaleBalance: baht(100000),
          removedValue: baht(20000),
          netProceeds: baht(21900),
          fee: baht(100),
          feeConfirmed: true,
          effectiveDate: on(3, 21),
        ),
        ReviseOperationPayload(
          operationId: const OperationId('x'),
          baseRevision: 2,
          reason: 'Fix',
          replacement: OpeningPayload(
            accountId: const AccountId('cash'),
            amount: baht(1),
            effectiveDate: on(3, 1),
          ),
        ),
        const VoidOperationPayload(
          operationId: OperationId('x'),
          baseRevision: 3,
          reason: 'Gone',
        ),
      ];
      for (final payload in payloads) {
        final json = jsonDecode(jsonEncode(encodePayload(payload)));
        final decoded = decodePayload(json as Map<String, Object?>);
        expect(
          canonicalEncode([decoded.kind, decoded]),
          canonicalEncode([payload.kind, payload]),
          reason: payload.kind.name,
        );
      }
    });

    test(
      'settings are allowlisted and stored in the encrypted database',
      () async {
        final drafts = store.session!.drafts;
        await drafts.writeSetting(LocalSetting.language, 'th');
        await drafts.writeSetting(LocalSetting.lastAccountId, 'cash');
        await store.close();
        await store.open();
        expect(
          await store.session!.drafts.readSetting(LocalSetting.language),
          'th',
        );
        expect(
          await store.session!.drafts.readSetting(LocalSetting.lastAccountId),
          'cash',
        );
      },
    );
  });

  group('Phase 3 review', () {
    test(
      'an overview runner is closed after its last listener leaves',
      () async {
        await setUpAccounts();
        final session = store.session!;
        final first = service.watchOverview(overviewQuery()).listen((_) {});
        final second = service.watchOverview(overviewQuery()).listen((_) {});
        await pumpEventQueue();
        expect(session.activeOverviews, 1);
        await first.cancel();
        await pumpEventQueue();
        expect(session.activeOverviews, 1);
        await second.cancel();
        for (var i = 0; i < 50 && session.activeOverviews > 0; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(session.activeOverviews, 0);
      },
    );

    test('a draft submits against the revision the user saw', () async {
      await setUpAccounts();
      final seen = await service.currentRevision();
      final draft = service.newEntryDraft(
        RoutineEntryType.expense,
        recentAccount: const AccountId('cash'),
      );
      final filled = LedgerDraft(
        id: draft.id,
        commandId: draft.commandId,
        body: EntryDraftBody(
          (draft.body as EntryDraftBody).draft.edit(amount: baht(42)),
        ),
        createdAtUtc: draft.createdAtUtc,
        updatedAtUtc: draft.updatedAtUtc,
      );
      await service.saveDraft(filled);
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(1),
          effectiveDate: on(3, 9),
        ),
      );
      final stale = await service.submitDraft(draft.id, expectedRevision: seen);
      expect((stale as Conflict).reason, ConflictReason.staleRevision);
      expect(await service.loadDraft(draft.id), isNotNull);
      final fresh = await service.submitDraft(
        draft.id,
        expectedRevision: await service.currentRevision(),
      );
      expect(fresh, isA<Committed>());
    });
  });

  group('Phase 3 re-review', () {
    test(
      'an undecodable draft is not fatal; the ledger keeps working',
      () async {
        await setUpAccounts();
        final session = store.session!;
        await session.repository.exclusive(
          (db) => db.customStatement(
            'INSERT INTO drafts (id, command_id, kind, format_version, body, '
            'missing_fields, review_codes, created_at_utc, updated_at_utc) '
            "VALUES ('d_bad', 'c_bad', 'command', 1, "
            '\'{"type":"void","operation":"x","base":1,"reason":"r"}\', '
            "'', 'retiredCode', 1, 1)",
          ),
        );
        await session.repository.exclusive(
          (db) => db.customStatement(
            'INSERT INTO drafts (id, command_id, kind, format_version, body, '
            'missing_fields, review_codes, created_at_utc, updated_at_utc) '
            "VALUES ('d_new', 'c_new', 'command', 9, '{}', '', '', 1, 1)",
          ),
        );
        expect(await service.drafts(), isEmpty);
        expect(await service.unreadableDrafts(), ['d_bad', 'd_new']);
        expect(await service.lookupDraft('d_bad'), isA<DraftUnreadable>());
        expect(await service.lookupDraft('nope'), isA<DraftMissing>());
        final submitted = await service.submitDraft(
          'd_bad',
          expectedRevision: await service.currentRevision(),
        );
        expect(submitted, isA<ValidationFailed>());
        expect(session.repository.isOpen, isTrue);
        expect(session.repository.failure, isNull);
        expect(await service.currentRevision(), isNotNull);
        expect(
          await send(
            EntryPayload(
              type: RoutineEntryType.expense,
              accountId: const AccountId('cash'),
              amount: baht(1),
              effectiveDate: on(3, 9),
            ),
          ),
          isA<Committed>(),
        );
        // The user can discard it explicitly.
        await session.drafts.delete('d_bad');
        expect(await service.unreadableDrafts(), ['d_new']);
      },
    );

    test('re-supplied rate evidence that differs only in registry version '
        'is a validation error, not a fatal failure', () async {
      await setUpAccounts();
      await ok(
        const CreateAccountPayload(
          accountId: AccountId('usd'),
          name: 'Synthetic USD',
          typeCode: 'eWallet',
          currencyCode: 'USD',
        ),
      );
      await ok(
        OpeningPayload(
          accountId: const AccountId('usd'),
          amount: dollars(10),
          effectiveDate: on(3, 1),
        ),
      );
      RateEvidence rate(int registryVersion) => RateEvidence(
        id: 'rate_0315',
        rate: (FxRate.of(
          Currency.fromPersisted('USD', 2, registryVersion: registryVersion)!,
          thb,
          Ratio.ints(35, 1),
        ) as MoneyOk<FxRate>).value,
        asOf: day(3, 15),
        origin: RateOrigin.userSupplied,
        source: 'Synthetic bank board',
        recordedAtUtc: fixedClock(),
      );
      TransferPayload fx(RateEvidence evidence, int thbAmount) =>
          TransferPayload(
            source: const TrackedEndpoint(AccountId('bank')),
            destination: const TrackedEndpoint(AccountId('usd')),
            sourceAmount: baht(thbAmount),
            destinationAmount: dollars(thbAmount ~/ 35),
            suppliedRate: evidence,
            effectiveDate: on(3, 15),
          );
      await ok(fx(rate(1), 350));
      final result = await send(fx(rate(2), 700));
      expect(result, isA<ValidationFailed>(), reason: describeResult(result));
      expect(
        (result as ValidationFailed).errors.single,
        const FieldError('suppliedRate', FieldErrorCode.invalidLink),
      );
      expect(store.session!.repository.isOpen, isTrue);
      expect(await send(fx(rate(1), 700)), isA<Committed>());
    });

    test(
      'watching a closed session reports unavailable, creates nothing',
      () async {
        final session = store.session!;
        await session.close();
        await expectLater(
          session.watch(overviewQuery()),
          emitsInOrder([emitsError(isA<LedgerStoreUnavailable>()), emitsDone]),
        );
        expect(session.activeOverviews, 0);
      },
    );
  });

  test('a draft re-saved during submission survives the commit (final '
      'review)', () async {
    await setUpAccounts();
    final draft = service.newEntryDraft(
      RoutineEntryType.expense,
      recentAccount: const AccountId('cash'),
    );
    await service.saveDraft(
      LedgerDraft(
        id: draft.id,
        commandId: draft.commandId,
        body: EntryDraftBody(
          (draft.body as EntryDraftBody).draft.edit(amount: baht(50)),
        ),
        createdAtUtc: draft.createdAtUtc,
        updatedAtUtc: draft.updatedAtUtc,
      ),
    );
    // A newer save lands after the draft was loaded for submission.
    store.faults = (point, id) async {
      if (point == FaultPoint.beforeWrite) {
        await store.ledger.db.customStatement(
          'UPDATE drafts SET updated_at_utc = updated_at_utc + 1 WHERE id = ?',
          [draft.id],
        );
      }
    };
    final result = await service.submitDraft(
      draft.id,
      expectedRevision: await service.currentRevision(),
    );
    store.faults = null;
    expect(result, isA<Committed>());
    expect(
      await service.loadDraft(draft.id),
      isNotNull,
      reason: 'the newer draft is kept',
    );
  });

  test('the overview memo keeps only the current revision and is cleared '
      'when the session closes (performance review)', () async {
    await setUpAccounts();
    final session = store.session!;
    final queries = session.queries;
    final march = OverviewQuery(asOf: day(3, 31), reportingCurrency: thb);
    final april = OverviewQuery(asOf: day(3, 15), reportingCurrency: thb);
    await queries.overview(
      march,
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    await queries.overview(
      april,
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    expect(queries.cachedOverviews, 2);
    await ok(
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: baht(1),
        effectiveDate: on(3, 9),
      ),
    );
    await queries.overview(
      march,
      today: testToday,
      recordedAtUtc: fixedClock(),
    );
    expect(queries.cachedOverviews, 1, reason: 'older revisions are evicted');
    await session.close();
    expect(queries.cachedOverviews, 0, reason: 'cleared with the session');
  });
}
