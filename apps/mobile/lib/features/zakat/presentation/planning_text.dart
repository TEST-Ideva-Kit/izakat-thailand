/// Thai/English text for planning codes (004 T016, FR-008, FR-025).
///
/// Every 003 reason code (RES-01) and every planning input issue maps to a
/// short text and a "what would help" text, so no code is ever shown raw
/// except the allowlisted non-financial unavailable codes. Dates are shown
/// in both calendars with the convention ID; amounts use the 002 exact
/// formatter and an unknown amount is explained, never shown as zero.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../application/anniversary_review.dart';
import '../application/evaluation_runner.dart';
import '../application/planning_models.dart';
import '../application/snapshots.dart';
import '../application/start_assertions.dart';
import '../domain/hijri_calendar.dart';
import '../domain/policy_result.dart';

String reviewReasonText(
  AppLocalizations l10n,
  ReviewReason reason,
) => switch (reason) {
  ReviewReason.startUnknown => l10n.zakatPlanningReasonStartUnknown,
  ReviewReason.missingBenchmark => l10n.zakatPlanningReasonMissingBenchmark,
  ReviewReason.missingFxRate => l10n.zakatPlanningReasonMissingFxRate,
  ReviewReason.undecidedSelection => l10n.zakatPlanningReasonUndecidedSelection,
  ReviewReason.staleSelection => l10n.zakatPlanningReasonStaleSelection,
  ReviewReason.scopeChangeOnly => l10n.zakatPlanningReasonScopeChangeOnly,
  ReviewReason.incompleteTransfer => l10n.zakatPlanningReasonIncompleteTransfer,
  ReviewReason.declaredInvestment => l10n.zakatPlanningReasonDeclaredInvestment,
  ReviewReason.benchmarkOnlyCrossing =>
    l10n.zakatPlanningReasonBenchmarkOnlyCrossing,
  ReviewReason.fxOnlyCrossing => l10n.zakatPlanningReasonFxOnlyCrossing,
  ReviewReason.adjustmentTiming => l10n.zakatPlanningReasonAdjustmentTiming,
  ReviewReason.restrictedOrDisputed =>
    l10n.zakatPlanningReasonRestrictedOrDisputed,
  ReviewReason.chronologyUnknown => l10n.zakatPlanningReasonChronologyUnknown,
  ReviewReason.assertionConflict => l10n.zakatPlanningReasonAssertionConflict,
  ReviewReason.unsupportedTransition =>
    l10n.zakatPlanningReasonUnsupportedTransition,
  ReviewReason.negativeBalance => l10n.zakatPlanningReasonNegativeBalance,
  ReviewReason.anniversaryBeforeRecords =>
    l10n.zakatPlanningReasonAnniversaryBeforeRecords,
  ReviewReason.conflictingFxRates => l10n.zakatPlanningReasonConflictingFxRates,
};

/// What information would resolve [reason].
String reviewReasonHelp(
  AppLocalizations l10n,
  ReviewReason reason,
) => switch (reason) {
  ReviewReason.startUnknown => l10n.zakatPlanningHelpStartUnknown,
  ReviewReason.missingBenchmark => l10n.zakatPlanningHelpMissingBenchmark,
  ReviewReason.missingFxRate => l10n.zakatPlanningHelpMissingFxRate,
  ReviewReason.undecidedSelection => l10n.zakatPlanningHelpUndecidedSelection,
  ReviewReason.staleSelection => l10n.zakatPlanningHelpStaleSelection,
  ReviewReason.scopeChangeOnly => l10n.zakatPlanningHelpScopeChangeOnly,
  ReviewReason.incompleteTransfer => l10n.zakatPlanningHelpIncompleteTransfer,
  ReviewReason.declaredInvestment => l10n.zakatPlanningHelpDeclaredInvestment,
  ReviewReason.benchmarkOnlyCrossing =>
    l10n.zakatPlanningHelpBenchmarkOnlyCrossing,
  ReviewReason.fxOnlyCrossing => l10n.zakatPlanningHelpFxOnlyCrossing,
  ReviewReason.adjustmentTiming => l10n.zakatPlanningHelpAdjustmentTiming,
  ReviewReason.restrictedOrDisputed =>
    l10n.zakatPlanningHelpRestrictedOrDisputed,
  ReviewReason.chronologyUnknown => l10n.zakatPlanningHelpChronologyUnknown,
  ReviewReason.assertionConflict => l10n.zakatPlanningHelpAssertionConflict,
  ReviewReason.unsupportedTransition =>
    l10n.zakatPlanningHelpUnsupportedTransition,
  ReviewReason.negativeBalance => l10n.zakatPlanningHelpNegativeBalance,
  ReviewReason.anniversaryBeforeRecords =>
    l10n.zakatPlanningHelpAnniversaryBeforeRecords,
  ReviewReason.conflictingFxRates => l10n.zakatPlanningHelpConflictingFxRates,
};

