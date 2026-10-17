/// Saved estimates (004 T020, story 4; FR-014 to FR-016, FR-018).
///
/// Every saved estimate stays visible exactly as saved, whatever was
/// recorded later. When re-evaluating its anniversary on current inputs
/// differs, "A revised estimate is available" lists the causes; saving the
/// revision links it to the original and both stay visible. Withdrawing
/// needs a reason and keeps the estimate visible. Allocated payments and
/// the remaining amount are shown only as provisional figures after the
/// user's own allocations. A snapshot whose policy this build does not
/// know is shown read-only and never re-evaluated.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../application/planning_commands.dart';
import '../application/planning_models.dart';
import '../application/planning_service.dart';
import '../application/snapshots.dart';
import 'planning_scaffold.dart';
import 'planning_text.dart';
import 'planning_view_models.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class SnapshotsKeys {
  static ValueKey<String> item(String id) => ValueKey<String>('estimate-$id');

  static ValueKey<String> revised(String id) =>
      ValueKey<String>('estimate-revised-$id');

  static ValueKey<String> saveRevision(String id) =>
      ValueKey<String>('estimate-save-revision-$id');

  static ValueKey<String> withdraw(String id) =>
      ValueKey<String>('estimate-withdraw-$id');
}

class SnapshotsViewModel extends ChangeNotifier {
  SnapshotsViewModel(this._planning)
    : _ids = PlanningCommandIds(_planning.newId);

  final ZakatPlanningService _planning;
  final PlanningCommandIds _ids;
  bool _disposed = false;

  bool loading = true;
  bool busy = false;
  PlanningUnavailableCode? unavailable;
  PlanningFeedback feedback = const PlanningFeedback();
  List<SnapshotListItem> items = const [];
  int? _revision;

  SnapshotListItem? byId(String id) {
    for (final i in items) {
      if (i.stored.id == id) return i;
    }
    return null;
  }

  Future<void> load() async {
    loading = true;
    _notify();
    final list = await _planning.listSnapshots();
    final revision = await _planning.currentPlanningRevision();
    switch ((list, revision)) {
      case (PlanningAvailable(:final value), PlanningAvailable(value: final r)):
        items = value;
        _revision = r;
        unavailable = null;
      case (PlanningUnavailable(:final code), _):
      case (_, PlanningUnavailable(:final code)):
        unavailable = code;
    }
    loading = false;
    _notify();
  }

  /// Saves the revised estimate, linked to the original.
  Future<bool> saveRevision(RevisedEstimate notice) {
    final preview = notice.preview;
    return _submit(
      'revision-${preview.supersedesId}',
      SaveSnapshotPayload(preview),
      preview.planningRevision,
      ledgerRevision: preview.ledgerRevision,
    );
  }

  Future<bool> withdraw(String snapshotId, String reason) {
    final revision = _revision;
    if (revision == null) return Future.value(false);
    return _submit(
      'withdraw-$snapshotId',
      WithdrawSnapshotPayload(
        annotationId: _planning.newId(),
        snapshotId: snapshotId,
        reason: reason,
      ),
      revision,
    );
  }

