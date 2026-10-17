/// Updating an account to a new total: a valuation (an investment's value)
/// or a reconciliation (a statement balance). The user enters the absolute
/// total; the app derives the adjustment from the covered history, so the
/// total is never added as a deposit and never counts as income. Same-day
/// movements of unknown order must be marked as included in the total or
/// not before it can be saved; until then it stays a draft.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/draft_repository.dart';
import '../domain/accounts.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/observations.dart';
import '../domain/revisions.dart';
import 'command_ids.dart';
import 'entry_screen.dart' show entryTypeText;
import 'issue_text.dart';
import 'ledger_format.dart';
import 'open_editors.dart';
import 'transfer_screen.dart' show ChangePreviewCard;
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class ObservationKeys {
  static const target = ValueKey<String>('observation-target');
  static const reason = ValueKey<String>('observation-reason');
  static const preview = ValueKey<String>('observation-preview');
  static const confirm = ValueKey<String>('observation-confirm');
  static const adjustment = ValueKey<String>('observation-adjustment');

  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('observation-account-${id.value}');
  static ValueKey<String> kind(ObservationKind k) =>
      ValueKey<String>('observation-kind-${k.name}');
}

/// Asks, for each same-day movement of unknown order, whether a total
/// includes it.
class CoverageChooser extends StatelessWidget {
  const CoverageChooser({
    super.key,
    required this.movements,
    required this.included,
    required this.onChanged,
    required this.names,
  });

  final List<OperationView> movements;

  /// Null is "not answered yet".
  final Map<OperationId, bool> included;
  final void Function(OperationId id, bool include) onChanged;
  final Map<String, String> names;

  static ValueKey<String> includeKey(OperationId id) =>
      ValueKey<String>('coverage-include-${id.value}');
  static ValueKey<String> excludeKey(OperationId id) =>
      ValueKey<String>('coverage-exclude-${id.value}');