String inputIssueText(AppLocalizations l10n, PlanningInputIssueCode code) =>
    switch (code) {
      PlanningInputIssueCode.representationUnresolved =>
        l10n.zakatPlanningIssueRepresentationUnresolved,
      PlanningInputIssueCode.ledgerReviewOpen =>
        l10n.zakatPlanningIssueLedgerReviewOpen,
      PlanningInputIssueCode.dateOutOfRange =>
        l10n.zakatPlanningIssueDateOutOfRange,
      PlanningInputIssueCode.unmappedOperation =>
        l10n.zakatPlanningIssueUnmappedOperation,
      PlanningInputIssueCode.anniversaryValueUnconfirmed =>
        l10n.zakatPlanningIssueAnniversaryValueUnconfirmed,
      PlanningInputIssueCode.policyUnknownToBuild =>
        l10n.zakatPlanningIssuePolicyUnknownToBuild,
    };

/// What information would resolve the planning input issue [code].
String inputIssueHelp(AppLocalizations l10n, PlanningInputIssueCode code) =>
    switch (code) {
      PlanningInputIssueCode.representationUnresolved =>
        l10n.zakatPlanningHelpRepresentationUnresolved,
      PlanningInputIssueCode.ledgerReviewOpen =>
        l10n.zakatPlanningHelpLedgerReviewOpen,
      PlanningInputIssueCode.dateOutOfRange =>
        l10n.zakatPlanningHelpDateOutOfRange,
      PlanningInputIssueCode.unmappedOperation =>
        l10n.zakatPlanningHelpUnmappedOperation,
      PlanningInputIssueCode.anniversaryValueUnconfirmed =>
        l10n.zakatPlanningHelpAnniversaryValueUnconfirmed,
      PlanningInputIssueCode.policyUnknownToBuild =>
        l10n.zakatPlanningHelpPolicyUnknownToBuild,
    };

/// The allowlisted non-financial code, explained.
String unavailableText(AppLocalizations l10n, PlanningUnavailableCode code) =>
    l10n.zakatPlanningUnavailable(code.name);

/// The tracking indicator: where the hawl stands.
String trackingText(AppLocalizations l10n, ZakatStatus status) =>
    switch (status) {
      ZakatStatus.belowNisab => l10n.zakatPlanningStatusBelowNisab,
      ZakatStatus.hawlRunning => l10n.zakatPlanningStatusHawlRunning,
      ZakatStatus.dueProvisional => l10n.zakatPlanningStatusAnniversaryReached,
      ZakatStatus.needsReview => l10n.zakatPlanningStatusNeedsReview,
    };

/// The assessment-result indicator. `dueProvisional` reads "Provisional
/// estimate"; nothing here names an obligation.
String resultText(AppLocalizations l10n, ZakatStatus status) =>
    switch (status) {
      ZakatStatus.dueProvisional => l10n.zakatPlanningResultProvisional,
      ZakatStatus.needsReview => l10n.zakatPlanningStatusNeedsReview,
      ZakatStatus.belowNisab ||
      ZakatStatus.hawlRunning => l10n.zakatPlanningResultNone,
    };

/// A non-colour cue for each status.
IconData statusIcon(ZakatStatus status) => switch (status) {
  ZakatStatus.belowNisab => Icons.trending_down,
  ZakatStatus.hawlRunning => Icons.timelapse,
  ZakatStatus.dueProvisional => Icons.event_available,
  ZakatStatus.needsReview => Icons.help_outline,
};

String evidenceText(AppLocalizations l10n, EvidenceQuality? evidence) =>
    switch (evidence) {
      EvidenceQuality.supportedByRecords =>
        l10n.zakatPlanningEvidenceSupportedByRecords,
      EvidenceQuality.userAttested => l10n.zakatPlanningEvidenceUserAttested,
      EvidenceQuality.estimated => l10n.zakatPlanningEvidenceEstimated,
      EvidenceQuality.incomplete => l10n.zakatPlanningEvidenceIncomplete,
      null => l10n.zakatPlanningEvidenceNone,
    };

