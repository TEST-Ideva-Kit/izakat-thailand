// 005 T021: the reports screens and the CSV export sheet in English and
// Thai, through the real ReportService over the real LedgerService on an
// in-memory ledger database (synchronous FFI, so it runs in the widget
// tester's fake async zone), with the 004 report-port fakes and the
// delivery-port fake. One case runs over real SQLite3MultipleCiphers files
// (RecoveryHarness) to scan app storage after every delivery outcome.
// Nothing is exported without a fresh "not encrypted" acknowledgement; no
// payment shows an amount still to be paid; every saved estimate carries
// its policy, provisional and unapproved-policy labels. Synthetic data only.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/dependencies.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/application/capture_service.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/generic_slip_template.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/presentation/ledger_format.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/recovery/adapters/app_private_delivery.dart';
import 'package:mobile/features/recovery/application/ports.dart';
import 'package:mobile/features/reports/application/report_service.dart';
import 'package:mobile/features/reports/data/export_history_store.dart';
import 'package:mobile/features/reports/domain/csv_writer.dart';
import 'package:mobile/features/reports/domain/report_models.dart';
import 'package:mobile/features/reports/presentation/export_sheet.dart';
import 'package:mobile/features/reports/presentation/reports_screen.dart';
import 'package:mobile/features/zakat/application/planning_ports.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../support/fake_capture_ports.dart';
import '../support/fake_recovery_ports.dart';
import '../support/fake_report_sources.dart';
import '../support/presentation_harness.dart';
import '../support/recovery_harness.dart' show RecoveryHarness;
import '../support/scope_wording.dart';

const _languages = [('English', Locale('en')), ('Thai', Locale('th'))];

AppLocalizations _l10n(Locale locale) => lookupAppLocalizations(locale);

const _version = '1.0.0+1';

/// Pumps [frames] frames, then until no report is loading.
Future<void> _settle(WidgetTester tester, [int frames = 40]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
  final loading = find.byType(CircularProgressIndicator);
  for (var i = 0; i < 400 && loading.evaluate().isNotEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

/// Pumps [child] with localization and [textScale].
Future<void> _pump(
  WidgetTester tester,
  WidgetBuilder child, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: c!,
      ),
      home: Builder(builder: child),
    ),
  );
  await _settle(tester);
}

bool _enabled(WidgetTester tester, Key key) =>
    tester.widget<ButtonStyleButton>(find.byKey(key)).enabled;

/// Every rendered text passes the release-scope matchers.
void _expectScopeWording(WidgetTester tester) {
  for (final text in visibleTexts(tester)) {
    final normalized = normalizeWording(text);
    expect(forbiddenWording.hasMatch(normalized), isFalse, reason: text);
    expect(obligationClaims.hasMatch(normalized), isFalse, reason: text);
  }
}

/// One open in-memory ledger: cash 340,000 (full), a fund 120,000
/// (undecided, valued on 15 March) and stocks 9,000 (excluded), plus the
/// report service over it.
final class _World {
  _World({ExportDeliveryPort? delivery, this.payments, this.assessments})
    : delivery = delivery ?? FakeDelivery();

  final MemoryLedger ledger = MemoryLedger(today: CalendarDate(2026, 3, 31));
  final ExportDeliveryPort delivery;
  final PaymentHistorySource? payments;
  final AssessmentReportSource? assessments;
  late final LedgerExportHistoryLog exportLog = LedgerExportHistoryLog(
    ledger.store,
  );
  late final ReportService reports = ReportService(
    ledger: ledger.service,
    clock: ledger.clock,
    delivery: delivery,
    payments: payments,
    assessments: assessments,
    exportHistory: exportLog,
  );
  late AccountId cash;
  final List<OperationId> expenses = [];

