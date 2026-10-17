/// The anniversary review (004 T020, story 4; FR-012 to FR-014; Journey E
/// 2 to 5).
///
/// Every account is itemised as of the anniversary date, never today's
/// balance: owned balance, selection, contribution, conversion, last
/// valuation date and unresolved items. An included investment without a
/// valuation on that date offers "Record a value for this date" (the 002
/// observation screen with the date prefilled) or "Use the recorded value"
/// (a user-attested confirmation). The formula line reads
/// `base × 1/40 = amount` with the amount kind; nothing names an
/// obligation. Saving shows the exact snapshot first; a stale revision
/// saves nothing and asks the user to reload.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../application/anniversary_review.dart';
import '../application/planning_commands.dart';
import '../application/planning_models.dart';
import '../application/planning_service.dart';
import '../application/snapshots.dart';
import 'planning_scaffold.dart';
import 'planning_text.dart';
import 'planning_view_models.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class AnniversaryReviewKeys {
  static const formula = ValueKey<String>('review-formula');
  static const amountKind = ValueKey<String>('review-amount-kind');
  static const preview = ValueKey<String>('review-preview');
  static const previewAction = ValueKey<String>('review-preview-action');
  static const save = ValueKey<String>('review-save');
  static const stale = ValueKey<String>('review-stale');
  static const reload = ValueKey<String>('review-reload');
  static const saved = ValueKey<String>('review-saved');

  static ValueKey<String> item(AccountId id) =>
      ValueKey<String>('review-item-${id.value}');

  static ValueKey<String> recordValue(AccountId id) =>
      ValueKey<String>('review-record-value-${id.value}');

  static ValueKey<String> useRecorded(AccountId id) =>
      ValueKey<String>('review-use-recorded-${id.value}');
}

class AnniversaryReviewViewModel extends ChangeNotifier {
  AnniversaryReviewViewModel({
    required this._planning,
    required this.anniversary,
  }) : _ids = PlanningCommandIds(_planning.newId);

  final ZakatPlanningService _planning;
  final PlanningCommandIds _ids;
  final CalendarDate anniversary;
  bool _disposed = false;

  bool loading = true;
  bool busy = false;
  bool saved = false;