String classificationText(AppLocalizations l10n, Classification c) =>
    switch (c) {
      Classification.below => l10n.zakatPlanningClassificationBelow,
      Classification.meets => l10n.zakatPlanningClassificationMeets,
      Classification.unknown => l10n.zakatPlanningClassificationUnknown,
      Classification.ambiguous => l10n.zakatPlanningClassificationAmbiguous,
    };

String eventKindText(AppLocalizations l10n, PlanningEventKind kind) =>
    switch (kind) {
      PlanningEventKind.interruption => l10n.zakatPlanningEventInterruption,
      PlanningEventKind.reachedAnniversary =>
        l10n.zakatPlanningEventReachedAnniversary,
      PlanningEventKind.start => l10n.zakatPlanningEventStart,
      PlanningEventKind.review => l10n.zakatPlanningEventReview,
      PlanningEventKind.projectedAnniversary =>
        l10n.zakatPlanningEventProjectedAnniversary,
    };

IconData eventKindIcon(PlanningEventKind kind) => switch (kind) {
  PlanningEventKind.interruption => Icons.link_off,
  PlanningEventKind.reachedAnniversary => Icons.event_available,
  PlanningEventKind.start => Icons.play_circle_outline,
  PlanningEventKind.review => Icons.help_outline,
  PlanningEventKind.projectedAnniversary => Icons.event_outlined,
};

String revisionCauseText(AppLocalizations l10n, RevisionCause cause) =>
    switch (cause) {
      RevisionCause.ledgerCorrection => l10n.zakatPlanningCauseLedgerCorrection,
      RevisionCause.selectionChange => l10n.zakatPlanningCauseSelectionChange,
      RevisionCause.benchmarkChange => l10n.zakatPlanningCauseBenchmarkChange,
      RevisionCause.fxChange => l10n.zakatPlanningCauseFxChange,
      RevisionCause.assertionChange => l10n.zakatPlanningCauseAssertionChange,
      RevisionCause.policyVersion => l10n.zakatPlanningCausePolicyVersion,
    };

/// How an amount may be presented (FR-014). Never an obligation.
String amountKindText(AppLocalizations l10n, AmountKind kind) => switch (kind) {
  AmountKind.provisional => l10n.zakatPlanningResultProvisional,
  AmountKind.illustrative => l10n.zakatPlanningAmountIllustrative,
  AmountKind.none => l10n.zakatPlanningAmountNone,
};

String contributionStatusText(
  AppLocalizations l10n,
  ContributionStatus status,
) => switch (status) {
  ContributionStatus.included => l10n.zakatPlanningContributionIncluded,
  ContributionStatus.excluded => l10n.zakatPlanningContributionExcluded,
  ContributionStatus.undecided => l10n.zakatPlanningContributionUndecided,
  ContributionStatus.stale => l10n.zakatPlanningContributionStale,
  ContributionStatus.unknown => l10n.zakatPlanningContributionUnknown,
  ContributionStatus.missingFx => l10n.zakatPlanningContributionMissingFx,
};

String accountFlagText(AppLocalizations l10n, AccountReviewFlag flag) =>
    switch (flag) {
      AccountReviewFlag.unknownBalance => l10n.zakatPlanningContributionUnknown,
      AccountReviewFlag.undecided => l10n.zakatPlanningContributionUndecided,
      AccountReviewFlag.stale => l10n.zakatPlanningContributionStale,
      AccountReviewFlag.missingFx => l10n.zakatPlanningContributionMissingFx,
      AccountReviewFlag.anniversaryValueUnconfirmed =>
        l10n.zakatPlanningIssueAnniversaryValueUnconfirmed,
    };

String assertionSourceText(
  AppLocalizations l10n,
  AssertionEvidenceSource source,
) => switch (source) {
  AssertionEvidenceSource.recordedEvidence => l10n.zakatPlanningSourceRecorded,
  AssertionEvidenceSource.recollection => l10n.zakatPlanningSourceRecollection,
  AssertionEvidenceSource.estimate => l10n.zakatPlanningSourceEstimate,
};

String hijriMonthName(AppLocalizations l10n, int month) => switch (month) {
  1 => l10n.zakatPlanningHijriMonth1,
  2 => l10n.zakatPlanningHijriMonth2,
  3 => l10n.zakatPlanningHijriMonth3,
  4 => l10n.zakatPlanningHijriMonth4,
  5 => l10n.zakatPlanningHijriMonth5,
  6 => l10n.zakatPlanningHijriMonth6,
  7 => l10n.zakatPlanningHijriMonth7,
  8 => l10n.zakatPlanningHijriMonth8,
  9 => l10n.zakatPlanningHijriMonth9,
  10 => l10n.zakatPlanningHijriMonth10,
  11 => l10n.zakatPlanningHijriMonth11,
  _ => l10n.zakatPlanningHijriMonth12,
};

