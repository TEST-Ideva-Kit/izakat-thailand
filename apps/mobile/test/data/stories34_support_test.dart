// Domain/data support found by the Stories 3-4 UI review: fee payer must be
// a transfer endpoint, the covered pre-sale balance is readable, observation
// coverage names only this account's operations, and half-filled editor
// forms persist as encrypted form drafts. Synthetic data only.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/sales.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../fixtures/ledger_cases.dart';
import '../support/ledger_harness.dart';
import '../support/service_harness.dart';

void main() {
  late TempDataset ds;
  late TestStore store;
  late LedgerService service;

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

  setUp(() async {
    ds = await TempDataset.create();
    store = TestStore(ds);
    await store.open();
    service = LedgerService(
      store: store,
      clock: FixedClock(),
      ids: CounterIds(),
    );
    for (final (id, type, whole) in [
      ('cash', 'cash', 340000),
      ('fund', 'investment', 120000),
      ('stocks', 'investment', 9000),
    ]) {
      await ok(
        CreateAccountPayload(
          accountId: AccountId(id),
          name: 'Synthetic $id',
          typeCode: type,
          currencyCode: 'THB',
        ),
      );
      await ok(
        OpeningPayload(
          accountId: AccountId(id),
          amount: baht(whole),
          effectiveDate: on(3, 1),
        ),
      );
    }
  });

  tearDown(() async {
    await store.close();
    await ds.delete();
  });

  List<FieldError> errorsOf(CommandResult result) =>
      (result as ValidationFailed).errors;

  group('transfer fee payer', () {
    TransferPayload dca(String? feePayer) => TransferPayload(
      source: const TrackedEndpoint(AccountId('cash')),
      destination: const TrackedEndpoint(AccountId('stocks')),
      sourceAmount: baht(5000),
      fee: baht(50),
      feeAccountId: feePayer == null ? null : AccountId(feePayer),
      effectiveDate: on(3, 10),
    );

    test('only a tracked endpoint of the transfer pays its fee', () async {
      expect(
        errorsOf(await send(dca('fund'))).single,
        const FieldError('feeAccountId', FieldErrorCode.invalidEndpoint),
      );
      expect(
        knownAmount(
          (await service.readLedgerView(asOf: day(3, 10)))
              .account(const AccountId('fund'))!
              .balance,
        ),
        baht(120000),
      );
      await ok(dca('stocks'), id: 'by_destination');
      await ok(dca(null), id: 'by_source');
      final view = await service.readLedgerView(asOf: day(3, 10));
      expect(
        knownAmount(view.account(const AccountId('stocks'))!.balance),
        baht(18950),
      );
      expect(
        knownAmount(view.account(const AccountId('cash'))!.balance),
        baht(329950),
      );
    });

    test(
      'an untracked source charges the fee only to the tracked side',
      () async {
        final untracked = TransferPayload(
          source: const UntrackedEndpoint('Synthetic other bank'),
          destination: const TrackedEndpoint(AccountId('cash')),
          sourceAmount: baht(1000),
          fee: baht(10),
          feeAccountId: const AccountId('fund'),
          effectiveDate: on(3, 10),
        );
        expect(
          errorsOf(await send(untracked)).single.code,
          FieldErrorCode.invalidEndpoint,
        );
      },
    );
  });

  group('covered pre-sale balance', () {
    setUp(() async {
      await ok(
        TransferPayload(
          source: const TrackedEndpoint(AccountId('cash')),
          destination: const TrackedEndpoint(AccountId('fund')),
          sourceAmount: baht(5000),
          effectiveDate: on(3, 10),
        ),
        id: 'dca',
      );
    });

    test(
      'follows the same coverage as the sale, then the sale posts with it',
      () async {
        final after = await service.readCoveredBalance(
          accountId: const AccountId('fund'),
          effectiveDate: on(3, 10),
          coverage: ObservationCoverage(excluded: const [OperationId('dca')]),
          pendingCommandId: const CommandId('sale1'),
        );
        expect(after.issues, isEmpty);
        expect(knownAmount(after.balance), baht(120000));

        final before = await service.readCoveredBalance(
          accountId: const AccountId('fund'),
          effectiveDate: on(3, 10),
          coverage: ObservationCoverage(included: const [OperationId('dca')]),
        );
        expect(knownAmount(before.balance), baht(125000));

        final unknown = await service.readCoveredBalance(
          accountId: const AccountId('fund'),
          effectiveDate: on(3, 10),
          pendingCommandId: const CommandId('sale1'),
        );
        expect(unknown.balance, isA<UnknownBalance>());
        expect(
          unknown.issues,
          contains(
            const ReviewIssue(ReviewIssueCode.unresolvedCoverage, [
              'sale1',
              'dca',
            ]),
          ),
        );

        final beforeOpening = await service.readCoveredBalance(
          accountId: const AccountId('fund'),
          effectiveDate: on(2, 1),
        );
        expect(beforeOpening.balance, isA<UnknownBalance>());
        expect(
          beforeOpening.issues.single.code,
          ReviewIssueCode.unknownBalance,
        );

        final sale = SalePayload(
          saleKind: SaleKind.full,
          investmentAccountId: const AccountId('fund'),
          cashAccountId: const AccountId('cash'),
          recordedPreSaleBalance: knownAmount(after.balance),
          removedValue: baht(120000),
          grossProceeds: baht(121000),
          effectiveDate: on(3, 10),
          coverage: ObservationCoverage(excluded: const [OperationId('dca')]),
        );
        await ok(sale, id: 'sale1');
        final fund = (await service.readLedgerView(asOf: day(3, 10)))
            .account(const AccountId('fund'))!;
        // Sold before the same-day DCA arrived.
        expect(knownAmount(fund.balance), baht(5000));
      },
    );

    test('invalid coverage links are reported, not thrown', () async {
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(10),
          effectiveDate: on(3, 10),
        ),
        id: 'lunch',
      );
      final result = await service.readCoveredBalance(
        accountId: const AccountId('fund'),
        effectiveDate: on(3, 10),
        coverage: ObservationCoverage(
          included: const [OperationId('dca'), OperationId('lunch')],
        ),
      );
      expect(result.balance, isA<UnknownBalance>());
      expect(
        result.errors.single,
        const FieldError('coverage', FieldErrorCode.invalidLink),
      );
    });
  });

  group('observation coverage links', () {
    setUp(() async {
      await ok(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(10),
          effectiveDate: on(3, 10),
        ),
        id: 'lunch',
      );
      await ok(
        TransferPayload(
          source: const TrackedEndpoint(AccountId('cash')),
          destination: const TrackedEndpoint(AccountId('fund')),
          sourceAmount: baht(5000),
          effectiveDate: on(3, 10),
        ),
        id: 'dca',
      );
    });

    ObservationPayload valuation(List<String> included) => ObservationPayload(
      accountId: const AccountId('fund'),
      target: baht(128000),
      kind: ObservationKind.valuation,
      effectiveDate: on(3, 10),
      coverage: ObservationCoverage(
        included: [for (final id in included) OperationId(id)],
      ),
    );

    test('another account\'s operation is rejected; this account\'s and '
        'not-yet-posted IDs are allowed', () async {
      expect(
        errorsOf(await send(valuation(['dca', 'lunch']))).single,
        const FieldError('coverage', FieldErrorCode.invalidLink),
      );
      // Its own operation ID, by a revision of itself, is also rejected.
      await ok(valuation(['dca', 'pending_cmd']), id: 'val');
      final revised = await send(
        ReviseOperationPayload(
          operationId: const OperationId('val'),
          baseRevision: 1,
          reason: 'Self listed',
          replacement: valuation(['dca', 'val']),
        ),
      );
      expect(errorsOf(revised).single.field, 'coverage');
    });

    test('a sale applies the same rule', () async {
      final sale = SalePayload(
        saleKind: SaleKind.partial,
        investmentAccountId: const AccountId('fund'),
        cashAccountId: const AccountId('cash'),
        recordedPreSaleBalance: baht(125000),
        removedValue: baht(20000),
        grossProceeds: baht(22000),
        effectiveDate: on(3, 10),
        coverage: ObservationCoverage(
          included: const [OperationId('dca'), OperationId('lunch')],
        ),
      );
      expect(
        errorsOf(await send(sale)).single,
        const FieldError('coverage', FieldErrorCode.invalidLink),
      );
    });
  });

  group('form drafts', () {
    LedgerDraft form(
      String id,
      FormEditorKind editor,
      Map<String, String> fields,
    ) => LedgerDraft(
      id: id,
      commandId: CommandId('cmd_$id'),
      body: FormDraftBody(editor: editor, fields: fields),
      createdAtUtc: auditTime,
      updatedAtUtc: auditTime,
    );

    test('half-filled editor forms are stored, listed, resumed and '
        'discarded, but never submitted', () async {
      final transfer = form('f1', FormEditorKind.transfer, {
        'source': 'cash',
        'destination': 'fund',
        'amount': '5,000',
        'note': 'Synthetic ไทย note',
      });
      expect(await service.saveDraft(transfer), DraftSaveResult.saved);
      await service.saveDraft(
        form('f2', FormEditorKind.fxEvidence, {'rate': '35.1'}),
      );
      await store.close();
      await store.open();

      final listing = await service.readDrafts();
      expect(listing.drafts.map((d) => d.id), containsAll(['f1', 'f2']));
      final loaded = (await service.loadDraft('f1'))!;
      final body = loaded.body as FormDraftBody;
      expect(body.editor, FormEditorKind.transfer);
      expect(body.fields, (transfer.body as FormDraftBody).fields);
      expect(body.version, 1);
      expect(loaded.commandId, const CommandId('cmd_f1'));
      expect(loaded.missingFields, isEmpty);

      final submitted = await service.submitDraft(
        'f1',
        expectedRevision: await service.currentRevision(),
      );
      expect(
        errorsOf(submitted).single,
        const FieldError('draftId', FieldErrorCode.notAllowedForMode),
      );
      expect(await service.loadDraft('f1'), isNotNull);
      expect(await service.discardDraft('f1'), LocalWriteResult.saved);
      expect(await service.loadDraft('f1'), isNull);
    });

    test('limits are enforced; unknown editors are unreadable', () async {
      expect(
        () => FormDraftBody(
          editor: FormEditorKind.sale,
          fields: {
            for (var i = 0; i <= FormDraftBody.maxFields; i++) 'f$i': 'x',
          },
        ),
        throwsArgumentError,
      );
      expect(
        () => FormDraftBody(
          editor: FormEditorKind.sale,
          fields: {'note': 'x' * (FormDraftBody.maxValueLength + 1)},
        ),
        throwsArgumentError,
      );
      expect(
        () => FormDraftBody(
          editor: FormEditorKind.observation,
          fields: {'bad key': 'x'},
        ),
        throwsArgumentError,
      );
      expect(
        () => FormDraftBody(
          editor: FormEditorKind.untrackedLink,
          fields: const {},
          version: 0,
        ),
        throwsArgumentError,
      );
      await store.session!.repository.exclusive(
        (db) => db.customStatement(
          'INSERT INTO drafts (id, command_id, kind, format_version, body, '
          'missing_fields, review_codes, created_at_utc, updated_at_utc) '
          "VALUES ('f_bad', 'c_bad', 'form', 2, "
          '\'{"editor":"payroll","version":1,"fields":{}}\', '
          "'', '', 1, 1)",
        ),
      );
      expect(await service.unreadableDrafts(), ['f_bad']);
    });
  });
}
