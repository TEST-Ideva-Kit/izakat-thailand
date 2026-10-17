// LedgerService read surface and local-label writes (for the UI stories),
// over a real encrypted database through the same service boundary the UI
// uses. Synthetic data only.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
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

  setUp(() async {
    ds = await TempDataset.create();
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

  Future<CommandResult> send(CommandPayload payload, {String? id}) async =>
      service.submit(
        LedgerCommand(
          id: CommandId(id ?? service.newId()),
          expectedRevision: await service.currentRevision(),
          payload: payload,
        ),
      );

  Future<void> ok(CommandPayload payload, {String? id}) async {
    final result = await send(payload, id: id);
    expect(result, isA<Committed>(), reason: describeResult(result));
  }

  Future<void> account(String id, String type) => ok(
    CreateAccountPayload(
      accountId: AccountId(id),
      name: 'Synthetic $id',
      typeCode: type,
      currencyCode: 'THB',
    ),
  );

  Future<void> opening(String id, int whole) => ok(
    OpeningPayload(
      accountId: AccountId(id),
      amount: baht(whole),
      effectiveDate: on(3, 1),
    ),
    id: 'open_$id',
  );

  group('readLedgerView', () {
    test('accounts, openings, ownership, selections and groups at one '
        'revision', () async {
      await account('cash', 'cash');
      await account('joint', 'bank');
      await ok(
        const CreateAccountPayload(
          accountId: AccountId('fund'),
          name: 'Synthetic fund',
          typeCode: 'investment',
          currencyCode: 'THB',
          investmentSubtype: 'Retirement',
          tickerLabel: 'SYN-RMF',
        ),
      );
      for (final id in ['port', 'h1', 'h2']) {
        await account(id, 'investment');
      }
      await opening('cash', 40000);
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
        id: 'open_joint',
      );
      for (final (id, amount) in [
        ('port', 100000),
        ('h1', 60000),
        ('h2', 40000),
      ]) {
        await opening(id, amount);
      }
      await ok(
        ConfirmSelectionPayload(
          selectionId: 'sel1',
          accountId: const AccountId('cash'),
          effectiveDate: on(3, 2),
          mode: SelectionMode.specified,
          specifiedAmount: baht(10000),
        ),
      );
      await ok(
        ConfirmSelectionPayload(
          selectionId: 'sel2',
          accountId: const AccountId('cash'),
          effectiveDate: on(3, 20),
          mode: SelectionMode.full,
          priorRevisionId: 'sel1',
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
        const ArchiveAccountPayload(
          accountId: AccountId('h2'),
          baseRevision: 1,
          reason: 'Synthetic archive',
        ),
      );

      final march5 = await service.readLedgerView(asOf: day(3, 5));
      expect(march5.revision, await service.currentRevision());
      expect(march5.accounts.map((a) => a.account.id.value), [
        'cash',
        'fund',
        'h1',
        'h2',
        'joint',
        'port',
      ]);
      final cash = march5.account(const AccountId('cash'))!;
      expect(cash.openingAmount, baht(40000));
      expect(cash.hasConfirmedOperation, isTrue);
      expect((cash.balance as KnownBalance).amount, baht(40000));
      expect(cash.governingSelection!.id, 'sel1');
      expect(cash.selectionValue, isA<SelectedAmount>());
      expect(cash.selectionHistory.map((s) => s.id), ['sel1', 'sel2']);
      final fund = march5.account(const AccountId('fund'))!;
      expect(fund.account.investmentSubtype, 'Retirement');
      expect(fund.account.tickerLabel, 'SYN-RMF');
      expect(fund.opening, isNull);
      expect(fund.hasConfirmedOperation, isFalse);
      expect(fund.balance, isA<UnknownBalance>(), reason: 'never zero');
      expect(fund.selectionValue, isA<NoSelection>());
      final joint = march5.account(const AccountId('joint'))!;
      expect(joint.ownership!.wholeValue, baht(100000));
      expect(joint.ownership!.ownedAmount, baht(50000));
      final h2 = march5.account(const AccountId('h2'))!;
      expect(h2.account.archived, isTrue);
      expect(h2.accountRevision, 2);
      expect(h2.groupId, 'grp');
      expect(
        march5.routineAccounts.map((a) => a.account.id.value),
        isNot(contains('h2')),
      );
      final group = march5.groups.single;
      expect(group.active!.id, 'agg1');
      expect(group.history.map((r) => r.id), ['agg1', 'agg2']);

      final march25 = await service.readLedgerView(asOf: day(3, 25));
      expect(march25.groups.single.active!.id, 'agg2');
      expect(
        march25.account(const AccountId('cash'))!.governingSelection!.id,
        'sel2',
      );
    });

    test('a locked or closed session is LedgerStoreUnavailable', () async {
      await store.close();
      await expectLater(
        service.readLedgerView(asOf: day(3, 31)),
        throwsA(isA<LedgerStoreUnavailable>()),
      );
      await expectLater(
        service.readOperation(const OperationId('x')),
        throwsA(isA<LedgerStoreUnavailable>()),
      );
      await expectLater(
        service.listCategories(),
        throwsA(isA<LedgerStoreUnavailable>()),
      );
      expect(
        await service.saveCategory(id: 'food', name: 'Food'),
        LocalWriteResult.storageUnavailable,
      );
    });
  });

  group('readOperation', () {
    setUp(() async {
      await account('cash', 'cash');
      await account('bank', 'bank');
      await account('fund', 'investment');
      await opening('cash', 40000);
      await opening('bank', 300000);
      await opening('fund', 120000);
    });

    test('transfer details, audit chain and linked dependents', () async {
      await ok(
        TransferPayload(
          source: const TrackedEndpoint(AccountId('bank')),
          destination: const TrackedEndpoint(AccountId('fund')),
          sourceAmount: baht(5000),
          fee: baht(50),
          effectiveDate: on(3, 10),
        ),
        id: 'dca',
      );
      final dca = (await service.readOperation(const OperationId('dca')))!;
      expect(dca.transfer!.fee, baht(50));
      expect(dca.transfer!.destinationAmount, baht(5000));
      expect(dca.history, hasLength(1));

      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(1000),
          effectiveDate: on(3, 11),
        ),
        id: 'dinner',
      );
      await ok(
        EntryPayload(
          type: RoutineEntryType.refund,
          accountId: const AccountId('cash'),
          amount: baht(200),
          effectiveDate: on(3, 12),
          linkedOperationId: const OperationId('dinner'),
        ),
        id: 'refund',
      );
      await ok(
        ReviseOperationPayload(
          operationId: const OperationId('dinner'),
          baseRevision: 1,
          reason: 'Was 1,100',
          replacement: EntryPayload(
            type: RoutineEntryType.expense,
            accountId: const AccountId('cash'),
            amount: baht(1100),
            effectiveDate: on(3, 11),
          ),
        ),
      );
      final dinner = (await service.readOperation(
        const OperationId('dinner'),
      ))!;
      expect(dinner.active.revision, 2);
      expect(dinner.history.map((r) => r.reason), [null, 'Was 1,100']);
      expect(dinner.dependents.single.operationId, const OperationId('refund'));
      expect(dinner.adjustment, isNull);
      expect(await service.readOperation(const OperationId('nope')), isNull);
    });

    test('remainingReversible for entries and transfers, null when not '
        'applicable', () async {
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(1000),
          effectiveDate: on(3, 11),
        ),
        id: 'dinner',
      );
      expect(
        (await service.readOperation(const OperationId('dinner')))!
            .remainingReversible,
        baht(1000),
      );
      await ok(
        EntryPayload(
          type: RoutineEntryType.refund,
          accountId: const AccountId('cash'),
          amount: baht(200),
          effectiveDate: on(3, 12),
          linkedOperationId: const OperationId('dinner'),
        ),
        id: 'refund',
      );
      expect(
        (await service.readOperation(const OperationId('dinner')))!
            .remainingReversible,
        baht(800),
      );
      // The refund itself and an opening offer nothing to reverse.
      expect(
        (await service.readOperation(const OperationId('refund')))!
            .remainingReversible,
        isNull,
      );
      expect(
        (await service.readOperation(const OperationId('open_cash')))!
            .remainingReversible,
        isNull,
      );

      await ok(
        TransferPayload(
          source: const TrackedEndpoint(AccountId('bank')),
          destination: const TrackedEndpoint(AccountId('fund')),
          sourceAmount: baht(5000),
          effectiveDate: on(3, 10),
        ),
        id: 'dca',
      );
      await ok(
        TransferReversalPayload(
          originalOperationId: const OperationId('dca'),
          amount: baht(1500),
          effectiveDate: on(3, 13),
        ),
        id: 'back',
      );
      expect(
        (await service.readOperation(const OperationId('dca')))!
            .remainingReversible,
        baht(3500),
      );

      // A voided entry is no longer reversible.
      await ok(
        VoidOperationPayload(
          operationId: const OperationId('refund'),
          baseRevision: 1,
          reason: 'Entered twice',
        ),
      );
      await ok(
        VoidOperationPayload(
          operationId: const OperationId('dinner'),
          baseRevision: 1,
          reason: 'Not mine',
        ),
      );
      expect(
        (await service.readOperation(const OperationId('dinner')))!
            .remainingReversible,
        isNull,
      );
    });

    test('an observation carries its derived adjustment', () async {
      await ok(
        ObservationPayload(
          accountId: const AccountId('fund'),
          target: baht(128000),
          kind: ObservationKind.valuation,
          effectiveDate: on(3, 20),
        ),
        id: 'val',
      );
      final view = (await service.readOperation(const OperationId('val')))!;
      expect(view.observation!.target, baht(128000));
      expect(view.adjustment!.delta, baht(8000));
      expect(view.adjustment!.resolved, isTrue);
    });
  });

  group('drafts', () {
    test(
      'readDrafts lists unreadable IDs; discardDraft removes any draft',
      () async {
        final draft = service.newEntryDraft(RoutineEntryType.expense);
        await service.saveDraft(draft);
        await store.session!.repository.exclusive(
          (db) => db.customStatement(
            'INSERT INTO drafts (id, command_id, kind, format_version, body, '
            'missing_fields, review_codes, created_at_utc, updated_at_utc) '
            "VALUES ('d_bad', 'c_bad', 'command', 9, '{}', '', '', 1, 1)",
          ),
        );
        final listing = await service.readDrafts();
        expect(listing.drafts.map((d) => d.id), [draft.id]);
        expect(listing.unreadableIds, ['d_bad']);
        expect(await service.discardDraft('d_bad'), LocalWriteResult.saved);
        expect((await service.readDrafts()).unreadableIds, isEmpty);
      },
    );
  });

  group('categories', () {
    setUp(() async {
      await account('cash', 'cash');
      await opening('cash', 40000);
    });

    test('save, rename and archive; history keeps the label', () async {
      expect(
        await service.saveCategory(id: 'food', name: ' Food '),
        LocalWriteResult.saved,
      );
      final revision = await service.currentRevision();
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(120),
          effectiveDate: on(3, 5),
          categoryId: 'food',
        ),
        id: 'lunch',
      );
      expect(
        await service.saveCategory(id: 'food', name: 'Meals'),
        LocalWriteResult.saved,
      );
      expect(await service.archiveCategory('food'), LocalWriteResult.saved);
      expect(
        (await service.currentRevision()).value,
        revision.value + 1,
        reason: 'label edits change no ledger revision',
      );
      final labels = await service.listCategories();
      expect(labels.single.name, 'Meals');
      expect(labels.single.archived, isTrue);
      final lunch = (await service.readOperation(const OperationId('lunch')))!;
      expect(lunch.active.categoryId, 'food');
      expect(await service.archiveCategory('nope'), LocalWriteResult.invalid);
      expect(
        await service.saveCategory(id: 'bad id', name: 'x'),
        LocalWriteResult.invalid,
      );
      expect(
        await service.saveCategory(id: 'blank', name: '  '),
        LocalWriteResult.invalid,
      );
    });

    test('an entry may reference only an existing category', () async {
      final result = await send(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(1),
          effectiveDate: on(3, 5),
          categoryId: 'missing',
        ),
      );
      expect(
        (result as ValidationFailed).errors.single,
        const FieldError('categoryId', FieldErrorCode.invalidLink),
      );
    });
  });

  group('templates and occurrences', () {
    late EntryTemplate salary;

    setUp(() async {
      await account('cash', 'cash');
      // Opened before the first occurrence (2026-01-25).
      await ok(
        OpeningPayload(
          accountId: const AccountId('cash'),
          amount: baht(40000),
          effectiveDate: on(1, 1),
        ),
        id: 'open_cash',
      );
      await service.saveCategory(id: 'pay', name: 'Pay');
      salary = (validateTemplate(
        id: 'tpl_salary',
        name: 'Salary',
        type: RoutineEntryType.income,
        accountId: const AccountId('cash'),
        amount: baht(30000),
        categoryId: 'pay',
        recurrence: MonthlyRecurrence(
          dayOfMonth: 25,
          startsOn: CalendarDate(2026, 1, 25),
        ),
      ) as Valid<EntryTemplate>).value;
      expect(await service.saveTemplate(salary), LocalWriteResult.saved);
    });

    test('save, edit, list, archive; references must exist', () async {
      expect(
        await service.saveTemplate(salary.edit(name: 'Monthly salary')),
        LocalWriteResult.saved,
      );
      var listing = await service.listTemplates();
      expect(listing.templates.single.template.name, 'Monthly salary');
      expect(listing.templates.single.template.amount, baht(30000));
      expect(listing.templates.single.template.recurrence!.dayOfMonth, 25);
      expect(
        await service.archiveTemplate('tpl_salary'),
        LocalWriteResult.saved,
      );
      listing = await service.listTemplates();
      expect(listing.templates.single.archived, isTrue);
      final orphan = (validateTemplate(
        id: 'tpl_orphan',
        name: 'Orphan',
        type: RoutineEntryType.expense,
        accountId: const AccountId('missing'),
      ) as Valid<EntryTemplate>).value;
      expect(await service.saveTemplate(orphan), LocalWriteResult.invalid);
      await store.session!.repository.exclusive(
        (db) => db.customStatement(
          'INSERT INTO templates (id, name, type, amount_minor, '
          "amount_currency, archived, updated_at_utc) VALUES ('tpl_bad', "
          "'Bad', 'expense', 100, 'BAD', 0, 1)",
        ),
      );
      expect((await service.listTemplates()).unreadableIds, ['tpl_bad']);
    });

    test('occurrences: drafted once, dismissed never resurrected', () async {
      var due = await service.dueTemplateOccurrences();
      expect(due.map((o) => o.id), [
        'tpl_salary@2026-01-25',
        'tpl_salary@2026-02-25',
        'tpl_salary@2026-03-25',
      ]);
      final drafted = await service.draftFromOccurrence(
        'tpl_salary@2026-01-25',
      );
      final draft = (drafted as OccurrenceDrafted).draft;
      final entry = (draft.body as EntryDraftBody).draft;
      expect(entry.templateId, 'tpl_salary');
      expect(entry.occurrenceId, 'tpl_salary@2026-01-25');
      expect(entry.amount, baht(30000));
      expect(entry.source, EntrySource.template);
      expect(
        await service.draftFromOccurrence('tpl_salary@2026-01-25'),
        isA<OccurrenceAlreadyHandled>(),
      );
      expect(
        await service.dismissOccurrence('tpl_salary@2026-02-25'),
        LocalWriteResult.saved,
      );
      due = await service.dueTemplateOccurrences();
      expect(due.map((o) => o.id), ['tpl_salary@2026-03-25']);

      // Posting the drafted occurrence does not bring it back.
      final posted = await service.submitDraft(
        draft.id,
        expectedRevision: await service.currentRevision(),
      );
      expect(posted, isA<Committed>(), reason: describeResult(posted));
      expect(await service.readDrafts().then((l) => l.drafts), isEmpty);
      expect(await service.handledOccurrenceIds(), {
        'tpl_salary@2026-01-25',
        'tpl_salary@2026-02-25',
      });
      due = await service.dueTemplateOccurrences();
      expect(due.map((o) => o.id), ['tpl_salary@2026-03-25']);

      expect(
        await service.draftFromOccurrence('tpl_salary@2026-03-24'),
        isA<OccurrenceInvalid>(),
        reason: 'not a recurrence date',
      );
      expect(
        await service.dismissOccurrence('nope@2026-03-25'),
        LocalWriteResult.invalid,
      );
      await service.archiveTemplate('tpl_salary');
      expect(await service.dueTemplateOccurrences(), isEmpty);
      expect(
        await service.draftFromOccurrence('tpl_salary@2026-03-25'),
        isA<OccurrenceInvalid>(),
      );
    });
  });

  group('settings', () {
    test('allowlisted keys with validated values', () async {
      expect(
        await service.writeSetting(LocalSetting.language, 'th'),
        LocalWriteResult.saved,
      );
      expect(await service.readSetting(LocalSetting.language), 'th');
      expect(
        await service.writeSetting(LocalSetting.language, 'system'),
        LocalWriteResult.saved,
      );
      expect(await service.readSetting(LocalSetting.language), 'system');
      expect(
        await service.writeSetting(LocalSetting.language, 'fr'),
        LocalWriteResult.invalid,
      );
      expect(await service.readSetting(LocalSetting.language), 'system');
      expect(
        await service.writeSetting(LocalSetting.displayCurrency, 'EUR'),
        LocalWriteResult.invalid,
      );
      expect(
        await service.writeSetting(LocalSetting.lastAccountId, 'cash'),
        LocalWriteResult.saved,
      );
      expect(
        await service.writeSetting(LocalSetting.lastCategoryId, 'bad id'),
        LocalWriteResult.invalid,
      );
      expect(await service.readSetting(LocalSetting.lastCategoryId), isNull);
    });
  });
}