  Future<bool> _submit(
    String step,
    PlanningPayload payload,
    int revision, {
    LedgerRevision? ledgerRevision,
  }) async {
    if (busy) return false;
    busy = true;
    feedback = const PlanningFeedback();
    _notify();
    try {
      final result = await _planning.submit(
        PlanningCommand(
          id: _ids.forPayload(step, payload),
          expectedPlanningRevision: revision,
          expectedLedgerRevision: ledgerRevision,
          payload: payload,
        ),
      );
      feedback = PlanningFeedback.fromResult(result);
      if (result is PlanningCommitted || result is PlanningAlreadyCommitted) {
        _ids.clear(step);
        await load();
        return true;
      }
      if (feedback.isStale) await load();
      return false;
    } finally {
      busy = false;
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

class SnapshotsScreen extends StatefulWidget {
  const SnapshotsScreen({super.key, required this.planning});

  final ZakatPlanningService planning;

  @override
  State<SnapshotsScreen> createState() => _SnapshotsScreenState();
}

class _SnapshotsScreenState extends State<SnapshotsScreen> {
  late final SnapshotsViewModel _vm = SnapshotsViewModel(widget.planning)
    ..load();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _withdraw(String id) async {
    final l10n = AppLocalizations.of(context);
    final reason = await askReason(
      context,
      title: l10n.zakatPlanningWithdrawEstimateTitle,
      body: l10n.zakatPlanningWithdrawEstimateBody,
      action: l10n.zakatPlanningWithdrawEstimateAction,
    );
    if (reason == null || !mounted) return;
    await whenSubmissionAllowed(context, () => _vm.withdraw(id, reason));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlanningScaffold(
      title: l10n.zakatPlanningEstimatesTitle,
      policyId: widget.planning.policy.id,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          final code = _vm.unavailable;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FeedbackList(_vm.feedback.generalMessages(l10n)),
              if (code != null)
                ErrorLine(
                  unavailableText(l10n, code),
                  key: PlanningKeys.unavailable,
                )
              else if (_vm.loading && _vm.items.isEmpty)
                Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: l10n.loading,
                  ),
                )
              else if (_vm.items.isEmpty)
                Text(l10n.zakatPlanningNoEstimates)
              else
                for (final item in _vm.items) _item(context, l10n, item),
            ],
          );
        },
      ),
    );
  }

  String _amount(
    BuildContext context,
    AppLocalizations l10n,
    AssessmentSnapshot s,
  ) {
    final zakat = s.zakatMinor;
    if (zakat == null || s.amountKind == AmountKind.none) {
      return amountKindText(l10n, AmountKind.none);
    }
    return l10n.zakatPlanningEstimateAmount(
      amountKindText(l10n, s.amountKind),
      formatMoney(context, Money(s.currency, minorUnits: zakat)),
    );
  }

  Widget _item(
    BuildContext context,
    AppLocalizations l10n,
    SnapshotListItem item,
  ) {
    final stored = item.stored;
    final s = stored.snapshot;
    final allocations = item.allocations;
    final remaining = allocations.remainingAfterYourAllocations;
    final notice = item.notice;
    final base = s.baseMinor;
    final zakat = s.zakatMinor;
    return Card(
      key: SnapshotsKeys.item(s.id),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(
              l10n.zakatPlanningEstimateFor(
                planningDateText(context, s.anniversary),
              ),
            ),
            Text(
              l10n.zakatPlanningConvention(s.conventionId),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            PlanningStatusLine(
              icon: statusIcon(s.displayStatus),
              text: l10n.zakatPlanningResultIndicator(
                resultText(l10n, s.displayStatus),
              ),
            ),
            Text(_amount(context, l10n, s)),
            if (base != null &&
                zakat != null &&
                s.amountKind != AmountKind.none &&
                s.policyId == widget.planning.policy.id)
              Text(
                formulaText(
                  context,
                  base: Money(s.currency, minorUnits: base),
                  rate: widget.planning.policy.parameters.zakatRate,
                  amount: Money(s.currency, minorUnits: zakat),
                ),
              ),
            Text(l10n.zakatPlanningPolicyLine(s.policyId)),
            for (final r in s.reasons) Text(reviewReasonText(l10n, r)),
            for (final i in s.inputIssues) Text(inputIssueText(l10n, i.code)),
            if (s.supersedesId != null) Text(l10n.zakatPlanningRevises),
            if (item.supersededById != null)
              Text(l10n.zakatPlanningRevisedLater),
            if (stored.withdrawnReason case final why?)
              PlanningStatusLine(
                icon: Icons.block,
                text: l10n.zakatPlanningWithdrawn(why),
              ),
            if (s.amountKind != AmountKind.none) ...[
              Text(
                l10n.zakatPlanningAllocated(
                  formatMoney(context, allocations.allocatedTotal),
                ),
              ),
              if (remaining != null)
                Text(
                  allocations.allocatedMoreThanEstimate
                      ? l10n.zakatPlanningAllocatedMore(
                          formatMoney(
                            context,
                            Money(
                              remaining.currency,
                              minorUnits: -remaining.minorUnits,
                            ),
                          ),
                        )
                      : l10n.zakatPlanningRemaining(
                          formatMoney(context, remaining),
                        ),
                ),
            ],
            switch (notice) {
              NotReevaluable(:final issue) => PlanningStatusLine(
                icon: Icons.info_outline,
                text: inputIssueText(l10n, issue),
              ),
              RevisedEstimate() => _revised(context, l10n, s, notice),
              NoRevision() => const SizedBox.shrink(),
            },
            if (!stored.isWithdrawn)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: SnapshotsKeys.withdraw(s.id),
                  onPressed: _vm.busy ? null : () => _withdraw(s.id),
                  child: Text(l10n.zakatPlanningWithdrawEstimateAction),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _revised(
    BuildContext context,
    AppLocalizations l10n,
    AssessmentSnapshot original,
    RevisedEstimate notice,
  ) => Container(
    key: SnapshotsKeys.revised(original.id),
    margin: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlanningStatusLine(
          icon: Icons.new_releases_outlined,
          text: l10n.zakatPlanningRevisedAvailable,
        ),
        for (final c in notice.causes)
          PlanningStatusLine(
            icon: Icons.arrow_right,
            text: revisionCauseText(l10n, c),
          ),
        Text(
          l10n.zakatPlanningRevisedAmount(
            _amount(context, l10n, notice.preview),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            key: SnapshotsKeys.saveRevision(original.id),
            onPressed: _vm.busy
                ? null
                : () => whenSubmissionAllowed(
                    context,
                    () => _vm.saveRevision(notice),
                  ),
            child: Text(l10n.zakatPlanningSaveRevisionAction),
          ),
        ),
      ],
    ),
  );
}
