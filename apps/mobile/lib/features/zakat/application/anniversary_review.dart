/// The anniversary review itemisation (004 T008, FR-012, FR-013; HWL-08,
/// PRC-03, INV-02).
///
/// The review re-runs the evaluation with the as-of date set to the
/// anniversary `A`, on the same ledger read narrowed to `A`, and itemises
/// every account as of `A`: owned balance, selection, contribution,
/// conversion, last valuation date and unresolved items. No code path here
/// reads a balance after `A`. An included investment needs a 002 valuation
/// dated `A` or an explicit user confirmation (stored as user-attested);
/// otherwise the review carries `anniversaryValueUnconfirmed`. Planning
/// stores no alternative balance. Every amount is provisional or
/// illustrative, never an obligation. Pure Dart.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/application/ledger_history.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import '../domain/policy_input.dart';
import '../domain/policy_result.dart';
import '../domain/policy_version.dart';
import 'planning_models.dart';
import 'policy_evaluator.dart';
import 'policy_input_assembler.dart';

/// How an investment's value on the anniversary is supported (D-06).
enum AnniversaryConfirmation {
  /// A 002 valuation or reconciliation is dated on the anniversary.
  observedOnDate,

  /// The user confirmed that the recorded value stands (user-attested).
  userConfirmed,

  /// Not an included investment.
  notRequired,

  /// Neither: `anniversaryValueUnconfirmed`.
  unresolved,
}

enum ContributionStatus {
  included,
  excluded,
  undecided,
  stale,
  unknown,
  missingFx,
}

enum SelectionFreshness { fresh, stale, none }

enum AccountReviewFlag {
  unknownBalance,
  undecided,
  stale,
  missingFx,
  anniversaryValueUnconfirmed,
}

/// One account as of the anniversary.
final class AnniversaryAccountItem {
  AnniversaryAccountItem({
    required this.accountId,
    required this.accountName,
    required this.accountType,
    required this.currency,
    required this.owned,
    required this.selectionMode,
    required this.specified,
    required this.freshness,
    required this.contributionStatus,
    required this.contribution,
    required this.rate,
    required this.wasRounded,
    required this.lastValuationDate,
    required this.confirmation,
    required List<AccountReviewFlag> unresolved,
  }) : unresolved = List.unmodifiable(unresolved);

  final AccountId accountId;

  /// Private text, shown on device only.
  final String accountName;
  final AccountType accountType;
  final Currency currency;

  /// The 002 owned balance replayed at the close of the anniversary.
  final AccountBalance owned;
  final SelectionMode? selectionMode;
  final Money? specified;
  final SelectionFreshness freshness;
  final ContributionStatus contributionStatus;

  /// THB contribution; null unless included or excluded (never zero for
  /// unknown).
  final Money? contribution;

  /// The same-date rate used for a foreign contribution.
  final RateEvidence? rate;
  final bool wasRounded;
  final CalendarDate? lastValuationDate;
  final AnniversaryConfirmation confirmation;
  final List<AccountReviewFlag> unresolved;

  bool get isUserAttested =>
      confirmation == AnniversaryConfirmation.userConfirmed;
}

/// The review of one reached anniversary.
final class AnniversaryReview {
  AnniversaryReview({
    required this.anniversary,
    required this.policy,
    required this.assembled,
    required this.evaluation,
    required this.assessment,
    required List<AnniversaryAccountItem> items,
    required Map<AccountId, AnniversaryConfirmation> confirmations,
    required this.amountKind,
  }) : items = List.unmodifiable(items),
       confirmations = Map.unmodifiable(confirmations);

  final PlanningDate anniversary;

  /// The policy version the review was evaluated under.
  final PolicyVersion policy;

  /// The assembled input of the evaluation at the anniversary, including
  /// the review's own planning issues.
  final AssembledInput assembled;
  final PlanningEvaluation evaluation;

  /// The 003 assessment created on the anniversary, if continuity held.
  final Assessment? assessment;
  final List<AnniversaryAccountItem> items;

  /// Included investments and how their anniversary value is supported.
  final Map<AccountId, AnniversaryConfirmation> confirmations;
  final AmountKind amountKind;

  CalendarDate get asOf => anniversary.gregorian;

  LedgerRevision get ledgerRevision => evaluation.ledgerRevision;

  String get policyId => evaluation.policyId;

  PolicyStatus get policyStatus => evaluation.policyStatus;

  bool get isCertified => false;

  List<String> get labelKeys => planningLabelKeys;

  String get formulaKey => formulaBaseTimesRateKey;

  /// The rate of the formula `base × 1/40`.
  Ratio get rate => policy.parameters.zakatRate;

  /// The base the formula applies to; null without an amount.
  Money? get formulaBase =>
      amountKind == AmountKind.none ? null : assessment?.base;

  Money? get amount =>
      amountKind == AmountKind.none ? null : assessment?.estimate.amount;

  Ratio? get exact =>
      amountKind == AmountKind.none ? null : assessment?.estimate.exact;

  bool get wasRounded =>
      amountKind != AmountKind.none &&
      (assessment?.estimate.wasRounded ?? false);
}

