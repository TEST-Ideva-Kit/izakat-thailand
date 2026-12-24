// T026: quick entry with a visible editable today and recent account,
// encrypted draft resume, explicit confirmation of pasted dates (ambiguous,
// invalid, Buddhist Era), duplicate taps, categories and templates that
// only ever prefill drafts. Real service over an in-memory ledger.
// Synthetic data only.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/templates.dart';
import 'package:mobile/features/ledger/presentation/date_confirmation.dart';
import 'package:mobile/features/ledger/presentation/entry_screen.dart';
import 'package:mobile/features/ledger/presentation/templates_screen.dart';

import '../support/presentation_harness.dart';

final CalendarDate _jan1 = CalendarDate(2026, 1, 1);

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

/// Lets the debounced draft save and any service call finish.
Future<void> _settle(WidgetTester tester, MemoryLedger ledger) async {
  await tester.pump(const Duration(milliseconds: 500));
  await ledger.run(tester, () async {});
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _openEntry(
  WidgetTester tester,
  MemoryLedger ledger, {
  String? draftId,
  Locale locale = const Locale('en'),
  List<Object?>? results,
}) async {
  await pumpRoute(
    tester,
    (_) => EntryScreen(
      service: ledger.service,
      clock: ledger.clock,
      draftId: draftId,
    ),
    locale: locale,
    results: results,
  );
  await pumpUntil(
    tester,
    () =>
        find.byKey(EntryKeys.post).evaluate().isNotEmpty ||
        find.byKey(EntryKeys.discard).evaluate().isNotEmpty,
  );
}

Future<AccountId> _cash(WidgetTester tester, MemoryLedger ledger) =>
    ledger.account(
      tester,
      'Cash',
      opening: baht(40000),
      date: _jan1,
      mode: SelectionMode.full,
    );

Future<List<OperationRevision>> _entries(
  WidgetTester tester,
  MemoryLedger ledger,
) async {
  final page = await ledger.run(
    tester,
    () => ledger.service.queryHistory(
      HistoryFilter(
        types: const {EntryType.income, EntryType.expense, EntryType.refund},
      ),
    ),
  );
  return (page as HistoryPage).entries;
}

Future<Money> _balance(
  WidgetTester tester,
  MemoryLedger ledger,
  AccountId id,
) async {
  final s = await ledger.snapshot(tester);
  return (LedgerReplay.of(
    s.context,
  ).balanceAt(id, ledger.today) as KnownBalance).amount;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets('Office handoff 60 interaction', (tester) async {
    final ledger = MemoryLedger();
    final cash = await _cash(tester, ledger);
    await _balance(tester, ledger, cash);

    await _openEntry(tester, ledger);
    final action = find.text('Hide keyboard');
    expect(action, findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.ensureVisible(action);
    await tester.pump();
    await tester.tap(action);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.testTextInput.isVisible, isFalse);
  });
  testWidgets(
    'Office entry focuses the amount for a new draft, not a resumed draft',
    (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      final openingBalance = await _balance(tester, ledger, cash);

      await _openEntry(tester, ledger);
      final amount = find.descendant(
        of: find.byKey(EntryKeys.amount),
        matching: find.byType(EditableText),
      );
      expect(amount, findsOneWidget);
      expect(tester.widget<EditableText>(amount).focusNode.hasFocus, isTrue);
      expect(await _entries(tester, ledger), isEmpty);
      expect(await _balance(tester, ledger, cash), openingBalance);

      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '50');
      await _tap(tester, find.byKey(EntryKeys.keepDraft));
      await _settle(tester, ledger);
      final draft = (await ledger.run(tester, ledger.service.drafts)).single;

      await _openEntry(tester, ledger, draftId: draft.id);
      expect(amount, findsOneWidget);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(EntryKeys.amount),
                matching: find.byType(EditableText),
              ),
            )
            .focusNode
            .hasFocus,
        isFalse,
      );
      expect(await _entries(tester, ledger), isEmpty);
      expect(await _balance(tester, ledger, cash), openingBalance);
    },
  );

  group('quick entry', () {
    testWidgets('today is shown and editable; posting an expense uses the '
        'chosen account and remembers it', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      final results = <Object?>[];
      await _openEntry(tester, ledger, results: results);
      expect(find.text('Apr 1, 2026'), findsOneWidget);
      expect(
        tester
            .widget<ListTile>(
              find.ancestor(
                of: find.text('Apr 1, 2026'),
                matching: find.byType(ListTile),
              ),
            )
            .onTap,
        isNotNull,
      );
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '200');
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(results, [true]);
      expect(await _balance(tester, ledger, cash), baht(39800));
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
      expect(
        tester.takeAnnouncements(),
        contains(isAccessibilityAnnouncement(en.entrySavedAnnouncement)),
      );

      // The next entry starts on the account used last.
      await _openEntry(tester, ledger);
      final group = tester.widget<RadioGroup<AccountId>>(
        find.byType(RadioGroup<AccountId>),
      );
      expect(group.groupValue, cash);
    });

    testWidgets('a draft never changes a balance and resumes with its '
        'stable command ID', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      final revision = await ledger.run(tester, ledger.service.currentRevision);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '1,250.50');
      await _enter(tester, EntryKeys.note, 'Synthetic groceries');
      await _tap(tester, find.byKey(EntryKeys.keepDraft));
      await _settle(tester, ledger);

      final drafts = await ledger.run(tester, ledger.service.drafts);
      expect(drafts, hasLength(1));
      final draft = drafts.single;
      expect(
        await ledger.run(tester, ledger.service.currentRevision),
        revision,
      );
      expect(await _balance(tester, ledger, cash), baht(40000));

      await _openEntry(tester, ledger, draftId: draft.id);
      expect(find.text('1250.50'), findsOneWidget);
      expect(find.text('Synthetic groceries'), findsOneWidget);
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      final posted = (await _entries(tester, ledger)).single;
      expect(posted.commandId, draft.commandId);
      expect(posted.note, 'Synthetic groceries');
      expect(
        await _balance(tester, ledger, cash),
        Money(thb, minorUnits: 3874950),
      );
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
    });

    testWidgets('a post refused while storage is unavailable is retried '
        'from the same screen and commits once under the draft ID', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      final results = <Object?>[];
      await _openEntry(tester, ledger, results: results);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '50');
      await _enter(tester, EntryKeys.note, 'Synthetic retried purchase');
      await _settle(tester, ledger);
      final draft = (await ledger.run(tester, ledger.service.drafts)).single;

      ledger.lock();
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(find.text(en.commandStorageUnavailable), findsOneWidget);
      expect(find.byType(EntryScreen), findsOneWidget);
      expect(results, isEmpty);

      ledger.unlock();
      expect(await _entries(tester, ledger), isEmpty);
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(results, [true]);
      final posted = (await _entries(tester, ledger)).single;
      expect(posted.commandId, draft.commandId);
      expect(posted.note, 'Synthetic retried purchase');
      expect(await _balance(tester, ledger, cash), baht(39950));
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
    });

    testWidgets('two identical purchases from two entry screens are two '
        'entries', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      for (var i = 0; i < 2; i++) {
        await _openEntry(tester, ledger);
        await _tap(tester, find.byKey(EntryKeys.account(cash)));
        await _enter(tester, EntryKeys.amount, '99');
        await _enter(tester, EntryKeys.note, 'Synthetic identical purchase');
        await _tap(tester, find.byKey(EntryKeys.post));
        await _settle(tester, ledger);
      }
      final entries = await _entries(tester, ledger);
      expect(entries, hasLength(2));
      expect(entries.map((e) => e.commandId).toSet(), hasLength(2));
      expect(await _balance(tester, ledger, cash), baht(39802));
    });

    testWidgets('a flush started with a post in the same moment never '
        'brings the committed draft back', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      final vm = EntryViewModel(service: ledger.service, clock: ledger.clock);
      await ledger.run(tester, () async {
        await vm.load();
        vm.update(
          type: RoutineEntryType.refund,
          accountId: cash,
          amount: '200',
          offsets: EntryType.expense,
        );
        // Post and the background flush in the same microtask.
        final posting = vm.post();
        final flushing = vm.flush();
        await Future.wait<Object?>([posting, flushing]);
      });
      expect(vm.posted, isTrue);
      final refunds = await ledger.run(
        tester,
        () => ledger.service.queryHistory(
          HistoryFilter(types: const {EntryType.refund}),
        ),
      );
      expect((refunds as HistoryPage).entries, hasLength(1));
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
      vm.dispose();
    });

    testWidgets('a double tap posts once', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '200');
      await tester.ensureVisible(find.byKey(EntryKeys.post));
      await tester.tap(find.byKey(EntryKeys.post));
      await tester.tap(find.byKey(EntryKeys.post), warnIfMissed: false);
      await _settle(tester, ledger);
      expect(await _entries(tester, ledger), hasLength(1));
      expect(await _balance(tester, ledger, cash), baht(39800));
    });

    testWidgets('missing account and amount are explained; nothing posts', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(find.text(en.fieldRequired), findsWidgets);
      expect(await _entries(tester, ledger), isEmpty);
      expect(
        tester.takeAnnouncements(),
        contains(isAccessibilityAnnouncement(en.formCheckFields)),
      );
    });

    testWidgets('an unclassified refund stays a draft and is never income', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.type(RoutineEntryType.refund)));
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '300');
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(find.text(en.issueCashFlowClassificationPending), findsOneWidget);
      expect(await _entries(tester, ledger), isEmpty);
      expect(await ledger.run(tester, ledger.service.drafts), hasLength(1));

      await _tap(tester, find.byKey(EntryKeys.offsetsExpense));
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      final refund = (await _entries(tester, ledger)).single;
      expect(refund.type, EntryType.refund);
      expect(refund.offsetsEntryType, EntryType.expense);
    });
  });

  group('date confirmation', () {
    testWidgets('an ambiguous pasted date needs a candidate choice before '
        'posting, and keeps its interpretation', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '75');
      await _enter(tester, DateConfirmationKeys.text, '01/03/2026');
      expect(find.text(en.dateCandidatesHeading), findsOneWidget);
      expect(find.text('Mar 1, 2026'), findsOneWidget);
      expect(find.text('Jan 3, 2026'), findsOneWidget);
      expect(find.textContaining(en.dateSuggestedNotConfirmed), findsOneWidget);

      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(find.text(en.dateNeedsChoice), findsOneWidget);
      expect(await _entries(tester, ledger), isEmpty);
      final pending = await ledger.run(tester, ledger.service.drafts);
      expect(
        (pending.single.body as EntryDraftBody).pendingDateText,
        '01/03/2026',
      );

      final march1 = DateCandidate(
        date: CalendarDate(2026, 3, 1),
        interpretation: const DateInterpretation(
          calendar: DateCalendar.gregorian,
          order: DateFieldOrder.dayMonthYear,
          originalText: '01/03/2026',
        ),
      );
      await _tap(tester, find.byKey(DateConfirmationKeys.candidate(march1)));
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      final posted = (await _entries(tester, ledger)).single;
      expect(posted.effectiveDate.date, CalendarDate(2026, 3, 1));
      expect(posted.effectiveDate.source, DateEvidenceSource.pasted);
      expect(posted.effectiveDate.interpretation, march1.interpretation);
    });

    testWidgets('a confirmed pasted date survives a kept draft and resume', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '75');
      await _enter(tester, DateConfirmationKeys.text, '01/03/2026');
      final jan3 = DateCandidate(
        date: CalendarDate(2026, 1, 3),
        interpretation: const DateInterpretation(
          calendar: DateCalendar.gregorian,
          order: DateFieldOrder.monthDayYear,
          originalText: '01/03/2026',
        ),
      );
      await _tap(tester, find.byKey(DateConfirmationKeys.candidate(jan3)));
      await _tap(tester, find.byKey(EntryKeys.keepDraft));
      await _settle(tester, ledger);

      final draft = (await ledger.run(tester, ledger.service.drafts)).single;
      final body = draft.body as EntryDraftBody;
      expect(body.draft.effectiveDate.source, DateEvidenceSource.pasted);
      expect(body.draft.effectiveDate.interpretation, jan3.interpretation);
      expect(body.pendingDateText, isNull);

      await _openEntry(tester, ledger, draftId: draft.id);
      // The stored reading is shown as already chosen, not re-asked.
      expect(find.text('01/03/2026'), findsOneWidget);
      expect(
        tester
            .widget<RadioGroup<DateCandidate>>(
              find.byType(RadioGroup<DateCandidate>),
            )
            .groupValue,
        jan3,
      );
      expect(find.text(en.dateNeedsChoice), findsNothing);
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      final posted = (await _entries(tester, ledger)).single;
      expect(posted.commandId, draft.commandId);
      expect(posted.effectiveDate.date, CalendarDate(2026, 1, 3));
      expect(posted.effectiveDate.source, DateEvidenceSource.pasted);
      expect(posted.effectiveDate.interpretation, jan3.interpretation);
    });

    testWidgets('an unconfirmed pasted date resumes still awaiting a choice', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '75');
      await _enter(tester, DateConfirmationKeys.text, '01/03/2026');
      await _tap(tester, find.byKey(EntryKeys.keepDraft));
      await _settle(tester, ledger);
      final draft = (await ledger.run(tester, ledger.service.drafts)).single;

      await _openEntry(tester, ledger, draftId: draft.id);
      expect(find.text(en.dateCandidatesHeading), findsOneWidget);
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(find.text(en.dateNeedsChoice), findsOneWidget);
      expect(await _entries(tester, ledger), isEmpty);
    });

    testWidgets('invalid dates are rejected', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '75');
      await _enter(tester, DateConfirmationKeys.text, '31/02/2026');
      expect(find.text(en.fieldInvalidDate), findsWidgets);
      await _enter(tester, DateConfirmationKeys.text, 'next tuesday');
      expect(find.text(en.dateUnrecognized), findsOneWidget);
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(await _entries(tester, ledger), isEmpty);
    });

    testWidgets('a Buddhist Era year is never assumed', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '75');
      await _enter(tester, DateConfirmationKeys.text, '2569-03-01');
      expect(find.text(en.dateCandidatesHeading), findsOneWidget);
      final be = DateCandidate(
        date: CalendarDate(2026, 3, 1),
        interpretation: const DateInterpretation(
          calendar: DateCalendar.buddhistEra,
          order: DateFieldOrder.yearMonthDay,
          originalText: '2569-03-01',
        ),
      );
      expect(find.byKey(DateConfirmationKeys.candidate(be)), findsOneWidget);
      await _tap(tester, find.byKey(DateConfirmationKeys.candidate(be)));
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      final posted = (await _entries(tester, ledger)).single;
      expect(posted.effectiveDate.date, CalendarDate(2026, 3, 1));
      expect(
        posted.effectiveDate.interpretation!.calendar,
        DateCalendar.buddhistEra,
      );
    });

    testWidgets('a future date stays a draft', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '75');
      await _enter(tester, DateConfirmationKeys.text, '2026-05-01');
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(find.text(en.issueFutureDate), findsOneWidget);
      expect(await _entries(tester, ledger), isEmpty);
      expect(await ledger.run(tester, ledger.service.drafts), hasLength(1));
    });
  });

  group('categories and templates', () {
    Future<void> openTemplates(
      WidgetTester tester,
      MemoryLedger ledger, {
      Locale locale = const Locale('en'),
      List<String>? resumed,
      List<EntryTemplate?>? edited,
    }) async {
      await pumpRoute(
        tester,
        (_) => TemplatesScreen(
          service: ledger.service,
          clock: ledger.clock,
          onResumeDraft: (id) async => resumed?.add(id),
          onEditTemplate: (t) async => edited?.add(t),
        ),
        locale: locale,
      );
      await pumpUntil(
        tester,
        () =>
            find.text(en.draftsHeading).evaluate().isNotEmpty ||
            find.text(th.draftsHeading).evaluate().isNotEmpty,
      );
    }

    testWidgets('a category chosen on an entry is posted with it', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      final food = await ledger.category(tester, 'Synthetic food');
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '120');
      await _tap(tester, find.byKey(EntryKeys.category(food)));
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect((await _entries(tester, ledger)).single.categoryId, food);
    });

    testWidgets('an arrived template occurrence becomes a draft only on '
        'request; dismissal is permanent; nothing posts', (tester) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      final template = (validateTemplate(
        id: 'tpl_salary',
        name: 'Synthetic salary',
        type: RoutineEntryType.income,
        accountId: cash,
        amount: baht(50000),
        recurrence: MonthlyRecurrence(
          dayOfMonth: 25,
          startsOn: CalendarDate(2026, 2, 25),
        ),
      ) as Valid<EntryTemplate>).value;
      await ledger.template(tester, template);
      final revision = await ledger.run(tester, ledger.service.currentRevision);

      await openTemplates(tester, ledger);
      expect(
        find.text(en.dueOccurrence('Synthetic salary', 'Feb 25, 2026')),
        findsOneWidget,
      );
      expect(
        find.text(en.dueOccurrence('Synthetic salary', 'Mar 25, 2026')),
        findsOneWidget,
      );
      // Showing arrived occurrences posts nothing.
      expect(
        await ledger.run(tester, ledger.service.currentRevision),
        revision,
      );

      await _tap(
        tester,
        find.byKey(TemplatesKeys.createDraft('tpl_salary@2026-02-25')),
      );
      await _settle(tester, ledger);
      await _tap(
        tester,
        find.byKey(TemplatesKeys.dismiss('tpl_salary@2026-03-25')),
      );
      await _settle(tester, ledger);
      expect(find.text(en.dueEmpty), findsOneWidget);
      final drafts = await ledger.run(tester, ledger.service.drafts);
      final draft = (drafts.single.body as EntryDraftBody).draft;
      expect(draft.amount, baht(50000));
      expect(draft.source, EntrySource.template);
      expect(
        await ledger.run(tester, ledger.service.currentRevision),
        revision,
      );
      expect(await _balance(tester, ledger, cash), baht(40000));

      // Editing the template leaves the existing draft as it was.
      await ledger.run(
        tester,
        () => ledger.service.saveTemplate(template.edit(amount: baht(55000))),
      );
      final again = await ledger.run(tester, ledger.service.drafts);
      expect((again.single.body as EntryDraftBody).draft.amount, baht(50000));

      // Reopened later: the dismissed and drafted occurrences do not return.
      await openTemplates(tester, ledger);
      expect(find.text(en.dueEmpty), findsOneWidget);
    });

    testWidgets('the template editor saves an edit under the same ID', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      final results = <Object?>[];
      await pumpRoute(
        tester,
        (_) =>
            TemplateEditorScreen(service: ledger.service, clock: ledger.clock),
        results: results,
      );
      await pumpUntil(
        tester,
        () =>
            find.byKey(TemplatesKeys.editorAccount(cash)).evaluate().isNotEmpty,
      );
      await _enter(tester, TemplatesKeys.editorName, 'Synthetic rent');
      await _tap(tester, find.byKey(TemplatesKeys.editorAccount(cash)));
      await _enter(tester, TemplatesKeys.editorAmount, '8000');
      await _tap(tester, find.byKey(TemplatesKeys.editorMonthly));
      await _enter(tester, TemplatesKeys.editorDay, '31');
      await _tap(tester, find.byKey(TemplatesKeys.editorSave));
      await _settle(tester, ledger);
      expect(results, [true]);
      final saved = (await ledger.run(
        tester,
        ledger.service.listTemplates,
      )).templates.single.template;
      expect(saved.amount, baht(8000));
      expect(saved.recurrence!.dayOfMonth, 31);

      await pumpRoute(
        tester,
        (_) => TemplateEditorScreen(
          service: ledger.service,
          clock: ledger.clock,
          template: saved,
        ),
      );
      await pumpUntil(
        tester,
        () => find.byKey(TemplatesKeys.editorSave).evaluate().isNotEmpty,
      );
      await _enter(tester, TemplatesKeys.editorAmount, '8500');
      await _tap(tester, find.byKey(TemplatesKeys.editorSave));
      await _settle(tester, ledger);
      final edited = (await ledger.run(
        tester,
        ledger.service.listTemplates,
      )).templates.single.template;
      expect(edited.id, saved.id);
      expect(edited.amount, baht(8500));
      // A template never posts.
      expect(await _entries(tester, ledger), isEmpty);
    });

    testWidgets('an unreadable draft is offered for discard only', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      await _cash(tester, ledger);
      await ledger.unreadableDraft(tester, 'draft_newer');
      await openTemplates(tester, ledger);
      expect(find.text(en.draftUnreadable), findsOneWidget);
      expect(find.byKey(TemplatesKeys.resume('draft_newer')), findsNothing);
      await _tap(tester, find.byKey(TemplatesKeys.discard('draft_newer')));
      await _settle(tester, ledger);
      expect(find.text(en.draftUnreadable), findsNothing);
      expect(
        await ledger.run(tester, ledger.service.unreadableDrafts),
        isEmpty,
      );

      // Opening it directly also offers only discard.
      await ledger.unreadableDraft(tester, 'draft_newer2');
      await _openEntry(tester, ledger, draftId: 'draft_newer2');
      expect(find.text(en.draftUnreadable), findsOneWidget);
      expect(find.byKey(EntryKeys.post), findsNothing);
    });

    testWidgets('drafts can be resumed or discarded from the list', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await _cash(tester, ledger);
      await _openEntry(tester, ledger);
      await _tap(tester, find.byKey(EntryKeys.account(cash)));
      await _enter(tester, EntryKeys.amount, '42');
      await _tap(tester, find.byKey(EntryKeys.keepDraft));
      await _settle(tester, ledger);
      final id = (await ledger.run(tester, ledger.service.drafts)).single.id;
      final resumed = <String>[];
      await openTemplates(tester, ledger, resumed: resumed);
      expect(find.textContaining('42.00 THB'), findsOneWidget);
      await _tap(tester, find.byKey(TemplatesKeys.resume(id)));
      expect(resumed, [id]);
      await _tap(tester, find.byKey(TemplatesKeys.discard(id)));
      await _settle(tester, ledger);
      expect(await ledger.run(tester, ledger.service.drafts), isEmpty);
    });
  });

  group('languages and large text', () {
    testWidgets('Thai labels and errors', (tester) async {
      final ledger = MemoryLedger();
      await _cash(tester, ledger);
      await _openEntry(tester, ledger, locale: const Locale('th'));
      expect(find.text(th.entryTitle), findsOneWidget);
      expect(find.text(th.entryTypeExpense), findsOneWidget);
      await _enter(tester, DateConfirmationKeys.text, '01/03/2026');
      expect(find.text(th.dateCandidatesHeading), findsOneWidget);
      await _tap(tester, find.byKey(EntryKeys.post));
      await _settle(tester, ledger);
      expect(find.text(th.dateNeedsChoice), findsWidgets);
    });

    for (final locale in const [Locale('en'), Locale('th')]) {
      for (final scale in const [2.0, 3.2]) {
        testWidgets('${locale.languageCode} at $scale: entry and drafts fit '
            'a small phone', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          addTearDown(tester.view.reset);
          final ledger = MemoryLedger();
          final cash = await _cash(tester, ledger);
          await ledger.category(tester, 'Synthetic food and drink');
          await _openEntry(tester, ledger, locale: locale);
          await _tap(
            tester,
            find.byKey(EntryKeys.type(RoutineEntryType.refund)),
          );
          await _tap(tester, find.byKey(EntryKeys.account(cash)));
          await _enter(tester, DateConfirmationKeys.text, '01/03/2569');
          await _tap(tester, find.byKey(EntryKeys.post));
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);

          final template = (validateTemplate(
            id: 'tpl_x',
            name: 'Synthetic monthly template',
            type: RoutineEntryType.expense,
            accountId: cash,
            amount: baht(10),
            recurrence: MonthlyRecurrence(dayOfMonth: 1, startsOn: _jan1),
          ) as Valid<EntryTemplate>).value;
          await ledger.template(tester, template);
          await ledger.unreadableDraft(tester, 'draft_old');
          await pumpRoute(
            tester,
            (_) => TemplatesScreen(
              service: ledger.service,
              clock: ledger.clock,
              onResumeDraft: (_) async {},
              onEditTemplate: (_) async {},
            ),
            locale: locale,
          );
          await _settle(tester, ledger);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
