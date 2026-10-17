// 004 T016–T021: the Zakat planning screens in English and Thai, through
// the real ZakatPlanningService and LedgerService over an in-memory ledger
// database (synchronous FFI, so it runs in the widget tester's fake async
// zone; evaluations run inline instead of on another isolate). Every
// planning route renders the non-dismissible provisional banner with the
// three labels; statuses use text and icons; nothing names an obligation.
// Synthetic data only; the policy is UNAPPROVED and every result is
// provisional.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/presentation/date_confirmation.dart';
import 'package:mobile/features/ledger/presentation/fx_editor.dart';
import 'package:mobile/features/ledger/presentation/issue_text.dart';
import 'package:mobile/features/ledger/presentation/language_controller.dart';
import 'package:mobile/features/ledger/presentation/observation_screen.dart';
import 'package:mobile/features/ledger/presentation/open_editors.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/private_text_field.dart';
import 'package:mobile/features/ledger/presentation/selection_editor.dart';
import 'package:mobile/features/ledger/presentation/storage_view_model.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/evaluation_runner.dart';
import 'package:mobile/features/zakat/application/payments.dart';
import 'package:mobile/features/zakat/application/planning_availability.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/planning_service.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';
import 'package:mobile/features/zakat/application/start_assertions.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/presentation/anniversary_review_screen.dart';
import 'package:mobile/features/zakat/presentation/benchmark_screen.dart';
import 'package:mobile/features/zakat/presentation/payments_screen.dart';
import 'package:mobile/features/zakat/presentation/planning_home_screen.dart';
import 'package:mobile/features/zakat/presentation/planning_scaffold.dart';
import 'package:mobile/features/zakat/presentation/planning_text.dart';
import 'package:mobile/features/zakat/presentation/scope_history_screen.dart';
import 'package:mobile/features/zakat/presentation/snapshots_screen.dart';
import 'package:mobile/features/zakat/presentation/start_date_screen.dart';
import 'package:mobile/features/zakat/presentation/timeline_screen.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';

import '../support/presentation_harness.dart';
import '../support/scope_wording.dart';
import '../support/storage_fakes.dart';

CalendarDate _d(String iso) => CalendarDate.tryParseIso(iso)!;

/// Runs evaluations inline (the widget tester's zone has no isolates).
Future<T> _inline<T>(T Function() task) async => task();

/// Holds evaluations until [open] (to observe the `updating` state).
final class _Gate {
  Completer<void>? _closed;

  void close() => _closed = Completer<void>();

  void open() {
    _closed?.complete();
    _closed = null;
  }

  Future<T> run<T>(T Function() task) async {
    await _closed?.future;
    return task();
  }
}

/// The real service, recording every submitted command ID.
final class _RecordingPlanning extends ZakatPlanningService {
  _RecordingPlanning({
    required super.store,
    required super.clock,
    required super.ids,
    required super.build,
    super.executor,
  });

  final List<CommandId> planningIds = [];
  final List<CommandId> ledgerIds = [];

  /// The next submission fails as if storage dropped before an
  /// acknowledgement (simulated failure; nothing is written).
  bool failNext = false;

  @override
  Future<PlanningCommandResult> submit(PlanningCommand command) async {
    planningIds.add(command.id);
    if (failNext) {
      failNext = false;
      return const PlanningStorageUnavailable();
    }
    return super.submit(command);
  }

  @override
  Future<PlanningCommandResult> submitPaymentWithExpense(
    PlanningCommand planning,
    LedgerCommand ledger,
  ) async {
    planningIds.add(planning.id);
    ledgerIds.add(ledger.id);
    if (failNext) {
      failNext = false;
      return const PlanningStorageUnavailable();
    }
    return super.submitPaymentWithExpense(planning, ledger);
  }
}

/// A planning world: one in-memory ledger, its planning service and the
/// app router.
final class _World {
  _World({
    CalendarDate? today,
    PlanningBuild build = PlanningBuild.syntheticPrototype,
    EvaluationExecutor executor = _inline,
  }) : ledger = MemoryLedger(today: today) {
    planning = _RecordingPlanning(
      store: ledger.store,
      clock: ledger.clock,
      ids: ledger.ids,
      build: build,
      executor: executor,
    );
  }

  final MemoryLedger ledger;
  late final _RecordingPlanning planning;

  AppRouter router() {
    final events = StorageEvents();
    final files = FakeDatasetFileSystem(events);
    final keys = FakeKeyStore(events);
    return AppRouter(
      storage: StorageViewModel(
        StorageLifecycle(
          bootstrap: DatasetBootstrap(files: files, keyStore: keys),
          deletion: DatasetDeletion(files: files, keyStore: keys),
          clock: ledger.clock,
        ),
      ),
      language: LanguageController(service: ledger.service),
      service: ledger.service,
      clock: ledger.clock,
      editors: OpenEditors(),
      planning: planning,
    );
  }

  Future<int> revision(WidgetTester tester) async =>
      switch (await ledger.run(tester, planning.currentPlanningRevision)) {
        PlanningAvailable(:final value) => value,
        final other => fail('$other'),
      };

  Future<PlanningCommandResult> plan(
    WidgetTester tester,
    PlanningPayload payload, {
    bool expectCommitted = true,
  }) async {
    final expected = await revision(tester);
    final result = await ledger.run(
      tester,
      () => planning.submit(
        PlanningCommand(
          id: CommandId(planning.newId()),
          expectedPlanningRevision: expected,
          payload: payload,
        ),
      ),
    );
    if (expectCommitted) expect(result, isA<PlanningCommitted>());
    return result;
  }

  Future<void> price(
    WidgetTester tester,
    String iso, [
    String text = '4000.00',
    BenchmarkUnitCode unit = BenchmarkUnitCode.fineGram,
  ]) => plan(
    tester,
    RecordBenchmarkPricePayload(
      priceId: planning.newId(),
      priceDate: _d(iso),
      priceText: text,
      unit: unit,
      source: 'Synthetic board',
    ),
  );

  /// FX-03 through 002 commands: opening 200,000.00 on 2025-01-05 (full
  /// selection), income 200,000.00 on 2025-02-01; prices of 4,000.00 per
  /// gram on those dates, on the 2026-01-21 anniversary and on [today].
  Future<AccountId> fx03(WidgetTester tester, {bool prices = true}) async {
    final bank = await ledger.account(
      tester,
      'Synthetic bank',
      type: AccountType.bank,
      opening: baht(200000),
      date: _d('2025-01-05'),
      mode: SelectionMode.full,
    );
    await ledger.submit(
      tester,
      EntryPayload(
        type: RoutineEntryType.income,
        accountId: bank,
        amount: baht(200000),
        effectiveDate: on(_d('2025-02-01')),
      ),
    );
    if (!prices) return bank;
    for (final date in ['2025-01-05', '2025-02-01', '2026-01-21']) {
      await price(tester, date);
    }
    await price(tester, ledger.today.toIso());
    return bank;
  }

  Future<CommandReceipt> expense(
    WidgetTester tester,
    AccountId account,
    int whole,
    String iso,
  ) async {
    final result = await ledger.submit(
      tester,
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: account,
        amount: baht(whole),
        effectiveDate: on(_d(iso)),
      ),
    );
    return (result as Committed).receipt;
  }

  /// Saves the estimate of [anniversary] exactly as previewed.
  Future<AssessmentSnapshot> saveEstimate(
    WidgetTester tester,
    String anniversary,
  ) async {
    final review = switch (await ledger.run(
      tester,
      () => planning.openAnniversaryReview(_d(anniversary)),
    )) {
      PlanningAvailable(:final value) => value,
      final other => fail('$other'),
    };
    final snapshot = planning.previewSnapshot(review);
    final result = await ledger.run(
      tester,
      () => planning.submit(
        PlanningCommand(
          id: CommandId(planning.newId()),
          expectedPlanningRevision: snapshot.planningRevision,
          expectedLedgerRevision: snapshot.ledgerRevision,
          payload: SaveSnapshotPayload(snapshot),
        ),
      ),
    );
    expect(result, isA<PlanningCommitted>());
    return snapshot;
  }

  Future<List<PaymentView>> payments(WidgetTester tester) async =>
      switch (await ledger.run(
        tester,
        () => planning.listPayments(const PaymentQuery(includeVoided: true)),
      )) {
        PlanningAvailable(:final value) => value,
        final other => fail('$other'),
      };

  Future<List<SnapshotListItem>> estimates(WidgetTester tester) async =>
      switch (await ledger.run(tester, planning.listSnapshots)) {
        PlanningAvailable(:final value) => value,
        final other => fail('$other'),
      };
}