  String _describe(
    BuildContext context,
    AppLocalizations l10n,
    OperationView m,
  ) => [
    entryTypeText(l10n, m.active.type),
    for (final mv in m.active.movements)
      l10n.historyMovement(
        names[mv.accountId.value] ?? '',
        formatMoney(context, mv.amount),
      ),
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.coverageHeading),
        Text(l10n.coverageExplanation),
        for (final m in movements) ...[
          const SizedBox(height: 8),
          Text(
            _describe(context, l10n, m),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          RadioGroup<bool>(
            groupValue: included[m.active.operationId],
            onChanged: (v) {
              if (v != null) onChanged(m.active.operationId, v);
            },
            child: Column(
              children: [
                // Each choice names its movement for screen readers.
                RadioListTile<bool>(
                  key: includeKey(m.active.operationId),
                  value: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.coverageIncluded,
                    semanticsLabel: [
                      l10n.coverageIncluded,
                      _describe(context, l10n, m),
                    ].join(', '),
                  ),
                ),
                RadioListTile<bool>(
                  key: excludeKey(m.active.operationId),
                  value: false,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.coverageExcluded,
                    semanticsLabel: [
                      l10n.coverageExcluded,
                      _describe(context, l10n, m),
                    ].join(', '),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Coverage answers as kept form fields (`in.<operation>`: `1` happened
/// before, `0` after), capped to leave room for the other fields.
Map<String, String> coverageFields(CoverageState coverage) => {
  for (final e in coverage.included.entries.take(48))
    'in.${e.key.value}': e.value ? '1' : '0',
};

void restoreCoverageFields(CoverageState coverage, Map<String, String> f) {
  for (final e in f.entries) {
    if (e.key.startsWith('in.')) {
      coverage.included[OperationId(e.key.substring(3))] = e.value == '1';
    }
  }
}

/// Coverage review shared by observations and sales: which same-day
/// movements the service asked about, and the user's answers.
final class CoverageState {
  List<OperationView> pending = const [];
  final Map<OperationId, bool> included = {};

  bool get complete =>
      pending.every((m) => included.containsKey(m.active.operationId));

  ObservationCoverage get coverage => ObservationCoverage(
    included: [
      for (final e in included.entries)
        if (e.value) e.key,
    ],
    excluded: [
      for (final e in included.entries)
        if (!e.value) e.key,
    ],
  );

  /// Loads the movements an `unresolvedCoverage` review names (after the
  /// observation's own ID). True when there is something to answer.
  Future<bool> askFor(
    LedgerService service,
    List<ReviewIssue> issues,
    OperationId self,
  ) async {
    final ids = <OperationId>{
      for (final i in issues)
        if (i.code == ReviewIssueCode.unresolvedCoverage)
          for (final s in i.subjects)
            if (OperationId(s) != self) OperationId(s),
    };
    if (ids.isEmpty) return false;
    final views = <OperationView>[];
    for (final id in ids) {
      if (await service.readOperation(id) case final v?) views.add(v);
    }
    pending = [
      ...pending.where((p) => !ids.contains(p.active.operationId)),
      ...views,
    ];
    return views.isNotEmpty;
  }
}

class ObservationViewModel extends ChangeNotifier {
  ObservationViewModel({
    required this._service,
    required this._clock,
    this.accountId,
    this.draftId,
    CalendarDate? date,
  }) : date = date ?? _clock.today();

  final LedgerService _service;
  final Clock _clock;
  final String? draftId;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  late DraftedCommand _drafted;
  LedgerView? _view;
  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  bool done = false;
  bool _disposed = false;
  FormFeedback feedback = const FormFeedback();

  AccountId? accountId;
  ObservationKind kind = ObservationKind.valuation;
  String targetText = '';
  CalendarDate date;
  String reason = '';
  final CoverageState coverage = CoverageState();
  CorrectionPreview? preview;

  /// The derived adjustment after saving.
  Money? savedAdjustment;

  OperationId get observationId => OperationId(_drafted.commandId.value);

  List<Account> get accounts => [
    for (final a in _view?.routineAccounts ?? const <AccountView>[]) a.account,
  ]..sort((a, b) => a.name.compareTo(b.name));

  AccountView? get account =>
      accountId == null ? null : _view?.account(accountId!);

  Map<String, String> get names => {
    for (final a in _view?.accounts ?? const <AccountView>[])
      a.account.id.value: a.account.name,
  };

  /// The adjustment the preview derives for this observation.
  Money? get previewAdjustment {
    for (final c in preview?.adjustmentChanges ?? const <AdjustmentChange>[]) {
      if (c.observationId == observationId) return c.after;
    }
    return null;
  }

  Future<void> load() async {
    try {
      LedgerDraft? resumed;
      if (draftId case final id?) {
        if (await _service.lookupDraft(id) case DraftFound(:final draft)) {
          resumed = draft;
          if (draft.body case CommandDraftBody(
            payload: final ObservationPayload p,
          )) {
            accountId = p.accountId;
            kind = p.observationKind;
            targetText = p.target.toDecimalString();
            date = p.effectiveDate.date;
            reason = p.reason ?? '';
            for (final id in p.coverage.included) {
              coverage.included[id] = true;
            }
            for (final id in p.coverage.excluded) {
              coverage.included[id] = false;
            }
          } else if (draft.body case FormDraftBody(
            editor: FormEditorKind.observation,
            :final fields,
          )) {
            accountId = switch (fields['account']) {
              final v? => AccountId(v),
              null => accountId,
            };
            kind =
                ObservationKind.values
                    .where((k) => k.name == fields['kind'])
                    .firstOrNull ??
                kind;
            targetText = fields['target'] ?? '';
            date = CalendarDate.tryParseIso(fields['date'] ?? '') ?? date;
            reason = fields['reason'] ?? '';
            restoreCoverageFields(coverage, fields);
          }
        }
      }
      _drafted = DraftedCommand(
        service: _service,
        clock: _clock,
        resumed: resumed,
      );
      _view = await _service.readLedgerView(asOf: date);
      unavailable = false;
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  void update(VoidCallback change) {
    final (dateBefore, accountBefore) = (date, accountId);
    change();
    if (date != dateBefore || accountId != accountBefore) {
      // Answers about same-day movements belong to one account and date.
      coverage.pending = const [];
      coverage.included.clear();
    }
    preview = null;
    feedback = const FormFeedback();
    _notify();
    if (date != dateBefore) unawaited(_reload());
  }

  int _viewRequest = 0;

  /// Reads the ledger as of the chosen date; an older response is ignored.
  Future<void> _reload() async {
    final request = ++_viewRequest;
    try {
      final v = await _service.readLedgerView(asOf: date);
      if (request != _viewRequest) return;
      _view = v;
      unavailable = false;
    } on LedgerStoreUnavailable {
      if (request == _viewRequest) unavailable = true;
    }
    _notify();
  }

  ObservationPayload? _payload() {
    final a = account;
    final errors = <String, FieldErrorCode>{};
    if (a == null) errors['accountId'] = FieldErrorCode.required;
    Money? target;
    if (a != null) {
      switch (Money.parse(targetText, a.account.currency)) {
        case MoneyOk(:final value):
          target = value;
        case MoneyFailure(:final code):
          errors['target'] = fieldErrorFromMoney(code);
      }
    }
    if (kind == ObservationKind.reconciliation && reason.trim().isEmpty) {
      errors['reason'] = FieldErrorCode.required;
    }
    if (errors.isNotEmpty || target == null) {
      feedback = FormFeedback(fields: errors);
      return null;
    }
    return ObservationPayload(
      accountId: a!.account.id,
      target: target,
      kind: kind,
      effectiveDate: EffectiveDate.dateOnly(
        date: date,
        timeZoneId: _clock.timeZoneId,
        source: DateEvidenceSource.userEntered,
      ),
      coverage: coverage.coverage,
      reason: reason.trim().isEmpty ? null : reason.trim(),
    );
  }

  Future<void> runPreview() async {
    final view = _view;
    final payload = _payload();
    if (view == null || payload == null || busy) {
      _notify();
      return;
    }
    busy = true;
    _notify();
    try {
      preview = await _service.previewSubmission(
        _drafted.command(payload, expectedRevision: view.revision),
      );
      final plan = preview!.plan;
      if (plan is PlanRejected) {
        feedback = FormFeedback.fromResult(plan.result);
        if (plan.result case NeedsReview(:final issues)) {
          await coverage.askFor(_service, issues, observationId);
        }
      }
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Saves the observation (kept as a draft if it still needs review).
  Future<bool> confirm() async {
    final view = _view;
    final payload = _payload();
    if (view == null || payload == null || busy || done) return done;
    busy = true;
    _notify();
    try {
      final result = await _drafted.submit(
        payload,
        expectedRevision: view.revision,
      );
      switch (result) {
        case Committed() || AlreadyCommitted():
          done = true;
          savedAdjustment = (await _service.readOperation(observationId))
              ?.adjustment
              ?.delta;
          return true;
        case NeedsReview(:final issues):
          feedback = FormFeedback.fromResult(result);
          await coverage.askFor(_service, issues, observationId);
          return false;
        case Conflict():
          feedback = FormFeedback.fromResult(result);
          _view = await _service.readLedgerView(asOf: date);
          // The preview belonged to the older ledger.
          preview = null;
          return false;
        default:
          feedback = FormFeedback.fromResult(result);
          return false;
      }
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Before the dataset closes for the background: keeps a complete form
  /// as its draft (never submitted), so it can be reopened.
  Future<void> flush() async {
    if (loading || done || busy || _view == null) return;
    final touched =
        accountId != null ||
        targetText.isNotEmpty ||
        reason.isNotEmpty ||
        coverage.included.isNotEmpty;
    if (!touched && _drafted.storedDraftId == null) return;
    // Half-filled text too; a complete form is rebuilt and submitted
    // under this draft's command ID.
    await _drafted.saveForm(FormEditorKind.observation, {
      'account': ?accountId?.value,
      'kind': kind.name,
      'target': targetText,
      'date': dateField(date),
      'reason': reason,
      ...coverageFields(coverage),
    });
  }

  /// The draft to reopen after the dataset reopens, if one is kept.
  String? get reopenDraftId =>
      done ? null : (_view == null ? draftId : _drafted.storedDraftId);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class ObservationScreen extends StatefulWidget {
  const ObservationScreen({
    super.key,
    required this.service,
    required this.clock,
    this.accountId,
    this.draftId,
    this.editors,
    this.editorRoute,
    this.date,
  });

  final LedgerService service;
  final Clock clock;
  final AccountId? accountId;
  final String? draftId;

  /// A prefilled date (for example a Zakat planning anniversary review
  /// asking for a value on that date); defaults to today.
  final CalendarDate? date;

  /// Where the app saves and reopens this editor around backgrounding.
  final OpenEditors? editors;

  /// The route that reopens this editor on a draft ID.
  final String? editorRoute;

  @override
  State<ObservationScreen> createState() => _ObservationScreenState();
}

class _ObservationScreenState extends State<ObservationScreen> {
  late final ObservationViewModel _vm = ObservationViewModel(
    service: widget.service,
    clock: widget.clock,
    accountId: widget.accountId,
    draftId: widget.draftId,
    date: widget.date,
  )..load();
  final TextEditingController _target = TextEditingController();
  final TextEditingController _reason = TextEditingController();
  bool _seeded = false;

  void Function()? _unregister;

  @override
  void initState() {
    super.initState();
    final route = widget.editorRoute;
    if (route != null) {
      _unregister = widget.editors?.register(
        route: route,
        flush: _vm.flush,
        draftId: () => _vm.reopenDraftId,
      );
    }
  }

  @override
  void dispose() {
    _unregister?.call();
    _vm.dispose();
    _target.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    if (await _vm.confirm() && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.observationTitle)),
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

  String? _error(AppLocalizations l10n, String field) =>
      switch (_vm.feedback.fields[field]) {
        final code? => fieldErrorText(l10n, code),
        null => null,
      };

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    if (vm.loading) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    if (!_seeded) {
      _seeded = true;
      _target.text = vm.targetText;
      _reason.text = vm.reason;
    }
    final account = vm.account;
    final preview = vm.preview;
    final adjustment = vm.previewAdjustment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.observationExplanation),
        const SizedBox(height: 12),
        FeedbackList(
          vm.feedback.generalMessages(
            l10n,
            shownFields: const {'accountId', 'target', 'reason'},
            subjectNames: vm.names,
          ),
        ),
        SectionHeading(l10n.entryAccountLabel),
        if (_error(l10n, 'accountId') case final e?) ErrorLine(e),
        RadioGroup<AccountId>(
          groupValue: vm.accountId,
          onChanged: (id) => vm.update(() => vm.accountId = id),
          child: Column(
            children: [
              for (final a in vm.accounts)
                RadioListTile<AccountId>(
                  key: ObservationKeys.account(a.id),
                  value: a.id,
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.name),
                ),
            ],
          ),
        ),
        SectionHeading(l10n.observationKindLabel),
        RadioGroup<ObservationKind>(
          groupValue: vm.kind,
          onChanged: (k) {
            if (k != null) vm.update(() => vm.kind = k);
          },
          child: Column(
            children: [
              for (final k in ObservationKind.values)
                RadioListTile<ObservationKind>(
                  key: ObservationKeys.kind(k),
                  value: k,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    k == ObservationKind.valuation
                        ? l10n.observationValuation
                        : l10n.observationReconciliation,
                  ),
                ),
            ],
          ),
        ),
        DateChoiceTile(
          label: l10n.observationDateLabel,
          date: vm.date,
          today: vm.today,
          onChanged: (d) => vm.update(() => vm.date = d),
        ),
        if (account != null)
          Text(
            l10n.observationLedgerBalance(
              formatDate(context, vm.date),
              balanceText(context, account.balance),
            ),
          ),
        PrivateTextField(
          key: ObservationKeys.target,
          controller: _target,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.observationTargetLabel,
            suffixText: account?.account.currency.code,
            errorText: _error(l10n, 'target'),
          ),
          onChanged: (v) => vm.update(() => vm.targetText = v),
        ),
        PrivateTextField(
          key: ObservationKeys.reason,
          controller: _reason,
          decoration: InputDecoration(
            labelText: vm.kind == ObservationKind.reconciliation
                ? l10n.adjustmentReasonLabel
                : l10n.rationaleLabel,
            errorText: _error(l10n, 'reason'),
          ),
          onChanged: (v) => vm.update(() => vm.reason = v),
        ),
        if (vm.coverage.pending.isNotEmpty) ...[
          const SizedBox(height: 12),
          CoverageChooser(
            movements: vm.coverage.pending,
            included: vm.coverage.included,
            names: vm.names,
            onChanged: (id, include) =>
                vm.update(() => vm.coverage.included[id] = include),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton(
          key: ObservationKeys.preview,
          onPressed: vm.busy ? null : vm.runPreview,
          child: Text(l10n.reviewChangesAction),
        ),
        if (preview != null) ...[
          const SizedBox(height: 12),
          if (adjustment != null)
            Semantics(
              key: ObservationKeys.adjustment,
              liveRegion: true,
              child: Text(
                l10n.observationDerived(formatMoney(context, adjustment)),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          Text(l10n.observationNotIncome),
          ChangePreviewCard(preview: preview, names: vm.names),
        ],
        const SizedBox(height: 12),
        FilledButton(
          key: ObservationKeys.confirm,
          onPressed: vm.busy ? null : _confirm,
          child: Text(l10n.observationSaveAction),
        ),
      ],
    );
  }
}
