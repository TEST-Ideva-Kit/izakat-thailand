/// Shared planning view-model parts (004 T016/T017): stable command IDs for
/// planning payloads, command feedback, the revision-bound evaluation
/// subscription and the benchmark threshold preview.
///
/// View models call `ZakatPlanningService` (and the 002 `LedgerService`
/// for ledger reads and the one combined command) and hold immutable
/// values. They run no SQL and do no money arithmetic of their own; the
/// threshold preview is the 003 `thresholdOn` rule.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/issue_text.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../application/benchmark_records.dart';
import '../application/planning_availability.dart';
import '../application/planning_commands.dart';
import '../application/planning_models.dart';
import '../application/planning_service.dart';
import '../domain/benchmark.dart';
import '../domain/policy_version.dart';
import 'planning_text.dart';

/// One stable command ID per distinct planning payload: a retry of the same
/// submission (double tap, storage hiccup, crash) reuses its ID, while a
/// changed payload is a new command (as 002 `StableCommandIds`).
final class PlanningCommandIds {
  PlanningCommandIds(this._newId);

  final String Function() _newId;
  final Map<String, (String, CommandId)> _byStep = {};

  CommandId forPayload(String step, PlanningPayload payload) =>
      forDigest(step, canonicalEncode([payload.kind, payload]));

  /// The ID for an arbitrary canonical [digest] at [step].
  CommandId forDigest(String step, String digest) {
    final known = _byStep[step];
    if (known != null && known.$1 == digest) return known.$2;
    final id = CommandId(_newId());
    _byStep[step] = (digest, id);
    return id;
  }

  /// Forgets [step] after a commit, so the next submission is new.
  void clear(String step) => _byStep.remove(step);
}

/// Why a planning command did not commit, as stable codes; localized by
/// the view.
final class PlanningFeedback {
  const PlanningFeedback({
    this.fields = const {},
    this.issues = const [],
    this.conflict,
    this.storageUnavailable = false,
    this.disabled = false,
    this.ledger,
  });

  factory PlanningFeedback.fromResult(PlanningCommandResult result) =>
      switch (result) {
        PlanningCommitted() ||
        PlanningAlreadyCommitted() => const PlanningFeedback(),
        PlanningValidationFailed(:final errors) => PlanningFeedback(
          fields: {for (final e in errors.reversed) e.field: e.code},
        ),
        PlanningNeedsReview(:final issues) => PlanningFeedback(issues: issues),
        PlanningConflict(:final reason) => PlanningFeedback(conflict: reason),
        PlanningLedgerRejected(:final ledgerResult) => PlanningFeedback(
          ledger: FormFeedback.fromResult(ledgerResult),
        ),
        PlanningDisabled() => const PlanningFeedback(disabled: true),
        PlanningStorageUnavailable() => const PlanningFeedback(
          storageUnavailable: true,
        ),
      };

  final Map<String, FieldErrorCode> fields;
  final List<PlanningInputIssue> issues;
  final ConflictReason? conflict;
  final bool storageUnavailable;
  final bool disabled;

  /// The 002 expense's own rejection (combined command).
  final FormFeedback? ledger;

  bool get isStale => conflict == ConflictReason.staleRevision;

  /// Messages not tied to a visible field ([shownFields] are displayed
  /// under their inputs).
  List<String> generalMessages(
    AppLocalizations l10n, {
    Set<String> shownFields = const {},
  }) => [
    if (storageUnavailable) l10n.commandStorageUnavailable,
    if (disabled)
      unavailableText(l10n, PlanningUnavailableCode.disabledUnapprovedPolicy),
    if (conflict case final c?) conflictReasonText(l10n, c),
    for (final i in issues) inputIssueText(l10n, i.code),
    ...?ledger?.generalMessages(l10n),
    for (final e in fields.entries)
      if (!shownFields.contains(e.key)) fieldErrorText(l10n, e.value),
  ];
}

/// The revision-bound evaluation of one as-of date (default today): the
/// latest view, whether a newer one is being computed (the previous view
/// stays visible and is marked), or the non-financial unavailable code.
class PlanningEvaluationViewModel extends ChangeNotifier {
  PlanningEvaluationViewModel(this._planning, {this.asOf, this.onReady});

  final ZakatPlanningService _planning;
  final CalendarDate? asOf;

  /// Called after each published view (to refresh dependent reads).
  final VoidCallback? onReady;

  StreamSubscription<PlanningEvaluationState>? _subscription;
  bool _disposed = false;

  PlanningEvaluation? view;
  bool updating = true;
  PlanningUnavailableCode? unavailable;

  bool get disabled =>
      _planning.availability != PlanningAvailabilityStatus.enabled;

  void start() {
    if (disabled) {
      updating = false;
      unavailable = PlanningUnavailableCode.disabledUnapprovedPolicy;
      return;
    }
    _subscription = _planning
        .watchEvaluation(PlanningQuery(asOf: asOf))
        .listen(_on);
  }

  void _on(PlanningEvaluationState state) {
    switch (state) {
      case PlanningEvaluationReady(view: final ready):
        view = ready;
        updating = false;
        unavailable = null;
      case PlanningEvaluationUpdating(:final previous):
        view = previous ?? view;
        updating = true;
      case PlanningEvaluationUnavailable(:final code):
        unavailable = code;
        updating = false;
    }
    if (_disposed) return;
    notifyListeners();
    if (state is PlanningEvaluationReady) onReady?.call();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;

/// The nisab threshold a price entered as [priceText] per [unit] on [date]
/// gives on that date, by the 003 rule; null until every part is valid.
Money? thresholdPreview({
  required CalendarDate? date,
  required BenchmarkUnitCode? unit,
  required String priceText,
  required PolicyVersion policy,
}) {
  if (date == null || unit == null) return null;
  final Money price;
  switch (Money.parse(priceText, _thb)) {
    case MoneyOk(:final value) when value.isPositive:
      price = value;
    default:
      return null;
  }
  final quote = BenchmarkPrice.tryCreate(
    date: date,
    price: price,
    unit: unit.unit,
    source: 'preview',
    userSupplied: true,
  );
  if (quote == null) return null;
  return switch (thresholdOn(date, [quote], policy.parameters)) {
    ThresholdFound(:final threshold) => threshold.ceiling,
    _ => null,
  };
}