  Future<void> seed(WidgetTester tester, {int expenseCount = 0}) async {
    final first = CalendarDate(2026, 3, 1);
    cash = await ledger.account(
      tester,
      'Synthetic cash',
      opening: baht(340000),
      date: first,
      mode: SelectionMode.full,
    );
    final fund = await ledger.account(
      tester,
      'Synthetic fund',
      type: AccountType.investment,
      opening: baht(120000),
      date: first,
      mode: SelectionMode.undecided,
    );
    await ledger.account(
      tester,
      'Synthetic stocks',
      type: AccountType.investment,
      opening: baht(9000),
      date: first,
      mode: SelectionMode.excluded,
    );
    await ledger.submit(
      tester,
      ObservationPayload(
        accountId: fund,
        target: baht(120000),
        kind: ObservationKind.valuation,
        effectiveDate: on(CalendarDate(2026, 3, 15)),
      ),
    );
    for (var i = 0; i < expenseCount; i++) {
      final result = await ledger.submit(
        tester,
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: cash,
          amount: baht(100 + i),
          effectiveDate: on(CalendarDate(2026, 3, 20 + i)),
        ),
      );
      expenses.add((result as Committed).receipt.operationIds.single);
    }
  }

  Future<List<ExportHistoryEntry>> history(WidgetTester tester) =>
      ledger.run(tester, exportLog.entries);

  Widget summary(BuildContext context) => SummaryReportScreen(
    reports: reports,
    clock: ledger.clock,
    appVersion: _version,
  );

  Widget historyScreen(BuildContext context, {int pageSize = 50}) =>
      HistoryReportScreen(
        reports: reports,
        clock: ledger.clock,
        appVersion: _version,
        pageSize: pageSize,
      );

  Widget paymentsScreen(BuildContext context) => PaymentReportScreen(
    reports: reports,
    clock: ledger.clock,
    appVersion: _version,
  );

  Widget assessmentsScreen(BuildContext context) =>
      AssessmentReportScreen(reports: reports);
}

/// Opens the export sheet of the current report and checks the warning.
Future<void> _openExport(WidgetTester tester, AppLocalizations l10n) async {
  await _tap(tester, find.byKey(ReportsKeys.export));
  expect(find.text(l10n.reportsExportWarningTitle), findsOneWidget);
  expect(find.text(l10n.reportsExportWarning), findsOneWidget);
}

Future<void> _acknowledgeAndExport(WidgetTester tester) async {
  await _tap(tester, find.byKey(ExportSheetKeys.acknowledge));
  expect(_enabled(tester, ExportSheetKeys.confirm), isTrue);
  await _tap(tester, find.byKey(ExportSheetKeys.confirm));
}

List<String> _files(Directory root) => [
  for (final e in root.listSync(recursive: true, followLinks: false))
    if (e is File) e.path,
]..sort();

/// Lets real IO progress while pumping fake time until [done].
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 1500 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pump();
  expect(done(), isTrue);
}

/// Runs [body] outside the fake async zone while still pumping it.
Future<T> _real<T>(WidgetTester tester, Future<T> Function() body) async {
  late final Future<T> future;
  await tester.runAsync(() async {
    future = body();
  });
  var done = false;
  T? value;
  Object? error;
  unawaited(
    future.then(
      (v) {
        value = v;
        done = true;
      },
      onError: (Object e) {
        error = e;
        done = true;
      },
    ),
  );
  await _until(tester, () => done);
  if (error != null) throw error!;
  return value as T;
}

