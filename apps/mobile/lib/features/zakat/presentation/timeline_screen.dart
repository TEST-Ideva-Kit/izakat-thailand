/// Timeline and nisab comparisons (004 T017, stories 1 and 2; FR-006,
/// FR-007, FR-008, FR-011, FR-025).
///
/// Each evaluation point shows the selected base or a labelled known
/// subtotal, the threshold, the gold price date and age, the comparison
/// and the note that unobserved price movements were not assessed. Starts,
/// interruptions and anniversaries are shown in Gregorian and Hijri with
/// the convention ID; projected anniversaries are labelled provisional.
/// While a newer evaluation runs, the previous one stays visible and is
/// marked as updating; it is never mixed with the new one. Excluded,
/// undecided and stale accounts are listed next to the results.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ledger_service.dart';
import '../../ledger/domain/selections.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../application/planning_models.dart';
import '../application/planning_service.dart';
import '../domain/policy_result.dart';
import 'planning_scaffold.dart';
import 'planning_text.dart';
import 'planning_view_models.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class TimelineKeys {
  static const accounts = ValueKey<String>('timeline-accounts');

  static ValueKey<String> point(CalendarDate date) =>
      ValueKey<String>('timeline-point-${date.toIso()}');

  static ValueKey<String> event(PlanningEventKind kind, CalendarDate date) =>
      ValueKey<String>('timeline-event-${kind.name}-${date.toIso()}');

  static ValueKey<String> task(CalendarDate date) =>
      ValueKey<String>('timeline-task-${date.toIso()}');

  static ValueKey<String> fx(CalendarDate date) =>
      ValueKey<String>('timeline-fx-${date.toIso()}');
}

/// An account that is not counted in full, and why.
enum NotCountedReason { excluded, undecided, stale }

class TimelineViewModel extends ChangeNotifier {
  TimelineViewModel({required this._planning, required this._ledger}) {
    evaluation = PlanningEvaluationViewModel(_planning, onReady: _refresh)
      ..addListener(notifyListeners);
  }

  final ZakatPlanningService _planning;
  final LedgerService _ledger;
  late final PlanningEvaluationViewModel evaluation;
  bool _disposed = false;

  /// Accounts not counted in full, by name (private text, on device).
  List<(String, NotCountedReason)> notCounted = const [];
  List<SnapshotListItem> saved = const [];

  void start() => evaluation.start();

  Future<void> _refresh() async {
    final asOf = evaluation.view?.asOf;
    if (asOf == null) return;
    try {
      final view = await _ledger.readLedgerView(asOf: asOf);
      notCounted = [
        for (final a in view.accounts)
          if (_reasonOf(a) case final reason?) (a.account.name, reason),
      ];
    } on LedgerStoreUnavailable {
      notCounted = const [];
    }
    if (await _planning.listSnapshots() case PlanningAvailable(:final value)) {
      saved = value;
    }
    if (!_disposed) notifyListeners();
  }

  static NotCountedReason? _reasonOf(AccountView a) =>
      switch (a.selectionValue) {
        ExcludedByUser() => NotCountedReason.excluded,
        UndecidedSelection() || NoSelection() => NotCountedReason.undecided,
        StaleSpecified() => NotCountedReason.stale,
        _ => null,
      };

