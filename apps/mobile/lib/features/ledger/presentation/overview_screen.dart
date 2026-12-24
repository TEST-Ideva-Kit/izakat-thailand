/// Overview: recorded wealth and the known selected subtotal shown
/// separately, per currency and as of a date, with every reason a total is
/// incomplete. Unknown values are explained and never shown as zero;
/// exclusion is the user's choice. No obligation status appears here.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../l10n/app_localizations.dart';
import '../../daily/presentation/recent_activity.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/ledger_queries.dart';
import '../data/projection_runner.dart';
import '../domain/accounts.dart';
import '../domain/ledger_models.dart';
import '../domain/selections.dart';
import 'ledger_format.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class OverviewKeys {
  static const wealth = ValueKey<String>('overview-wealth');
  static const selected = ValueKey<String>('overview-selected');
  static const pending = ValueKey<String>('overview-pending');
  static const manageAccounts = ValueKey<String>('overview-manage-accounts');
  static const groups = ValueKey<String>('overview-groups');
  static const newEntry = ValueKey<String>('overview-new-entry');
  static const history = ValueKey<String>('overview-history');
  static const drafts = ValueKey<String>('overview-drafts');
  static const transfer = ValueKey<String>('overview-transfer');
  static const fx = ValueKey<String>('overview-fx');
  static const untracked = ValueKey<String>('overview-untracked');
  static const observation = ValueKey<String>('overview-observation');
  static const sale = ValueKey<String>('overview-sale');
  static const review = ValueKey<String>('overview-review');
  static const settings = ValueKey<String>('overview-settings');

  /// The entry tile of the Zakat planning section (004).
  static const planning = ValueKey<String>('overview-planning');
  static const inbox = ValueKey<String>('overview-inbox');
  static const reports = ValueKey<String>('overview-reports');

  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('overview-account-${id.value}');
}

/// One overview and the metadata of the same ledger revision.
final class OverviewData {
  const OverviewData({
    required this.view,
    required this.pending,
    required this.ledger,
  });

  final OverviewView view;

  /// A newer commit is being replayed; figures belong to `view.revision`.
  final bool pending;

  /// Account metadata and selections at the same revision and date.
  final LedgerView ledger;

  Map<AccountId, Account> get accounts => {
    for (final a in ledger.accounts) a.account.id: a.account,
  };

  /// Account and portfolio names for issue subjects.
  Map<String, String> subjectNames(AppLocalizations l10n) => {
    for (final a in ledger.accounts) a.account.id.value: a.account.name,
    for (final g in ledger.groups)
      g.group.id: l10n.groupName(
        ledger.account(g.group.totalAccountId)?.account.name ?? '',
      ),
  };

  SelectionValue selectionOf(AccountId id) =>
      ledger.account(id)?.selectionValue ?? const NoSelection();
}

class OverviewViewModel extends ChangeNotifier {
  OverviewViewModel({
    required this._service,
    required this._clock,
    Currency? reportingCurrency,
    this.dayCheckInterval = const Duration(minutes: 1),
  }) : _reporting =
           reportingCurrency ?? CurrencyRegistry.bundled.lookup('THB')!,
       query = OverviewQuery(
         asOf: _clock.today(),
         reportingCurrency:
             reportingCurrency ?? CurrencyRegistry.bundled.lookup('THB')!,
       );

  final LedgerService _service;
  final Clock _clock;
  final Currency _reporting;

  /// How often the local date is compared with [query]'s as-of date, so
  /// the overview rolls over at local midnight (and after a time-zone
  /// change) while it stays open.
  final Duration dayCheckInterval;

  /// The current query; replaced when the local date changes.
  OverviewQuery query;
  StreamSubscription<OverviewState>? _subscription;
  Timer? _dayCheck;
  OverviewData? data;
  bool unavailable = false;
  bool _disposed = false;
  int _generation = 0;

  void start() {
    _watch();
    _dayCheck = Timer.periodic(dayCheckInterval, (_) => _checkDay());
  }

  void _checkDay() {
    final today = _clock.today();
    if (today == query.asOf) return;
    query = OverviewQuery(asOf: today, reportingCurrency: _reporting);
    // The previous day's figures stay readable, marked pending, until the
    // new date's view arrives.
    final shown = data;
    if (shown != null) {
      data = OverviewData(
        view: shown.view,
        pending: true,
        ledger: shown.ledger,
      );
    }
    _generation++;
    unawaited(_subscription?.cancel());
    _watch();
    _notify();
  }

  void _watch() {
    _subscription = _service
        .watchOverview(query)
        .listen(
          _onState,
          onError: (Object _) {
            // Sanitized storage failure: show unavailable, never zeros.
            unavailable = true;
            _notify();
          },
        );
  }

