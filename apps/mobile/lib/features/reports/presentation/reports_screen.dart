/// The on-device reports (005 T021; FR-020, FR-022, FR-023, FR-026).
///
/// - **Ledger summary** as of a chosen date: the selection label, recorded
///   wealth and the selected subtotal (labelled incomplete when it is),
///   exclusions, undecided accounts, valuation dates and review items. The
///   figures are 002's own; nothing is added here.
/// - **Transaction history** with date, type and voided filters, shown a
///   page at a time over one consistent read.
/// - **Recorded Zakat payments** from 004: amounts, dates, links and flags,
///   never a total or an amount still to be paid.
/// - **Saved planning estimates** from 004, read-only: a provisional banner
///   on the screen and, on every line, the policy ID with the selected-
///   scope, provisional and unapproved-policy labels. The remaining amount
///   after allocations appears only if allocation rules are approved (not
///   in this build).
///
/// Payment and estimate content comes only through [ReportService] and the
/// 004 ports; without a wired source they say "available after Zakat
/// planning is installed". Planning wording stays in the reports namespace
/// (release-scope rules 1 and 5). Every CSV export goes through
/// [showExportSheet]. Nothing is logged.
library;

import 'package:flutter/material.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_queries.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/entry_screen.dart' show entryTypeText;
import '../../ledger/presentation/history_screen.dart' show historyTypes;
import '../../ledger/presentation/ledger_format.dart';
import '../../zakat/application/planning_ports.dart';
import '../application/report_service.dart';
import '../domain/report_models.dart';
import 'export_sheet.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class ReportsKeys {
  static const openSummary = ValueKey<String>('reports-open-summary');
  static const openHistory = ValueKey<String>('reports-open-history');
  static const openPayments = ValueKey<String>('reports-open-payments');
  static const openAssessments = ValueKey<String>('reports-open-assessments');
  static const export = ValueKey<String>('reports-export');
  static const banner = ValueKey<String>('reports-banner');
  static const unavailable = ValueKey<String>('reports-unavailable');
  static const retry = ValueKey<String>('reports-retry');
  static const loadMore = ValueKey<String>('reports-load-more');
  static const showVoided = ValueKey<String>('reports-show-voided');

  static ValueKey<String> historyLine(int index) =>
      ValueKey<String>('reports-history-$index');
  static ValueKey<String> typeFilter(EntryType type) =>
      ValueKey<String>('reports-type-${type.name}');
  static ValueKey<String> payment(String id) =>
      ValueKey<String>('reports-payment-$id');
  static ValueKey<String> assessment(String id) =>
      ValueKey<String>('reports-assessment-$id');
}

String reportUnavailableText(
  AppLocalizations l10n,
  ReportUnavailableReason reason,
) => switch (reason) {
  ReportUnavailableReason.storageUnavailable => l10n.storageReadFailed,
  ReportUnavailableReason.revisionChanged => l10n.reportsUnavailableChanged,
  ReportUnavailableReason.planningNotWired => l10n.reportsPlanningNotWired,
  ReportUnavailableReason.planningNotInstalled =>
    l10n.reportsPlanningNotInstalled,
};

String assessmentLabelText(
  AppLocalizations l10n,
  AssessmentLabel label,
  String policyId,
) => switch (label) {
  AssessmentLabel.selectedScope => l10n.selectedLabel,
  AssessmentLabel.provisional => l10n.reportsProvisionalLabel,
  AssessmentLabel.unapprovedPolicy => l10n.reportsUnapprovedPolicyLabel(
    policyId,
  ),
};

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;

/// App bar, then [children] in one scroll limited to a readable width.
class _ReportScaffold extends StatelessWidget {
  const _ReportScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Loading, or why the report cannot be shown (with a retry where a retry
/// can help).
class _ReportState extends StatelessWidget {
  const _ReportState({required this.reason, required this.onRetry});

  /// Null while loading.
  final ReportUnavailableReason? reason;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reason = this.reason;
    if (reason == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    final text = reportUnavailableText(l10n, reason);
    return switch (reason) {
      ReportUnavailableReason.planningNotWired ||
      ReportUnavailableReason.planningNotInstalled => Text(
        text,
        key: ReportsKeys.unavailable,
      ),
      ReportUnavailableReason.storageUnavailable ||
      ReportUnavailableReason.revisionChanged => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorLine(text, key: ReportsKeys.unavailable),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: ReportsKeys.retry,
              onPressed: onRetry,
              child: Text(l10n.retryAction),
            ),
          ),
        ],
      ),
    };
  }
}

