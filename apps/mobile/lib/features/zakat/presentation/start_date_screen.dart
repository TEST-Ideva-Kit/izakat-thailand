/// Reconstruct or correct the start date (004 T019, story 3; FR-009,
/// FR-010; Journey B).
///
/// The screen asks whether the user knows when the selected amount first
/// reached nisab and accepts a known date or a range, in Gregorian (with
/// Buddhist-era readings confirmed) or Hijri, with a required source and
/// reason. The start inferred from records and the user's assertion are
/// shown separately with their evidence labels; a conflict shows both the
/// assertion and the conflicting record. A range shows its provisional
/// anniversary window. Every earlier version and withdrawal stays in the
/// history; withdrawing never removes an interruption found in records.
library;

import 'package:flutter/material.dart';

import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/date_confirmation.dart';
import '../../ledger/presentation/issue_text.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../../ledger/presentation/private_text_field.dart';
import '../application/planning_commands.dart';
import '../application/planning_models.dart';
import '../application/planning_service.dart';
import '../application/start_assertions.dart';
import '../domain/hijri_calendar.dart';
import '../domain/policy_result.dart';
import 'planning_scaffold.dart';
import 'planning_text.dart';
import 'planning_view_models.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class StartDateKeys {
  static const question = ValueKey<String>('start-question');
  static const inferred = ValueKey<String>('start-inferred');
  static const assertion = ValueKey<String>('start-assertion');
  static const conflict = ValueKey<String>('start-conflict');
  static const window = ValueKey<String>('start-window');
  static const hijriStart = ValueKey<String>('start-hijri-start');
  static const hijriEnd = ValueKey<String>('start-hijri-end');
  static const startDate = ValueKey<String>('start-date-start');
  static const endDate = ValueKey<String>('start-date-end');
  static const reason = ValueKey<String>('start-reason');
  static const save = ValueKey<String>('start-save');
  static const withdraw = ValueKey<String>('start-withdraw');
  static const history = ValueKey<String>('start-history');

  static ValueKey<String> kind(AssertionKind k) =>
      ValueKey<String>('start-kind-${k.name}');

  static ValueKey<String> calendar(EnteredCalendar c) =>
      ValueKey<String>('start-calendar-${c.name}');

  static ValueKey<String> source(AssertionEvidenceSource s) =>
      ValueKey<String>('start-source-${s.name}');

  static ValueKey<String> record(String id) =>
      ValueKey<String>('start-record-$id');
}

/// A Hijri entry and what it reads as.
final class HijriEntryState {
  const HijriEntryState([this.text = '']);

  final String text;

  HijriDate? get date => HijriDate.tryParseIso(text.trim());

  /// Both calendars, or null when invalid or out of range.
  PlanningDate? get resolved => switch (date) {
    null => null,
    final h => switch (dualDateOfHijri(h)) {
      CalendarOk(:final value) => PlanningDate.of(value),
      CalendarOutOfRange() => null,
    },
  };

  bool get isEmpty => text.trim().isEmpty;
}

class StartDateViewModel extends ChangeNotifier {
  StartDateViewModel({required this._planning, required this._clock})
    : _ids = PlanningCommandIds(_planning.newId) {
    _assertionId = _planning.newId();
  }

  final ZakatPlanningService _planning;
  final Clock _clock;
  final PlanningCommandIds _ids;
  late String _assertionId;
  bool _disposed = false;

  bool loading = true;
  bool busy = false;
  bool saved = false;
  PlanningUnavailableCode? unavailable;
  PlanningFeedback feedback = const PlanningFeedback();
  StartAssertionsView? assertions;
  PlanningEvaluation? evaluation;
  int? _revision;

  /// The form.
  AssertionKind kind = AssertionKind.exactDate;
  EnteredCalendar calendar = EnteredCalendar.gregorian;
  AssertionEvidenceSource? source;
  DateTextState startText = const DateTextState();
  DateTextState endText = const DateTextState();
  HijriEntryState hijriStart = const HijriEntryState();
  HijriEntryState hijriEnd = const HijriEntryState();
  String reason = '';

