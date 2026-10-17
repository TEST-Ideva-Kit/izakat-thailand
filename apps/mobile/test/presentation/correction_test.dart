// T033: correction preview with reason and effective-date edits, affected
// period, stale-preview reload, original revisions kept visible, void
// versus reversal versus whole-dataset delete wording, derived valuation
// adjustments revised with the confirmed total kept, specified selections
// going out of date, account archive and ownership change. Real service
// over an in-memory ledger. Synthetic data only.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/money/rate_evidence.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/ledger/presentation/audit_screen.dart';
import 'package:mobile/features/ledger/presentation/correction_screen.dart';
import 'package:mobile/features/ledger/presentation/entry_screen.dart';
import 'package:mobile/features/ledger/presentation/history_screen.dart';
import 'package:mobile/features/ledger/presentation/open_editors.dart';

import '../support/presentation_harness.dart';

final CalendarDate _march1 = CalendarDate(2026, 3, 1);
CalendarDate _march(int day) => CalendarDate(2026, 3, day);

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

/// Picks [day] of the month shown in the date picker of the tile [label].
Future<void> _pickDay(WidgetTester tester, String label, String day) async {
  final tile = find.ancestor(
    of: find.text(label),
    matching: find.byType(ListTile),
  );
  await _tap(tester, tile.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(day));
  await tester.pump();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _openCorrection(
  WidgetTester tester,
  MemoryLedger ledger, {
  OperationId? operationId,
  bool voiding = false,
  String? draftId,
  OpenEditors? editors,
  List<Object?>? results,
  Locale locale = const Locale('en'),
}) async {
  await pumpRoute(
    tester,
    (_) => CorrectionScreen(
      service: ledger.service,
      clock: ledger.clock,
      operationId: operationId,
      voiding: voiding,
      draftId: draftId,
      editors: editors,
      editorRoute: editors == null ? null : 'correction',
    ),
    results: results,
    locale: locale,
  );
  await pumpUntil(
    tester,
    () => find.byKey(CorrectionKeys.reason).evaluate().isNotEmpty,
  );
}

Future<void> _openAudit(
  WidgetTester tester,
  MemoryLedger ledger,
  OperationId id, {
  Locale locale = const Locale('en'),
}) async {
  await pumpRoute(
    tester,
    (_) => OperationAuditScreen(
      service: ledger.service,
      clock: ledger.clock,
      operationId: id,
      onCorrect: (_) async {},
      onVoid: (_) async {},
    ),
    locale: locale,
  );
  await pumpUntil(
    tester,
    () => find.byKey(AuditKeys.current).evaluate().isNotEmpty,
  );
}

Future<void> _openAccount(
  WidgetTester tester,
  MemoryLedger ledger,
  AccountId id, {
  Locale locale = const Locale('en'),
}) async {
  await pumpRoute(
    tester,
    (_) => AccountAuditScreen(
      service: ledger.service,
      clock: ledger.clock,
      accountId: id,
      onEditSelection: (_) async {},
    ),
    locale: locale,
  );
  await pumpUntil(
    tester,
    () => find.byKey(AuditKeys.archive).evaluate().isNotEmpty,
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

Future<OperationId> _only(
  WidgetTester tester,
  MemoryLedger ledger,
  EntryType type,
) async {
  final page = await ledger.run(
    tester,
    () => ledger.service.queryHistory(HistoryFilter(types: {type})),
  );
  return (page as HistoryPage).entries.single.operationId;
}

/// Cash 40,000 (1 March, full) with a 200 expense on 20 March.
final class _Seed {
  late AccountId cash;
  late OperationId expense;

  Future<void> plant(
    WidgetTester tester,
    MemoryLedger ledger, {
    CalendarDate? date,
  }) async {
    cash = await ledger.account(
      tester,
      'Cash',
      opening: baht(40000),
      date: _march1,
      mode: SelectionMode.full,
    );
    await ledger.submit(
      tester,
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: cash,
        amount: baht(200),
        effectiveDate: on(date ?? _march(20)),
        note: 'Synthetic lunch',
      ),
    );
    expense = await _only(tester, ledger, EntryType.expense);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WidgetController.hitTestWarningShouldBeFatal = true;

  group('correct', () {
    testWidgets('a backdated correction with a reason previews the affected '
        'period and keeps the original version visible', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      final results = <Object?>[];
      await _openCorrection(
        tester,
        ledger,
        operationId: seed.expense,
        results: results,
      );
      expect(find.text(en.correctionExplanation), findsOneWidget);
      expect(find.text('200.00'), findsOneWidget);

      await _enter(tester, CorrectionKeys.amount, '250');
      await _pickDay(tester, en.entryDateLabel, '10');
      // A reason is required.
      await _tap(tester, find.byKey(CorrectionKeys.preview));
      await _settle(tester, ledger);
      expect(find.text(en.fieldRequired), findsOneWidget);
      expect(find.byKey(CorrectionKeys.previewCard), findsNothing);

      await _enter(tester, CorrectionKeys.reason, 'Receipt said 250');
      await _tap(tester, find.byKey(CorrectionKeys.preview));
      await _settle(tester, ledger);
      expect(
        find.text(en.previewAffectedFrom('Cash', 'Mar 10, 2026')),
        findsOneWidget,
      );
      expect(
        find.text(en.previewWealth('39,800.00 THB', '39,750.00 THB')),
        findsOneWidget,
      );
      // Nothing changes before confirming.
      expect(await _balance(tester, ledger, seed.cash), baht(39800));

      await _tap(tester, find.byKey(CorrectionKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      expect(await _balance(tester, ledger, seed.cash), baht(39750));

      await _openAudit(tester, ledger, seed.expense);
      expect(find.text(en.auditVersionCorrection('2')), findsOneWidget);
      expect(find.text(en.auditVersionOriginal('1')), findsOneWidget);
      expect(find.text(en.auditReason('Receipt said 250')), findsOneWidget);
      // The original amount and date stay readable.
      final original = find.byKey(AuditKeys.version(1));
      expect(
        find.descendant(
          of: original,
          matching: find.text(en.historyMovement('Cash', '-200.00 THB')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: original,
          matching: find.text(
            en.auditEffectiveDate('Mar 20, 2026', 'Asia/Bangkok'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(AuditKeys.current),
          matching: find.text(
            en.auditEffectiveDate('Mar 10, 2026', 'Asia/Bangkok'),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a preview of an older ledger is reloaded and previewed '
        'again before saving', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      final results = <Object?>[];
      await _openCorrection(
        tester,
        ledger,
        operationId: seed.expense,
        results: results,
      );
      await _enter(tester, CorrectionKeys.amount, '250');
      await _enter(tester, CorrectionKeys.reason, 'Receipt said 250');
      await _tap(tester, find.byKey(CorrectionKeys.preview));
      await _settle(tester, ledger);
      expect(
        find.text(en.previewWealth('39,800.00 THB', '39,750.00 THB')),
        findsOneWidget,
      );

      // Another entry lands before the user confirms.
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.income,
          accountId: seed.cash,
          amount: baht(1000),
          effectiveDate: on(_march(25)),
        ),
      );
      await _tap(tester, find.byKey(CorrectionKeys.confirm));
      await _settle(tester, ledger);
      expect(results, isEmpty);
      expect(find.text(en.correctionPreviewReloaded), findsOneWidget);
      expect(
        find.text(en.previewWealth('40,800.00 THB', '40,750.00 THB')),
        findsOneWidget,
      );
      expect(await _balance(tester, ledger, seed.cash), baht(40800));

      await _tap(tester, find.byKey(CorrectionKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      expect(await _balance(tester, ledger, seed.cash), baht(40750));
    });

    testWidgets('after an unconfirmed save that did land, a retry with an '
        'edited form recognises it instead of failing', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      final vm = CorrectionViewModel(
        service: ledger.service,
        clock: ledger.clock,
        operationId: seed.expense,
      );
      await ledger.run(tester, vm.load);
      vm.update(() {
        vm.amountText = '250';
        vm.reason = 'Receipt said 250';
      });
      await ledger.run(tester, vm.runPreview);
      ledger.lock();
      expect(await ledger.run(tester, vm.confirm), isFalse);
      expect(vm.maybeSaved, isTrue);
      ledger.unlock();
      // The attempt actually committed (storage failed after it).
      expect(
        await ledger.run(
          tester,
          () => ledger.service.submit(vm.uncertainCommand!),
        ),
        isA<Committed>(),
      );

      vm.update(() => vm.reason = 'Receipt said 250, checked');
      await ledger.run(tester, vm.runPreview);
      expect(await ledger.run(tester, vm.confirm), isTrue);
      expect(vm.done, isTrue);
      final op = await ledger.run(
        tester,
        () => ledger.service.readOperation(seed.expense),
      );
      expect(op!.history, hasLength(2));
      expect(op.active.reason, 'Receipt said 250');
      expect(await _balance(tester, ledger, seed.cash), baht(39750));
      vm.dispose();
    });

    testWidgets('correcting a covered transfer revises the derived '
        'adjustment and keeps the confirmed total (ACC-06)', (tester) async {
      final ledger = MemoryLedger();
      final bank = await ledger.account(
        tester,
        'Bank',
        type: AccountType.bank,
        opening: baht(50000),
        date: _march1,
        mode: SelectionMode.full,
      );
      final fund = await ledger.account(
        tester,
        'Fund',
        type: AccountType.investment,
        opening: baht(100000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await ledger.submit(
        tester,
        TransferPayload(
          source: TrackedEndpoint(bank),
          destination: TrackedEndpoint(fund),
          sourceAmount: baht(10000),
          effectiveDate: on(_march(10)),
        ),
      );
      final transfer = await _only(tester, ledger, EntryType.transfer);
      await ledger.submit(
        tester,
        ObservationPayload(
          accountId: fund,
          target: baht(115000),
          kind: ObservationKind.valuation,
          effectiveDate: on(_march(20)),
        ),
      );
      final valuation = await _only(tester, ledger, EntryType.valuation);
      final view = await ledger.run(
        tester,
        () => ledger.service.readOperation(valuation),
      );
      expect(view!.adjustment!.delta, baht(5000));

      await _openCorrection(tester, ledger, operationId: transfer);
      await _enter(tester, CorrectionKeys.amount, '8000');
      await _enter(tester, CorrectionKeys.reason, 'Only 8,000 went in');
      await _tap(tester, find.byKey(CorrectionKeys.preview));
      await _settle(tester, ledger);
      expect(
        find.text(
          en.previewAdjustment(
            '5,000.00 THB',
            '7,000.00 THB',
            '115,000.00 THB',
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(CorrectionKeys.confirm));
      await _settle(tester, ledger);
      final after = await ledger.run(
        tester,
        () => ledger.service.readOperation(valuation),
      );
      expect(after!.adjustment!.target, baht(115000));
      expect(after.adjustment!.delta, baht(7000));
      expect(await _balance(tester, ledger, fund), baht(115000));
      expect(await _balance(tester, ledger, bank), baht(42000));

      await _openAudit(tester, ledger, valuation);
      expect(find.text(en.auditTarget('115,000.00 THB')), findsWidgets);
      expect(find.text(en.auditAdjustment('7,000.00 THB')), findsOneWidget);
    });

    group('a transfer with a supplied rate', () {
      late AccountId cash;
      late AccountId wallet;
      late OperationId transfer;
      late String evidenceId;

      Future<void> seed(WidgetTester tester, MemoryLedger ledger) async {
        cash = await ledger.account(
          tester,
          'Cash',
          opening: baht(40000),
          date: _march1,
          mode: SelectionMode.full,
        );
        wallet = await ledger.account(
          tester,
          'Wallet',
          type: AccountType.eWallet,
          opening: Money(usd, minorUnits: 0),
          date: _march1,
          mode: SelectionMode.full,
        );
        final rate = (FxRate.of(
          usd,
          thb,
          (Ratio.parseDecimal('35') as MoneyOk<Ratio>).value,
        ) as MoneyOk<FxRate>).value;
        evidenceId = 'rate${'0' * 27}1';
        await ledger.submit(
          tester,
          TransferPayload(
            source: TrackedEndpoint(cash),
            destination: TrackedEndpoint(wallet),
            sourceAmount: baht(3500),
            destinationAmount: Money(usd, minorUnits: 10000),
            effectiveDate: on(_march(20)),
            suppliedRate: RateEvidence(
              id: evidenceId,
              rate: rate,
              asOf: _march(20),
              origin: RateOrigin.userSupplied,
              source: 'Synthetic bank',
              recordedAtUtc: DateTime.utc(2026, 3, 20),
            ),
          ),
        );
        transfer = await _only(tester, ledger, EntryType.transfer);
      }

      Future<TransferDetails> details(
        WidgetTester tester,
        MemoryLedger ledger,
      ) async => (await ledger.run(
        tester,
        () => ledger.service.readOperation(transfer),
      ))!.transfer!;

      testWidgets('is shown; an amount-only correction keeps it', (
        tester,
      ) async {
        final ledger = MemoryLedger();
        await seed(tester, ledger);
        await _openCorrection(tester, ledger, operationId: transfer);
        // In the current version and in the rate choice.
        expect(find.text(en.fxSourceLine('Synthetic bank')), findsNWidgets(2));
        expect(find.byKey(CorrectionKeys.rateKeep), findsOneWidget);
        await _enter(tester, CorrectionKeys.destinationAmount, '99');
        await _enter(tester, CorrectionKeys.reason, 'Fee taken by the wallet');
        await _tap(tester, find.byKey(CorrectionKeys.preview));
        await _settle(tester, ledger);
        await _tap(tester, find.byKey(CorrectionKeys.confirm));
        await _settle(tester, ledger);
        expect((await details(tester, ledger)).suppliedRate!.id, evidenceId);
      });

      testWidgets('a new date needs a re-dated rate or its removal', (
        tester,
      ) async {
        final ledger = MemoryLedger();
        await seed(tester, ledger);
        await _openCorrection(tester, ledger, operationId: transfer);
        await _pickDay(tester, en.entryDateLabel, '15');
        await _enter(tester, CorrectionKeys.reason, 'Wrong date');
        await _tap(tester, find.byKey(CorrectionKeys.preview));
        await _settle(tester, ledger);
        expect(
          find.text(en.correctionRateDated('Mar 20, 2026')),
          findsOneWidget,
        );
        expect(find.byKey(CorrectionKeys.confirm), findsNothing);

        // A rate for the new date, under a new evidence record.
        await _tap(tester, find.byKey(CorrectionKeys.rateEdit));
        await _enter(tester, CorrectionKeys.rate, '36');
        await _enter(tester, CorrectionKeys.rateSource, 'Synthetic board');
        await _tap(tester, find.byKey(CorrectionKeys.preview));
        await _settle(tester, ledger);
        await _tap(tester, find.byKey(CorrectionKeys.confirm));
        await _settle(tester, ledger);
        final after = await details(tester, ledger);
        expect(after.suppliedRate!.id, isNot(evidenceId));
        expect(after.suppliedRate!.asOf, _march(15));
        expect(after.suppliedRate!.source, 'Synthetic board');

        // Each version shows its implied and supplied rates.
        await _openAudit(tester, ledger, transfer);
        final original = find.byKey(AuditKeys.version(1));
        expect(
          find.descendant(
            of: original,
            matching: find.text(en.fxSourceLine('Synthetic bank')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(AuditKeys.version(2)),
            matching: find.text(en.fxSourceLine('Synthetic board')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: original,
            matching: find.textContaining(
              en.transferImpliedRate('').split(':').first,
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('or the rate is removed', (tester) async {
        final ledger = MemoryLedger();
        await seed(tester, ledger);
        await _openCorrection(tester, ledger, operationId: transfer);
        await _pickDay(tester, en.entryDateLabel, '15');
        await _enter(tester, CorrectionKeys.reason, 'Wrong date');
        await _tap(tester, find.byKey(CorrectionKeys.rateRemove));
        await _tap(tester, find.byKey(CorrectionKeys.preview));
        await _settle(tester, ledger);
        await _tap(tester, find.byKey(CorrectionKeys.confirm));
        await _settle(tester, ledger);
        final after = await details(tester, ledger);
        expect(after.suppliedRate, isNull);
        final op = await ledger.run(
          tester,
          () => ledger.service.readOperation(transfer),
        );
        expect(op!.active.effectiveDate.date, _march(15));
      });
    });

    testWidgets('a backdated correction puts a specified amount out of date '
        '(ACC-07)', (tester) async {
      final ledger = MemoryLedger();
      final savings = await ledger.account(
        tester,
        'Savings',
        type: AccountType.bank,
        opening: baht(100000),
        date: _march1,
        mode: SelectionMode.specified,
        specified: baht(30000),
      );
      final cash = await ledger.account(
        tester,
        'Cash',
        opening: baht(1000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.income,
          accountId: cash,
          amount: baht(500),
          effectiveDate: on(_march(5)),
        ),
      );
      final income = await _only(tester, ledger, EntryType.income);
      await _openCorrection(tester, ledger, operationId: income);
      // Wrong account in the original? Here only the amount changes, so
      // the savings choice is untouched.
      await _enter(tester, CorrectionKeys.amount, '600');
      await _enter(tester, CorrectionKeys.reason, 'Typo');
      await _tap(tester, find.byKey(CorrectionKeys.preview));
      await _settle(tester, ledger);
      expect(find.text(en.previewStaleSelection('Savings')), findsNothing);
      await _tap(tester, find.byKey(CorrectionKeys.confirm));
      await _settle(tester, ledger);

      // An expense on the savings account, corrected later, does.
      await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: savings,
          amount: baht(1000),
          effectiveDate: on(_march(6)),
        ),
      );
      final expense = await _only(tester, ledger, EntryType.expense);
      await ledger.select(
        tester,
        savings,
        SelectionMode.specified,
        specified: baht(30000),
      );
      await _openCorrection(tester, ledger, operationId: expense);
      await _enter(tester, CorrectionKeys.amount, '2000');
      await _enter(tester, CorrectionKeys.reason, 'Two withdrawals');
      await _tap(tester, find.byKey(CorrectionKeys.preview));
      await _settle(tester, ledger);
      expect(find.text(en.previewStaleSelection('Savings')), findsOneWidget);
    });

    testWidgets('a complete correction form is kept before the dataset '
        'closes and reopens on its draft', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      final editors = OpenEditors();
      await _openCorrection(
        tester,
        ledger,
        operationId: seed.expense,
        editors: editors,
      );
      await _enter(tester, CorrectionKeys.amount, '250');
      await _enter(tester, CorrectionKeys.reason, 'Receipt said 250');
      await ledger.run(tester, editors.flushAll);
      final kept = (await ledger.run(tester, ledger.service.drafts)).single;
      expect(editors.targets.single.draftId, kept.id);
      final payload =
          (kept.body as CommandDraftBody).payload as ReviseOperationPayload;
      expect(payload.reason, 'Receipt said 250');
      expect(await _balance(tester, ledger, seed.cash), baht(39800));

      await _openCorrection(tester, ledger, draftId: kept.id);
      expect(find.text('Receipt said 250'), findsOneWidget);
      expect(find.text('250.00'), findsOneWidget);
    });
  });

  group('void', () {
    testWidgets('a void needs a reason, stops counting, stays auditable and '
        'is worded apart from a reversal', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      // Dated in the month the history shows by default.
      await seed.plant(tester, ledger, date: ledger.today);
      final results = <Object?>[];
      await _openCorrection(
        tester,
        ledger,
        operationId: seed.expense,
        voiding: true,
        results: results,
      );
      expect(find.text(en.voidTitle), findsOneWidget);
      expect(find.text(en.voidExplanation), findsOneWidget);
      expect(find.text(en.correctionExplanation), findsNothing);
      expect(find.byKey(CorrectionKeys.amount), findsNothing);
      await _tap(tester, find.byKey(CorrectionKeys.preview));
      await _settle(tester, ledger);
      expect(find.text(en.fieldRequired), findsOneWidget);

      await _enter(tester, CorrectionKeys.reason, 'Entered twice');
      await _tap(tester, find.byKey(CorrectionKeys.preview));
      await _settle(tester, ledger);
      await _tap(tester, find.byKey(CorrectionKeys.confirm));
      await _settle(tester, ledger);
      expect(results, [true]);
      expect(await _balance(tester, ledger, seed.cash), baht(40000));

      await _openAudit(tester, ledger, seed.expense);
      expect(find.text(en.auditVoidedState), findsOneWidget);
      expect(find.text(en.auditVersionVoid('2')), findsOneWidget);
      expect(find.text(en.auditReason('Entered twice')), findsOneWidget);
      expect(find.byKey(AuditKeys.correct), findsNothing);
      expect(find.byKey(AuditKeys.voidRecord), findsNothing);

      // History hides voided records unless asked, then marks them.
      await pumpRoute(
        tester,
        (_) => HistoryScreen(
          service: ledger.service,
          clock: ledger.clock,
          onOffset: (_) async {},
          onDetails: (_) async {},
        ),
      );
      await _settle(tester, ledger);
      expect(find.byKey(HistoryKeys.entry(seed.expense)), findsNothing);
      await _tap(tester, find.byKey(HistoryKeys.showVoided));
      await _settle(tester, ledger);
      expect(find.byKey(HistoryKeys.entry(seed.expense)), findsOneWidget);
      expect(find.text(en.historyVoided), findsOneWidget);
      expect(find.byKey(HistoryKeys.offset(seed.expense)), findsNothing);
      expect(find.byKey(HistoryKeys.details(seed.expense)), findsOneWidget);
    });
  });

  group('accounts', () {
    testWidgets('archiving needs a reason, hides the account from new '
        'entries and keeps its balance counting; restore reverses it', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await _openAccount(tester, ledger, seed.cash);
      expect(find.text(en.accountActiveState), findsOneWidget);
      await _tap(tester, find.byKey(AuditKeys.archive));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(AuditKeys.archiveConfirm))
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byKey(AuditKeys.archiveReason), 'Closed');
      await tester.pump();
      await tester.tap(find.byKey(AuditKeys.archiveConfirm));
      await tester.pumpAndSettle();
      await _settle(tester, ledger);
      expect(find.text(en.accountArchivedState), findsOneWidget);
      expect(find.text(en.auditReason('Closed')), findsOneWidget);
      expect(find.text(en.accountVersionArchived), findsOneWidget);

      // Still counted; no longer offered for a new entry.
      final state = await ledger.overview(
        tester,
        OverviewQuery(asOf: ledger.today, reportingCurrency: thb),
      );
      expect(state.view.aggregate.recordedWealth['THB'], baht(39800));
      await pumpRoute(
        tester,
        (_) => EntryScreen(service: ledger.service, clock: ledger.clock),
      );
      await pumpUntil(
        tester,
        () => find.byKey(EntryKeys.post).evaluate().isNotEmpty,
      );
      expect(find.byKey(EntryKeys.account(seed.cash)), findsNothing);

      await _openAccount(tester, ledger, seed.cash);
      await _tap(tester, find.byKey(AuditKeys.archive));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AuditKeys.archiveReason), 'Reopened');
      await tester.pump();
      await tester.tap(find.byKey(AuditKeys.archiveConfirm));
      await tester.pumpAndSettle();
      await _settle(tester, ledger);
      expect(find.text(en.accountActiveState), findsOneWidget);
    });

    testWidgets('an ownership change is a dated adjustment with a reason, '
        'not income or spending', (tester) async {
      final ledger = MemoryLedger();
      final joint = await ledger.account(
        tester,
        'Joint',
        type: AccountType.bank,
        opening: baht(50000),
        date: _march1,
        mode: SelectionMode.full,
      );
      await _openAccount(tester, ledger, joint);
      // The balance the change starts from, for the chosen date.
      expect(
        find.text(en.ownershipOwnedOn('Apr 1, 2026', '50,000.00 THB')),
        findsOneWidget,
      );
      await _enter(tester, AuditKeys.ownershipAmount, '30,000');
      await _tap(tester, find.byKey(AuditKeys.ownershipPreview));
      await _settle(tester, ledger);
      expect(find.text(en.fieldRequired), findsOneWidget);
      expect(find.byKey(AuditKeys.ownershipSave), findsNothing);
      await _enter(tester, AuditKeys.ownershipReason, 'Partner share split');
      await _tap(tester, find.byKey(AuditKeys.ownershipPreview));
      await _settle(tester, ledger);
      expect(
        find.text(en.previewBalance('Joint', '50,000.00 THB', '30,000.00 THB')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(AuditKeys.ownershipSave));
      await _settle(tester, ledger);
      expect(find.text(en.ownershipSaved), findsOneWidget);
      expect(await _balance(tester, ledger, joint), baht(30000));
      final state = await ledger.overview(
        tester,
        OverviewQuery(
          asOf: ledger.today,
          reportingCurrency: thb,
          cashFlowFrom: _march1,
        ),
      );
      expect(state.view.cashFlow!.income, isEmpty);
      expect(state.view.cashFlow!.expense, isEmpty);
      await _only(tester, ledger, EntryType.ownershipAdjustment);
    });
  });

  group('languages and large text', () {
    testWidgets('Thai correction and void wording', (tester) async {
      final ledger = MemoryLedger();
      final seed = _Seed();
      await seed.plant(tester, ledger);
      await _openCorrection(
        tester,
        ledger,
        operationId: seed.expense,
        voiding: true,
        locale: const Locale('th'),
      );
      expect(find.text(th.voidExplanation), findsOneWidget);
    });

    for (final locale in const [Locale('en'), Locale('th')]) {
      for (final scale in const [2.0, 3.2]) {
        testWidgets('${locale.languageCode} at $scale: correction, details '
            'and account fit a small phone', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          addTearDown(tester.view.reset);
          final ledger = MemoryLedger();
          final seed = _Seed();
          await seed.plant(tester, ledger);
          await _openCorrection(
            tester,
            ledger,
            operationId: seed.expense,
            locale: locale,
          );
          await _enter(tester, CorrectionKeys.amount, '250');
          await _enter(tester, CorrectionKeys.reason, 'Synthetic reason');
          await _tap(tester, find.byKey(CorrectionKeys.preview));
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);
          await _tap(tester, find.byKey(CorrectionKeys.confirm));
          await _settle(tester, ledger);

          await _openAudit(tester, ledger, seed.expense, locale: locale);
          expect(tester.takeException(), isNull);
          await _openAccount(tester, ledger, seed.cash, locale: locale);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