class _ExportButton extends StatelessWidget {
  const _ExportButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: OutlinedButton.icon(
      key: ReportsKeys.export,
      onPressed: onPressed,
      icon: const Icon(Icons.ios_share),
      label: Text(AppLocalizations.of(context).reportsExportAction),
    ),
  );
}

/// One card whose text is read as one item.
class _LineCard extends StatelessWidget {
  const _LineCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Hub

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({
    super.key,
    required this.onSummary,
    required this.onHistory,
    required this.onPayments,
    required this.onAssessments,
  });

  final VoidCallback onSummary;
  final VoidCallback onHistory;
  final VoidCallback onPayments;
  final VoidCallback onAssessments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tile(Key key, IconData icon, String title, VoidCallback onTap) =>
        Card(
          child: ListTile(
            key: key,
            leading: ExcludeSemantics(child: Icon(icon)),
            title: Text(title),
            trailing: const ExcludeSemantics(child: Icon(Icons.chevron_right)),
            onTap: onTap,
          ),
        );
    return _ReportScaffold(
      title: l10n.reportsTitle,
      children: [
        Text(l10n.reportsIntro),
        const SizedBox(height: 8),
        tile(
          ReportsKeys.openSummary,
          Icons.summarize_outlined,
          l10n.reportsSummaryTitle,
          onSummary,
        ),
        tile(
          ReportsKeys.openHistory,
          Icons.list_alt,
          l10n.reportsHistoryTitle,
          onHistory,
        ),
        tile(
          ReportsKeys.openPayments,
          Icons.payments_outlined,
          l10n.reportsPaymentsTitle,
          onPayments,
        ),
        tile(
          ReportsKeys.openAssessments,
          Icons.calculate_outlined,
          l10n.reportsAssessmentsTitle,
          onAssessments,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Ledger summary

class SummaryReportScreen extends StatefulWidget {
  const SummaryReportScreen({
    super.key,
    required this.reports,
    required this.clock,
    required this.appVersion,
  });

  final ReportService reports;
  final Clock clock;

  /// Written to exported files.
  final String appVersion;

  @override
  State<SummaryReportScreen> createState() => _SummaryReportScreenState();
}

class _SummaryReportScreenState extends State<SummaryReportScreen> {
  late CalendarDate _asOf = widget.clock.today();
  ReportResult<LedgerSummaryReport>? _result;
  int _query = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final query = ++_query;
    if (_result != null) setState(() => _result = null);
    final result = await widget.reports.readSummary(
      asOf: _asOf,
      reportingCurrency: _thb,
    );
    if (!mounted || query != _query) return;
    setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = _result;
    return _ReportScaffold(
      title: l10n.reportsSummaryTitle,
      children: [
        DateChoiceTile(
          label: l10n.reportsAsOfLabel,
          date: _asOf,
          today: widget.clock.today(),
          onChanged: (d) {
            _asOf = d;
            _load();
          },
        ),
        if (result case ReportReady(:final report)) ...[
          ..._summary(context, l10n, report),
          _ExportButton(
            onPressed: () => showExportSheet(
              context,
              reports: widget.reports,
              request: SummaryExportRequest(reportingCurrency: _thb),
              asOf: report.asOf,
              clock: widget.clock,
              appVersion: widget.appVersion,
            ),
          ),
        ] else
          _ReportState(
            reason: switch (result) {
              ReportUnavailable(:final reason) => reason,
              _ => null,
            },
            onRetry: _load,
          ),
      ],
    );
  }

  List<Widget> _summary(
    BuildContext context,
    AppLocalizations l10n,
    LedgerSummaryReport report,
  ) {
    final names = {for (final a in report.accounts) a.accountId: a.accountName};
    String namesOf(List<AccountId> ids) =>
        [for (final id in ids) names[id] ?? id.value].join(', ');
    List<Widget> amounts(Map<String, Money> byCurrency) => [
      for (final code in byCurrency.keys.toList()..sort())
        Text(formatMoney(context, byCurrency[code]!)),
    ];
    return [
      _LineCard(
        children: [
          SectionHeading(l10n.wealthHeading),
          ...amounts(report.recordedWealth),
          Text(
            report.wealthComplete ? l10n.wealthComplete : l10n.wealthIncomplete,
          ),
        ],
      ),
      _LineCard(
        children: [
          SectionHeading(l10n.selectedHeading),
          Text(l10n.selectedLabel),
          Text(
            report.selectionComplete
                ? l10n.selectedSubtotalLabel
                : l10n.selectedKnownSubtotalLabel,
          ),
          ...amounts(report.selectedKnownSubtotal),
          Text(
            report.selectionComplete
                ? l10n.selectedComplete
                : l10n.selectedIncomplete,
          ),
          if (report.excludedAccountIds.isNotEmpty)
            Text(l10n.excludedByChoice(namesOf(report.excludedAccountIds))),
          if (report.undecidedAccountIds.isNotEmpty)
            Text(l10n.reportsUndecided(namesOf(report.undecidedAccountIds))),
        ],
      ),
      const SizedBox(height: 8),
      SectionHeading(l10n.accountsHeading),
      if (report.accounts.isEmpty) Text(l10n.wealthNoAccounts),
      for (final a in report.accounts)
        _LineCard(
          children: [
            Text(a.accountName, style: Theme.of(context).textTheme.titleSmall),
            Text(accountTypeText(l10n, a.accountType)),
            if (a.archived) Text(l10n.setupArchived),
            Text(_recordedText(context, l10n, a)),
            Text(_selectedText(context, l10n, a)),
            if (a.lastValuationDate case final date?)
              Text(l10n.reportsLastValuation(formatDate(context, date))),
          ],
        ),
      if (report.issues.isNotEmpty) ...[
        const SizedBox(height: 8),
        SectionHeading(l10n.reportsIssuesHeading),
        for (final issue in report.issues)
          Text(
            issueText(l10n, issue, {
              for (final a in report.accounts) a.accountId.value: a.accountName,
            }),
          ),
      ],
    ];
  }

  static String _recordedText(
    BuildContext context,
    AppLocalizations l10n,
    SummaryAccountLine a,
  ) {
    if (a.recordedAmount case final amount?) {
      return l10n.reportsRecorded(formatMoney(context, amount));
    }
    return switch (a.unknownReason) {
      UnknownBalanceReason.overflow => l10n.balanceUnknownOverflow,
      UnknownBalanceReason.currencyMismatch => l10n.balanceUnknownCurrency,
      UnknownBalanceReason.unresolvedCoverage => l10n.balanceUnknownCoverage,
      UnknownBalanceReason.conflictingOpening =>
        l10n.balanceUnknownConflictingOpening,
      UnknownBalanceReason.noOpeningValue ||
      null => l10n.balanceUnknownNoOpening,
    };
  }

  static String _selectedText(
    BuildContext context,
    AppLocalizations l10n,
    SummaryAccountLine a,
  ) => switch (a.selectedStatus) {
    SelectedStatus.selected => switch (a.selectedAmount) {
      final amount? => l10n.reportsSelectedAmount(formatMoney(context, amount)),
      null => l10n.selectionStatusUnknownBalance,
    },
    SelectedStatus.excluded => l10n.selectionStatusExcluded,
    SelectedStatus.undecided => l10n.selectionStatusUndecided,
    SelectedStatus.stale => l10n.reportsSelectedStale,
    SelectedStatus.unknown => l10n.selectionStatusUnknownBalance,
    SelectedStatus.missing => l10n.selectionStatusNone,
    SelectedStatus.conflicting => l10n.selectionStatusConflicting,
  };
}

// ---------------------------------------------------------------------------
// Transaction history

class HistoryReportScreen extends StatefulWidget {
  const HistoryReportScreen({
    super.key,
    required this.reports,
    required this.clock,
    required this.appVersion,
    this.pageSize = 50,
  });

  final ReportService reports;
  final Clock clock;
  final String appVersion;

  /// Lines shown per "Show more".
  final int pageSize;

  @override
  State<HistoryReportScreen> createState() => _HistoryReportScreenState();
}

class _HistoryReportScreenState extends State<HistoryReportScreen> {
  late CalendarDate _to = widget.clock.today();
  late CalendarDate _from = CalendarDate(_to.year, _to.month, 1);
  final Set<EntryType> _types = {};
  bool _includeVoided = false;
  late int _shown = widget.pageSize;
  ReportResult<HistoryReport>? _result;
  int _query = 0;

  bool get _rangeInvalid => _from.isAfter(_to);

  HistoryFilter get _filter => HistoryFilter(
    from: _from,
    to: _to,
    types: _types,
    includeVoided: _includeVoided,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final query = ++_query;
    _shown = widget.pageSize;
    if (_result != null || _rangeInvalid) setState(() => _result = null);
    if (_rangeInvalid) return;
    final result = await widget.reports.readHistory(_filter);
    if (!mounted || query != _query) return;
    setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = _result;
    return _ReportScaffold(
      title: l10n.reportsHistoryTitle,
      children: [
        SectionHeading(l10n.historyFiltersHeading),
        DateChoiceTile(
          label: l10n.historyFromLabel,
          date: _from,
          today: widget.clock.today(),
          onChanged: (d) {
            _from = d;
            _load();
          },
        ),
        DateChoiceTile(
          label: l10n.historyToLabel,
          date: _to,
          today: widget.clock.today(),
          onChanged: (d) {
            _to = d;
            _load();
          },
        ),
        if (_rangeInvalid) ErrorLine(l10n.historyRangeInvalid),
        Text(l10n.historyTypesLabel),
        Wrap(
          spacing: 8,
          children: [
            for (final t in historyTypes)
              FilterChip(
                key: ReportsKeys.typeFilter(t),
                label: Text(entryTypeText(l10n, t)),
                selected: _types.contains(t),
                onSelected: (_) {
                  if (!_types.remove(t)) _types.add(t);
                  _load();
                },
              ),
          ],
        ),
        SwitchListTile(
          key: ReportsKeys.showVoided,
          contentPadding: EdgeInsets.zero,
          value: _includeVoided,
          onChanged: (v) {
            _includeVoided = v;
            _load();
          },
          title: Text(l10n.historyShowVoided),
        ),
        const SizedBox(height: 8),
        SectionHeading(l10n.historyEntriesHeading),
        if (_rangeInvalid)
          const SizedBox.shrink()
        else if (result case ReportReady(:final report)) ...[
          ..._lines(context, l10n, report),
          if (report.lines.isNotEmpty)
            _ExportButton(
              onPressed: () => showExportSheet(
                context,
                reports: widget.reports,
                request: HistoryExportRequest(_filter),
                asOf: _to,
                clock: widget.clock,
                appVersion: widget.appVersion,
              ),
            ),
        ] else
          _ReportState(
            reason: switch (result) {
              ReportUnavailable(:final reason) => reason,
              _ => null,
            },
            onRetry: _load,
          ),
      ],
    );
  }

  List<Widget> _lines(
    BuildContext context,
    AppLocalizations l10n,
    HistoryReport report,
  ) {
    final total = report.lines.length;
    if (total == 0) return [Text(l10n.historyEmpty)];
    final shown = _shown < total ? _shown : total;
    return [
      Semantics(
        liveRegion: true,
        child: Text(l10n.reportsHistoryShowing('$shown', '$total')),
      ),
      for (final (i, line) in report.lines.take(shown).indexed)
        _LineCard(
          key: ReportsKeys.historyLine(i),
          children: _line(context, l10n, line),
        ),
      if (shown < total)
        OutlinedButton(
          key: ReportsKeys.loadMore,
          onPressed: () => setState(() => _shown += widget.pageSize),
          child: Text(l10n.historyLoadMore),
        ),
    ];
  }

  static List<Widget> _line(
    BuildContext context,
    AppLocalizations l10n,
    HistoryReportLine line,
  ) => [
    Text(
      l10n.historyEntryTitle(
        entryTypeText(l10n, line.entryType),
        formatDate(context, line.effectiveDate.date),
      ),
      style: Theme.of(context).textTheme.titleSmall,
    ),
    if ((line.direction, line.amount) case (final d?, final amount?))
      Text(
        l10n.reportsHistoryMovement(
          switch (d) {
            HistoryDirection.incoming => l10n.reportsDirectionIn,
            HistoryDirection.outgoing => l10n.reportsDirectionOut,
            HistoryDirection.observed => l10n.reportsDirectionObserved,
          },
          line.accountName ?? '',
          formatMoney(context, amount),
        ),
      ),
    if (line.fee case final fee?)
      Text(l10n.reportsHistoryFee(formatMoney(context, fee))),
    if (line.counterpartName case final name?)
      Text(l10n.reportsHistoryCounterpart(name)),
    if (line.categoryName case final category?)
      Text(l10n.historyCategory(category)),
    if (line.note case final note? when note.isNotEmpty) Text(note),
    if (line.state == RecordState.voided) Text(l10n.historyVoided),
  ];
}

// ---------------------------------------------------------------------------
// Recorded Zakat payments (004)

class PaymentReportScreen extends StatefulWidget {
  const PaymentReportScreen({
    super.key,
    required this.reports,
    required this.clock,
    required this.appVersion,
  });

  final ReportService reports;
  final Clock clock;
  final String appVersion;

  @override
  State<PaymentReportScreen> createState() => _PaymentReportScreenState();
}

class _PaymentReportScreenState extends State<PaymentReportScreen> {
  bool _includeVoided = false;
  ReportResult<PaymentHistoryReport>? _result;
  int _query = 0;

  PaymentHistoryQuery get _paymentQuery =>
      PaymentHistoryQuery(includeVoided: _includeVoided);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final query = ++_query;
    if (_result != null) setState(() => _result = null);
    final result = await widget.reports.readPayments(_paymentQuery);
    if (!mounted || query != _query) return;
    setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = _result;
    return _ReportScaffold(
      title: l10n.reportsPaymentsTitle,
      children: [
        Text(l10n.reportsPaymentsNotice),
        if (result case ReportReady(:final report)) ...[
          SwitchListTile(
            key: ReportsKeys.showVoided,
            contentPadding: EdgeInsets.zero,
            value: _includeVoided,
            onChanged: (v) {
              _includeVoided = v;
              _load();
            },
            title: Text(l10n.historyShowVoided),
          ),
          if (report.lines.isEmpty) Text(l10n.reportsPaymentsEmpty),
          for (final p in report.lines)
            _LineCard(
              key: ReportsKeys.payment(p.paymentId),
              children: _payment(context, l10n, p),
            ),
          if (report.lines.isNotEmpty)
            _ExportButton(
              onPressed: () => showExportSheet(
                context,
                reports: widget.reports,
                request: PaymentsExportRequest(_paymentQuery),
                asOf: widget.clock.today(),
                clock: widget.clock,
                appVersion: widget.appVersion,
              ),
            ),
        ] else
          _ReportState(
            reason: switch (result) {
              ReportUnavailable(:final reason) => reason,
              _ => null,
            },
            onRetry: _load,
          ),
      ],
    );
  }

  static List<Widget> _payment(
    BuildContext context,
    AppLocalizations l10n,
    PaymentReportLine p,
  ) => [
    Text(
      l10n.reportsPaymentTitle(
        formatMoney(context, p.amount),
        formatDate(context, p.effectiveDate.date),
      ),
      style: Theme.of(context).textTheme.titleSmall,
    ),
    if (p.state == PaymentState.voided) Text(l10n.historyVoided),
    if (p.alsoRecordedAsSpending) Text(l10n.reportsPaymentAlsoSpending),
    if (p.linkedExpenseVoided) Text(l10n.reportsPaymentExpenseVoided),
    if (p.linkedAssessmentIds.isNotEmpty)
      Text(l10n.reportsPaymentLinked('${p.linkedAssessmentIds.length}')),
    if (p.advancePaymentReview) Text(l10n.reportsPaymentAdvance),
    Text(
      p.receiptAttached
          ? l10n.reportsPaymentReceipt
          : l10n.reportsPaymentNoReceipt,
    ),
    if (p.note case final note? when note.isNotEmpty) Text(note),
  ];
}

// ---------------------------------------------------------------------------
// Saved planning estimates (004), read-only

/// The non-dismissible provisional notice of the estimates report.
class _ProvisionalBanner extends StatelessWidget {
  const _ProvisionalBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = TextStyle(color: scheme.onTertiaryContainer);
    return Semantics(
      container: true,
      child: MergeSemantics(
        child: Card(
          key: ReportsKeys.banner,
          margin: EdgeInsets.zero,
          color: scheme.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.info_outline,
                    color: scheme.onTertiaryContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.reportsBannerTitle,
                        style: text.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(l10n.selectedLabel, style: text),
                      Text(l10n.reportsProvisionalLabel, style: text),
                      Text(l10n.reportsBannerReadOnly, style: text),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AssessmentReportScreen extends StatefulWidget {
  const AssessmentReportScreen({super.key, required this.reports});

  final ReportService reports;

  @override
  State<AssessmentReportScreen> createState() => _AssessmentReportScreenState();
}

class _AssessmentReportScreenState extends State<AssessmentReportScreen> {
  ReportResult<AssessmentReport>? _result;
  int _query = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final query = ++_query;
    if (_result != null) setState(() => _result = null);
    final result = await widget.reports.readAssessments(
      const AssessmentReportQuery(),
    );
    if (!mounted || query != _query) return;
    setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = _result;
    return _ReportScaffold(
      title: l10n.reportsAssessmentsTitle,
      children: [
        const _ProvisionalBanner(),
        const SizedBox(height: 16),
        if (result case ReportReady(:final report)) ...[
          if (report.lines.isEmpty) Text(l10n.reportsAssessmentsEmpty),
          for (final line in report.lines)
            _LineCard(
              key: ReportsKeys.assessment(line.snapshotId),
              children: _assessment(context, l10n, line),
            ),
        ] else
          _ReportState(
            reason: switch (result) {
              ReportUnavailable(:final reason) => reason,
              _ => null,
            },
            onRetry: _load,
          ),
      ],
    );
  }

  static List<Widget> _assessment(
    BuildContext context,
    AppLocalizations l10n,
    AssessmentReportLine line,
  ) {
    final amount = line.amount;
    return [
      Text(
        l10n.reportsAssessmentFor(
          formatDate(context, line.anniversary.gregorian),
        ),
        style: Theme.of(context).textTheme.titleSmall,
      ),
      for (final label in line.labels)
        Text(assessmentLabelText(l10n, label, line.policyId)),
      Text(l10n.reportsAssessmentPolicy(line.policyId)),
      if (line.policyStatus == PolicyApprovalStatus.unknownToBuild)
        Text(l10n.reportsPolicyUnknownToBuild),
      Text(switch ((line.amountKind, amount)) {
        (AmountKind.provisional, final a?) =>
          l10n.reportsAssessmentProvisionalAmount(formatMoney(context, a)),
        (AmountKind.illustrative, final a?) =>
          l10n.reportsAssessmentIllustrativeAmount(formatMoney(context, a)),
        _ => l10n.reportsAssessmentNoAmount,
      }),
      if (line.allocatedTotal case final allocated?)
        Text(l10n.reportsAssessmentAllocated(formatMoney(context, allocated))),
      if (line.remainingAfterAllocations case final remaining?)
        Text(l10n.reportsAssessmentRemaining(formatMoney(context, remaining))),
      if (line.supersedesSnapshotId != null)
        Text(l10n.reportsAssessmentRevises),
      if (line.supersededBySnapshotId != null)
        Text(l10n.reportsAssessmentRevisedLater),
      if (line.withdrawnReason case final reason?)
        Text(l10n.reportsAssessmentWithdrawn(reason)),
    ];
  }
}
