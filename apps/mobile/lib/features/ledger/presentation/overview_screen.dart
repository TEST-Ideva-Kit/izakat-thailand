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
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            // The date of the figures shown (the previous day's, marked
            // pending, right after midnight).
            Text(
              l10n.overviewAsOf(
                formatDate(
                  context,
                  data?.view.query.asOf ?? _overview.query.asOf,
                ),
              ),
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
              _WealthCard(data, stale: _overview.unavailable),
              _SelectedCard(data, stale: _overview.unavailable),
              _AccountsCard(data),
            ],
            const SizedBox(height: 12),
            if (widget.onNewEntry case final onNewEntry?) ...[
              FilledButton.icon(
                key: OverviewKeys.newEntry,
                onPressed: onNewEntry,
                icon: const Icon(Icons.add),
                label: Text(l10n.overviewNewEntry),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onHistory case final onHistory?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.history,
                onPressed: onHistory,
                icon: const Icon(Icons.history),
                label: Text(l10n.overviewHistory),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onDrafts case final onDrafts?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.drafts,
                onPressed: onDrafts,
                icon: const Icon(Icons.edit_note),
                label: Text(l10n.overviewDrafts),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onTransfer case final onTransfer?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.transfer,
                onPressed: onTransfer,
                icon: const Icon(Icons.swap_horiz),
                label: Text(l10n.overviewTransfer),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onUntracked case final onUntracked?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.untracked,
                onPressed: onUntracked,
                icon: const Icon(Icons.link),
                label: Text(l10n.overviewUntracked),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onFx case final onFx?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.fx,
                onPressed: onFx,
                icon: const Icon(Icons.currency_exchange),
                label: Text(l10n.overviewFx),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onObservation case final onObservation?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.observation,
                onPressed: onObservation,
                icon: const Icon(Icons.edit_calendar),
                label: Text(l10n.overviewObservation),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onSale case final onSale?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.sale,
                onPressed: onSale,
                icon: const Icon(Icons.sell_outlined),
                label: Text(l10n.overviewSale),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onInbox case final onInbox?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.inbox,
                onPressed: onInbox,
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(l10n.captureInboxTitle),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onReports case final onReports?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.reports,
                onPressed: onReports,
                icon: const Icon(Icons.summarize_outlined),
                label: Text(l10n.reportsEntryAction),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onReview case final onReview?) ...[
              OutlinedButton.icon(
                key: OverviewKeys.review,
                onPressed: onReview,
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(l10n.overviewReview),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.onZakatPlanning case final onZakatPlanning?) ...[
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  key: OverviewKeys.planning,
                  leading: const ExcludeSemantics(
                    child: Icon(Icons.calculate_outlined),
                  ),
                  title: Text(l10n.zakatPlanningEntryTitle),
                  subtitle: Text(l10n.zakatPlanningEntrySubtitle),
                  trailing: const ExcludeSemantics(
                    child: Icon(Icons.chevron_right),
                  ),
                  onTap: onZakatPlanning,
                ),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton.icon(
              key: OverviewKeys.manageAccounts,
              onPressed: widget.onManageAccounts,
              icon: const Icon(Icons.account_balance_wallet_outlined),
              label: Text(l10n.manageAccountsAction),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: OverviewKeys.groups,
              onPressed: widget.onPortfolioGroups,
              icon: const Icon(Icons.account_tree_outlined),
              label: Text(l10n.portfolioGroupsAction),
            ),
            if (widget.onSettings case final onSettings?) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: OverviewKeys.settings,
                onPressed: onSettings,
                icon: const Icon(Icons.settings_outlined),
                label: Text(l10n.overviewSettings),
              ),
            ],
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
  const _Amounts(this.amounts);

  final Map<String, Money> amounts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final amount in amounts.values)
        Text(
          formatMoney(context, amount),
          style: Theme.of(context).textTheme.headlineSmall,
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
  const _WealthCard(this.data, {required this.stale});

  final OverviewData data;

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
    return Card(
      key: OverviewKeys.wealth,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.wealthHeading),
            if (data.accounts.isEmpty)
              Text(l10n.wealthNoAccounts)
            else if (aggregate.recordedWealth.isEmpty)
              Text(l10n.noAmountKnown)
            else
              _Amounts(aggregate.recordedWealth),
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
          ],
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
    final accounts = data.accounts.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    if (accounts.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.accountsHeading),
            for (final a in accounts)
              MergeSemantics(
                key: OverviewKeys.account(a.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        a.name,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        balanceText(
                          context,
                          data.view.balances[a.id] ??
                              const UnknownBalance(
                                UnknownBalanceReason.noOpeningValue,
                              ),
                        ),
                      ),
                      Text(
                        aggregate.alternativeAccounts.contains(a.id)
                            ? l10n.alternativeText
                            : aggregate.countedAccounts.contains(a.id)
                            ? l10n.countedText
                            : l10n.notCountedText,
                      ),
                      Text(selectionValueText(context, data.selectionOf(a.id))),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