void main() {
  for (final (language, locale) in _languages) {
    final l10n = _l10n(locale);

    group('$language reports:', () {
      testWidgets('the hub lists the four reports; without a 004 source the '
          'payment and estimate reports say "available after Zakat '
          'planning"', (tester) async {
        final world = _World();
        final opened = <String>[];
        await _pump(
          tester,
          (_) => ReportsScreen(
            onSummary: () => opened.add('summary'),
            onHistory: () => opened.add('history'),
            onPayments: () => opened.add('payments'),
            onAssessments: () => opened.add('assessments'),
          ),
          locale: locale,
        );
        expect(find.text(l10n.reportsIntro), findsOneWidget);
        for (final key in [
          ReportsKeys.openSummary,
          ReportsKeys.openHistory,
          ReportsKeys.openPayments,
          ReportsKeys.openAssessments,
        ]) {
          await _tap(tester, find.byKey(key));
        }
        expect(opened, ['summary', 'history', 'payments', 'assessments']);

        await _pump(tester, world.paymentsScreen, locale: locale);
        expect(find.text(l10n.reportsPlanningNotWired), findsOneWidget);
        expect(find.byKey(ReportsKeys.export), findsNothing);
        await _pump(tester, world.assessmentsScreen, locale: locale);
        expect(find.text(l10n.reportsPlanningNotWired), findsOneWidget);
        // The banner is shown whatever the section's state.
        expect(find.byKey(ReportsKeys.banner), findsOneWidget);
      });

      testWidgets('the summary shows the selection label, totals, the '
          'incomplete selected subtotal, exclusions, undecided accounts '
          'and valuation dates', (tester) async {
        final world = _World();
        await world.seed(tester);
        await _pump(tester, world.summary, locale: locale);
        final context = tester.element(find.byType(SummaryReportScreen));

        expect(find.text(l10n.selectedLabel), findsOneWidget);
        expect(find.text(l10n.wealthComplete), findsOneWidget);
        expect(find.text(l10n.selectedKnownSubtotalLabel), findsOneWidget);
        expect(find.text(l10n.selectedIncomplete), findsOneWidget);
        expect(find.text(formatMoney(context, baht(469000))), findsOneWidget);
        expect(find.text(formatMoney(context, baht(340000))), findsOneWidget);
        expect(
          find.text(l10n.excludedByChoice('Synthetic stocks')),
          findsOneWidget,
        );
        expect(
          find.text(l10n.reportsUndecided('Synthetic fund')),
          findsOneWidget,
        );
        expect(
          find.text(
            l10n.reportsLastValuation(
              formatDate(context, CalendarDate(2026, 3, 15)),
            ),
          ),
          findsOneWidget,
        );
        // An undecided or excluded account is a status, never a zero.
        final zero = formatMoney(context, baht(0));
        expect(find.text(zero), findsNothing);
        expect(find.text(l10n.reportsSelectedAmount(zero)), findsNothing);
        expect(find.text(l10n.selectionStatusUndecided), findsOneWidget);
        expect(find.text(l10n.selectionStatusExcluded), findsOneWidget);
        _expectScopeWording(tester);
      });

      testWidgets('history filters by type and voided state and pages with '
          '"Show more"', (tester) async {
        final world = _World();
        await world.seed(tester, expenseCount: 4);
        await _pump(
          tester,
          (c) => world.historyScreen(c, pageSize: 3),
          locale: locale,
        );
        // Three openings, one valuation and four expenses: 8 lines.
        expect(find.byKey(ReportsKeys.historyLine(2)), findsOneWidget);
        expect(find.byKey(ReportsKeys.historyLine(3)), findsNothing);
        expect(find.text(l10n.reportsHistoryShowing('3', '8')), findsOne);
        await _tap(tester, find.byKey(ReportsKeys.loadMore));
        expect(find.byKey(ReportsKeys.historyLine(5)), findsOneWidget);
        await _tap(tester, find.byKey(ReportsKeys.loadMore));
        expect(find.byKey(ReportsKeys.historyLine(7)), findsOneWidget);
        expect(find.byKey(ReportsKeys.loadMore), findsNothing);

        await _tap(
          tester,
          find.byKey(ReportsKeys.typeFilter(EntryType.expense)),
        );
        expect(find.text(l10n.reportsHistoryShowing('3', '4')), findsOne);
        expect(
          find.textContaining('${l10n.reportsDirectionOut}: Synthetic cash'),
          findsNWidgets(3),
        );

        // A voided expense is listed only with "Show voided records".
        await world.ledger.submit(
          tester,
          VoidOperationPayload(
            operationId: world.expenses.first,
            baseRevision: 1,
            reason: 'Synthetic void',
          ),
        );
        await _tap(
          tester,
          find.byKey(ReportsKeys.typeFilter(EntryType.expense)),
        );
        await _tap(
          tester,
          find.byKey(ReportsKeys.typeFilter(EntryType.expense)),
        );
        expect(find.text(l10n.reportsHistoryShowing('3', '3')), findsOne);
        await _tap(tester, find.byKey(ReportsKeys.showVoided));
        expect(find.text(l10n.reportsHistoryShowing('3', '4')), findsOne);
        await _tap(tester, find.byKey(ReportsKeys.loadMore));
        expect(find.text(l10n.historyVoided), findsOneWidget);
        _expectScopeWording(tester);
      });

      testWidgets('payments show the 004 records, mark spending counted once '
          'and never show an amount still to be paid', (tester) async {
        final source = FakePaymentHistorySource(
          fakePaymentPage([
            fakePayment(
              'pay-1',
              satangs: 250000,
              link: PaymentLedgerLink.existingExpense,
              linkedOperationId: 'op-1',
              reflectedInBalances: true,
              allocations: [
                PaymentAllocationView(
                  snapshotId: 'snap-1',
                  amount: baht(2500),
                  state: AllocationState.active,
                  advancePaymentReview: true,
                ),
              ],
            ),
            fakePayment(
              'pay-2',
              satangs: 50000,
              receiptAttached: true,
              linkedExpenseVoided: true,
            ),
          ]),
        );
        final world = _World(payments: source);
        await _pump(tester, world.paymentsScreen, locale: locale);
        final context = tester.element(find.byType(PaymentReportScreen));

        expect(find.text(l10n.reportsPaymentsNotice), findsOneWidget);
        expect(find.byKey(ReportsKeys.payment('pay-1')), findsOneWidget);
        expect(find.byKey(ReportsKeys.payment('pay-2')), findsOneWidget);
        expect(find.text(l10n.reportsPaymentAlsoSpending), findsOneWidget);
        expect(find.text(l10n.reportsPaymentExpenseVoided), findsOneWidget);
        expect(find.text(l10n.reportsPaymentLinked('1')), findsOneWidget);
        expect(find.text(l10n.reportsPaymentAdvance), findsOneWidget);
        expect(find.text(l10n.reportsPaymentReceipt), findsOneWidget);
        expect(find.text(l10n.reportsPaymentNoReceipt), findsOneWidget);
        expect(
          find.textContaining(formatMoney(context, baht(2500))),
          findsOneWidget,
        );
        // No total, balance or remaining amount: 2,500 + 500 never appears.
        expect(
          find.textContaining(formatMoney(context, baht(3000))),
          findsNothing,
        );
        expect(source.queries.single.includeVoided, isFalse);
        await _tap(tester, find.byKey(ReportsKeys.showVoided));
        expect(source.queries.last.includeVoided, isTrue);
        _expectScopeWording(tester);
      });

      testWidgets('saved estimates render the banner and, on every line, the '
          'policy ID with the provisional and unapproved-policy labels; the '
          'remaining amount is hidden while allocation rules are '
          'unapproved', (tester) async {
        final world = _World(
          assessments: FakeAssessmentReportSource(
            fakeAssessmentPage([
              fakeAssessment('snap-1'),
              // A source that leaves the labels out still gets them.
              fakeAssessment(
                'snap-2',
                labelKeys: const [],
                withdrawnReason: 'Synthetic reason',
                anniversary: CalendarDate(2026, 2, 21),
              ),
              fakeAssessment(
                'snap-3',
                policyId: 'future-2030.1',
                policyStatus: PolicyApprovalStatus.unknownToBuild,
                zakatSatangs: null,
              ),
            ]),
          ),
        );
        await _pump(tester, world.assessmentsScreen, locale: locale);
        final context = tester.element(find.byType(AssessmentReportScreen));

        expect(find.byKey(ReportsKeys.banner), findsOneWidget);
        expect(find.text(l10n.reportsBannerTitle), findsOneWidget);
        expect(find.text(l10n.reportsBannerReadOnly), findsOneWidget);
        for (final id in ['snap-1', 'snap-2', 'snap-3']) {
          final line = find.byKey(ReportsKeys.assessment(id));
          expect(line, findsOneWidget);
          for (final text in [
            l10n.selectedLabel,
            l10n.reportsProvisionalLabel,
          ]) {
            expect(
              find.descendant(of: line, matching: find.text(text)),
              findsOneWidget,
              reason: '$id $text',
            );
          }
        }
        for (final (id, policy) in [
          ('snap-1', 'provisional-2026.1'),
          ('snap-2', 'provisional-2026.1'),
          ('snap-3', 'future-2030.1'),
        ]) {
          final line = find.byKey(ReportsKeys.assessment(id));
          expect(
            find.descendant(
              of: line,
              matching: find.text(l10n.reportsUnapprovedPolicyLabel(policy)),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: line,
              matching: find.text(l10n.reportsAssessmentPolicy(policy)),
            ),
            findsOneWidget,
          );
        }
        expect(find.text(l10n.reportsPolicyUnknownToBuild), findsOneWidget);
        expect(find.text(l10n.reportsAssessmentNoAmount), findsOneWidget);
        expect(
          find.text(l10n.reportsAssessmentWithdrawn('Synthetic reason')),
          findsOneWidget,
        );
        expect(
          find.text(
            l10n.reportsAssessmentProvisionalAmount(
              formatMoney(context, baht(10000)),
            ),
          ),
          findsNWidgets(2),
        );
        // The source's remaining 8,000.00 is never shown, and no line says
        // "remaining" at all (D-03).
        expect(
          find.textContaining(formatMoney(context, baht(8000))),
          findsNothing,
        );
        expect(
          find.textContaining(l10n.reportsAssessmentRemaining('').trim()),
          findsNothing,
        );
        expect(find.byKey(ReportsKeys.export), findsNothing);
        _expectScopeWording(tester);
      });

      testWidgets('export needs a fresh "not encrypted" acknowledgement each '
          'time; the CSV goes to the delivery port and export_history keeps '
          'the outcome only', (tester) async {
        final delivery = FakeDelivery(
          outcomes: [DeliveryOutcome.delivered, DeliveryOutcome.cancelled],
        );
        final world = _World(delivery: delivery);
        await world.seed(tester);
        await _pump(tester, world.summary, locale: locale);
        await _openExport(tester, l10n);

        // Nothing without the acknowledgement.
        expect(_enabled(tester, ExportSheetKeys.confirm), isFalse);
        await tester.tap(find.byKey(ExportSheetKeys.confirm));
        await _settle(tester);
        expect(delivery.deliveries, isEmpty);
        expect(await world.history(tester), isEmpty);

        await _acknowledgeAndExport(tester);
        expect(delivery.deliveries, hasLength(1));
        final sent = delivery.deliveries.single;
        expect(sent.mediaType, ExportMediaType.csv);
        expect(sent.name, 'jaizakat-summary-2026-03-31.csv');
        expect(sent.bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
        expect(find.text(l10n.reportsExportDelivered), findsOneWidget);

        // The acknowledgement is consumed: the next export needs a new one.
        expect(
          tester
              .widget<CheckboxListTile>(find.byKey(ExportSheetKeys.acknowledge))
              .value,
          isFalse,
        );
        expect(_enabled(tester, ExportSheetKeys.confirm), isFalse);
        await _acknowledgeAndExport(tester);
        expect(delivery.deliveries, hasLength(2));
        expect(find.text(l10n.deliveryCancelled), findsOneWidget);

        final history = await world.history(tester);
        // Rows share the fixed clock's instant, so their order is open.
        expect(
          history.map((e) => (e.kind, e.outcome)),
          unorderedEquals([
            (ExportKind.csvSummary, DeliveryOutcome.delivered),
            (ExportKind.csvSummary, DeliveryOutcome.cancelled),
          ]),
        );
        expect(history.every((e) => e.warningAcknowledgedAtUtc.isUtc), isTrue);

        await _tap(tester, find.byKey(ExportSheetKeys.close));
        expect(find.byKey(ExportSheetKeys.confirm), findsNothing);
      });

      testWidgets('history and payment exports use their own kinds; a failed '
          'delivery and AppPrivateDelivery each have their own message', (
        tester,
      ) async {
        final delivery = FakeDelivery(outcomes: [DeliveryOutcome.failed]);
        final world = _World(
          delivery: delivery,
          payments: FakePaymentHistorySource(
            fakePaymentPage([fakePayment('pay-1')]),
          ),
        );
        await world.seed(tester, expenseCount: 1);
        await _pump(tester, world.historyScreen, locale: locale);
        await _openExport(tester, l10n);
        await _acknowledgeAndExport(tester);
        expect(
          delivery.deliveries.single.name,
          'jaizakat-history-2026-03-31.csv',
        );
        expect(find.text(l10n.reportsExportFailed), findsOneWidget);

        await _pump(tester, world.paymentsScreen, locale: locale);
        await _openExport(tester, l10n);
        await _acknowledgeAndExport(tester);
        expect(
          delivery.deliveries.last.name,
          'jaizakat-payments-2026-03-31.csv',
        );
        expect(find.text(l10n.reportsExportDelivered), findsOneWidget);

        final unavailable = _World(delivery: const AppPrivateDelivery());
        await unavailable.seed(tester);
        await _pump(tester, unavailable.summary, locale: locale);
        await _openExport(tester, l10n);
        await _acknowledgeAndExport(tester);
        expect(find.text(l10n.reportsExportNotAvailable), findsOneWidget);
        expect(
          (await unavailable.history(tester)).single.outcome,
          DeliveryOutcome.notAvailableInThisBuild,
        );
        expect(
          (await world.history(tester)).map((e) => (e.kind, e.outcome)),
          unorderedEquals([
            (ExportKind.csvHistory, DeliveryOutcome.failed),
            (ExportKind.csvPayments, DeliveryOutcome.delivered),
          ]),
        );
      });

      testWidgets('large text, semantics and tap targets', (tester) async {
        final world = _World(
          assessments: FakeAssessmentReportSource(
            fakeAssessmentPage([fakeAssessment('snap-1')]),
          ),
        );
        await world.seed(tester, expenseCount: 2);
        for (final screen in [
          world.summary,
          world.historyScreen,
          world.paymentsScreen,
          world.assessmentsScreen,
        ]) {
          await _pump(tester, screen, locale: locale, textScale: 2);
          expect(tester.takeException(), isNull);
        }
        await _pump(tester, world.summary, locale: locale, textScale: 2);
        await _openExport(tester, l10n);
        expect(tester.takeException(), isNull);
        expect(
          find.bySemanticsLabel(l10n.reportsExportAcknowledge),
          findsOneWidget,
        );

        await _pump(
          tester,
          (_) => ReportsScreen(
            onSummary: () {},
            onHistory: () {},
            onPayments: () {},
            onAssessments: () {},
          ),
          locale: locale,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await _pump(tester, world.summary, locale: locale);
        await _openExport(tester, l10n);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      });
    });
  }

  testWidgets('the overview opens reports when they are wired', (tester) async {
    final ledger = MemoryLedger();
    var opened = 0;
    await _pump(
      tester,
      (_) => OverviewScreen(
        service: ledger.service,
        clock: ledger.clock,
        onManageAccounts: () {},
        onPortfolioGroups: () {},
        onReports: () => opened++,
      ),
    );
    await _tap(tester, find.byKey(OverviewKeys.reports));
    expect(opened, 1);
  });

  testWidgets('no file is created anywhere under app storage by an export, '
      'whatever the delivery outcome (real dataset files)', (tester) async {
    final h = await _real(tester, () async {
      final h = await RecoveryHarness.create();
      await h.seed(entries: 2);
      return h;
    });
    addTearDown(() => _real(tester, h.dispose));
    final delivery = FakeDelivery(
      outcomes: [
        DeliveryOutcome.delivered,
        DeliveryOutcome.cancelled,
        DeliveryOutcome.failed,
      ],
    );
    final log = LedgerExportHistoryLog(h.lifecycle);
    ReportService service(ExportDeliveryPort port) => ReportService(
      ledger: h.service,
      clock: h.clock,
      delivery: port,
      exportHistory: log,
    );
    final before = _files(h.root);
    expect(before, isNotEmpty);

    for (final port in [
      delivery,
      delivery,
      delivery,
      const AppPrivateDelivery(),
    ]) {
      await _pump(
        tester,
        (_) => SummaryReportScreen(
          reports: service(port),
          clock: h.clock,
          appVersion: _version,
        ),
      );
      await _until(tester, () => find.byKey(ReportsKeys.export).exists);
      await _tap(tester, find.byKey(ReportsKeys.export));
      await _tap(tester, find.byKey(ExportSheetKeys.acknowledge));
      await tester.tap(find.byKey(ExportSheetKeys.confirm));
      await _until(tester, () => find.byKey(ExportSheetKeys.outcome).exists);
      expect(_files(h.root), before);
    }
    expect(delivery.deliveries, hasLength(3));
    final entries = await _real(tester, log.entries);
    expect(
      entries.map((e) => e.outcome),
      unorderedEquals([
        DeliveryOutcome.delivered,
        DeliveryOutcome.cancelled,
        DeliveryOutcome.failed,
        DeliveryOutcome.notAvailableInThisBuild,
      ]),
    );
  });

  test('the composed app wires reports to the 004 report adapters and '
      'AppPrivateDelivery', () async {
    final h = await RecoveryHarness.create();
    addTearDown(h.dispose);
    await h.seed(entries: 1);
    final deps = AppDependencies.compose(
      lifecycle: h.lifecycle,
      clock: h.clock,
      ids: SecureIdGenerator(),
    );
    final reports = deps.reports;
    final payments = await reports.readPayments(const PaymentHistoryQuery());
    expect(payments, isA<ReportReady<PaymentHistoryReport>>());
    final assessments = await reports.readAssessments(
      const AssessmentReportQuery(),
    );
    expect(assessments, isA<ReportReady<AssessmentReport>>());
    expect(deps.delivery, isA<AppPrivateDelivery>());
  });

  // T028/T029: production passes the approved adapters to compose, which
  // must use one delivery port for both reports and backups.
  test('compose wires the given delivery port to reports and exposes the '
      'given image, camera and import ports', () async {
    final h = await RecoveryHarness.create();
    addTearDown(h.dispose);
    await h.seed(entries: 1);
    final delivery = FakeDelivery(outcomes: [DeliveryOutcome.cancelled]);
    final gallery = FakeImageSource();
    final camera = FakeImageSource();
    final import = FakeDocumentImport();
    final deps = AppDependencies.compose(
      lifecycle: h.lifecycle,
      clock: h.clock,
      ids: SecureIdGenerator(),
      imageSource: gallery,
      camera: camera,
      delivery: delivery,
      documentImport: import,
    );
    expect(identical(deps.delivery, delivery), isTrue);
    expect(identical(deps.imageSource, gallery), isTrue);
    expect(identical(deps.camera, camera), isTrue);
    expect(identical(deps.documentImport, import), isTrue);
    final result = await deps.reports.exportCsv(
      SummaryExportRequest(reportingCurrency: thb),
      meta: ExportMeta(
        scopeStatement: 'Based on user-selected inputs only.',
        selectionLabel: 'Based on the assets and amounts you selected.',
        generatedAtUtc: DateTime.utc(2026, 10, 22, 9),
        asOf: CalendarDate(2026, 10, 22),
        language: 'en',
        appVersion: appBuildVersion,
        prototype: true,
        prototypeNotice: 'synthetic-data prototype',
        encryptionNotice: 'none — this file is not an encrypted backup',
      ),
      warningAcknowledgedAtUtc: DateTime.utc(2026, 10, 22, 9),
    );
    expect('$result', 'ExportAttempted(cancelled)');
    expect(delivery.deliveries.single.mediaType, ExportMediaType.csv);
  });

  test('compose wires the given OCR port to the capture inbox (production '
      'passes the PaddleOCR spike, 005 ocr-spike.md)', () async {
    final h = await RecoveryHarness.create();
    addTearDown(h.dispose);
    await h.seed(entries: 1);
    final ocr = FakeOcr(
      results: [
        OcrRecognized(
          OcrText(['จำนวนเงิน 1,250.00 บาท']),
          engineId: 'fake-ocr',
          engineVersion: '1',
        ),
      ],
    );
    final deps = AppDependencies.compose(
      lifecycle: h.lifecycle,
      clock: h.clock,
      ids: SecureIdGenerator(),
      ocr: ocr,
    );
    final bytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 7, 7]);
    final outcome = await deps.capture.importImage(
      ImagePicked(bytes, ImageMediaType.png),
      source: CaptureSource.imagePick,
    );
    expect(outcome, isA<CaptureImportCreated>());
    expect(ocr.recognizedBytes, [bytes]);
    // The composed capture inbox uses the production registry, whose
    // generic label template reads the amount (005 D-02, 2026-10-24).
    final item = (outcome as CaptureImportCreated).record.item;
    expect(item.templateId, genericThaiSlipTemplateId);
    expect(item.fields[SlipField.amount]!.value, '1250.00');
  });
}

extension on Finder {
  bool get exists => evaluate().isNotEmpty;
}