  CalendarDate get today => _clock.today();

  StartAssertionRecord? get active => assertions?.active;

  List<ReviewReason> get reasons => evaluation?.reasons ?? const [];

  /// The first recorded below-nisab point after the asserted start, when
  /// the evaluator reports a conflict.
  PlanningDate? get conflictingRecord {
    final a = active;
    final e = evaluation;
    if (a == null || e == null) return null;
    if (!e.reasons.contains(ReviewReason.assertionConflict)) return null;
    for (final p in e.points) {
      if (p.date.gregorian.isAfter(a.startDate) &&
          p.classification == Classification.below) {
        return p.date;
      }
    }
    return null;
  }

  Future<void> load() async {
    loading = true;
    _notify();
    final read = await _planning.readStartAssertions();
    final timeline = await _planning.readTimeline();
    final revision = await _planning.currentPlanningRevision();
    switch ((read, timeline, revision)) {
      case (
        PlanningAvailable(value: final a),
        PlanningAvailable(value: final t),
        PlanningAvailable(value: final r),
      ):
        assertions = a;
        evaluation = t.evaluation;
        _revision = r;
        unavailable = null;
      case (PlanningUnavailable(:final code), _, _):
      case (_, PlanningUnavailable(:final code), _):
      case (_, _, PlanningUnavailable(:final code)):
        unavailable = code;
    }
    loading = false;
    _notify();
  }

  void update(void Function(StartDateViewModel vm) change) {
    change(this);
    saved = false;
    _notify();
  }

  EnteredDate? _entered(DateTextState gregorian, HijriEntryState hijri) =>
      switch (calendar) {
        EnteredCalendar.gregorian => switch (gregorian.confirmed) {
          final c? => GregorianEntry(c.date),
          null => null,
        },
        EnteredCalendar.hijri => switch (hijri.date) {
          final h? => HijriEntry(h),
          null => null,
        },
      };

  Future<bool> save() async {
    final revision = _revision;
    if (busy || revision == null) return false;
    final start = _entered(startText, hijriStart);
    final end = kind == AssertionKind.dateRange
        ? _entered(endText, hijriEnd)
        : null;
    final errors = <String, FieldErrorCode>{
      if (start == null) 'start': FieldErrorCode.required,
      if (kind == AssertionKind.dateRange && end == null)
        'end': FieldErrorCode.required,
      if (source == null) 'evidenceSource': FieldErrorCode.required,
      if (reason.trim().isEmpty) 'reason': FieldErrorCode.required,
    };
    if (errors.isNotEmpty) {
      feedback = PlanningFeedback(fields: errors);
      _notify();
      return false;
    }
    final payload = AssertStartDatePayload(
      assertionId: _assertionId,
      assertionKind: kind,
      start: start,
      end: end,
      evidenceSource: source,
      reason: reason.trim(),
      priorId: active?.id,
    );
    return _submit('assert', payload, revision);
  }

  Future<bool> withdraw(String why) async {
    final revision = _revision;
    final prior = active;
    if (busy || revision == null || prior == null) return false;
    return _submit(
      'withdraw',
      WithdrawStartAssertionPayload(
        assertionId: _assertionId,
        priorId: prior.id,
        reason: why,
      ),
      revision,
    );
  }

