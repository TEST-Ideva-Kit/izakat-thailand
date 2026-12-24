/// Filtered history in stable display order with revision-bound paging, and
/// the period's income, expenses, refunds and reversals shown separately
/// with labelled net totals. Opening values, transfers between the user's
/// accounts and valuation adjustments are not cash flow; a refund whose
/// classification is unknown is never counted as income.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/draft_repository.dart' show CategoryLabel;
import '../data/ledger_queries.dart';
import '../data/projection_runner.dart';
import '../domain/accounts.dart';
import '../domain/aggregation.dart';
import '../domain/entries.dart';
import '../domain/ledger_models.dart';
import 'entry_screen.dart' show entryTypeText;
import 'ledger_format.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class HistoryKeys {
  static const summary = ValueKey<String>('history-summary');
  static const loadMore = ValueKey<String>('history-load-more');
  static const changed = ValueKey<String>('history-changed');
  static const clear = ValueKey<String>('history-clear');
  static const showVoided = ValueKey<String>('history-show-voided');

  static ValueKey<String> entry(OperationId id) =>
      ValueKey<String>('history-entry-${id.value}');
  static ValueKey<String> offset(OperationId id) =>
      ValueKey<String>('history-offset-${id.value}');
  static ValueKey<String> details(OperationId id) =>
      ValueKey<String>('history-details-${id.value}');
  static ValueKey<String> accountFilter(AccountId id) =>
      ValueKey<String>('history-account-${id.value}');
  static ValueKey<String> typeFilter(EntryType t) =>
      ValueKey<String>('history-type-${t.name}');
  static ValueKey<String> categoryFilter(String id) =>
      ValueKey<String>('history-category-$id');
}

