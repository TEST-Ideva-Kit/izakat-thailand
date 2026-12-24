/// The Zakat planning section's home (004 T016, FR-001, FR-007, FR-008,
/// FR-011): the current provisional status in the PRD's three indicators,
/// the "Anniversary reached—review values" tasks, the reasons with what
/// would help, and the planning screens. With the availability guard
/// disabled it shows only the explanation; when planning is unavailable it
/// shows a non-financial code and the ledger keeps working.
library;

import 'package:flutter/material.dart';

import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../application/planning_service.dart';
import 'planning_scaffold.dart';
import 'planning_text.dart';
import 'planning_view_models.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class PlanningHomeKeys {
  static const timeline = ValueKey<String>('planning-home-timeline');
  static const prices = ValueKey<String>('planning-home-prices');
  static const scope = ValueKey<String>('planning-home-scope');
  static const startDate = ValueKey<String>('planning-home-start-date');
  static const estimates = ValueKey<String>('planning-home-estimates');
  static const payments = ValueKey<String>('planning-home-payments');
  static const disabled = ValueKey<String>('planning-home-disabled');

  static ValueKey<String> task(CalendarDate date) =>
      ValueKey<String>('planning-task-${date.toIso()}');
}

class PlanningHomeScreen extends StatefulWidget {
  const PlanningHomeScreen({
    super.key,
    required this.planning,
    this.onTimeline,
    this.onPrices,
    this.onScope,
    this.onStartDate,
    this.onEstimates,
    this.onPayments,
    this.onReview,
  });

  final ZakatPlanningService planning;
  final VoidCallback? onTimeline;
  final VoidCallback? onPrices;
  final VoidCallback? onScope;
  final VoidCallback? onStartDate;
  final VoidCallback? onEstimates;
  final VoidCallback? onPayments;

  /// Opens the review of a reached anniversary.
  final ValueChanged<CalendarDate>? onReview;

  @override
  State<PlanningHomeScreen> createState() => _PlanningHomeScreenState();
}

class _PlanningHomeScreenState extends State<PlanningHomeScreen> {
  late final PlanningEvaluationViewModel _vm = PlanningEvaluationViewModel(
    widget.planning,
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
      title: l10n.zakatPlanningTitle,
      policyId: widget.planning.policy.id,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _vm.disabled
            ? Text(
                l10n.zakatPlanningDisabledExplanation,
                key: PlanningHomeKeys.disabled,
              )
            : _body(context, l10n),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final view = _vm.view;
    final code = _vm.unavailable;
    final colors = Theme.of(context).colorScheme;
    Widget link(Key key, IconData icon, String label, VoidCallback? onTap) =>
        ListTile(
          key: key,
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: Icon(icon, color: onTap == null ? null : colors.primary),
          title: Text(label),
          trailing: const ExcludeSemantics(child: Icon(Icons.chevron_right)),
          enabled: onTap != null,
          onTap: onTap,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.zakatPlanningHomeIntro),
        const SizedBox(height: 12),
        if (code != null)
          ErrorLine(unavailableText(l10n, code), key: PlanningKeys.unavailable)
        else if (view == null)
          Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading))
        else ...[
          if (_vm.updating) const PlanningUpdatingLine(),
          Card(
            color: colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.zakatPlanningAsOf(formatDate(context, view.asOf)),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  PlanningIndicators(
                    displayStatus: view.displayStatus,
                    evidence: view.evidence,
                  ),
                ],
              ),
            ),
          ),
          if (view.tasks.isNotEmpty) ...[
            const SizedBox(height: 12),
            SectionHeading(l10n.zakatPlanningTasksHeading),
            for (final task in view.tasks)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton.icon(
                  key: PlanningHomeKeys.task(task.anniversary.gregorian),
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
              ),
          ],
          const SizedBox(height: 12),
          PlanningReasons(reasons: view.reasons, issues: view.inputIssues),
        ],
        const SizedBox(height: 16),
        const Divider(),
        link(
          PlanningHomeKeys.timeline,
          Icons.timeline,
          l10n.zakatPlanningTimelineTitle,
          widget.onTimeline,
        ),
        link(
          PlanningHomeKeys.prices,
          Icons.price_change_outlined,
          l10n.zakatPlanningPricesTitle,
          widget.onPrices,
        ),
        link(
          PlanningHomeKeys.scope,
          Icons.rule,
          l10n.zakatPlanningScopeTitle,
          widget.onScope,
        ),
        link(
          PlanningHomeKeys.startDate,
          Icons.flag_outlined,
          l10n.zakatPlanningStartDateTitle,
          widget.onStartDate,
        ),
        link(
          PlanningHomeKeys.estimates,
          Icons.bookmark_outline,
          l10n.zakatPlanningEstimatesTitle,
          widget.onEstimates,
        ),
        link(
          PlanningHomeKeys.payments,
          Icons.volunteer_activism_outlined,
          l10n.zakatPlanningPaymentsTitle,
          widget.onPayments,
        ),
      ],
    );
  }
}