/// Opens the review of [anniversary] (on or before the history's as-of
/// date). [userConfirmed] lists investments whose recorded value the user
/// confirmed for the anniversary.
AnniversaryReview openAnniversaryReview({
  required LedgerHistorySnapshot history,
  required CalendarDate anniversary,
  PlanningInputs planning = const PlanningInputs(),
  Set<AccountId> userConfirmed = const {},
  int planningRevision = 0,
  PolicyVersion? policy,
}) {
  final atAnniversary = history.atDate(anniversary);
  final base = assemblePolicyInput(atAnniversary, planning: planning);
  final policySelections = switch (base) {
    AssembledPolicyInput(:final input) => input.selections,
    PolicyInputUnavailable() => const <PolicySelection>[],
  };
  PolicySelection? policySelectionOf(AccountId id) {
    PolicySelection? current;
    for (final s in policySelections) {
      if (s.accountId != id.value || s.effective.isAfter(anniversary)) {
        continue;
      }
      if (current == null || s.effective.isAfter(current.effective)) {
        current = s;
      }
    }
    return current;
  }

  final confirmations = <AccountId, AnniversaryConfirmation>{};
  final extra = <PlanningInputIssue>[];
  for (final account in atAnniversary.accounts) {
    final mode = policySelectionOf(account.id)?.mode;
    final included =
        mode == SelectionMode.full || mode == SelectionMode.specified;
    if (account.type != AccountType.investment || !included) continue;
    final observed = atAnniversary.operations.any(
      (o) =>
          o.effectiveDate.date == anniversary &&
          o.active.observation?.accountId == account.id,
    );
    if (observed) {
      confirmations[account.id] = AnniversaryConfirmation.observedOnDate;
    } else if (userConfirmed.contains(account.id)) {
      confirmations[account.id] = AnniversaryConfirmation.userConfirmed;
    } else {
      confirmations[account.id] = AnniversaryConfirmation.unresolved;
      extra.add(
        PlanningInputIssue(PlanningInputIssueCode.anniversaryValueUnconfirmed, [
          account.id.value,
          anniversary.toIso(),
        ]),
      );
    }
  }

  final assembled = base.withIssues(extra);
  final evaluation = evaluatePlanning(
    assembled,
    policy: policy,
    planningRevision: planningRevision,
  );
  final result = evaluation.result;
  final assessment = result?.assessments
      .where((a) => a.anniversary.gregorian == anniversary)
      .firstOrNull;
  final point = result?.timeline
      .where((p) => p.date.gregorian == anniversary)
      .firstOrNull;

  final items = <AnniversaryAccountItem>[];
  for (final account in atAnniversary.accounts) {
    final owned = atAnniversary.balanceAt(account.id, anniversary);
    final history = atAnniversary.selections[account.id] ?? const [];
    final governing = governingSelection(history: history, asOf: anniversary);
    final freshness = switch (evaluateSelection(
      history: history,
      balance: owned,
      asOf: anniversary,
    )) {
      StaleSpecified() => SelectionFreshness.stale,
      SelectedAmount(mode: SelectionMode.specified) => SelectionFreshness.fresh,
      _ => SelectionFreshness.none,
    };
    final contribution = point?.contributions
        .where((c) => c.accountId == account.id.value)
        .firstOrNull;
    final policyMode = policySelectionOf(account.id)?.mode;
    final ContributionStatus status;
    if (owned is UnknownBalance) {
      status = ContributionStatus.unknown;
    } else if (contribution != null) {
      status = contribution.mode == SelectionMode.excluded
          ? ContributionStatus.excluded
          : ContributionStatus.included;
    } else if (policyMode == null || policyMode == SelectionMode.undecided) {
      status = ContributionStatus.undecided;
    } else if (policyMode == SelectionMode.specified) {
      status = ContributionStatus.stale;
    } else {
      status = ContributionStatus.missingFx;
    }
    final confirmation =
        confirmations[account.id] ?? AnniversaryConfirmation.notRequired;
    CalendarDate? lastValuation;
    for (final o in atAnniversary.operations) {
      final observation = o.active.observation;
      if (observation?.accountId == account.id &&
          observation!.kind == ObservationKind.valuation) {
        lastValuation = o.effectiveDate.date;
      }
    }
    final known =
        status == ContributionStatus.included ||
        status == ContributionStatus.excluded;
    items.add(
      AnniversaryAccountItem(
        accountId: account.id,
        accountName: account.name,
        accountType: account.type,
        currency: account.currency,
        owned: owned,
        selectionMode: governing?.mode,
        specified: governing?.specifiedAmount,
        freshness: freshness,
        contributionStatus: status,
        contribution: known ? contribution?.converted : null,
        rate: known ? contribution?.rate : null,
        wasRounded: known && (contribution?.wasRounded ?? false),
        lastValuationDate: lastValuation,
        confirmation: confirmation,
        unresolved: [
          if (status == ContributionStatus.unknown)
            AccountReviewFlag.unknownBalance,
          if (status == ContributionStatus.undecided)
            AccountReviewFlag.undecided,
          if (status == ContributionStatus.stale) AccountReviewFlag.stale,
          if (status == ContributionStatus.missingFx)
            AccountReviewFlag.missingFx,
          if (confirmation == AnniversaryConfirmation.unresolved)
            AccountReviewFlag.anniversaryValueUnconfirmed,
        ],
      ),
    );
  }

  return AnniversaryReview(
    policy: policy ?? provisional2026_1,
    anniversary:
        PlanningDate.tryOf(anniversary) ??
        (throw ArgumentError.value(anniversary, 'anniversary', 'out of range')),
    assembled: assembled,
    evaluation: evaluation,
    assessment: assessment,
    items: items,
    confirmations: confirmations,
    amountKind: amountKindOf(
      hasAmount: assessment != null,
      policyStatus: assessment?.status,
      displayStatus: evaluation.displayStatus,
    ),
  );
}