  Future<bool> _submit(
    String step,
    PlanningPayload payload,
    int revision,
  ) async {
    busy = true;
    feedback = const PlanningFeedback();
    _notify();
    try {
      final result = await _planning.submit(
        PlanningCommand(
          id: _ids.forPayload(step, payload),
          expectedPlanningRevision: revision,
          payload: payload,
        ),
      );
      if (result is PlanningCommitted || result is PlanningAlreadyCommitted) {
        _ids.clear(step);
        _assertionId = _planning.newId();
        reason = '';
        saved = true;
        await load();
        return true;
      }
      feedback = PlanningFeedback.fromResult(result);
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

class StartDateScreen extends StatefulWidget {
  const StartDateScreen({
    super.key,
    required this.planning,
    required this.clock,
  });

  final ZakatPlanningService planning;
  final Clock clock;

  @override
  State<StartDateScreen> createState() => _StartDateScreenState();
}

class _StartDateScreenState extends State<StartDateScreen> {
  late final StartDateViewModel _vm = StartDateViewModel(
    planning: widget.planning,
    clock: widget.clock,
  )..load();
  final TextEditingController _reason = TextEditingController();
  int _generation = 0;

  @override
  void dispose() {
    _vm.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() => whenSubmissionAllowed(context, () async {
    final ok = await _vm.save();
    if (ok) {
      _reason.clear();
      setState(() {
        _generation++;
        _vm
          ..startText = const DateTextState()
          ..endText = const DateTextState()
          ..hijriStart = const HijriEntryState()
          ..hijriEnd = const HijriEntryState();
      });
    }
    return ok;
  });

  Future<void> _withdraw() async {
    final l10n = AppLocalizations.of(context);
    final reason = await askReason(
      context,
      title: l10n.zakatPlanningWithdrawStartTitle,
      body: l10n.zakatPlanningWithdrawKeeps,
      action: l10n.zakatPlanningWithdrawStartAction,
    );
    if (reason == null || !mounted) return;
    await whenSubmissionAllowed(context, () => _vm.withdraw(reason));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlanningScaffold(
      title: l10n.zakatPlanningStartDateTitle,
      policyId: widget.planning.policy.id,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _body(context, l10n),
      ),
    );
  }

  String? _error(AppLocalizations l10n, String field) {
    final code = _vm.feedback.fields[field];
    if (code == null) return null;
    if (field == 'reason' && code == FieldErrorCode.required) {
      return l10n.zakatPlanningReasonRequired;
    }
    return fieldErrorText(l10n, code);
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
    final view = vm.assertions;
    if (view == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    final active = view.active;
    final conflict = vm.conflictingRecord;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.zakatPlanningStartQuestion,
            key: StartDateKeys.question,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        PlanningReasons(
          reasons: [
            for (final r in vm.reasons)
              if (r == ReviewReason.startUnknown ||
                  r == ReviewReason.assertionConflict ||
                  r == ReviewReason.anniversaryBeforeRecords)
                r,
          ],
          issues: const [],
        ),
        const SizedBox(height: 8),
        SectionHeading(l10n.zakatPlanningRecordsStartHeading),
        KeyedSubtree(
          key: StartDateKeys.inferred,
          child: view.inferredStart == null
              ? Text(l10n.zakatPlanningInferredNone)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PlanningDateView(
                      view.inferredStart!,
                      prefix: l10n.zakatPlanningInferredStart,
                    ),
                    Text(
                      l10n.zakatPlanningEvidenceIndicator(
                        l10n.zakatPlanningEvidenceSupportedByRecords,
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        SectionHeading(l10n.zakatPlanningYourStartHeading),
        KeyedSubtree(
          key: StartDateKeys.assertion,
          child: active == null
              ? Text(l10n.zakatPlanningAssertionNone)
              : _assertion(context, l10n, active),
        ),
        if (conflict != null)
          Padding(
            key: StartDateKeys.conflict,
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ErrorLine(
                  reviewReasonText(l10n, ReviewReason.assertionConflict),
                ),
                PlanningDateView(
                  conflict,
                  prefix: l10n.zakatPlanningConflictRecord,
                ),
              ],
            ),
          ),
        if (view.window case final w?)
          Padding(
            key: StartDateKeys.window,
            padding: const EdgeInsets.only(top: 8),
            child: PlanningStatusLine(
              icon: Icons.event_outlined,
              text: l10n.zakatPlanningWindow(
                planningDateText(context, w.from),
                planningDateText(context, w.to),
              ),
            ),
          ),
        if (active != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: StartDateKeys.withdraw,
              onPressed: vm.busy ? null : _withdraw,
              icon: const Icon(Icons.undo),
              label: Text(l10n.zakatPlanningWithdrawStartAction),
            ),
          ),
        const SizedBox(height: 16),
        ..._form(context, l10n),
        const SizedBox(height: 16),
        SectionHeading(l10n.zakatPlanningHistoryHeading),
        Column(
          key: StartDateKeys.history,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in view.history.reversed)
              _historyItem(context, l10n, r, view),
          ],
        ),
      ],
    );
  }