  Future<void> _onState(OverviewState state) async {
    final generation = ++_generation;
    final shown = data;
    if (shown != null && state.pending) {
      // Keep the last view readable, marked pending, with its own revision.
      data = OverviewData(
        view: shown.view,
        pending: true,
        ledger: shown.ledger,
      );
      _notify();
    }
    try {
      final ledger = await _service.readLedgerView(asOf: state.view.query.asOf);
      if (generation != _generation) return;
      // Names and selections must belong to the same revision as the
      // figures; a newer commit is followed by a newer state.
      if (ledger.revision != state.view.revision) return;
      if (state.view.query.asOf != query.asOf) return;
      data = OverviewData(
        view: state.view,
        pending: state.pending,
        ledger: ledger,
      );
      unavailable = false;
    } on LedgerStoreUnavailable {
      unavailable = true;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _dayCheck?.cancel();
    // Not awaited: releasing the runner never cancels a committed replay.
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

/// The overview, shown as the home of an open dataset.
class OverviewScreen extends StatefulWidget {
  const OverviewScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.onManageAccounts,
    required this.onPortfolioGroups,
    this.onNewEntry,
    this.onHistory,
    this.onDrafts,
    this.onTransfer,
    this.onFx,
    this.onUntracked,
    this.onObservation,
    this.onSale,
    this.onReview,
    this.onSettings,
    this.onZakatPlanning,
    this.onInbox,
    this.onReports,
  });

  final LedgerService service;
  final Clock clock;
  final VoidCallback onManageAccounts;
  final VoidCallback onPortfolioGroups;
  final VoidCallback? onNewEntry;
  final VoidCallback? onHistory;
  final VoidCallback? onDrafts;
  final VoidCallback? onTransfer;
  final VoidCallback? onFx;
  final VoidCallback? onUntracked;
  final VoidCallback? onObservation;
  final VoidCallback? onSale;
  final VoidCallback? onReview;
  final VoidCallback? onSettings;

  /// Opens the Zakat planning section. The tile shows no planning status
  /// or term (004 D-12, release-scope rule 5).
  final VoidCallback? onZakatPlanning;

  /// Opens the slip inbox (005).
  final VoidCallback? onInbox;

  /// Opens the reports and CSV export (005).
  final VoidCallback? onReports;

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  late final OverviewViewModel _overview = OverviewViewModel(
    service: widget.service,
    clock: widget.clock,
  )..start();

  @override
  void dispose() {
    _overview.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;

    Widget destination(
      Key key,
      IconData icon,
      String label,
      VoidCallback onTap, {
      String? description,
    }) => Material(
      type: MaterialType.transparency,
      child: ListTile(
        key: key,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        minVerticalPadding: 12,
        leading: Icon(icon, color: colors.primary),
        title: Text(label),
        subtitle: description == null ? null : Text(description),
        trailing: const ExcludeSemantics(child: Icon(Icons.chevron_right)),
        onTap: onTap,
      ),
    );

    return ListenableBuilder(
      listenable: _overview,
      builder: (context, _) {
        final data = _overview.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.overviewTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (data == null)
              Text(
                l10n.overviewAsOf(formatDate(context, _overview.query.asOf)),
              ),
            if (data != null && data.pending)
              // Announced when it appears.
              Semantics(
                liveRegion: true,
                child: Row(
                  key: OverviewKeys.pending,
                  children: [
                    const ExcludeSemantics(child: Icon(Icons.sync)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(l10n.overviewUpdating)),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            if (_overview.unavailable && data == null)
              ErrorLine(l10n.storageReadFailed)
            else if (data == null)
              Center(
                child: CircularProgressIndicator(semanticsLabel: l10n.loading),
              )
            else ...[
              if (_overview.unavailable) ErrorLine(l10n.storageReadFailed),
              _WealthCard(
                data,
                stale: _overview.unavailable,
                onManageAccounts: widget.onManageAccounts,
              ),
            ],
            if (data == null)
              destination(
                OverviewKeys.manageAccounts,
                Icons.account_balance_wallet_outlined,
                l10n.manageAccountsAction,
                widget.onManageAccounts,
              ),
            if (widget.onHistory != null || widget.onInbox != null) ...[
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  final shortcuts = [
                    if (widget.onHistory case final onHistory?)
                      OutlinedButton.icon(
                        key: OverviewKeys.history,
                        onPressed: onHistory,
                        icon: const Icon(Icons.history),
                        label: Text(l10n.overviewHistory),
                      ),
                    if (widget.onInbox case final onInbox?)
                      OutlinedButton.icon(
                        key: OverviewKeys.inbox,
                        onPressed: onInbox,
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: Text(l10n.captureInboxTitle),
                      ),
                  ];
                  if (shortcuts.length == 2 &&
                      constraints.maxWidth >= 328 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 18) {
                    return Row(
                      children: [
                        Expanded(child: shortcuts.first),
                        const SizedBox(width: 8),
                        Expanded(child: shortcuts.last),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: shortcuts,
                  );
                },
              ),
            ],
            if (data != null &&
                widget.onHistory != null &&
                data.accounts.isNotEmpty &&
                !_overview.unavailable) ...[
              const SizedBox(height: 16),
              RecentActivity(
                key: ValueKey((
                  widget.service,
                  data.ledger.revision,
                  data.ledger.asOf,
                )),
                service: widget.service,
                ledger: data.ledger,
              ),
            ],
            if (widget.onZakatPlanning case final onZakatPlanning?) ...[
              const SizedBox(height: 16),
              Card(
                clipBehavior: Clip.antiAlias,
                child: destination(
                  OverviewKeys.planning,
                  Icons.calculate_outlined,
                  l10n.zakatPlanningEntryTitle,
                  onZakatPlanning,
                  description: l10n.zakatPlanningEntrySubtitle,
                ),
              ),
            ],
            if (data != null) ...[
              const SizedBox(height: 20),
              _AccountsCard(data),
              const SizedBox(height: 12),
              _SelectedCard(data, stale: _overview.unavailable),
            ],
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 4),
            SectionHeading(l10n.homeTools),
            if (widget.onNewEntry case final onNewEntry?)
              destination(
                OverviewKeys.newEntry,
                Icons.post_add,
                l10n.fullEntry,
                onNewEntry,
              ),
            if (widget.onDrafts case final onDrafts?)
              destination(
                OverviewKeys.drafts,
                Icons.edit_note,
                l10n.overviewDrafts,
                onDrafts,
              ),
            if (widget.onTransfer case final onTransfer?)
              destination(
                OverviewKeys.transfer,
                Icons.swap_horiz,
                l10n.overviewTransfer,
                onTransfer,
              ),
            if (widget.onUntracked case final onUntracked?)
              destination(
                OverviewKeys.untracked,
                Icons.link,
                l10n.overviewUntracked,
                onUntracked,
              ),
            if (widget.onFx case final onFx?)
              destination(
                OverviewKeys.fx,
                Icons.currency_exchange,
                l10n.overviewFx,
                onFx,
              ),
            if (widget.onObservation case final onObservation?)
              destination(
                OverviewKeys.observation,
                Icons.edit_calendar,
                l10n.overviewObservation,
                onObservation,
              ),
            if (widget.onSale case final onSale?)
              destination(
                OverviewKeys.sale,
                Icons.sell_outlined,
                l10n.overviewSale,
                onSale,
              ),
            if (widget.onReports case final onReports?)
              destination(
                OverviewKeys.reports,
                Icons.summarize_outlined,
                l10n.reportsEntryAction,
                onReports,
              ),
            if (widget.onReview case final onReview?)
              destination(
                OverviewKeys.review,
                Icons.fact_check_outlined,
                l10n.overviewReview,
                onReview,
              ),
            destination(
              OverviewKeys.groups,
              Icons.account_tree_outlined,
              l10n.portfolioGroupsAction,
              widget.onPortfolioGroups,
            ),
            if (widget.onSettings case final onSettings?)
              destination(
                OverviewKeys.settings,
                Icons.settings_outlined,
                l10n.overviewSettings,
                onSettings,
              ),
          ],
        );
      },
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.complete, required this.text});

  final bool complete;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(
        child: Icon(
          complete ? Icons.check_circle_outline : Icons.warning_amber_outlined,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(child: Text(text)),
    ],
  );
}

class _Amounts extends StatelessWidget {
  const _Amounts(this.amounts, {this.prominent = false, this.color});