  @override
  void dispose() {
    _disposed = true;
    evaluation.dispose();
    super.dispose();
  }
}

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({
    super.key,
    required this.planning,
    required this.service,
    this.onReview,
    this.onFx,
  });

  final ZakatPlanningService planning;
  final LedgerService service;

  /// Opens the review of a reached anniversary.
  final ValueChanged<CalendarDate>? onReview;

  /// Opens the 002 FX entry flow.
  final VoidCallback? onFx;

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  late final TimelineViewModel _vm = TimelineViewModel(
    planning: widget.planning,
    ledger: widget.service,
  )..start();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlanningScaffold(
      title: l10n.zakatPlanningTimelineTitle,
      policyId: widget.planning.policy.id,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _body(context, l10n),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final evaluation = _vm.evaluation;
    final code = evaluation.unavailable;
    final view = evaluation.view;
    if (code != null && view == null) {
      return ErrorLine(
        unavailableText(l10n, code),
        key: PlanningKeys.unavailable,
      );
    }
    if (view == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (code != null)
          ErrorLine(unavailableText(l10n, code), key: PlanningKeys.unavailable),
        if (evaluation.updating) const PlanningUpdatingLine(),
        Text(l10n.zakatPlanningAsOf(formatDate(context, view.asOf))),
        PlanningIndicators(
          displayStatus: view.displayStatus,
          evidence: view.evidence,
        ),
        for (final task in view.tasks) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            key: TimelineKeys.task(task.anniversary.gregorian),
            onPressed: widget.onReview == null
                ? null
                : () => widget.onReview!(task.anniversary.gregorian),
            icon: const Icon(Icons.event_available),
            label: Text(
              [
                l10n.zakatPlanningTaskAnniversaryReached,
                planningDateText(context, task.anniversary),
              ].join('\n'),
            ),
          ),
        ],
        const SizedBox(height: 8),
        PlanningReasons(reasons: view.reasons, issues: view.inputIssues),
        const SizedBox(height: 12),
        SectionHeading(l10n.zakatPlanningEventsHeading),
        if (view.events.isEmpty) Text(l10n.zakatPlanningNoEvents),
        for (final e in view.events) _event(context, l10n, e),
        const SizedBox(height: 12),
        SectionHeading(l10n.zakatPlanningAccountsHeading),
        _accounts(l10n),
        if (_vm.saved.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionHeading(l10n.zakatPlanningEstimatesTitle),
          for (final s in _vm.saved) _saved(context, l10n, s),
        ],
        const SizedBox(height: 12),
        SectionHeading(l10n.zakatPlanningPointsHeading),
        if (view.points.isEmpty) Text(l10n.zakatPlanningNoPoints),
        for (final p in view.points) _point(context, l10n, p),
      ],
    );
  }

  Widget _event(BuildContext context, AppLocalizations l10n, PlanningEvent e) =>
      Card(
        key: TimelineKeys.event(e.kind, e.date.gregorian),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PlanningStatusLine(
                icon: eventKindIcon(e.kind),
                text: eventKindText(l10n, e.kind),
              ),
              PlanningDateView(e.date),
              if (e.evidence != null)
                Text(
                  l10n.zakatPlanningEvidenceIndicator(
                    evidenceText(l10n, e.evidence),
                  ),
                ),
              for (final r in e.reasons) Text(reviewReasonText(l10n, r)),
            ],
          ),
        ),
      );

  Widget _accounts(AppLocalizations l10n) {
    if (_vm.notCounted.isEmpty) {
      return Text(l10n.zakatPlanningAccountsAllCounted);
    }
    return Column(
      key: TimelineKeys.accounts,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (name, reason) in _vm.notCounted)
          PlanningStatusLine(
            icon: switch (reason) {
              NotCountedReason.excluded => Icons.remove_circle_outline,
              NotCountedReason.undecided => Icons.help_outline,
              NotCountedReason.stale => Icons.update,
            },
            text: switch (reason) {
              NotCountedReason.excluded => l10n.zakatPlanningAccountExcluded(
                name,
              ),
              NotCountedReason.undecided => l10n.zakatPlanningAccountUndecided(
                name,
              ),
              NotCountedReason.stale => l10n.zakatPlanningAccountStale(name),
            },
          ),
      ],
    );
  }

  Widget _saved(
    BuildContext context,
    AppLocalizations l10n,
    SnapshotListItem s,
  ) {
    final snapshot = s.stored.snapshot;
    final zakat = snapshot.zakatMinor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.zakatPlanningSavedOn(
            planningDateText(context, snapshot.anniversary),
            zakat == null
                ? amountKindText(l10n, snapshot.amountKind)
                : l10n.zakatPlanningEstimateAmount(
                    amountKindText(l10n, snapshot.amountKind),
                    formatMoney(
                      context,
                      Money(snapshot.currency, minorUnits: zakat),
                    ),
                  ),
          ),
        ),
        Text(l10n.zakatPlanningPolicyLine(snapshot.policyId)),
      ],
    );
  }

  Widget _point(
    BuildContext context,
    AppLocalizations l10n,
    TimelinePointView p,
  ) {
    final benchmarkDate = p.benchmarkDate;
    return Card(
      key: TimelineKeys.point(p.date.gregorian),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PlanningDateView(p.date),
            Text(amountViewText(context, p.base)),
            Text(
              p.threshold == null
                  ? l10n.zakatPlanningThresholdMissing
                  : l10n.zakatPlanningThreshold(
                      formatMoney(context, p.threshold!),
                    ),
            ),
            if (benchmarkDate != null)
              Text(
                l10n.zakatPlanningBenchmarkUsed(
                  formatDate(context, benchmarkDate),
                  '${p.benchmarkAgeDays ?? 0}',
                ),
              ),
            PlanningStatusLine(
              icon: switch (p.classification) {
                Classification.meets => Icons.check_circle_outline,
                Classification.below => Icons.trending_down,
                Classification.unknown ||
                Classification.ambiguous => Icons.help_outline,
              },
              text: l10n.zakatPlanningClassification(
                classificationText(l10n, p.classification),
              ),
            ),
            Text(
              l10n.zakatPlanningUnobservedPrices,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            for (final r in p.reasons)
              PlanningReasonTile(
                text: reviewReasonText(l10n, r),
                help: reviewReasonHelp(l10n, r),
              ),
            if (p.reasons.contains(ReviewReason.missingFxRate) &&
                widget.onFx != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: TimelineKeys.fx(p.date.gregorian),
                  onPressed: widget.onFx,
                  icon: const Icon(Icons.currency_exchange),
                  label: Text(l10n.zakatPlanningEnterFxAction),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