/// Types offered as filters, in a stable order.
const historyTypes = [
  EntryType.income,
  EntryType.expense,
  EntryType.refund,
  EntryType.reversal,
  EntryType.transfer,
  EntryType.opening,
  EntryType.valuation,
  EntryType.reconciliation,
  EntryType.ownershipAdjustment,
];

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({
    required this._service,
    required this._clock,
    this.pageSize = 50,
  }) : to = _clock.today(),
       from = CalendarDate(_clock.today().year, _clock.today().month, 1);

  final LedgerService _service;
  final Clock _clock;
  final int pageSize;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  CalendarDate from;
  CalendarDate to;
  final Set<AccountId> accountIds = {};
  final Set<EntryType> types = {};
  final Set<String> categoryIds = {};

  /// Voided records are listed (marked) for audit; they never count.
  bool includeVoided = false;

  bool loading = true;
  bool unavailable = false;

  /// The ledger changed while paging; the list was reloaded from the top.
  bool reloadedAfterChange = false;
  List<OperationRevision> entries = const [];
  HistoryCursor? _next;
  Map<AccountId, Account> accounts = const {};
  List<CategoryLabel> categories = const [];
  CashFlowSummary? summary;
  bool summaryUnavailable = false;

  /// A newer commit is being replayed; the summary shown is older.
  bool summaryPending = false;

  /// "To" is earlier than "from"; nothing is queried until fixed.
  bool rangeInvalid = false;
  bool _namesLoaded = false;
  StreamSubscription<OverviewState>? _summary;
  int _query = 0;
  bool _disposed = false;

  bool get hasMore => _next != null;

  HistoryFilter get filter => HistoryFilter(
    from: from,
    to: to,
    accountIds: accountIds,
    types: types,
    categoryIds: categoryIds,
    includeVoided: includeVoided,
  );

  Future<void> load() async {
    _watchSummary();
    await refresh();
  }

  /// Account and category names; entries are not shown without them.
  Future<bool> _loadNames() async {
    if (_namesLoaded) return true;
    try {
      final view = await _service.readLedgerView(asOf: today);
      accounts = {for (final a in view.accounts) a.account.id: a.account};
      categories = await _service.listCategories();
      _namesLoaded = true;
    } on LedgerStoreUnavailable {
      _namesLoaded = false;
    }
    return _namesLoaded;
  }

  /// Reloads the first page for the current filter.
  Future<void> refresh() async {
    if (rangeInvalid) return;
    final query = ++_query;
    loading = true;
    _notify();
    if (!await _loadNames()) {
      if (query != _query) return;
      entries = const [];
      _next = null;
      unavailable = true;
      loading = false;
      _notify();
      return;
    }
    _notify();
    final result = await _service.queryHistory(filter, pageSize: pageSize);
    if (query != _query) return;
    _apply(result, append: false);
  }

  Future<void> loadMore() async {
    final cursor = _next;
    if (cursor == null || loading) return;
    final query = ++_query;
    loading = true;
    _notify();
    final result = await _service.queryHistory(
      filter,
      cursor: cursor,
      pageSize: pageSize,
    );
    if (query != _query) return;
    if (result is HistoryRevisionChanged) {
      // Pages of different revisions are never mixed.
      reloadedAfterChange = true;
      await refresh();
      return;
    }
    _apply(result, append: true);
  }

  void _apply(HistoryResult result, {required bool append}) {
    switch (result) {
      case HistoryPage(entries: final page, :final next):
        entries = append ? [...entries, ...page] : page;
        _next = next;
        unavailable = false;
      case HistoryRevisionChanged():
        _next = null;
      case HistoryUnavailable():
        entries = const [];
        _next = null;
        unavailable = true;
    }
    loading = false;
    _notify();
  }

  void setDates({CalendarDate? from, CalendarDate? to}) {
    if (from != null) this.from = from;
    if (to != null) this.to = to;
    rangeInvalid = this.from.isAfter(this.to);
    reloadedAfterChange = false;
    if (rangeInvalid) {
      _notify();
      return;
    }
    _watchSummary();
    unawaited(refresh());
  }

  void toggle<T>(Set<T> set, T value) {
    if (!set.remove(value)) set.add(value);
    reloadedAfterChange = false;
    unawaited(refresh());
  }

  void setIncludeVoided(bool value) {
    includeVoided = value;
    reloadedAfterChange = false;
    unawaited(refresh());
  }

  void clearFilters() {
    accountIds.clear();
    types.clear();
    categoryIds.clear();
    reloadedAfterChange = false;
    unawaited(refresh());
  }

  void _watchSummary() {
    unawaited(_summary?.cancel());
    summary = null;
    summaryUnavailable = false;
    _summary = _service
        .watchOverview(
          OverviewQuery(
            asOf: to,
            reportingCurrency: CurrencyRegistry.bundled.lookup('THB')!,
            cashFlowFrom: from,
          ),
        )
        .listen(
          (state) {
            summary = state.view.cashFlow;
            summaryPending = state.pending;
            _notify();
          },
          onError: (Object _) {
            summaryUnavailable = true;
            _notify();
          },
        );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_summary?.cancel());
    super.dispose();
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.onOffset,
    this.onDetails,
    this.pageSize = 50,
  });

  final LedgerService service;
  final Clock clock;
  final int pageSize;

  /// Opens the refund/reversal editor for an entry; completes on close.
  final Future<void> Function(OperationId original) onOffset;

  /// Opens a record's details (versions, correct, void); completes on
  /// close.
  final Future<void> Function(OperationId id)? onDetails;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final HistoryViewModel _vm = HistoryViewModel(
    service: widget.service,
    clock: widget.clock,
    pageSize: widget.pageSize,
  )..load();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: _body(context, l10n),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // An invalid range shows neither figures nor entries.
        if (!vm.rangeInvalid) _Summary(vm),
        const SizedBox(height: 16),
        SectionHeading(l10n.historyFiltersHeading),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => vm.setDates(
              from: CalendarDate(vm.today.year, vm.today.month, 1),
              to: vm.today,
            ),
            child: Text(
              Localizations.localeOf(context).languageCode == 'th'
                  ? 'เดือนนี้'
                  : 'This month',
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => vm.setDates(from: vm.today, to: vm.today),
            child: Text(MaterialLocalizations.of(context).currentDateLabel),
          ),
        ),
        DateChoiceTile(
          label: l10n.historyFromLabel,
          date: vm.from,
          today: vm.today,
          onChanged: (d) => vm.setDates(from: d),
        ),
        DateChoiceTile(
          label: l10n.historyToLabel,
          date: vm.to,
          today: vm.today,
          onChanged: (d) => vm.setDates(to: d),
        ),
        if (vm.rangeInvalid) ErrorLine(l10n.historyRangeInvalid),
        Text(l10n.historyAccountsLabel),
        Wrap(
          spacing: 8,
          children: [
            for (final a
                in vm.accounts.values.toList()
                  ..sort((x, y) => x.name.compareTo(y.name)))
              FilterChip(
                key: HistoryKeys.accountFilter(a.id),
                label: Text(a.name),
                selected: vm.accountIds.contains(a.id),
                onSelected: (_) => vm.toggle(vm.accountIds, a.id),
              ),
          ],
        ),
        Text(l10n.historyTypesLabel),
        Wrap(
          spacing: 8,
          children: [
            for (final t in historyTypes)
              FilterChip(
                key: HistoryKeys.typeFilter(t),
                label: Text(entryTypeText(l10n, t)),
                selected: vm.types.contains(t),
                onSelected: (_) => vm.toggle(vm.types, t),
              ),
          ],
        ),
        if (vm.categories.isNotEmpty) ...[
          Text(l10n.historyCategoriesLabel),
          Wrap(
            spacing: 8,
            children: [
              for (final c in vm.categories)
                FilterChip(
                  key: HistoryKeys.categoryFilter(c.id),
                  label: Text(c.name),
                  selected: vm.categoryIds.contains(c.id),
                  onSelected: (_) => vm.toggle(vm.categoryIds, c.id),
                ),
            ],
          ),
        ],
        SwitchListTile(
          key: HistoryKeys.showVoided,
          contentPadding: EdgeInsets.zero,
          value: vm.includeVoided,
          onChanged: vm.setIncludeVoided,
          title: Text(l10n.historyShowVoided),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: HistoryKeys.clear,
            onPressed: vm.clearFilters,
            child: Text(l10n.historyClearFilters),
          ),
        ),
        const SizedBox(height: 8),
        SectionHeading(l10n.historyEntriesHeading),
        if (vm.reloadedAfterChange)
          Semantics(
            key: HistoryKeys.changed,
            liveRegion: true,
            child: Text(l10n.historyReloaded),
          ),
        if (vm.unavailable) ErrorLine(l10n.storageReadFailed),
        if (!vm.unavailable && !vm.loading && vm.entries.isEmpty)
          Text(l10n.historyEmpty),
        if (!vm.rangeInvalid)
          for (final e in vm.entries)
            _EntryRow(vm, e, widget.onOffset, widget.onDetails),
        if (vm.loading)
          Center(
            child: CircularProgressIndicator(semanticsLabel: l10n.loading),
          ),
        if (vm.hasMore && !vm.loading)
          OutlinedButton(
            key: HistoryKeys.loadMore,
            onPressed: vm.loadMore,
            child: Text(l10n.historyLoadMore),
          ),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow(this.vm, this.entry, this.onOffset, this.onDetails);

  final HistoryViewModel vm;
  final OperationRevision entry;
  final Future<void> Function(OperationId original) onOffset;
  final Future<void> Function(OperationId id)? onDetails;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String name(AccountId id) => vm.accounts[id]?.name ?? '';
    final category = [
      for (final c in vm.categories)
        if (c.id == entry.categoryId) c.name,
    ].firstOrNull;
    final offsettable = entry.isActive && offsettableMovement(entry) != null;
    return Card(
      key: HistoryKeys.entry(entry.operationId),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.historyEntryTitle(
                      entryTypeText(l10n, entry.type),
                      formatDate(context, entry.effectiveDate.date),
                    ),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  for (final m in entry.movements)
                    Text(
                      l10n.historyMovement(
                        name(m.accountId),
                        formatMoney(context, m.amount),
                      ),
                    ),
                  if (!entry.isActive) Text(l10n.historyVoided),
                  if (entry.linkedOperationId != null) Text(l10n.historyLinked),
                  if (category != null) Text(l10n.historyCategory(category)),
                  if (entry.note case final n? when n.isNotEmpty) Text(n),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                if (onDetails case final open?)
                  TextButton(
                    key: HistoryKeys.details(entry.operationId),
                    onPressed: () async {
                      await open(entry.operationId);
                      await vm.refresh();
                    },
                    child: Text(l10n.historyDetailsAction),
                  ),
                if (offsettable)
                  TextButton(
                    key: HistoryKeys.offset(entry.operationId),
                    onPressed: () async {
                      await onOffset(entry.operationId);
                      await vm.refresh();
                    },
                    child: Text(
                      entry.type == EntryType.expense
                          ? l10n.refundOrReverseAction
                          : l10n.reverseAction,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.vm);

  final HistoryViewModel vm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = vm.summary;
    final rows = <(String, Map<String, Money>)>[
      if (s != null) ...[
        (l10n.cashFlowIncome, s.income),
        (l10n.cashFlowIncomeReversals, s.incomeReversals),
        (l10n.cashFlowNetIncome, s.netIncome),
        (l10n.cashFlowExpense, s.expense),
        (l10n.cashFlowRefunds, s.refunds),
        (l10n.cashFlowExpenseReversals, s.expenseReversals),
        (l10n.cashFlowNetExpense, s.netExpense),
      ],
    ];
    final currencies = {for (final (_, m) in rows) ...m.keys}.toList()..sort();
    return Card(
      key: HistoryKeys.summary,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.cashFlowHeading),
            Text(
              l10n.cashFlowScope(
                formatDate(context, vm.from),
                formatDate(context, vm.to),
              ),
            ),
            Text(l10n.cashFlowExcludes),
            if (vm.summaryPending) Text(l10n.overviewUpdating),
            const SizedBox(height: 8),
            if (vm.summaryUnavailable)
              ErrorLine(l10n.storageReadFailed)
            else if (s == null)
              Center(
                child: CircularProgressIndicator(semanticsLabel: l10n.loading),
              )
            else if (currencies.isEmpty)
              Text(l10n.cashFlowNone)
            else
              for (final code in currencies)
                for (final (label, amounts) in rows)
                  if (amounts[code] case final amount?)
                    Text(
                      l10n.cashFlowLine(label, formatMoney(context, amount)),
                    ),
            if (s != null && !s.complete) ...[
              const SizedBox(height: 8),
              ErrorLine(l10n.cashFlowPending),
              for (final i in s.issues)
                Text(
                  issueText(l10n, i, {
                    for (final a in vm.accounts.values) a.id.value: a.name,
                  }),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