  final Map<String, Money> amounts;
  final bool prominent;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final amount in amounts.values)
        Text(
          formatMoney(context, amount),
          style:
              (prominent
                      ? Theme.of(context).textTheme.displaySmall
                      : Theme.of(context).textTheme.headlineSmall)
                  ?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    letterSpacing: prominent ? -0.6 : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
        ),
    ],
  );
}

class _Issues extends StatelessWidget {
  const _Issues(this.issues, this.names);

  final List<ReviewIssue> issues;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = {for (final i in issues) issueText(l10n, i, names)};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final t in texts)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(child: Icon(Icons.circle, size: 8)),
                const SizedBox(width: 8),
                Expanded(child: Text(t)),
              ],
            ),
          ),
      ],
    );
  }
}

class _WealthCard extends StatelessWidget {
  const _WealthCard(
    this.data, {
    required this.stale,
    required this.onManageAccounts,
  });

  final OverviewData data;
  final VoidCallback onManageAccounts;

  /// The last read failed: the figures are kept but not confirmed.
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final view = data.view;
    final aggregate = view.aggregate;
    final names = data.subjectNames(l10n);
    final issues = [...aggregate.wealthIssues, ...view.ledgerIssues];
    final reporting = view.reportingWealth;
    final code = view.query.reportingCurrency.code;
    final foreign = aggregate.recordedWealth.keys.any((c) => c != code);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    return Material(
      key: OverviewKeys.wealth,
      color: colors.inverseSurface,
      borderRadius: BorderRadius.circular(16),
      child: IconTheme.merge(
        data: IconThemeData(color: colors.inversePrimary),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: colors.onInverseSurface),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.wealthHeading,
                          style: text.titleMedium?.copyWith(
                            color: colors.onInverseSurface,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const ExcludeSemantics(
                      child: Icon(Icons.account_balance_wallet_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (data.accounts.isEmpty)
                  Text(l10n.wealthNoAccounts)
                else if (aggregate.recordedWealth.isEmpty)
                  Text(l10n.noAmountKnown)
                else
                  _Amounts(
                    aggregate.recordedWealth,
                    prominent: true,
                    color: colors.onInverseSurface,
                  ),
                const SizedBox(height: 6),
                Text(
                  l10n.overviewAsOf(formatDate(context, view.query.asOf)),
                  style: text.bodySmall?.copyWith(color: colors.inversePrimary),
                ),
                if (data.accounts.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _Status(
                    complete: !stale && issues.isEmpty,
                    text: stale
                        ? l10n.overviewFiguresNotConfirmed
                        : issues.isEmpty
                        ? l10n.wealthComplete
                        : l10n.wealthIncomplete,
                  ),
                  _Issues(issues, names),
                ],
                if (foreign) ...[
                  const SizedBox(height: 8),
                  Text(switch (reporting) {
                    CompleteReportingTotal(:final total) => l10n.reportingTotal(
                      code,
                      formatMoney(context, total),
                      formatDate(context, view.query.asOf),
                    ),
                    IncompleteReportingTotal(:final missingCurrencies) =>
                      l10n.reportingIncomplete(
                        code,
                        formatDate(context, view.query.asOf),
                        missingCurrencies.join(', '),
                      ),
                    null => l10n.reportingOverflow,
                  }),
                ],
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: colors.onInverseSurface.withValues(alpha: .25),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: OverviewKeys.manageAccounts,
                    onPressed: onManageAccounts,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.inversePrimary,
                      padding: EdgeInsets.zero,
                    ),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text(l10n.manageAccountsAction),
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

class _SelectedCard extends StatelessWidget {
  const _SelectedCard(this.data, {required this.stale});

  final OverviewData data;

  /// The last read failed: the figures are kept but not confirmed.
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aggregate = data.view.aggregate;
    final names = data.subjectNames(l10n);
    final excluded = [
      for (final id in aggregate.excludedAccounts)
        data.accounts[id]?.name ?? '',
    ];
    return Card(
      key: OverviewKeys.selected,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.selectedHeading),
            Text(l10n.selectedLabel),
            const SizedBox(height: 8),
            Text(
              aggregate.selectionComplete
                  ? l10n.selectedSubtotalLabel
                  : l10n.selectedKnownSubtotalLabel,
            ),
            if (aggregate.selectedKnownSubtotal.isEmpty)
              Text(l10n.noAmountKnown)
            else
              _Amounts(aggregate.selectedKnownSubtotal),
            if (data.accounts.isNotEmpty) ...[
              const SizedBox(height: 8),
              _Status(
                complete: !stale && aggregate.selectionComplete,
                text: stale
                    ? l10n.overviewFiguresNotConfirmed
                    : aggregate.selectionComplete
                    ? l10n.selectedComplete
                    : l10n.selectedIncomplete,
              ),
              _Issues(aggregate.selectionIssues, names),
            ],
            if (excluded.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(l10n.excludedByChoice(excluded.join(', '))),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountsCard extends StatelessWidget {
  const _AccountsCard(this.data);

  final OverviewData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aggregate = data.view.aggregate;
    final theme = Theme.of(context);
    final accounts = data.accounts.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    if (accounts.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.accountsHeading),
            for (final (index, a) in accounts.indexed) ...[
              if (index > 0) const Divider(height: 1),
              MergeSemantics(
                key: OverviewKeys.account(a.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(a.name, style: theme.textTheme.titleSmall),
                      Text(
                        balanceText(
                          context,
                          data.view.balances[a.id] ??
                              const UnknownBalance(
                                UnknownBalanceReason.noOpeningValue,
                              ),
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        aggregate.alternativeAccounts.contains(a.id)
                            ? l10n.alternativeText
                            : aggregate.countedAccounts.contains(a.id)
                            ? l10n.countedText
                            : l10n.notCountedText,
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        selectionValueText(context, data.selectionOf(a.id)),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