  Widget _assertion(
    BuildContext context,
    AppLocalizations l10n,
    StartAssertionRecord a,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(_dates(context, l10n, a)),
      Text(
        l10n.zakatPlanningConvention(a.conventionId),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      Text(
        l10n.zakatPlanningEvidenceIndicator(
          l10n.zakatPlanningEvidenceUserAttested,
        ),
      ),
      Text(
        l10n.zakatPlanningAssertionSource(
          assertionSourceText(l10n, a.evidenceSource),
        ),
      ),
      Text(l10n.zakatPlanningAssertionReason(a.reason)),
    ],
  );

  String _dates(
    BuildContext context,
    AppLocalizations l10n,
    StartAssertionRecord a,
  ) => switch (a.end) {
    null => l10n.zakatPlanningAssertionExact(
      planningDateText(context, a.start),
    ),
    final end => l10n.zakatPlanningAssertionRange(
      planningDateText(context, a.start),
      planningDateText(context, end),
    ),
  };

  Widget _historyItem(
    BuildContext context,
    AppLocalizations l10n,
    StartAssertionRecord r,
    StartAssertionsView view,
  ) {
    final superseded = view.history.any((o) => o.priorId == r.id);
    return MergeSemantics(
      key: StartDateKeys.record(r.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (r.state == AssertionState.withdrawn)
              Text(l10n.zakatPlanningWithdrawn(r.reason))
            else ...[
              Text(_dates(context, l10n, r)),
              Text(
                l10n.zakatPlanningAssertionSource(
                  assertionSourceText(l10n, r.evidenceSource),
                ),
              ),
              Text(l10n.zakatPlanningAssertionReason(r.reason)),
            ],
            Text(
              superseded
                  ? l10n.zakatPlanningAssertionSuperseded
                  : r.id == view.active?.id
                  ? l10n.zakatPlanningInUse
                  : '',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _form(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    final startError = _error(l10n, 'start');
    final endError = _error(l10n, 'end');
    final sourceError = _error(l10n, 'evidenceSource');
    Widget dateEntry({
      required Key key,
      required Key hijriKey,
      required String label,
      required DateTextState gregorian,
      required HijriEntryState hijri,
      required ValueChanged<DateTextState> onGregorian,
      required ValueChanged<HijriEntryState> onHijri,
    }) => KeyedSubtree(
      key: ValueKey<String>('date-entry-$key-$_generation-${vm.calendar.name}'),
      child: switch (vm.calendar) {
        EnteredCalendar.gregorian => Column(
          key: key,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label),
            DateTextField(
              state: gregorian,
              enabled: !vm.busy,
              onChanged: onGregorian,
            ),
          ],
        ),
        EnteredCalendar.hijri => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PrivateTextField(
              key: hijriKey,
              enabled: !vm.busy,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: [label, l10n.zakatPlanningHijriLabel].join(' · '),
                helperText: l10n.zakatPlanningHijriHelper,
                errorText: !hijri.isEmpty && hijri.resolved == null
                    ? l10n.zakatPlanningHijriInvalid
                    : null,
              ),
              onChanged: (t) => onHijri(HijriEntryState(t)),
            ),
            if (hijri.resolved case final r?)
              Text(
                l10n.zakatPlanningHijriReadsAs(
                  hijriText(l10n, r.hijri),
                  formatDate(context, r.gregorian),
                ),
              ),
          ],
        ),
      },
    );
    return [
      SectionHeading(
        vm.active == null
            ? l10n.zakatPlanningSaveStartAction
            : l10n.zakatPlanningReviseStartAction,
      ),
      FeedbackList(
        vm.feedback.generalMessages(
          l10n,
          shownFields: const {'start', 'end', 'evidenceSource', 'reason'},
        ),
      ),
      if (vm.saved) Text(l10n.zakatPlanningSaved),
      Text(l10n.zakatPlanningKindHeading),
      RadioGroup<AssertionKind>(
        groupValue: vm.kind,
        onChanged: (k) {
          if (!vm.busy && k != null) vm.update((v) => v.kind = k);
        },
        child: Column(
          children: [
            for (final (k, text) in [
              (AssertionKind.exactDate, l10n.zakatPlanningKindExact),
              (AssertionKind.dateRange, l10n.zakatPlanningKindRange),
            ])
              RadioListTile<AssertionKind>(
                key: StartDateKeys.kind(k),
                value: k,
                contentPadding: EdgeInsets.zero,
                title: Text(text),
              ),
          ],
        ),
      ),
      Text(l10n.zakatPlanningCalendarHeading),
      RadioGroup<EnteredCalendar>(
        groupValue: vm.calendar,
        onChanged: (c) {
          if (!vm.busy && c != null) vm.update((v) => v.calendar = c);
        },
        child: Column(
          children: [
            for (final (c, text) in [
              (EnteredCalendar.gregorian, l10n.zakatPlanningCalendarGregorian),
              (EnteredCalendar.hijri, l10n.zakatPlanningCalendarHijri),
            ])
              RadioListTile<EnteredCalendar>(
                key: StartDateKeys.calendar(c),
                value: c,
                contentPadding: EdgeInsets.zero,
                title: Text(text),
              ),
          ],
        ),
      ),
      dateEntry(
        key: StartDateKeys.startDate,
        hijriKey: StartDateKeys.hijriStart,
        label: vm.kind == AssertionKind.dateRange
            ? l10n.zakatPlanningRangeFromLabel
            : l10n.zakatPlanningStartDateTitle,
        gregorian: vm.startText,
        hijri: vm.hijriStart,
        onGregorian: (s) => vm.update((v) => v.startText = s),
        onHijri: (s) => vm.update((v) => v.hijriStart = s),
      ),
      if (startError != null) ErrorLine(startError),
      if (vm.kind == AssertionKind.dateRange) ...[
        dateEntry(
          key: StartDateKeys.endDate,
          hijriKey: StartDateKeys.hijriEnd,
          label: l10n.zakatPlanningRangeToLabel,
          gregorian: vm.endText,
          hijri: vm.hijriEnd,
          onGregorian: (s) => vm.update((v) => v.endText = s),
          onHijri: (s) => vm.update((v) => v.hijriEnd = s),
        ),
        if (endError != null) ErrorLine(endError),
      ],
      const SizedBox(height: 8),
      Text(l10n.zakatPlanningSourceHeading),
      if (sourceError != null) ErrorLine(sourceError),
      RadioGroup<AssertionEvidenceSource>(
        groupValue: vm.source,
        onChanged: (s) {
          if (!vm.busy && s != null) vm.update((v) => v.source = s);
        },
        child: Column(
          children: [
            for (final s in AssertionEvidenceSource.values)
              RadioListTile<AssertionEvidenceSource>(
                key: StartDateKeys.source(s),
                value: s,
                contentPadding: EdgeInsets.zero,
                title: Text(assertionSourceText(l10n, s)),
              ),
          ],
        ),
      ),
      PrivateTextField(
        key: StartDateKeys.reason,
        controller: _reason,
        enabled: !vm.busy,
        decoration: InputDecoration(
          labelText: l10n.zakatPlanningReasonLabel,
          errorText: _error(l10n, 'reason'),
        ),
        onChanged: (t) => vm.update((v) => v.reason = t),
      ),
      const SizedBox(height: 12),
      FilledButton(
        key: StartDateKeys.save,
        onPressed: vm.busy ? null : _save,
        child: Text(
          vm.active == null
              ? l10n.zakatPlanningSaveStartAction
              : l10n.zakatPlanningReviseStartAction,
        ),
      ),
    ];
  }
}
