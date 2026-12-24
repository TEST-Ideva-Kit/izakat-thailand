// T029: own-account transfers (DCA) with paired amounts, a separately
// labelled fee, unlike currencies with their implied rate and dated manual
// evidence, same-account rejection, untracked endpoints and their linking
// with rebase confirmation, previewed before confirming. Real service over
// an in-memory ledger. Synthetic data only.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/presentation/fx_editor.dart';
import 'package:mobile/features/ledger/presentation/open_editors.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/transfer_screen.dart';
import 'package:mobile/features/ledger/presentation/untracked_transfer_review.dart';

import '../support/presentation_harness.dart';

final CalendarDate _march1 = CalendarDate(2026, 3, 1);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _enter(WidgetTester tester, Key key, String text) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

Future<void> _settle(WidgetTester tester, MemoryLedger ledger) async {
  await ledger.run(tester, () async {});
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _openTransfer(
  WidgetTester tester,
  MemoryLedger ledger, {
  Locale locale = const Locale('en'),
  List<Object?>? results,
  OpenEditors? editors,
  String? draftId,
}) async {
  await pumpRoute(
    tester,
    (_) => TransferScreen(
      service: ledger.service,
      clock: ledger.clock,
      editors: editors,
      editorRoute: editors == null ? null : 'transfer',
      draftId: draftId,
    ),
    locale: locale,
    results: results,
  );
  await pumpUntil(
    tester,
    () => find.byKey(TransferKeys.preview).evaluate().isNotEmpty,
  );
}

Future<Money> _balance(
  WidgetTester tester,
  MemoryLedger ledger,
  AccountId id,
) async {
  final view = await ledger.run(
    tester,
    () => ledger.service.readLedgerView(asOf: ledger.today),
  );
  return (view.account(id)!.balance as KnownBalance).amount;
}

Future<List<OperationRevision>> _transfers(
  WidgetTester tester,
  MemoryLedger ledger,
) async {
  final page = await ledger.run(
    tester,
    () => ledger.service.queryHistory(
      HistoryFilter(types: const {EntryType.transfer}),
    ),
  );
  return (page as HistoryPage).entries;
}

final class _Accounts {
  late AccountId cash;
  late AccountId fund;
  late AccountId stocks;

  Future<void> seed(WidgetTester tester, MemoryLedger ledger) async {
    cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(340000),
      date: _march1,
      mode: SelectionMode.full,
    );
    fund = await ledger.account(
      tester,
      'Fund',
      type: AccountType.investment,
      opening: baht(120000),
      date: _march1,
      mode: SelectionMode.full,
    );
    stocks = await ledger.account(
      tester,
      'Stocks',
      type: AccountType.investment,
      opening: baht(9000),
      date: _march1,
      mode: SelectionMode.full,
    );
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets('Office handoff 60 interaction', (tester) async {
    final ledger = MemoryLedger();
    final a = _Accounts();
    await a.seed(tester, ledger);
    await _openTransfer(tester, ledger);
    final action = find.text('How transfers count');
    expect(action, findsOneWidget);
    expect(
      find.text(
        'Moving money between your own accounts keeps your combined balance the same and is not counted as spending.',
      ),
      findsNothing,
    );
    await tester.ensureVisible(action);
    await tester.pump();
    await tester.tap(action);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text(
        'Moving money between your own accounts keeps your combined balance the same and is not counted as spending.',
      ),
      findsOneWidget,
    );
  });
  group('transfer', () {
    testWidgets('a DCA transfer with a fee moves principal once, previews '
        'both sides, and only the fee is an expense', (tester) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      final results = <Object?>[];
      await _openTransfer(tester, ledger, results: results);
      await _tap(tester, find.byKey(TransferKeys.source(a.cash)));
      await _tap(tester, find.byKey(TransferKeys.destination(a.fund)));
      await _enter(tester, TransferKeys.sourceAmount, '5,000');
      await _enter(tester, TransferKeys.fee, '50');
      await _tap(tester, find.byKey(TransferKeys.preview));
      await _settle(tester, ledger);

      final card = find.byKey(TransferKeys.previewCard);
      Finder inPreview(String text) =>
          find.descendant(of: card, matching: find.text(text));
      expect(
        inPreview(
          en.previewBalance('Cash', '340,000.00 THB', '334,950.00 THB'),
        ),
        findsOneWidget,
      );
      expect(
        inPreview(
          en.previewBalance('Fund', '120,000.00 THB', '125,000.00 THB'),
        ),
        findsOneWidget,
      );
      expect(
        inPreview(en.previewWealth('469,000.00 THB', '468,950.00 THB')),
        findsOneWidget,
      );
      // The preview wrote nothing.
      expect(await _transfers(tester, ledger), isEmpty);

      await _tap(tester, find.byKey(TransferKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      expect(await _balance(tester, ledger, a.cash), baht(334950));
      expect(await _balance(tester, ledger, a.fund), baht(125000));
      final transfer = (await _transfers(tester, ledger)).single;
      expect(transfer.transfer!.fee, baht(50));
      expect(transfer.transfer!.feeAccountId, a.cash);

      // Cash flow for the day: the 50 fee only, never the 5,000 principal.
      final state = await ledger.overview(
        tester,
        OverviewQuery(
          asOf: ledger.today,
          reportingCurrency: thb,
          cashFlowFrom: ledger.today,
        ),
      );
      expect(state.view.cashFlow!.expense['THB'], baht(50));
      expect(state.view.cashFlow!.income, isEmpty);
    });

    testWidgets('changing a side clears a fee payer that is no longer '
        'part of the transfer', (tester) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      await _openTransfer(tester, ledger);
      await _tap(tester, find.byKey(TransferKeys.source(a.cash)));
      await _tap(tester, find.byKey(TransferKeys.destination(a.fund)));
      await _enter(tester, TransferKeys.sourceAmount, '5,000');
      await _enter(tester, TransferKeys.fee, '50');
      await _tap(tester, find.byKey(TransferKeys.feeAccount(a.fund)));
      // The destination becomes stocks: the fund is no longer a side.
      await _tap(tester, find.byKey(TransferKeys.destination(a.stocks)));
      expect(find.byKey(TransferKeys.feeAccount(a.fund)), findsNothing);
      final group = tester.widget<RadioGroup<AccountId>>(
        find.ancestor(
          of: find.byKey(TransferKeys.feeAccount(a.cash)),
          matching: find.byType(RadioGroup<AccountId>),
        ),
      );
      expect(group.groupValue, a.cash);
      await _tap(tester, find.byKey(TransferKeys.preview));
      await _settle(tester, ledger);
      await _tap(tester, find.byKey(TransferKeys.confirm));
      await _settle(tester, ledger);
      expect(await _balance(tester, ledger, a.fund), baht(120000));
      expect(await _balance(tester, ledger, a.stocks), baht(14000));
      expect(await _balance(tester, ledger, a.cash), baht(334950));
    });

    testWidgets('a half-filled transfer is kept as form text before the '
        'dataset closes and reopens with it; nothing is applied', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      final editors = OpenEditors();
      await _openTransfer(tester, ledger, editors: editors);
      final revision = await ledger.run(tester, ledger.service.currentRevision);
      await _tap(tester, find.byKey(TransferKeys.source(a.cash)));
      await _enter(tester, TransferKeys.sourceAmount, '5,000');
      await _enter(tester, TransferKeys.note, 'Synthetic DCA');
      await ledger.run(tester, editors.flushAll);
      final target = editors.targets.single;
      final kept = (await ledger.run(tester, ledger.service.drafts)).single;
      expect(kept.id, target.draftId);
      final form = kept.body as FormDraftBody;
      expect(form.editor, FormEditorKind.transfer);
      expect(form.fields['source'], a.cash.value);
      expect(form.fields['sourceAmount'], '5,000');
      expect(
        await ledger.run(tester, ledger.service.currentRevision),
        revision,
      );
      expect(find.text(en.fieldRequired), findsNothing);

      final results = <Object?>[];
      await _openTransfer(
        tester,
        ledger,
        editors: editors,
        draftId: kept.id,
        results: results,
      );
      expect(find.text('5,000'), findsOneWidget);
      expect(find.text('Synthetic DCA'), findsOneWidget);
      await _tap(tester, find.byKey(TransferKeys.destination(a.fund)));
      await _tap(tester, find.byKey(TransferKeys.preview));
      await _settle(tester, ledger);
      await _tap(tester, find.byKey(TransferKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      final transfer = (await _transfers(tester, ledger)).single;
      expect(transfer.commandId, kept.commandId);
      expect(await _balance(tester, ledger, a.fund), baht(125000));
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
    });

    testWidgets('a form kept after an unconfirmed attempt resumes under that '
        'attempt, so a landed transfer is not repeated', (tester) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      final vm = TransferViewModel(
        service: ledger.service,
        clock: ledger.clock,
      );
      await ledger.run(tester, vm.load);
      vm.update(() {
        vm.source = a.cash.value;
        vm.destination = a.fund.value;
        vm.sourceAmountText = '5000';
      });
      await ledger.run(tester, vm.runPreview);
      ledger.lock();
      expect(await ledger.run(tester, vm.confirm), isFalse);
      ledger.unlock();
      // The attempt actually committed (storage failed after it).
      expect(
        await ledger.run(tester, () => ledger.service.submit(vm.lastAttempt!)),
        isA<Committed>(),
      );
      // The app goes to the background: the form is kept.
      await ledger.run(tester, vm.flush);
      final kept = (await ledger.run(tester, ledger.service.drafts)).single;
      expect(kept.commandId, vm.lastAttempt!.id);
      vm.dispose();

      final resumed = TransferViewModel(
        service: ledger.service,
        clock: ledger.clock,
        draftId: kept.id,
      );
      await ledger.run(tester, resumed.load);
      await ledger.run(tester, resumed.runPreview);
      expect(await ledger.run(tester, resumed.confirm), isTrue);
      expect(await _transfers(tester, ledger), hasLength(1));
      expect(await _balance(tester, ledger, a.fund), baht(125000));
      resumed.dispose();
    });

    testWidgets('a transfer to the same account is rejected', (tester) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      await _openTransfer(tester, ledger);
      await _tap(tester, find.byKey(TransferKeys.source(a.cash)));
      await _tap(tester, find.byKey(TransferKeys.destination(a.cash)));
      await _enter(tester, TransferKeys.sourceAmount, '100');
      await _tap(tester, find.byKey(TransferKeys.preview));
      await _settle(tester, ledger);
      expect(find.text(en.fieldSameAccount), findsOneWidget);
      expect(find.byKey(TransferKeys.confirm), findsNothing);
    });

    testWidgets('unlike currencies keep both amounts, show the implied rate '
        'and keep a quoted rate as dated evidence', (tester) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      final wallet = await ledger.account(
        tester,
        'Dollar wallet',
        type: AccountType.eWallet,
        opening: Money(usd, minorUnits: 0),
        date: _march1,
        mode: SelectionMode.full,
      );
      await _openTransfer(tester, ledger);
      await _tap(tester, find.byKey(TransferKeys.source(a.cash)));
      await _tap(tester, find.byKey(TransferKeys.destination(wallet)));
      await _enter(tester, TransferKeys.sourceAmount, '3500');
      await _tap(tester, find.byKey(TransferKeys.preview));
      await _settle(tester, ledger);
      // The received amount is required: missing evidence stays reviewable.
      expect(find.text(en.fieldRequired), findsOneWidget);
      expect(find.byKey(TransferKeys.confirm), findsNothing);

      await _enter(tester, TransferKeys.destinationAmount, '100');
      expect(
        find.text(en.transferImpliedRate(en.fxRateLine('35', 'THB', 'USD'))),
        findsOneWidget,
      );
      await _enter(tester, TransferKeys.rate, '35.5');
      await _enter(tester, TransferKeys.rateSource, 'Synthetic bank board');
      await _enter(tester, TransferKeys.fee, '10');
      await _tap(tester, find.byKey(TransferKeys.preview));
      await _settle(tester, ledger);
      await _tap(tester, find.byKey(TransferKeys.confirm));
      await _settle(tester, ledger);
      final t = (await _transfers(tester, ledger)).single.transfer!;
      expect(t.sourceAmount, baht(3500));
      expect(t.destinationAmount, Money(usd, minorUnits: 10000));
      expect(t.impliedRate!.quotePerBase, Ratio.ints(35, 1));
      expect(t.suppliedRate!.rate.quotePerBase, Ratio.ints(71, 2));
      expect(t.suppliedRate!.asOf, ledger.today);
      expect(t.fee, baht(10));
      expect(await _balance(tester, ledger, a.cash), baht(336490));
    });

    testWidgets('a preview explains selection changes without any '
        'obligation wording', (tester) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      final s = await ledger.snapshot(tester);
      await ledger.select(
        tester,
        a.fund,
        SelectionMode.specified,
        specified: baht(100000),
        prior: s.selections[a.fund]!.single.id,
      );
      await _openTransfer(tester, ledger);
      await _tap(tester, find.byKey(TransferKeys.source(a.cash)));
      await _tap(tester, find.byKey(TransferKeys.destination(a.fund)));
      await _enter(tester, TransferKeys.sourceAmount, '5000');
      await _tap(tester, find.byKey(TransferKeys.preview));
      await _settle(tester, ledger);
      expect(
        find.text(
          en.previewSelection(
            'Fund',
            en.selectionStatusSpecified('100,000.00 THB'),
            en.selectionStatusStale('100,000.00 THB'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.text(en.previewSelected('449,000.00 THB', '344,000.00 THB')),
        findsOneWidget,
      );
      final forbidden = RegExp(
        r'nisab|hawl|haul|due|eligib|obligat',
        caseSensitive: false,
      );
      for (final text in visibleTexts(tester)) {
        expect(forbidden.hasMatch(text), isFalse, reason: text);
      }
    });
  });

  group('untracked endpoints', () {
    testWidgets('an untracked side leaves wealth incomplete until linked; a '
        'later opening needs explicit rebase confirmation', (tester) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      await _openTransfer(tester, ledger);
      await _tap(tester, find.byKey(TransferKeys.source(a.cash)));
      await _tap(tester, find.byKey(TransferKeys.destinationUntracked));
      await _enter(tester, TransferKeys.untrackedLabel, 'Synthetic old bank');
      await _enter(tester, TransferKeys.sourceAmount, '2000');
      // The transfer is dated before the old bank's opening.
      ledger.clock.today_ = CalendarDate(2026, 4, 1);
      await _tap(tester, find.byKey(TransferKeys.preview));
      await _settle(tester, ledger);
      expect(find.textContaining(en.issueIncompleteTransfer), findsOneWidget);
      // With an unknown side the total is labelled as known amounts only.
      expect(
        find.text(en.previewWealthKnown('469,000.00 THB', '467,000.00 THB')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(TransferKeys.confirm));
      await _settle(tester, ledger);
      final transfer = (await _transfers(tester, ledger)).single;
      expect(transfer.transfer!.isComplete, isFalse);

      // The old bank's opening (a day later) already includes the 2,000.
      ledger.clock.today_ = CalendarDate(2026, 4, 2);
      final oldBank = await ledger.account(
        tester,
        'Old bank',
        type: AccountType.bank,
        opening: baht(7000),
        date: CalendarDate(2026, 4, 2),
        mode: SelectionMode.full,
      );

      await pumpRoute(
        tester,
        (_) => UntrackedTransferReviewScreen(
          service: ledger.service,
          clock: ledger.clock,
        ),
      );
      await pumpUntil(
        tester,
        () => find
            .byKey(UntrackedKeys.row(transfer.operationId))
            .evaluate()
            .isNotEmpty,
      );
      final id = transfer.operationId;
      expect(
        find.text(
          en.untrackedOutgoing('Cash', 'Synthetic old bank', '2,000.00 THB'),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(UntrackedKeys.account(id, oldBank)));
      await _enter(tester, UntrackedKeys.reason(id), 'It is my old account');
      // No rebase question until the preview needs it.
      expect(find.byKey(UntrackedKeys.rebase(id)), findsNothing);
      await _tap(tester, find.byKey(UntrackedKeys.preview(id)));
      await _settle(tester, ledger);
      expect(
        find.textContaining(en.issueRebaseConfirmationRequired),
        findsWidgets,
      );
      expect(find.byKey(UntrackedKeys.link(id)), findsNothing);
      expect(
        (await _transfers(tester, ledger)).single.transfer!.isComplete,
        isFalse,
      );

      await _tap(tester, find.byKey(UntrackedKeys.rebase(id)));
      await _tap(tester, find.byKey(UntrackedKeys.preview(id)));
      await _settle(tester, ledger);
      await _tap(tester, find.byKey(UntrackedKeys.link(id)));
      await _settle(tester, ledger);
      expect(find.text(en.untrackedEmpty), findsOneWidget);
      expect(
        (await _transfers(tester, ledger)).single.transfer!.isComplete,
        isTrue,
      );
      // The opening stays the anchor: the 2,000 is not added on top.
      expect(await _balance(tester, ledger, oldBank), baht(7000));
      expect(await _balance(tester, ledger, a.cash), baht(338000));
    });

    testWidgets('a half-filled link form is kept and restored', (tester) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      await ledger.submit(
        tester,
        TransferPayload(
          source: TrackedEndpoint(a.cash),
          destination: const UntrackedEndpoint('Synthetic old bank'),
          sourceAmount: baht(2000),
          effectiveDate: on(ledger.today),
        ),
      );
      final id = (await _transfers(tester, ledger)).single.operationId;
      final editors = OpenEditors();
      Future<void> open() async {
        await pumpRoute(
          tester,
          (_) => UntrackedTransferReviewScreen(
            service: ledger.service,
            clock: ledger.clock,
            editors: editors,
            editorRoute: 'untracked',
          ),
        );
        await pumpUntil(
          tester,
          () => find.byKey(UntrackedKeys.row(id)).evaluate().isNotEmpty,
        );
      }

      await open();
      await _tap(tester, find.byKey(UntrackedKeys.account(id, a.stocks)));
      await _enter(tester, UntrackedKeys.reason(id), 'Synthetic old account');
      await ledger.run(tester, editors.flushAll);
      final kept = (await ledger.run(tester, ledger.service.drafts)).single;
      expect((kept.body as FormDraftBody).editor, FormEditorKind.untrackedLink);
      expect(editors.targets.single.draftId, kept.id);

      await open();
      expect(find.text('Synthetic old account'), findsOneWidget);
      final group = tester.widget<RadioGroup<AccountId>>(
        find.byType(RadioGroup<AccountId>),
      );
      expect(group.groupValue, a.stocks);
    });

    testWidgets('an incomplete transfer marks overview wealth incomplete', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final a = _Accounts();
      await a.seed(tester, ledger);
      await ledger.submit(
        tester,
        TransferPayload(
          source: TrackedEndpoint(a.cash),
          destination: const UntrackedEndpoint('Synthetic old bank'),
          sourceAmount: baht(2000),
          effectiveDate: on(ledger.today),
        ),
      );
      await pumpRoute(
        tester,
        (_) => Scaffold(
          body: SingleChildScrollView(
            child: OverviewScreen(
              service: ledger.service,
              clock: ledger.clock,
              onManageAccounts: () {},
              onPortfolioGroups: () {},
            ),
          ),
        ),
      );
      await pumpUntil(
        tester,
        () => find.byKey(OverviewKeys.wealth).evaluate().isNotEmpty,
      );
      expect(find.text(en.wealthIncomplete), findsOneWidget);
      expect(find.textContaining(en.issueIncompleteTransfer), findsOneWidget);
    });
  });

  group('manual exchange rates', () {
    Future<void> openFx(
      WidgetTester tester,
      MemoryLedger ledger, {
      Locale locale = const Locale('en'),
    }) async {
      await pumpRoute(
        tester,
        (_) => FxEditorScreen(service: ledger.service, clock: ledger.clock),
        locale: locale,
      );
      await pumpUntil(
        tester,
        () => find.byKey(FxKeys.save).evaluate().isNotEmpty,
      );
    }

    Future<void> record(
      WidgetTester tester,
      MemoryLedger ledger,
      String rate,
      String source,
    ) async {
      await _tap(tester, find.byKey(FxKeys.base('USD')));
      await _tap(tester, find.byKey(FxKeys.quote('THB')));
      await _enter(tester, FxKeys.rate, rate);
      await _enter(tester, FxKeys.source, source);
      await _tap(tester, find.byKey(FxKeys.save));
      await _settle(tester, ledger);
    }

    testWidgets('a dated rate completes only its own date; a different rate '
        'for the same date needs review; replace and retire keep history', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      await ledger.account(
        tester,
        'Dollar wallet',
        type: AccountType.eWallet,
        opening: Money(usd, minorUnits: 10000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await openFx(tester, ledger);
      await record(tester, ledger, '35', 'Synthetic bank board');
      expect(
        find.text(
          en.fxRecordLine(en.fxRateLine('35', 'THB', 'USD'), 'Apr 1, 2026'),
        ),
        findsOneWidget,
      );
      expect(find.text(en.fxInUse), findsOneWidget);

      var view = await ledger.run(
        tester,
        () => ledger.service.readLedgerView(asOf: ledger.today),
      );
      final first = view.fxEvidence.single;

      // A different rate for the same pair and date is a conflict to review.
      await record(tester, ledger, '36', 'Another synthetic source');
      expect(find.textContaining(en.issueConflictingFx), findsOneWidget);
      view = await ledger.run(
        tester,
        () => ledger.service.readLedgerView(asOf: ledger.today),
      );
      expect(view.fxEvidence, hasLength(1));

      // Replacing it keeps the old record for audit.
      await _tap(tester, find.byKey(FxKeys.replace(first.evidence.id)));
      await _enter(tester, FxKeys.rate, '');
      await record(tester, ledger, '35.25', 'Synthetic corrected board');
      expect(find.text(en.fxReplaced), findsOneWidget);
      view = await ledger.run(
        tester,
        () => ledger.service.readLedgerView(asOf: ledger.today),
      );
      final replacement = view.fxEvidence.singleWhere(
        (e) => e.usedForReporting,
      );

      await _tap(tester, find.byKey(FxKeys.retire(replacement.evidence.id)));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(FxKeys.retireReason),
        'Quoted in error',
      );
      await tester.tap(find.byKey(FxKeys.retireConfirm));
      await tester.pumpAndSettle();
      await _settle(tester, ledger);
      expect(find.text(en.fxRetired('Quoted in error')), findsOneWidget);
      view = await ledger.run(
        tester,
        () => ledger.service.readLedgerView(asOf: ledger.today),
      );
      expect(view.fxEvidence.where((e) => e.usedForReporting), isEmpty);
      expect(view.fxEvidence, hasLength(2));
    });

    testWidgets('a half-filled rate is kept and restored', (tester) async {
      final ledger = MemoryLedger();
      final editors = OpenEditors();
      Future<void> open(String? draftId) async {
        await pumpRoute(
          tester,
          (_) => FxEditorScreen(
            service: ledger.service,
            clock: ledger.clock,
            editors: editors,
            editorRoute: 'fx',
            draftId: draftId,
          ),
        );
        await pumpUntil(
          tester,
          () => find.byKey(FxKeys.save).evaluate().isNotEmpty,
        );
      }

      await open(null);
      await _tap(tester, find.byKey(FxKeys.base('USD')));
      await _enter(tester, FxKeys.rate, '35.5');
      await ledger.run(tester, editors.flushAll);
      final kept = (await ledger.run(tester, ledger.service.drafts)).single;
      final form = kept.body as FormDraftBody;
      expect(form.editor, FormEditorKind.fxEvidence);
      expect(form.fields['rate'], '35.5');

      await open(kept.id);
      expect(find.text('35.5'), findsOneWidget);
      await _tap(tester, find.byKey(FxKeys.quote('THB')));
      await _enter(tester, FxKeys.source, 'Synthetic board');
      await _tap(tester, find.byKey(FxKeys.save));
      await _settle(tester, ledger);
      final view = await ledger.run(
        tester,
        () => ledger.service.readLedgerView(asOf: ledger.today),
      );
      expect(view.fxEvidence, hasLength(1));
      // The kept form is gone once the rate is recorded.
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
    });

    testWidgets('a rate dated yesterday never completes today\'s total', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      await ledger.account(
        tester,
        'Cash',
        opening: baht(1000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await ledger.account(
        tester,
        'Dollar wallet',
        type: AccountType.eWallet,
        opening: Money(usd, minorUnits: 10000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await ledger.submit(tester, _usdThb(ledger, CalendarDate(2026, 3, 31)));
      await pumpRoute(
        tester,
        (_) => Scaffold(
          body: SingleChildScrollView(
            child: OverviewScreen(
              service: ledger.service,
              clock: ledger.clock,
              onManageAccounts: () {},
              onPortfolioGroups: () {},
            ),
          ),
        ),
      );
      await pumpUntil(
        tester,
        () => find.byKey(OverviewKeys.wealth).evaluate().isNotEmpty,
      );
      expect(
        find.text(en.reportingIncomplete('THB', 'Apr 1, 2026', 'USD')),
        findsOneWidget,
      );
    });
  });

  group('large text', () {
    for (final locale in const [Locale('en'), Locale('th')]) {
      for (final scale in const [2.0, 3.2]) {
        testWidgets('${locale.languageCode} at $scale: transfer, rates and '
            'incomplete transfers fit a small phone', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          addTearDown(tester.view.reset);
          final ledger = MemoryLedger();
          final a = _Accounts();
          await a.seed(tester, ledger);
          final wallet = await ledger.account(
            tester,
            'Dollar wallet with a long synthetic name',
            type: AccountType.eWallet,
            opening: Money(usd, minorUnits: 0),
            date: _march1,
            mode: SelectionMode.full,
          );
          await _openTransfer(tester, ledger, locale: locale);
          await _tap(tester, find.byKey(TransferKeys.source(a.cash)));
          await _tap(tester, find.byKey(TransferKeys.destination(wallet)));
          await _enter(tester, TransferKeys.sourceAmount, '3500');
          await _enter(tester, TransferKeys.destinationAmount, '100');
          await _enter(tester, TransferKeys.fee, '10');
          await _tap(tester, find.byKey(TransferKeys.preview));
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);

          await ledger.submit(
            tester,
            TransferPayload(
              source: TrackedEndpoint(a.cash),
              destination: const UntrackedEndpoint('Synthetic old bank'),
              sourceAmount: baht(2000),
              effectiveDate: on(ledger.today),
            ),
          );
          await pumpRoute(
            tester,
            (_) => UntrackedTransferReviewScreen(
              service: ledger.service,
              clock: ledger.clock,
            ),
            locale: locale,
          );
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);

          await pumpRoute(
            tester,
            (_) => FxEditorScreen(service: ledger.service, clock: ledger.clock),
            locale: locale,
          );
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

/// A synthetic 35 THB per USD record for [date].
RecordFxEvidencePayload _usdThb(MemoryLedger ledger, CalendarDate date) =>
    RecordFxEvidencePayload(
      evidenceId: ledger.service.newId(),
      baseCode: 'USD',
      quoteCode: 'THB',
      quotePerBase: Ratio.ints(35, 1),
      asOf: date,
      source: 'Synthetic bank board',
    );