  /// The save found a newer ledger or planning revision; nothing saved.
  bool stale = false;
  PlanningUnavailableCode? unavailable;
  PlanningFeedback feedback = const PlanningFeedback();
  AnniversaryReview? review;
  AssessmentSnapshot? preview;
  final Set<AccountId> userConfirmed = {};

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      switch (await _planning.openAnniversaryReview(
        anniversary,
        userConfirmed: {...userConfirmed},
      )) {
        case PlanningAvailable(:final value):
          review = value;
          unavailable = null;
        case PlanningUnavailable(:final code):
          unavailable = code;
      }
    } on ArgumentError {
      // Not reached yet: there is nothing to review.
      unavailable = PlanningUnavailableCode.notFound;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// "Use the recorded value": a user-attested confirmation.
  Future<void> useRecordedValue(AccountId id) async {
    userConfirmed.add(id);
    preview = null;
    await load();
  }

  Future<void> reload() async {
    stale = false;
    preview = null;
    feedback = const PlanningFeedback();
    await load();
  }

  /// The snapshot exactly as it would be saved. Not a write.
  void makePreview() {
    final r = review;
    if (r == null) return;
    preview = _planning.previewSnapshot(r);
    saved = false;
    _notify();
  }

  Future<bool> save() async {
    final snapshot = preview;
    if (busy || snapshot == null) return false;
    final payload = SaveSnapshotPayload(snapshot);
    busy = true;
    feedback = const PlanningFeedback();
    _notify();
    try {
      final result = await _planning.submit(
        PlanningCommand(
          id: _ids.forPayload('save', payload),
          expectedPlanningRevision: snapshot.planningRevision,
          expectedLedgerRevision: snapshot.ledgerRevision,
          payload: payload,
        ),
      );
      if (result is PlanningCommitted || result is PlanningAlreadyCommitted) {
        _ids.clear('save');
        saved = true;
        preview = null;
        return true;
      }
      feedback = PlanningFeedback.fromResult(result);
      if (feedback.isStale) {
        stale = true;
        preview = null;
      }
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

class AnniversaryReviewScreen extends StatefulWidget {
  const AnniversaryReviewScreen({
    super.key,
    required this.planning,
    required this.anniversary,
    this.onRecordValue,
    this.onEstimates,
  });

  final ZakatPlanningService planning;
  final CalendarDate anniversary;

  /// Opens the 002 observation screen for the account with the date
  /// prefilled; the review reloads when it returns.
  final Future<void> Function(AccountId id, CalendarDate date)? onRecordValue;

  /// Opens the saved estimates.
  final VoidCallback? onEstimates;

  @override
  State<AnniversaryReviewScreen> createState() =>
      _AnniversaryReviewScreenState();
}

class _AnniversaryReviewScreenState extends State<AnniversaryReviewScreen> {
  late final AnniversaryReviewViewModel _vm = AnniversaryReviewViewModel(
    planning: widget.planning,
    anniversary: widget.anniversary,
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
      title: l10n.zakatPlanningReviewTitle,
      policyId: widget.planning.policy.id,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _body(context, l10n),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    final code = vm.unavailable;
    if (code != null) {
      return ErrorLine(
        unavailableText(l10n, code),
        key: PlanningKeys.unavailable,
      );
    }
    final review = vm.review;
    if (review == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    final evaluation = review.evaluation;
    final base = review.formulaBase;
    final amount = review.amount;
    final preview = vm.preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlanningDateView(
          review.anniversary,
          prefix: l10n.zakatPlanningAnniversaryOf,
        ),
        Text(l10n.zakatPlanningReviewIntro),
        const SizedBox(height: 8),
        PlanningIndicators(
          displayStatus: evaluation.displayStatus,
          evidence: evaluation.evidence,
        ),
        PlanningReasons(
          reasons: evaluation.reasons,
          issues: review.assembled.issues,
        ),
        const SizedBox(height: 12),
        for (final item in review.items) _item(context, l10n, item, review),
        const SizedBox(height: 12),
        if (base != null && amount != null)
          Semantics(
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  formulaText(
                    context,
                    base: base,
                    rate: review.rate,
                    amount: amount,
                  ),
                  key: AnniversaryReviewKeys.formula,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                PlanningStatusLine(
                  key: AnniversaryReviewKeys.amountKind,
                  icon: review.amountKind == AmountKind.provisional
                      ? Icons.calculate_outlined
                      : Icons.help_outline,
                  text: amountKindText(l10n, review.amountKind),
                ),
                if (review.wasRounded) Text(l10n.zakatPlanningRounded),
              ],
            ),
          )
        else ...[
          Text(amountViewText(context, evaluation.base)),
          PlanningStatusLine(
            key: AnniversaryReviewKeys.amountKind,
            icon: Icons.help_outline,
            text: amountKindText(l10n, AmountKind.none),
          ),
        ],
        Text(l10n.zakatPlanningPolicyLine(review.policyId)),
        const SizedBox(height: 12),
        FeedbackList(vm.feedback.generalMessages(l10n)),
        if (vm.stale)
          Column(
            key: AnniversaryReviewKeys.stale,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ErrorLine(l10n.zakatPlanningStaleReload),
              OutlinedButton(
                key: AnniversaryReviewKeys.reload,
                onPressed: vm.busy ? null : vm.reload,
                child: Text(l10n.zakatPlanningReloadAction),
              ),
            ],
          ),
        if (vm.saved)
          Semantics(
            liveRegion: true,
            child: Row(
              key: AnniversaryReviewKeys.saved,
              children: [
                const ExcludeSemantics(child: Icon(Icons.check)),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.zakatPlanningEstimateSaved)),
                if (widget.onEstimates != null)
                  TextButton(
                    onPressed: widget.onEstimates,
                    child: Text(l10n.zakatPlanningEstimatesTitle),
                  ),
              ],
            ),
          ),
        if (preview == null && !vm.stale)
          FilledButton(
            key: AnniversaryReviewKeys.previewAction,
            onPressed: vm.busy || vm.loading ? null : vm.makePreview,
            child: Text(l10n.zakatPlanningPreviewAction),
          ),
        if (preview != null) _preview(context, l10n, preview),
      ],
    );
  }

  Widget _item(
    BuildContext context,
    AppLocalizations l10n,
    AnniversaryAccountItem item,
    AnniversaryReview review,
  ) {
    final date = formatDate(context, review.asOf);
    final unresolved = item.confirmation == AnniversaryConfirmation.unresolved;
    final record = widget.onRecordValue;
    return Card(
      key: AnniversaryReviewKeys.item(item.accountId),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(
              '${item.accountName} · ${accountTypeText(l10n, item.accountType)}',
            ),
            Text(
              l10n.zakatPlanningItemOwned(
                date,
                balanceText(context, item.owned),
              ),
            ),
            Text(
              l10n.zakatPlanningItemSelection(
                item.selectionMode == null
                    ? l10n.zakatPlanningScopeNone
                    : selectionModeText(l10n, item.selectionMode!),
              ),
            ),
            if (item.contribution case final c?
                when item.contributionStatus == ContributionStatus.included)
              Text(l10n.zakatPlanningItemContribution(formatMoney(context, c)))
            else
              Text(
                l10n.zakatPlanningItemNotCounted(
                  contributionStatusText(l10n, item.contributionStatus),
                ),
              ),
            if (item.rate case final rate?)
              Text(l10n.zakatPlanningItemRate(fxRateText(context, rate.rate))),
            Text(
              item.lastValuationDate == null
                  ? l10n.zakatPlanningItemNoValuation
                  : l10n.zakatPlanningItemLastValuation(
                      formatDate(context, item.lastValuationDate!),
                    ),
            ),
            if (item.confirmation == AnniversaryConfirmation.observedOnDate)
              PlanningStatusLine(
                icon: Icons.check,
                text: l10n.zakatPlanningItemObserved,
              ),
            if (item.isUserAttested)
              PlanningStatusLine(
                icon: Icons.person_outline,
                text: l10n.zakatPlanningItemConfirmed,
              ),
            for (final flag in item.unresolved)
              PlanningStatusLine(
                icon: Icons.help_outline,
                text: accountFlagText(l10n, flag),
              ),
            if (unresolved)
              Wrap(
                spacing: 8,
                children: [
                  if (record != null)
                    OutlinedButton(
                      key: AnniversaryReviewKeys.recordValue(item.accountId),
                      onPressed: _vm.busy
                          ? null
                          : () async {
                              await record(item.accountId, review.asOf);
                              if (mounted) await _vm.reload();
                            },
                      child: Text(l10n.zakatPlanningRecordValueAction),
                    ),
                  OutlinedButton(
                    key: AnniversaryReviewKeys.useRecorded(item.accountId),
                    onPressed: _vm.busy
                        ? null
                        : () => _vm.useRecordedValue(item.accountId),
                    child: Text(l10n.zakatPlanningUseRecordedAction),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _preview(
    BuildContext context,
    AppLocalizations l10n,
    AssessmentSnapshot s,
  ) {
    final zakat = s.zakatMinor;
    return Card(
      key: AnniversaryReviewKeys.preview,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.zakatPlanningPreviewHeading),
            PlanningDateView(
              s.anniversary,
              prefix: l10n.zakatPlanningAnniversaryOf,
            ),
            PlanningStatusLine(
              icon: statusIcon(s.displayStatus),
              text: l10n.zakatPlanningResultIndicator(
                resultText(l10n, s.displayStatus),
              ),
            ),
            Text(
              zakat == null
                  ? amountKindText(l10n, s.amountKind)
                  : l10n.zakatPlanningEstimateAmount(
                      amountKindText(l10n, s.amountKind),
                      formatMoney(
                        context,
                        Money(s.currency, minorUnits: zakat),
                      ),
                    ),
            ),
            Text(l10n.zakatPlanningPolicyLine(s.policyId)),
            Text(l10n.zakatPlanningDigest(s.inputsDigest.substring(0, 12))),
            Text(l10n.zakatPlanningPreviewBody),
            const SizedBox(height: 8),
            FilledButton(
              key: AnniversaryReviewKeys.save,
              onPressed: _vm.busy
                  ? null
                  : () => whenSubmissionAllowed(context, _vm.save),
              child: Text(l10n.zakatPlanningSaveEstimateAction),
            ),
          ],
        ),
      ),
    );
  }
}
