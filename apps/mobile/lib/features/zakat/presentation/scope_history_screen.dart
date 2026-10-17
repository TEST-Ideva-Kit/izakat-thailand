/// Scope history (004 T018, story 1; FR-003, FR-005).
///
/// Every account's dated selection revisions (mode, specified amount,
/// effective date, rationale) and the freshness of a specified amount.
/// Planning keeps no second selection store: "Change selection" opens the
/// 002 selection editor, and a new choice never rewrites earlier dates.
library;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ledger_service.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../application/anniversary_review.dart' show SelectionFreshness;
import '../application/planning_service.dart';
import 'planning_scaffold.dart';
import 'planning_text.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class ScopeHistoryKeys {
  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('scope-account-${id.value}');

  static ValueKey<String> edit(AccountId id) =>
      ValueKey<String>('scope-edit-${id.value}');
}

/// One account and its dated scope history.
final class ScopeAccount {
  const ScopeAccount(this.name, this.history);

  /// Private text, shown on device only.
  final String name;
  final ScopeHistoryView history;
}

class ScopeHistoryViewModel extends ChangeNotifier {
  ScopeHistoryViewModel({
    required this._planning,
    required this._ledger,
    required this._clock,
  });

  final ZakatPlanningService _planning;
  final LedgerService _ledger;
  final Clock _clock;
  bool _disposed = false;

  bool loading = true;
  PlanningUnavailableCode? unavailable;
  List<ScopeAccount> accounts = const [];

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      final view = await _ledger.readLedgerView(asOf: _clock.today());
      final loaded = <ScopeAccount>[];
      for (final a in view.accounts) {
        switch (await _planning.readScopeHistory(a.account.id)) {
          case PlanningAvailable(:final value):
            loaded.add(ScopeAccount(a.account.name, value));
          case PlanningUnavailable(:final code):
            unavailable = code;
        }
      }
      accounts = loaded..sort((a, b) => a.name.compareTo(b.name));
      if (loaded.length == view.accounts.length) unavailable = null;
    } on LedgerStoreUnavailable {
      unavailable = PlanningUnavailableCode.storageUnavailable;
    } finally {
      loading = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class ScopeHistoryScreen extends StatefulWidget {
  const ScopeHistoryScreen({
    super.key,
    required this.planning,
    required this.service,
    required this.clock,
    this.onEditSelection,
  });

  final ZakatPlanningService planning;
  final LedgerService service;
  final Clock clock;

  /// Opens the 002 selection editor for the account; the history reloads
  /// when it returns.
  final Future<void> Function(AccountId id)? onEditSelection;

  @override
  State<ScopeHistoryScreen> createState() => _ScopeHistoryScreenState();
}

class _ScopeHistoryScreenState extends State<ScopeHistoryScreen> {
  late final ScopeHistoryViewModel _vm = ScopeHistoryViewModel(
    planning: widget.planning,
    ledger: widget.service,
    clock: widget.clock,
  )..load();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlanningScaffold(
      title: l10n.zakatPlanningScopeTitle,
      policyId: widget.planning.policy.id,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          final code = _vm.unavailable;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.zakatPlanningScopeIntro),
              const SizedBox(height: 12),
              if (code != null)
                ErrorLine(
                  unavailableText(l10n, code),
                  key: PlanningKeys.unavailable,
                )
              else if (_vm.loading && _vm.accounts.isEmpty)
                Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: l10n.loading,
                  ),
                )
              else if (_vm.accounts.isEmpty)
                Text(l10n.zakatPlanningNoAccounts)
              else
                for (final a in _vm.accounts) _account(context, l10n, a),
            ],
          );
        },
      ),
    );
  }

  Widget _account(BuildContext context, AppLocalizations l10n, ScopeAccount a) {
    final history = a.history;
    final edit = widget.onEditSelection;
    return Card(
      key: ScopeHistoryKeys.account(history.accountId),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(a.name),
            if (history.revisions.isEmpty) Text(l10n.zakatPlanningScopeNone),
            for (final r in history.revisions)
              MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.mode == SelectionMode.specified &&
                                r.specifiedAmount != null
                            ? l10n.zakatPlanningScopeSpecified(
                                formatDate(context, r.effectiveDate.date),
                                formatMoney(context, r.specifiedAmount!),
                              )
                            : l10n.zakatPlanningScopeLine(
                                formatDate(context, r.effectiveDate.date),
                                selectionModeText(l10n, r.mode),
                              ),
                      ),
                      if (r.rationale case final why? when why.isNotEmpty)
                        Text(l10n.zakatPlanningScopeRationale(why)),
                      if (r.id == history.governing?.id)
                        PlanningStatusLine(
                          icon: Icons.check_circle_outline,
                          text: l10n.zakatPlanningScopeCurrent,
                        ),
                    ],
                  ),
                ),
              ),
            switch (history.freshness) {
              SelectionFreshness.stale => PlanningStatusLine(
                icon: Icons.update,
                text: l10n.zakatPlanningFreshnessStale,
              ),
              SelectionFreshness.fresh => PlanningStatusLine(
                icon: Icons.check,
                text: l10n.zakatPlanningFreshnessFresh,
              ),
              SelectionFreshness.none => const SizedBox.shrink(),
            },
            if (edit != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  key: ScopeHistoryKeys.edit(history.accountId),
                  onPressed: () async {
                    await edit(history.accountId);
                    if (mounted) await _vm.load();
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.zakatPlanningEditSelectionAction),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