/// `29 Jumada al-Awwal 1447 AH`.
String hijriText(AppLocalizations l10n, HijriDate date) =>
    l10n.zakatPlanningHijriDate(
      date.day.toString(),
      hijriMonthName(l10n, date.month),
      date.year.toString(),
    );

/// `Nov 20, 2025 · 29 Jumada al-Awwal 1447 AH`.
String planningDateText(BuildContext context, PlanningDate date) =>
    AppLocalizations.of(context).zakatPlanningDualDate(
      formatDate(context, date.gregorian),
      hijriText(AppLocalizations.of(context), date.hijri),
    );

/// A known amount, a labelled known subtotal or an explained unknown.
String amountViewText(BuildContext context, AmountView amount) {
  final l10n = AppLocalizations.of(context);
  return switch (amount) {
    KnownAmount(:final amount) => l10n.zakatPlanningSelectedBase(
      formatMoney(context, amount),
    ),
    SubtotalAmount(:final knownSubtotal, :final unconverted) => [
      l10n.zakatPlanningKnownSubtotal(formatMoney(context, knownSubtotal)),
      if (unconverted.isNotEmpty)
        l10n.zakatPlanningUnconverted(
          unconverted.map((m) => formatMoney(context, m)).join(', '),
        ),
    ].join('\n'),
    UnknownAmount() => l10n.zakatPlanningBaseUnknown,
  };
}

/// `400,000.00 THB × 1/40 = 10,000.00 THB`.
String formulaText(
  BuildContext context, {
  required Money base,
  required Ratio rate,
  required Money amount,
}) => AppLocalizations.of(context).zakatPlanningFormulaBaseTimesRate(
  formatMoney(context, base),
  '${rate.numerator}/${rate.denominator}',
  formatMoney(context, amount),
);

/// A date in both calendars with its convention, for lists and details.
class PlanningDateView extends StatelessWidget {
  const PlanningDateView(this.date, {super.key, this.prefix});

  final PlanningDate date;

  /// A label such as "Hawl start".
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = planningDateText(context, date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(prefix == null ? text : '$prefix: $text'),
        Text(
          l10n.zakatPlanningConvention(date.conventionId),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// A status shown as an icon and text, never colour alone.
class PlanningStatusLine extends StatelessWidget {
  const PlanningStatusLine({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 20)),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

/// One reason or issue with what would help, read as one item.
class PlanningReasonTile extends StatelessWidget {
  const PlanningReasonTile({super.key, required this.text, required this.help});

  final String text;
  final String help;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Icon(Icons.help_outline, size: 20)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(AppLocalizations.of(context).zakatPlanningWhatHelps(help)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Every 003 reason and planning input issue of a result, each with what
/// would help.
class PlanningReasons extends StatelessWidget {
  const PlanningReasons({
    super.key,
    required this.reasons,
    required this.issues,
  });

  final List<ReviewReason> reasons;
  final List<PlanningInputIssue> issues;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final codes = {for (final i in issues) i.code};
    if (reasons.isEmpty && codes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.zakatPlanningReasonsHeading),
        for (final r in reasons)
          PlanningReasonTile(
            text: reviewReasonText(l10n, r),
            help: reviewReasonHelp(l10n, r),
          ),
        for (final c in PlanningInputIssueCode.values)
          if (codes.contains(c))
            PlanningReasonTile(
              text: inputIssueText(l10n, c),
              help: inputIssueHelp(l10n, c),
            ),
      ],
    );
  }
}

/// The PRD's three separate indicators: tracking status, evidence quality
/// and assessment result, each with an icon and text.
class PlanningIndicators extends StatelessWidget {
  const PlanningIndicators({
    super.key,
    required this.displayStatus,
    required this.evidence,
  });

  final ZakatStatus displayStatus;
  final EvidenceQuality? evidence;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlanningStatusLine(
          icon: statusIcon(displayStatus),
          text: l10n.zakatPlanningTrackingIndicator(
            trackingText(l10n, displayStatus),
          ),
        ),
        PlanningStatusLine(
          icon: Icons.fact_check_outlined,
          text: l10n.zakatPlanningEvidenceIndicator(
            evidenceText(l10n, evidence),
          ),
        ),
        PlanningStatusLine(
          icon: Icons.calculate_outlined,
          text: l10n.zakatPlanningResultIndicator(
            resultText(l10n, displayStatus),
          ),
        ),
      ],
    );
  }
}