/// Pushes [route] (with [arguments]) through the app router.
class _Pusher extends StatefulWidget {
  const _Pusher(this.route, this.arguments);

  final String route;
  final Object? arguments;

  @override
  State<_Pusher> createState() => _PusherState();
}

class _PusherState extends State<_Pusher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) =>
          Navigator.of(context)
              .pushNamed<void>(widget.route, arguments: widget.arguments),
    );
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Lets in-memory reads, evaluations and frames complete.
Future<void> _settle(WidgetTester tester, [int frames = 60]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

Future<void> _pumpApp(
  WidgetTester tester,
  _World world,
  Widget home, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  final router = world.router();
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      onGenerateRoute: router.onGenerateRoute,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
  await _settle(tester);
}

Future<void> _pumpRoute(
  WidgetTester tester,
  _World world,
  String route, {
  Object? arguments,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) => _pumpApp(
  tester,
  world,
  _Pusher(route, arguments),
  locale: locale,
  textScale: textScale,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _enter(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
  await _settle(tester, 5);
}

/// The text field inside a PrivateTextField (or a TextField) found by key.
Finder _field(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(EditableText));

String _date(Locale locale, CalendarDate date) =>
    DateFormat.yMMMd(locale.toLanguageTag())
        .format(DateTime(date.year, date.month, date.day));

String _dual(AppLocalizations l10n, Locale locale, String iso) {
  final date = _d(iso);
  final hijri = (toHijri(date) as CalendarOk<HijriDate>).value;
  return l10n.zakatPlanningDualDate(
    _date(locale, date),
    hijriText(l10n, hijri),
  );
}

const List<(String, Locale)> _languages = [
  ('English', Locale('en')),
  ('Thai', Locale('th')),
];

AppLocalizations _l10n(Locale locale) => locale.languageCode == 'th' ? th : en;

void _expectBanner(WidgetTester tester, AppLocalizations l10n) {
  final banner = find.byType(ProvisionalBanner);
  expect(banner, findsOneWidget);
  for (final text in [
    l10n.zakatPlanningSelectedScopeLabel,
    l10n.zakatPlanningProvisionalLabel,
    l10n.zakatPlanningUnapprovedPolicyLabel('provisional-2026.1'),
  ]) {
    expect(
      find.descendant(of: banner, matching: find.text(text)),
      findsOneWidget,
      reason: text,
    );
  }
  // No dismiss action of any kind.
  for (final type in [
    IconButton,
    TextButton,
    OutlinedButton,
    FilledButton,
    InkWell,
    GestureDetector,
  ]) {
    expect(
      find.descendant(of: banner, matching: find.byType(type)),
      findsNothing,
    );
  }
  // Read by screen readers as one notice with every label.
  if (tester.binding.semanticsEnabled) {
    final merged = RegExp(
      [
        l10n.zakatPlanningBannerTitle,
        l10n.zakatPlanningSelectedScopeLabel,
        l10n.zakatPlanningProvisionalLabel,
        l10n.zakatPlanningUnapprovedPolicyLabel('provisional-2026.1'),
      ].map(RegExp.escape).join(r'\s+'),
    );
    expect(find.bySemanticsLabel(merged), findsOneWidget);
  }
}

/// No rendered text makes an obligation claim or uses non-planning
/// forbidden wording (FR-001), with the shared release-scope matchers
/// (test/support/scope_wording.dart) in both languages; only the three
/// label texts of the active locale are exempt, as in release-scope
/// rule 3.
void _expectNoObligation(WidgetTester tester, AppLocalizations l10n) {
  final labels = {
    l10n.zakatPlanningSelectedScopeLabel,
    l10n.zakatPlanningProvisionalLabel,
    l10n.zakatPlanningUnapprovedPolicyLabel('provisional-2026.1'),
  };
  for (final text in visibleTexts(tester)) {
    if (labels.contains(text)) continue;
    final normalized = normalizeWording(text);
    expect(obligationClaims.hasMatch(normalized), isFalse, reason: text);
    expect(
      forbiddenWording.hasMatch(normalized.replaceAll(planningTerms, ' ')),
      isFalse,
      reason: text,
    );
  }
}

const List<String> _plainRoutes = [
  AppRoutes.planningHome,
  AppRoutes.planningTimeline,
  AppRoutes.planningPrices,
  AppRoutes.planningScope,
  AppRoutes.planningStartDate,
  AppRoutes.planningEstimates,
  AppRoutes.planningPayments,
];

void main() {
  group('T016 scaffold, banner, routes and entry tile', () {
    for (final (language, locale) in _languages) {
      final l10n = _l10n(locale);

      testWidgets('$language: every /zakat-planning route renders the '
          'provisional banner with the three labels', (tester) async {
        final semantics = tester.ensureSemantics();
        final world = _World();
        await world.fx03(tester);
        for (final (route, arguments) in [
          for (final r in _plainRoutes) (r, null),
          (AppRoutes.planningReview, _d('2026-01-21')),
        ]) {
          await _pumpRoute(
            tester,
            world,
            route,
            arguments: arguments,
            locale: locale,
          );
          expect(tester.takeException(), isNull, reason: route);
          _expectBanner(tester, l10n);
          _expectNoObligation(tester, l10n);
        }
        semantics.dispose();
      });

      testWidgets('$language: enlarged text (2.0) does not clip the banner '
          'and statuses use icons as well as text', (tester) async {
        final world = _World();
        await world.fx03(tester);
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningHome,
          locale: locale,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        _expectBanner(tester, l10n);
        final tracking = find.textContaining(
          l10n.zakatPlanningTrackingIndicator(''),
        );
        expect(tracking, findsOneWidget);
        final line = find.ancestor(
          of: tracking,
          matching: find.byType(PlanningStatusLine),
        );
        expect(
          find.descendant(of: line, matching: find.byType(Icon)),
          findsOneWidget,
        );
        expect(
          find.textContaining(l10n.zakatPlanningEvidenceIndicator('')),
          findsOneWidget,
        );
        expect(
          find.textContaining(l10n.zakatPlanningResultIndicator('')),
          findsOneWidget,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      });

      testWidgets('$language: the overview tile opens planning and shows no '
          'planning term or status', (tester) async {
        final world = _World();
        await world.fx03(tester);
        await _pumpApp(
          tester,
          world,
          Builder(
            builder: (context) => Scaffold(
              body: SingleChildScrollView(
                child: OverviewScreen(
                  service: world.ledger.service,
                  clock: world.ledger.clock,
                  onManageAccounts: () {},
                  onPortfolioGroups: () {},
                  onZakatPlanning: () =>
                      Navigator.of(context)
                          .pushNamed<void>(AppRoutes.planningHome),
                ),
              ),
            ),
          ),
          locale: locale,
        );
        expect(find.text(l10n.zakatPlanningEntryTitle), findsOneWidget);
        expect(find.text(l10n.zakatPlanningEntrySubtitle), findsOneWidget);
        final statuses = {
          l10n.zakatPlanningStatusBelowNisab,
          l10n.zakatPlanningStatusHawlRunning,
          l10n.zakatPlanningStatusNeedsReview,
          l10n.zakatPlanningResultProvisional,
        };
        for (final text in visibleTexts(tester)) {
          expect(
            planningTerms.hasMatch(normalizeWording(text)),
            isFalse,
            reason: text,
          );
          expect(statuses.contains(text), isFalse, reason: text);
        }
        expect(find.byType(ProvisionalBanner), findsNothing);
        await _tap(tester, find.byKey(OverviewKeys.planning));
        expect(find.byType(PlanningHomeScreen), findsOneWidget);
        _expectBanner(tester, l10n);
      });

      testWidgets('$language: with the guard disabled the section shows '
          'only the explanation', (tester) async {
        final world = _World(build: PlanningBuild.distributable);
        await world.fx03(tester, prices: false);
        await _pumpRoute(tester, world, AppRoutes.planningHome, locale: locale);
        _expectBanner(tester, l10n);
        expect(find.byKey(PlanningHomeKeys.disabled), findsOneWidget);
        expect(
          find.text(l10n.zakatPlanningDisabledExplanation),
          findsOneWidget,
        );
        for (final key in [
          PlanningHomeKeys.timeline,
          PlanningHomeKeys.prices,
          PlanningHomeKeys.payments,
        ]) {
          expect(find.byKey(key), findsNothing);
        }
        expect(
          find.textContaining(l10n.zakatPlanningTrackingIndicator('')),
          findsNothing,
        );
      });

      testWidgets('$language: planning unavailable shows a non-financial '
          'code and the ledger keeps working', (tester) async {
        Future<T> failing<T>(T Function() task) async =>
            throw StateError('synthetic evaluator failure');
        final world = _World(executor: failing);
        final bank = await world.fx03(tester);
        await _pumpRoute(tester, world, AppRoutes.planningHome, locale: locale);
        _expectBanner(tester, l10n);
        expect(
          find.text(
            l10n.zakatPlanningUnavailable(
              PlanningUnavailableCode.evaluationFailed.name,
            ),
          ),
          findsOneWidget,
        );
        // No amount appears with the failure.
        for (final text in visibleTexts(tester)) {
          expect(text.contains('THB'), isFalse, reason: text);
        }
        // The ledger keeps working.
        await world.expense(tester, bank, 1000, '2026-03-01');
        final overview = await world.ledger.overview(
          tester,
          OverviewQuery(asOf: world.ledger.today, reportingCurrency: thb),
        );
        expect(overview.view.balances[bank], isA<KnownBalance>());

        // A locked dataset is `storageUnavailable` for planning.
        world.ledger.lock();
        await _pumpRoute(tester, world, AppRoutes.planningHome, locale: locale);
        expect(
          find.text(
            l10n.zakatPlanningUnavailable(
              PlanningUnavailableCode.storageUnavailable.name,
            ),
          ),
          findsOneWidget,
        );
        world.ledger.unlock();
      });
    }

    test('every RES-01 reason and planning issue code has a text and a '
        '"what would help" text in both languages', () {
      for (final l10n in [en, th]) {
        final texts = <String>{};
        for (final r in ReviewReason.values) {
          final text = reviewReasonText(l10n, r);
          final help = reviewReasonHelp(l10n, r);
          expect(text, isNotEmpty);
          expect(help, isNotEmpty);
          expect(text, isNot(r.name));
          expect(help, isNot(text));
          texts.add(text);
        }
        for (final c in PlanningInputIssueCode.values) {
          final text = inputIssueText(l10n, c);
          final help = inputIssueHelp(l10n, c);
          expect(text, isNotEmpty);
          expect(help, isNotEmpty);
          expect(text, isNot(c.name));
          texts.add(text);
        }
        // Every code reads differently.
        expect(
          texts,
          hasLength(
            ReviewReason.values.length + PlanningInputIssueCode.values.length,
          ),
        );
        for (final c in PlanningUnavailableCode.values) {
          expect(unavailableText(l10n, c), contains(c.name));
        }
        for (final s in ZakatStatus.values) {
          expect(trackingText(l10n, s), isNotEmpty);
          expect(resultText(l10n, s), isNotEmpty);
        }
        expect(
          resultText(l10n, ZakatStatus.dueProvisional),
          l10n.zakatPlanningResultProvisional,
        );
        expect(en.zakatPlanningResultProvisional, 'Provisional estimate');
        expect(en.zakatPlanningStatusNeedsReview, 'Needs review');
        expect(
          en.zakatPlanningTaskAnniversaryReached,
          'Anniversary reached—review values',
        );
        for (var m = 1; m <= 12; m++) {
          expect(hijriMonthName(l10n, m), isNotEmpty);
        }
      }
    });
  });

  group('T017 timeline and comparisons', () {
    for (final (language, locale) in _languages) {
      final l10n = _l10n(locale);

      testWidgets('$language: points, events in both calendars, the three '
          'indicators and the review task', (tester) async {
        final world = _World();
        await world.fx03(tester);
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningTimeline,
          locale: locale,
        );
        _expectBanner(tester, l10n);
        final point = find.byKey(TimelineKeys.point(_d('2025-02-01')));
        expect(point, findsOneWidget);
        Finder inPoint(String text) =>
            find.descendant(of: point, matching: find.text(text));
        expect(inPoint(_dual(l10n, locale, '2025-02-01')), findsOneWidget);
        expect(
          inPoint(l10n.zakatPlanningSelectedBase('400,000.00 THB')),
          findsOneWidget,
        );
        expect(
          inPoint(l10n.zakatPlanningThreshold('340,000.00 THB')),
          findsOneWidget,
        );
        expect(
          inPoint(
            l10n.zakatPlanningBenchmarkUsed(
              _date(locale, _d('2025-02-01')),
              '0',
            ),
          ),
          findsOneWidget,
        );
        expect(
          inPoint(
            l10n.zakatPlanningClassification(
              l10n.zakatPlanningClassificationMeets,
            ),
          ),
          findsOneWidget,
        );
        expect(inPoint(l10n.zakatPlanningUnobservedPrices), findsOneWidget);
        // The opening point is below nisab.
        expect(
          find.descendant(
            of: find.byKey(TimelineKeys.point(_d('2025-01-05'))),
            matching: find.text(
              l10n.zakatPlanningClassification(
                l10n.zakatPlanningClassificationBelow,
              ),
            ),
          ),
          findsOneWidget,
        );

        // Start and anniversary in both calendars with the convention.
        final start = find.byKey(
          TimelineKeys.event(PlanningEventKind.start, _d('2025-02-01')),
        );
        expect(
          find.descendant(
            of: start,
            matching: find.text(_dual(l10n, locale, '2025-02-01')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: start,
            matching: find.text(
              l10n.zakatPlanningConvention('tabular-civil-2026.1'),
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: start,
            matching: find.text(
              l10n.zakatPlanningEvidenceIndicator(
                l10n.zakatPlanningEvidenceSupportedByRecords,
              ),
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            TimelineKeys.event(
              PlanningEventKind.reachedAnniversary,
              _d('2026-01-21'),
            ),
          ),
          findsOneWidget,
        );
        // Projected anniversaries are labelled provisional.
        expect(
          find.text(l10n.zakatPlanningEventProjectedAnniversary),
          findsWidgets,
        );

        // The PRD's three separate indicators.
        for (final prefix in [
          l10n.zakatPlanningTrackingIndicator(''),
          l10n.zakatPlanningEvidenceIndicator(''),
          l10n.zakatPlanningResultIndicator(''),
        ]) {
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is PlanningStatusLine && w.text.startsWith(prefix.trim()),
            ),
            findsWidgets,
            reason: prefix,
          );
        }
        _expectNoObligation(tester, l10n);

        // "Anniversary reached—review values" opens the review.
        final task = find.byKey(TimelineKeys.task(_d('2026-01-21')));
        expect(
          find.descendant(
            of: task,
            matching: find.textContaining(
              l10n.zakatPlanningTaskAnniversaryReached,
            ),
          ),
          findsOneWidget,
        );
        await _tap(tester, task);
        expect(find.byType(AnniversaryReviewScreen), findsOneWidget);
        expect(
          tester
              .widget<AnniversaryReviewScreen>(
                find.byType(AnniversaryReviewScreen),
              )
              .anniversary,
          _d('2026-01-21'),
        );
      });

      testWidgets('$language: an updating evaluation keeps the previous view '
          'with an indicator; excluded, undecided and stale accounts are '
          'listed', (tester) async {
        final gate = _Gate();
        final world = _World(executor: gate.run);
        final bank = await world.fx03(tester);
        await world.ledger.account(
          tester,
          'Synthetic wallet',
          type: AccountType.eWallet,
          opening: baht(1000),
          date: _d('2025-01-05'),
          mode: SelectionMode.excluded,
        );
        await world.ledger.account(
          tester,
          'Synthetic savings',
          opening: baht(5000),
          date: _d('2025-01-05'),
          mode: SelectionMode.undecided,
        );
        final cash = await world.ledger.account(
          tester,
          'Synthetic cash',
          opening: baht(10000),
          date: _d('2025-01-05'),
          mode: SelectionMode.specified,
          specified: baht(5000),
        );
        await world.expense(tester, cash, 1000, '2025-03-01');
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningTimeline,
          locale: locale,
        );
        expect(find.byKey(PlanningKeys.updating), findsNothing);
        final accounts = find.byKey(TimelineKeys.accounts);
        for (final text in [
          l10n.zakatPlanningAccountExcluded('Synthetic wallet'),
          l10n.zakatPlanningAccountUndecided('Synthetic savings'),
          l10n.zakatPlanningAccountStale('Synthetic cash'),
        ]) {
          expect(
            find.descendant(of: accounts, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        final point = find.byKey(TimelineKeys.point(_d('2025-02-01')));
        expect(point, findsOneWidget);

        // A ledger commit while the evaluation is held: the previous view
        // stays, marked as updating, never mixed with the new one.
        gate.close();
        await world.expense(tester, bank, 1000, '2026-03-01');
        await _settle(tester);
        expect(find.byKey(PlanningKeys.updating), findsOneWidget);
        expect(find.text(l10n.zakatPlanningUpdating), findsOneWidget);
        expect(point, findsOneWidget);
        expect(find.byKey(TimelineKeys.point(_d('2026-03-01'))), findsNothing);
        gate.open();
        await _settle(tester);
        expect(find.byKey(PlanningKeys.updating), findsNothing);
        expect(
          find.byKey(TimelineKeys.point(_d('2026-03-01'))),
          findsOneWidget,
        );
      });
    }
  });

  group('T018 gold prices and scope history', () {
    for (final (language, locale) in _languages) {
      final l10n = _l10n(locale);

      testWidgets('$language: entry needs date, unit, price and source, shows '
          'the threshold before saving, warns about ornament quotes and '
          'rejects future dates and zero', (tester) async {
        final world = _World();
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningPrices,
          locale: locale,
        );
        _expectBanner(tester, l10n);
        expect(find.text(l10n.zakatPlanningOrnamentWarning), findsOneWidget);
        expect(find.text(l10n.zakatPlanningNoPrices), findsOneWidget);

        await _tap(tester, find.byKey(BenchmarkKeys.save));
        final required = fieldErrorText(l10n, FieldErrorCode.required);
        expect(find.text(required), findsNWidgets(3)); // date, price, source
        expect(find.text(l10n.zakatPlanningUnitRequired), findsOneWidget);
        expect(world.planning.planningIds, isEmpty);

        // The derived threshold appears before saving.
        await _enter(
          tester,
          find.byKey(DateConfirmationKeys.text),
          '2026-03-01',
        );
        await _tap(
          tester,
          find.byKey(BenchmarkKeys.unit(BenchmarkUnitCode.fineGram)),
        );
        await _enter(tester, _field(BenchmarkKeys.price), '4000');
        final preview = find.byKey(BenchmarkKeys.preview);
        expect(
          tester.widget<Text>(preview).data,
          l10n.zakatPlanningThresholdPreview(
            _date(locale, _d('2026-03-01')),
            '340,000.00 THB',
          ),
        );
        await _tap(
          tester,
          find.byKey(BenchmarkKeys.unit(BenchmarkUnitCode.thaiBar965)),
        );
        await _enter(tester, _field(BenchmarkKeys.price), '58970');
        expect(
          tester.widget<Text>(preview).data,
          l10n.zakatPlanningThresholdPreview(
            _date(locale, _d('2026-03-01')),
            '340,740.54 THB',
          ),
        );

        // Zero is rejected by the service; nothing is saved.
        await _enter(tester, _field(BenchmarkKeys.price), '0');
        await _enter(tester, _field(BenchmarkKeys.source), 'Synthetic board');
        await _tap(tester, find.byKey(BenchmarkKeys.save));
        expect(
          find.text(fieldErrorText(l10n, FieldErrorCode.mustBePositive)),
          findsOneWidget,
        );
        // A future date is rejected before submitting.
        await _enter(
          tester,
          find.byKey(DateConfirmationKeys.text),
          '2026-05-01',
        );
        await _enter(tester, _field(BenchmarkKeys.price), '4000');
        await _tap(tester, find.byKey(BenchmarkKeys.save));
        expect(find.text(l10n.zakatPlanningPriceFutureDate), findsOneWidget);
        expect(find.text(l10n.zakatPlanningNoPrices), findsOneWidget);

        if (locale.languageCode == 'th') {
          // A Buddhist-era date is confirmed explicitly, never guessed.
          await _enter(
            tester,
            find.byKey(DateConfirmationKeys.text),
            '1/3/2569',
          );
          expect(find.byKey(BenchmarkKeys.preview), findsNothing);
          final be = find.byWidgetPredicate(
            (w) =>
                w is RadioListTile<DateCandidate> &&
                w.value.date == _d('2026-03-01') &&
                w.value.interpretation.calendar == DateCalendar.buddhistEra,
          );
          await _tap(tester, be);
        } else {
          await _enter(
            tester,
            find.byKey(DateConfirmationKeys.text),
            '2026-03-01',
          );
        }
        expect(find.byKey(BenchmarkKeys.preview), findsOneWidget);
        await _tap(tester, find.byKey(BenchmarkKeys.save));
        expect(find.text(l10n.zakatPlanningSaved), findsOneWidget);
        expect(find.text(l10n.zakatPlanningInUse), findsOneWidget);
        expect(
          find.text(l10n.zakatPlanningPriceSource('Synthetic board')),
          findsOneWidget,
        );
      });

      testWidgets('$language: replace and retire need a reason and keep the '
          'history visible', (tester) async {
        final world = _World();
        await world.price(tester, '2026-03-01');
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningPrices,
          locale: locale,
        );
        final first = (await world.ledger.run(
          tester,
          world.planning.listBenchmarkPrices,
        ) as PlanningAvailable<List<BenchmarkPriceView>>).value.single;
        final firstId = first.stored.record.id;

        await _tap(tester, find.byKey(BenchmarkKeys.replace(firstId)));
        expect(
          find.text(
            l10n.zakatPlanningPriceReplaceHeading(
              _date(locale, _d('2026-03-01')),
            ),
          ),
          findsOneWidget,
        );
        await _enter(
          tester,
          find.byKey(DateConfirmationKeys.text),
          '2026-03-01',
        );
        await _enter(tester, _field(BenchmarkKeys.price), '4100');
        await _enter(tester, _field(BenchmarkKeys.source), 'Synthetic board');
        await _tap(tester, find.byKey(BenchmarkKeys.save));
        expect(find.text(l10n.zakatPlanningReasonRequired), findsOneWidget);
        await _enter(
          tester,
          _field(BenchmarkKeys.reason),
          'Typed the wrong price',
        );
        await _tap(tester, find.byKey(BenchmarkKeys.save));
        expect(
          find.text(l10n.zakatPlanningReplaced('Typed the wrong price')),
          findsOneWidget,
        );
        expect(find.text(l10n.zakatPlanningInUse), findsOneWidget);

        final records = (await world.ledger.run(
          tester,
          world.planning.listBenchmarkPrices,
        ) as PlanningAvailable<List<BenchmarkPriceView>>).value;
        expect(records, hasLength(2));
        final active = records.singleWhere(
          (r) => r.status == BenchmarkRecordStatus.active,
        );
        await _tap(
          tester,
          find.byKey(BenchmarkKeys.retire(active.stored.record.id)),
        );
        await _tap(tester, find.byKey(ReasonDialogKeys.confirm));
        expect(find.text(l10n.zakatPlanningReasonRequired), findsOneWidget);
        await _enter(tester, _field(ReasonDialogKeys.field), 'Source unclear');
        await _tap(tester, find.byKey(ReasonDialogKeys.confirm));
        expect(
          find.text(l10n.zakatPlanningRetired('Source unclear')),
          findsOneWidget,
        );
        // Both records stay in the history.
        expect(find.byKey(BenchmarkKeys.record(firstId)), findsOneWidget);
        expect(
          find.byKey(BenchmarkKeys.record(active.stored.record.id)),
          findsOneWidget,
        );
        expect(find.text(l10n.zakatPlanningInUse), findsNothing);
      });
    }

    testWidgets('repeated taps and a retry after a failure reuse one command '
        'ID; price fields follow the 002 private-text rules', (tester) async {
      final world = _World();
      await _pumpRoute(tester, world, AppRoutes.planningPrices);
      for (final key in [BenchmarkKeys.price, BenchmarkKeys.source]) {
        final field = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(key),
            matching: find.byType(TextField),
          ),
        );
        expect(field.enableSuggestions, isFalse);
        expect(field.autocorrect, isFalse);
        expect(field.enableIMEPersonalizedLearning, isFalse);
        expect(find.byKey(key), findsOneWidget);
        expect(tester.widget(find.byKey(key)), isA<PrivateTextField>());
      }
      await _enter(tester, find.byKey(DateConfirmationKeys.text), '2026-03-01');
      await _tap(
        tester,
        find.byKey(BenchmarkKeys.unit(BenchmarkUnitCode.fineGram)),
      );
      await _enter(tester, _field(BenchmarkKeys.price), '4000');
      await _enter(tester, _field(BenchmarkKeys.source), 'Synthetic board');
      world.planning.failNext = true;
      await _tap(tester, find.byKey(BenchmarkKeys.save));
      expect(find.text(en.commandStorageUnavailable), findsOneWidget);
      // Two quick taps: the second is ignored while the first is busy.
      await tester.tap(find.byKey(BenchmarkKeys.save));
      await tester.tap(find.byKey(BenchmarkKeys.save), warnIfMissed: false);
      await _settle(tester);
      expect(world.planning.planningIds, hasLength(2));
      expect(world.planning.planningIds.toSet(), hasLength(1));
      expect(find.text(en.zakatPlanningInUse), findsOneWidget);
    });

    testWidgets('scope history lists dated selections with freshness; the '
        'edit action opens the 002 selection editor', (tester) async {
      final world = _World();
      final bank = await world.fx03(tester);
      await world.ledger.account(
        tester,
        'Synthetic cash',
        opening: baht(10000),
        date: _d('2025-01-05'),
        mode: SelectionMode.specified,
        specified: baht(5000),
      );
      await world.ledger.select(
        tester,
        bank,
        SelectionMode.excluded,
        date: _d('2026-02-01'),
      );
      for (final (_, locale) in _languages) {
        final l10n = _l10n(locale);
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningScope,
          locale: locale,
        );
        _expectBanner(tester, l10n);
        final card = find.byKey(ScopeHistoryKeys.account(bank));
        for (final text in [
          l10n.zakatPlanningScopeLine(
            _date(locale, _d('2025-01-05')),
            l10n.selectionModeFull,
          ),
          l10n.zakatPlanningScopeLine(
            _date(locale, _d('2026-02-01')),
            l10n.selectionModeExcluded,
          ),
        ]) {
          expect(
            find.descendant(of: card, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        expect(
          find.text(
            l10n.zakatPlanningScopeSpecified(
              _date(locale, _d('2025-01-05')),
              '5,000.00 THB',
            ),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.zakatPlanningFreshnessFresh), findsOneWidget);
        expect(find.text(l10n.zakatPlanningScopeCurrent), findsNWidgets(2));
      }
      await _tap(tester, find.byKey(ScopeHistoryKeys.edit(bank)));
      expect(find.byType(SelectionEditorScreen), findsOneWidget);
      expect(
        tester
            .widget<SelectionEditorScreen>(find.byType(SelectionEditorScreen))
            .accountId,
        bank,
      );
    });

    testWidgets('a point with a missing exchange rate links to the 002 FX '
        'entry flow', (tester) async {
      final world = _World();
      await world.fx03(tester);
      await world.ledger.account(
        tester,
        'Synthetic USD wallet',
        type: AccountType.eWallet,
        opening: Money(usd, minorUnits: 10000),
        date: _d('2026-03-15'),
        mode: SelectionMode.full,
      );
      await world.price(tester, '2026-03-15');
      await _pumpRoute(tester, world, AppRoutes.planningTimeline);
      final fx = find.byKey(TimelineKeys.fx(_d('2026-03-15')));
      expect(fx, findsOneWidget);
      final point = find.byKey(TimelineKeys.point(_d('2026-03-15')));
      expect(
        find.descendant(
          of: point,
          matching: find.text(en.zakatPlanningReasonMissingFxRate),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: point,
          matching: find.textContaining(
            en.zakatPlanningKnownSubtotal('400,000.00 THB'),
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, fx);
      expect(find.byType(FxEditorScreen), findsOneWidget);
    });
  });

  group('accessibility basics', () {
    for (final (language, locale) in _languages) {
      final l10n = _l10n(locale);

      testWidgets('$language: fields and errors have screen-reader labels, '
          'errors are marked by an icon, and tap targets meet the '
          'guidelines', (tester) async {
        final semantics = tester.ensureSemantics();
        final world = _World();
        await world.fx03(tester);
        for (final route in [
          AppRoutes.planningPrices,
          AppRoutes.planningStartDate,
          AppRoutes.planningPayments,
        ]) {
          await _pumpRoute(tester, world, route, locale: locale);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        }
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningPrices,
          locale: locale,
        );
        for (final label in [
          l10n.zakatPlanningPriceLabel,
          l10n.zakatPlanningPriceSourceLabel,
          l10n.dateTextLabel,
        ]) {
          expect(
            find.bySemanticsLabel(RegExp(RegExp.escape(label))),
            findsWidgets,
            reason: label,
          );
        }
        await _tap(tester, find.byKey(BenchmarkKeys.save));
        final unit = find.text(l10n.zakatPlanningUnitRequired);
        expect(
          find.bySemanticsLabel(
            RegExp(RegExp.escape(l10n.zakatPlanningUnitRequired)),
          ),
          findsOneWidget,
        );
        final line = find.ancestor(of: unit, matching: find.byType(Row)).first;
        expect(
          find.descendant(of: line, matching: find.byIcon(Icons.error_outline)),
          findsOneWidget,
        );
        semantics.dispose();
      });
    }
  });

  group('T019 start date', () {
    /// FX-05 through the ledger: the first record already meets nisab.
    Future<_World> fx05(WidgetTester tester) async {
      final world = _World(today: _d('2026-01-05'));
      await world.ledger.account(
        tester,
        'Synthetic bank',
        type: AccountType.bank,
        opening: baht(500000),
        date: _d('2026-01-05'),
        mode: SelectionMode.full,
      );
      await world.price(tester, '2026-01-05');
      return world;
    }

    for (final (language, locale) in _languages) {
      final l10n = _l10n(locale);

      testWidgets('$language: asks the question, offers a known date or a '
          'range in either calendar, requires source and reason, and says '
          'what would help for an unknown start', (tester) async {
        final world = await fx05(tester);
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningStartDate,
          locale: locale,
        );
        _expectBanner(tester, l10n);
        expect(find.text(l10n.zakatPlanningStartQuestion), findsOneWidget);
        for (final key in [
          StartDateKeys.kind(AssertionKind.exactDate),
          StartDateKeys.kind(AssertionKind.dateRange),
          StartDateKeys.calendar(EnteredCalendar.gregorian),
          StartDateKeys.calendar(EnteredCalendar.hijri),
          for (final s in AssertionEvidenceSource.values)
            StartDateKeys.source(s),
        ]) {
          expect(find.byKey(key), findsOneWidget);
        }
        expect(find.text(l10n.zakatPlanningReasonStartUnknown), findsOneWidget);
        expect(
          find.text(
            l10n.zakatPlanningWhatHelps(l10n.zakatPlanningHelpStartUnknown),
          ),
          findsOneWidget,
        );
        // Records alone show no start; nothing is defaulted.
        expect(find.text(l10n.zakatPlanningInferredNone), findsOneWidget);
        expect(find.text(l10n.zakatPlanningAssertionNone), findsOneWidget);

        final submitted = world.planning.planningIds.length;
        await _tap(tester, find.byKey(StartDateKeys.save));
        expect(
          find.text(fieldErrorText(l10n, FieldErrorCode.required)),
          findsNWidgets(2), // start and source
        );
        expect(find.text(l10n.zakatPlanningReasonRequired), findsOneWidget);
        expect(world.planning.planningIds, hasLength(submitted));
      });

      testWidgets('$language: a Hijri known date is stored with its '
          'Gregorian equivalent, shown as user-attested and separately from '
          'the records', (tester) async {
        final world = await fx05(tester);
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningStartDate,
          locale: locale,
        );
        await _tap(
          tester,
          find.byKey(StartDateKeys.calendar(EnteredCalendar.hijri)),
        );
        await _enter(tester, _field(StartDateKeys.hijriStart), '1447-05-29');
        final hijri = HijriDate.tryCreate(1447, 5, 29)!;
        expect(
          find.text(
            l10n.zakatPlanningHijriReadsAs(
              hijriText(l10n, hijri),
              _date(locale, _d('2025-11-20')),
            ),
          ),
          findsOneWidget,
        );
        await _tap(
          tester,
          find.byKey(
            StartDateKeys.source(AssertionEvidenceSource.recollection),
          ),
        );
        await _enter(
          tester,
          _field(StartDateKeys.reason),
          'I remember the month of the bonus',
        );
        await _tap(tester, find.byKey(StartDateKeys.save));
        final assertion = find.byKey(StartDateKeys.assertion);
        for (final text in [
          l10n.zakatPlanningAssertionExact(_dual(l10n, locale, '2025-11-20')),
          l10n.zakatPlanningConvention('tabular-civil-2026.1'),
          l10n.zakatPlanningEvidenceIndicator(
            l10n.zakatPlanningEvidenceUserAttested,
          ),
          l10n.zakatPlanningAssertionSource(
            l10n.zakatPlanningSourceRecollection,
          ),
        ]) {
          expect(
            find.descendant(of: assertion, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        expect(
          find.descendant(
            of: assertion,
            matching: find.text(
              l10n.zakatPlanningEvidenceIndicator(
                l10n.zakatPlanningEvidenceSupportedByRecords,
              ),
            ),
          ),
          findsNothing,
        );
        expect(find.text(l10n.zakatPlanningInferredNone), findsOneWidget);
        expect(find.text(l10n.zakatPlanningReasonStartUnknown), findsNothing);

        // The anniversary 2026-11-10 is shown as provisional.
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningTimeline,
          locale: locale,
        );
        final projected = find.byKey(
          TimelineKeys.event(
            PlanningEventKind.projectedAnniversary,
            _d('2026-11-10'),
          ),
        );
        expect(
          find.descendant(
            of: projected,
            matching: find.text(l10n.zakatPlanningEventProjectedAnniversary),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: projected,
            matching: find.text(_dual(l10n, locale, '2026-11-10')),
          ),
          findsOneWidget,
        );
      });

      testWidgets('$language: a conflict shows the assertion and the '
          'conflicting record next to the start found in records', (
        tester,
      ) async {
        final world = _World();
        await world.fx03(tester);
        await world.plan(
          tester,
          AssertStartDatePayload(
            assertionId: world.planning.newId(),
            assertionKind: AssertionKind.exactDate,
            start: GregorianEntry(_d('2025-01-01')),
            evidenceSource: AssertionEvidenceSource.recollection,
            reason: 'Synthetic recollection',
          ),
        );
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningStartDate,
          locale: locale,
        );
        final conflict = find.byKey(StartDateKeys.conflict);
        expect(
          find.descendant(
            of: conflict,
            matching: find.text(l10n.zakatPlanningReasonAssertionConflict),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: conflict,
            matching: find.text(
              '${l10n.zakatPlanningConflictRecord}: '
              '${_dual(l10n, locale, '2025-01-05')}',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(StartDateKeys.assertion),
            matching: find.text(
              l10n.zakatPlanningAssertionExact(
                _dual(l10n, locale, '2025-01-01'),
              ),
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(StartDateKeys.inferred),
            matching: find.text(
              l10n.zakatPlanningEvidenceIndicator(
                l10n.zakatPlanningEvidenceSupportedByRecords,
              ),
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('$language: a range shows its provisional anniversary '
          'window; the history keeps every version and the withdrawal', (
        tester,
      ) async {
        final world = await fx05(tester);
        final rangeId = world.planning.newId();
        await world.plan(
          tester,
          AssertStartDatePayload(
            assertionId: rangeId,
            assertionKind: AssertionKind.dateRange,
            start: GregorianEntry(_d('2025-11-01')),
            end: GregorianEntry(_d('2025-11-30')),
            evidenceSource: AssertionEvidenceSource.estimate,
            reason: 'Some time in November',
          ),
        );
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningStartDate,
          locale: locale,
        );
        String anniversary(String iso) {
          final hijri = (toHijri(_d(iso)) as CalendarOk<HijriDate>).value;
          final next = anniversaryOf(hijri);
          final gregorian =
              (toGregorian(next) as CalendarOk<CalendarDate>).value;
          return _dual(l10n, locale, gregorian.toIso());
        }

        expect(
          find.descendant(
            of: find.byKey(StartDateKeys.window),
            matching: find.text(
              l10n.zakatPlanningWindow(
                anniversary('2025-11-01'),
                anniversary('2025-11-30'),
              ),
            ),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.zakatPlanningReasonStartUnknown), findsOneWidget);

        // Revise to a known date, then withdraw with a reason.
        await _tap(
          tester,
          find.byKey(StartDateKeys.source(AssertionEvidenceSource.estimate)),
        );
        await _enter(
          tester,
          find.descendant(
            of: find.byKey(StartDateKeys.startDate),
            matching: find.byKey(DateConfirmationKeys.text),
          ),
          '2025-11-20',
        );
        await _enter(tester, _field(StartDateKeys.reason), 'Narrowed down');
        await _tap(tester, find.byKey(StartDateKeys.save));
        expect(find.byKey(StartDateKeys.window), findsNothing);
        await _tap(tester, find.byKey(StartDateKeys.withdraw));
        await _enter(
          tester,
          _field(ReasonDialogKeys.field),
          'Not sure any more',
        );
        await _tap(tester, find.byKey(ReasonDialogKeys.confirm));
        expect(find.text(l10n.zakatPlanningAssertionNone), findsOneWidget);
        final history = find.byKey(StartDateKeys.history);
        for (final text in [
          l10n.zakatPlanningWithdrawn('Not sure any more'),
          l10n.zakatPlanningAssertionRange(
            _dual(l10n, locale, '2025-11-01'),
            _dual(l10n, locale, '2025-11-30'),
          ),
          l10n.zakatPlanningAssertionExact(_dual(l10n, locale, '2025-11-20')),
          l10n.zakatPlanningAssertionReason('Some time in November'),
        ]) {
          expect(
            find.descendant(of: history, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        expect(
          find.descendant(
            of: history,
            matching: find.text(l10n.zakatPlanningAssertionSuperseded),
          ),
          findsNWidgets(2),
        );
        expect(find.byKey(StartDateKeys.record(rangeId)), findsOneWidget);
      });
    }
  });

  group('T020 anniversary review and saved estimates', () {
    for (final (language, locale) in _languages) {
      final l10n = _l10n(locale);

      testWidgets('$language: accounts are itemised as of the anniversary; '
          'the formula shows the amount kind and never an obligation', (
        tester,
      ) async {
        final world = _World();
        final bank = await world.fx03(tester);
        // Later spending never changes the review of a past anniversary.
        await world.expense(tester, bank, 300000, '2026-02-10');
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningReview,
          arguments: _d('2026-01-21'),
          locale: locale,
        );
        _expectBanner(tester, l10n);
        final item = find.byKey(AnniversaryReviewKeys.item(bank));
        for (final text in [
          l10n.zakatPlanningItemOwned(
            _date(locale, _d('2026-01-21')),
            '400,000.00 THB',
          ),
          l10n.zakatPlanningItemSelection(l10n.selectionModeFull),
          l10n.zakatPlanningItemContribution('400,000.00 THB'),
          l10n.zakatPlanningItemNoValuation,
        ]) {
          expect(
            find.descendant(of: item, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        expect(
          tester.widget<Text>(find.byKey(AnniversaryReviewKeys.formula)).data,
          l10n.zakatPlanningFormulaBaseTimesRate(
            '400,000.00 THB',
            '1/40',
            '10,000.00 THB',
          ),
        );
        expect(
          find.descendant(
            of: find.byKey(AnniversaryReviewKeys.amountKind),
            matching: find.text(l10n.zakatPlanningResultProvisional),
          ),
          findsOneWidget,
        );
        expect(
          find.text(l10n.zakatPlanningPolicyLine('provisional-2026.1')),
          findsOneWidget,
        );
        _expectNoObligation(tester, l10n);
      });

      testWidgets('$language: an unconfirmed investment offers to record a '
          'value for the date or to use the recorded value', (tester) async {
        final world = _World();
        await world.fx03(tester);
        final fund = await world.ledger.account(
          tester,
          'Synthetic fund',
          type: AccountType.investment,
          opening: baht(50000),
          date: _d('2025-01-05'),
          mode: SelectionMode.full,
        );
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningReview,
          arguments: _d('2026-01-21'),
          locale: locale,
        );
        final item = find.byKey(AnniversaryReviewKeys.item(fund));
        expect(
          find.descendant(
            of: item,
            matching: find.text(
              l10n.zakatPlanningIssueAnniversaryValueUnconfirmed,
            ),
          ),
          findsOneWidget,
        );
        // An investment-inclusive base is illustrative and needs review.
        expect(
          find.descendant(
            of: find.byKey(AnniversaryReviewKeys.amountKind),
            matching: find.text(l10n.zakatPlanningAmountIllustrative),
          ),
          findsOneWidget,
        );
        await _tap(tester, find.byKey(AnniversaryReviewKeys.useRecorded(fund)));
        expect(
          find.descendant(
            of: item,
            matching: find.text(l10n.zakatPlanningItemConfirmed),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(AnniversaryReviewKeys.recordValue(fund)),
          findsNothing,
        );

        // "Record a value for this date" opens the 002 observation screen
        // on the account with the anniversary prefilled.
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningReview,
          arguments: _d('2026-01-21'),
          locale: locale,
        );
        await _tap(tester, find.byKey(AnniversaryReviewKeys.recordValue(fund)));
        final observation = tester.widget<ObservationScreen>(
          find.byType(ObservationScreen),
        );
        expect(observation.accountId, fund);
        expect(observation.date, _d('2026-01-21'));
        expect(find.text(_date(locale, _d('2026-01-21'))), findsWidgets);
      });

      testWidgets('$language: saving shows the exact estimate first; a stale '
          'revision saves nothing and asks to reload', (tester) async {
        final world = _World();
        final bank = await world.fx03(tester);
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningReview,
          arguments: _d('2026-01-21'),
          locale: locale,
        );
        await _tap(tester, find.byKey(AnniversaryReviewKeys.previewAction));
        final preview = find.byKey(AnniversaryReviewKeys.preview);
        for (final text in [
          l10n.zakatPlanningEstimateAmount(
            l10n.zakatPlanningResultProvisional,
            '10,000.00 THB',
          ),
          l10n.zakatPlanningPolicyLine('provisional-2026.1'),
          l10n.zakatPlanningPreviewBody,
        ]) {
          expect(
            find.descendant(of: preview, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        expect(await world.estimates(tester), isEmpty);

        // A ledger write between the preview and the save.
        await world.expense(tester, bank, 1000, '2025-03-01');
        await _tap(tester, find.byKey(AnniversaryReviewKeys.save));
        expect(find.byKey(AnniversaryReviewKeys.stale), findsOneWidget);
        expect(find.text(l10n.zakatPlanningStaleReload), findsOneWidget);
        expect(await world.estimates(tester), isEmpty);
        await _tap(tester, find.byKey(AnniversaryReviewKeys.reload));
        expect(
          tester.widget<Text>(find.byKey(AnniversaryReviewKeys.formula)).data,
          l10n.zakatPlanningFormulaBaseTimesRate(
            '399,000.00 THB',
            '1/40',
            '9,975.00 THB',
          ),
        );
        await _tap(tester, find.byKey(AnniversaryReviewKeys.previewAction));
        await _tap(tester, find.byKey(AnniversaryReviewKeys.save));
        expect(find.byKey(AnniversaryReviewKeys.saved), findsOneWidget);
        final saved = await world.estimates(tester);
        expect(saved, hasLength(1));
        expect(saved.single.stored.snapshot.zakatMinor, 997500);
      });

      testWidgets('$language: a saved estimate survives later spending; a '
          'backdated record gives a revised estimate with its causes; the '
          'revision is linked and withdrawal keeps the original', (
        tester,
      ) async {
        final world = _World();
        final bank = await world.fx03(tester);
        // A price for the backdated record's date below.
        await world.price(tester, '2025-06-01');
        final original = await world.saveEstimate(tester, '2026-01-21');
        // The timeline lists it with its policy (T024 review finding 9).
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningTimeline,
          locale: locale,
        );
        expect(
          find.text(l10n.zakatPlanningPolicyLine('provisional-2026.1')),
          findsOneWidget,
        );
        await world.expense(tester, bank, 300000, '2026-02-10');
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningEstimates,
          locale: locale,
        );
        _expectBanner(tester, l10n);
        final card = find.byKey(SnapshotsKeys.item(original.id));
        Finder inCard(String text) =>
            find.descendant(of: card, matching: find.text(text));
        expect(
          inCard(
            l10n.zakatPlanningEstimateAmount(
              l10n.zakatPlanningResultProvisional,
              '10,000.00 THB',
            ),
          ),
          findsOneWidget,
        );
        expect(inCard(l10n.zakatPlanningAllocated('0.00 THB')), findsOneWidget);
        expect(
          inCard(l10n.zakatPlanningRemaining('10,000.00 THB')),
          findsOneWidget,
        );
        expect(find.byKey(SnapshotsKeys.revised(original.id)), findsNothing);

        // A backdated income before the anniversary.
        await world.ledger.submit(
          tester,
          EntryPayload(
            type: RoutineEntryType.income,
            accountId: bank,
            amount: baht(40000),
            effectiveDate: on(_d('2025-06-01')),
          ),
        );
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningEstimates,
          locale: locale,
        );
        final revised = find.byKey(SnapshotsKeys.revised(original.id));
        for (final text in [
          l10n.zakatPlanningRevisedAvailable,
          l10n.zakatPlanningCauseLedgerCorrection,
          l10n.zakatPlanningRevisedAmount(
            l10n.zakatPlanningEstimateAmount(
              l10n.zakatPlanningResultProvisional,
              '11,000.00 THB',
            ),
          ),
        ]) {
          expect(
            find.descendant(of: revised, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        // The saved estimate is unchanged.
        expect(
          inCard(
            l10n.zakatPlanningEstimateAmount(
              l10n.zakatPlanningResultProvisional,
              '10,000.00 THB',
            ),
          ),
          findsOneWidget,
        );
        await _tap(tester, find.byKey(SnapshotsKeys.saveRevision(original.id)));
        final items = await world.estimates(tester);
        expect(items, hasLength(2));
        final revision = items.singleWhere((i) => i.stored.id != original.id);
        expect(revision.stored.snapshot.supersedesId, original.id);
        expect(inCard(l10n.zakatPlanningRevisedLater), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(SnapshotsKeys.item(revision.stored.id)),
            matching: find.text(l10n.zakatPlanningRevises),
          ),
          findsOneWidget,
        );

        // Withdrawing needs a reason and keeps the original visible.
        await _tap(tester, find.byKey(SnapshotsKeys.withdraw(original.id)));
        await _tap(tester, find.byKey(ReasonDialogKeys.confirm));
        expect(find.text(l10n.zakatPlanningReasonRequired), findsOneWidget);
        await _enter(
          tester,
          _field(ReasonDialogKeys.field),
          'Superseded by the revision',
        );
        await _tap(tester, find.byKey(ReasonDialogKeys.confirm));
        expect(
          inCard(l10n.zakatPlanningWithdrawn('Superseded by the revision')),
          findsOneWidget,
        );
        expect(
          inCard(
            l10n.zakatPlanningEstimateAmount(
              l10n.zakatPlanningResultProvisional,
              '10,000.00 THB',
            ),
          ),
          findsOneWidget,
        );
        _expectNoObligation(tester, l10n);
      });
    }
  });

  group('T021 payments and allocations', () {
    for (final (language, locale) in _languages) {
      final l10n = _l10n(locale);

      testWidgets('$language: the form offers no link, an existing expense or '
          'new spending with the declaration note; an unlinked payment is '
          'not reflected in balances', (tester) async {
        final world = _World();
        await world.fx03(tester);
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningPayments,
          locale: locale,
        );
        _expectBanner(tester, l10n);
        expect(find.text(l10n.zakatPlanningPaymentsIntro), findsOneWidget);
        for (final link in PaymentLedgerLink.values) {
          expect(find.byKey(PaymentsKeys.link(link)), findsOneWidget);
        }
        await _enter(tester, _field(PaymentsKeys.amount), '10000');
        await _tap(tester, find.byKey(PaymentsKeys.save));
        final payment = (await world.payments(tester)).single.current;
        final card = find.byKey(PaymentsKeys.payment(payment.paymentId));
        expect(
          find.descendant(
            of: card,
            matching: find.text(l10n.zakatPlanningNotReflected),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: card,
            matching: find.text(
              l10n.zakatPlanningPaymentLine(
                '10,000.00 THB',
                _date(locale, _d('2026-04-01')),
              ),
            ),
          ),
          findsOneWidget,
        );
        _expectNoObligation(tester, l10n);
      });

      testWidgets('$language: allocation offers same-currency estimates only, '
          'confirms advance payments and shows the provisional remaining '
          'amount; a foreign payment cannot be allocated', (tester) async {
        final world = _World();
        await world.fx03(tester);
        final estimate = await world.saveEstimate(tester, '2026-01-21');
        for (final (amount, currency, date) in [
          ('10000', 'THB', '2026-01-25'),
          ('1000', 'THB', '2026-01-10'),
          ('100', 'USD', '2026-03-01'),
        ]) {
          await world.plan(
            tester,
            RecordPaymentPayload(
              paymentId: world.planning.newId(),
              amountText: amount,
              currencyCode: currency,
              effectiveDate: on(_d(date)),
            ),
          );
        }
        final payments = await world.payments(tester);
        String idOf(String date) => payments
            .singleWhere((p) => p.current.effectiveDate.date == _d(date))
            .current
            .paymentId;
        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningPayments,
          locale: locale,
        );

        // A payment after the anniversary.
        await _tap(
          tester,
          find.byKey(PaymentsKeys.allocate(idOf('2026-01-25'))),
        );
        expect(find.byKey(PaymentsKeys.target(estimate.id)), findsOneWidget);
        expect(find.byKey(PaymentsKeys.advance), findsNothing);
        await _tap(tester, find.byKey(PaymentsKeys.target(estimate.id)));
        await _enter(tester, _field(PaymentsKeys.allocationAmount), '10000');
        await _tap(tester, find.byKey(PaymentsKeys.saveAllocation));
        expect(
          find.text(
            l10n.zakatPlanningAllocationLine(
              '10,000.00 THB',
              _dual(l10n, locale, '2026-01-21'),
            ),
          ),
          findsOneWidget,
        );

        // A payment before the anniversary needs an explicit confirmation.
        await _tap(
          tester,
          find.byKey(PaymentsKeys.allocate(idOf('2026-01-10'))),
        );
        await _tap(tester, find.byKey(PaymentsKeys.target(estimate.id)));
        expect(find.text(l10n.zakatPlanningAdvanceNote), findsOneWidget);
        await _enter(tester, _field(PaymentsKeys.allocationAmount), '1000');
        await _tap(tester, find.byKey(PaymentsKeys.saveAllocation));
        expect(find.text(l10n.zakatPlanningAdvanceRequired), findsOneWidget);
        await _tap(tester, find.byKey(PaymentsKeys.advance));
        await _tap(tester, find.byKey(PaymentsKeys.saveAllocation));
        expect(find.text(l10n.zakatPlanningAllocationAdvance), findsOneWidget);

        // A foreign-currency payment says why it cannot be allocated.
        await _tap(
          tester,
          find.byKey(PaymentsKeys.allocate(idOf('2026-03-01'))),
        );
        expect(
          find.descendant(
            of: find.byKey(PaymentsKeys.foreign),
            matching: find.text(l10n.zakatPlanningForeignCurrency('USD')),
          ),
          findsOneWidget,
        );
        expect(find.byKey(PaymentsKeys.target(estimate.id)), findsNothing);

        await _pumpRoute(
          tester,
          world,
          AppRoutes.planningEstimates,
          locale: locale,
        );
        final card = find.byKey(SnapshotsKeys.item(estimate.id));
        for (final text in [
          l10n.zakatPlanningAllocated('11,000.00 THB'),
          l10n.zakatPlanningAllocatedMore('1,000.00 THB'),
        ]) {
          expect(
            find.descendant(of: card, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        _expectNoObligation(tester, l10n);
      });
    }

    testWidgets('linking an existing expense counts it once; voided linked '
        'spending is flagged and the payment stays', (tester) async {
      final world = _World();
      final bank = await world.fx03(tester);
      final receipt = await world.expense(tester, bank, 10000, '2026-03-20');
      final expenseId = OperationId(receipt.commandId.value);
      await _pumpRoute(tester, world, AppRoutes.planningPayments);
      await _tap(
        tester,
        find.byKey(PaymentsKeys.link(PaymentLedgerLink.existingExpense)),
      );
      await _tap(tester, find.byKey(PaymentsKeys.expense(expenseId)));
      await _enter(tester, _field(PaymentsKeys.amount), '10000');
      await _tap(tester, find.byKey(PaymentsKeys.save));
      final payment = (await world.payments(tester)).single;
      expect(payment.current.linkedOperationId, expenseId);
      expect(payment.ledger.reflectedInBalances, isTrue);
      expect(find.text(en.zakatPlanningReflected), findsOneWidget);
      final overview = await world.ledger.overview(
        tester,
        OverviewQuery(asOf: world.ledger.today, reportingCurrency: thb),
      );
      expect(
        (overview.view.balances[bank]! as KnownBalance).amount,
        baht(390000),
      );
      // The linked expense is no longer offered for another payment.
      await _tap(
        tester,
        find.byKey(PaymentsKeys.link(PaymentLedgerLink.existingExpense)),
      );
      expect(find.byKey(PaymentsKeys.expense(expenseId)), findsNothing);

      await world.ledger.submit(
        tester,
        VoidOperationPayload(
          operationId: expenseId,
          baseRevision: 1,
          reason: 'Synthetic void',
        ),
      );
      await _pumpRoute(tester, world, AppRoutes.planningPayments);
      expect(find.text(en.zakatPlanningLinkedVoided), findsOneWidget);
      expect(
        find.byKey(PaymentsKeys.payment(payment.current.paymentId)),
        findsOneWidget,
      );
    });

    testWidgets('"also record this as spending" commits one expense and one '
        'payment; a retry after a failure reuses both command IDs', (
      tester,
    ) async {
      final world = _World();
      final bank = await world.fx03(tester);
      await _pumpRoute(tester, world, AppRoutes.planningPayments);
      await _enter(tester, _field(PaymentsKeys.amount), '10000');
      await _tap(
        tester,
        find.byKey(PaymentsKeys.link(PaymentLedgerLink.createdExpense)),
      );
      await _tap(tester, find.byKey(PaymentsKeys.account(bank)));
      world.planning.planningIds.clear();
      world.planning.failNext = true;
      await _tap(tester, find.byKey(PaymentsKeys.save));
      expect(find.text(en.commandStorageUnavailable), findsOneWidget);
      await _tap(tester, find.byKey(PaymentsKeys.save));
      expect(find.text(en.zakatPlanningSaved), findsOneWidget);
      expect(world.planning.planningIds, hasLength(2));
      expect(world.planning.planningIds.toSet(), hasLength(1));
      expect(world.planning.ledgerIds, hasLength(2));
      expect(world.planning.ledgerIds.toSet(), hasLength(1));
      final payment = (await world.payments(tester)).single;
      expect(payment.current.ledgerLink, PaymentLedgerLink.createdExpense);
      expect(payment.ledger.reflectedInBalances, isTrue);
      final history = await world.ledger.run(
        tester,
        () => world.ledger.service.queryHistory(
          HistoryFilter(types: const {EntryType.expense}),
        ),
      );
      expect((history as HistoryPage).entries, hasLength(1));
      expect(
        history.entries.single.operationId,
        payment.current.linkedOperationId,
      );
    });
  });
}
