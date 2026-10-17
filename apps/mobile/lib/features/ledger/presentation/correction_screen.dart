/// Correcting or voiding a confirmed record. A correction replaces the
/// details from their effective date and keeps the original version with
/// the user's reason; a void stops a mistaken record from counting and also
/// keeps it. Neither is an actual reversal (money coming back), which is a
/// new dated refund or reversal. Every change is previewed first: the
/// affected period per account, balances, derived valuation adjustments
/// (the confirmed total stays), selections that go out of date, review
/// items and totals. A ledger that changed since the preview is reloaded
/// and previewed again before anything is saved.
library;

import 'package:flutter/material.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/draft_repository.dart';
import '../domain/entries.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/observations.dart';
import '../domain/revisions.dart';
import '../domain/selections.dart';
import '../domain/transfers.dart';
import 'audit_screen.dart' show isCorrectable, revisionLines;
import 'command_ids.dart';
import 'issue_text.dart';
import 'ledger_format.dart';
import 'open_editors.dart';
import 'transfer_screen.dart' show ChangePreviewCard;
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class CorrectionKeys {
  static const amount = ValueKey<String>('correction-amount');
  static const destinationAmount = ValueKey<String>(
    'correction-destination-amount',
  );
  static const target = ValueKey<String>('correction-target');
  static const note = ValueKey<String>('correction-note');
  static const reason = ValueKey<String>('correction-reason');
  static const preview = ValueKey<String>('correction-preview');
  static const previewCard = ValueKey<String>('correction-preview-card');
  static const confirm = ValueKey<String>('correction-confirm');
  static const rateKeep = ValueKey<String>('correction-rate-keep');
  static const rateEdit = ValueKey<String>('correction-rate-edit');
  static const rateRemove = ValueKey<String>('correction-rate-remove');
  static const rate = ValueKey<String>('correction-rate');
  static const rateSource = ValueKey<String>('correction-rate-source');
}

/// What a transfer correction does with the rate the user supplied.
enum RateChoice { keep, edit, remove }

/// Route arguments: the record to correct, or to void.
final class CorrectionArgs {
  const CorrectionArgs(this.operationId, {this.voiding = false});

  final OperationId operationId;
  final bool voiding;
}

/// Which details of a record the correction screen edits.
enum _Family { entry, opening, transfer, observation, none }

_Family _familyOf(OperationRevision r) {
  if (!isCorrectable(r)) return _Family.none;
  if (r.observation != null) return _Family.observation;
  if (r.transfer != null) return _Family.transfer;
  if (r.type == EntryType.opening) return _Family.opening;
  return _Family.entry;
}

RoutineEntryType? _routineOf(EntryType type) => switch (type) {
  EntryType.income => RoutineEntryType.income,
  EntryType.expense => RoutineEntryType.expense,
  EntryType.refund => RoutineEntryType.refund,
  EntryType.reversal => RoutineEntryType.reversal,
  _ => null,
};

String _magnitude(Money m) => m.toDecimalString().replaceFirst('-', '');

class CorrectionViewModel extends ChangeNotifier {
  CorrectionViewModel({
    required this._service,
    required this._clock,
    this.operationId,
    this.voiding = false,
    this.draftId,
  });

  final LedgerService _service;
  final Clock _clock;
  final String? draftId;

  /// The record (from the route, or from the resumed draft).
  OperationId? operationId;

  /// Void rather than correct.
  bool voiding;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  OperationView? operation;
  Map<String, String> names = const {};
  DraftedCommand? _drafted;
  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  bool done = false;
  bool _disposed = false;
  FormFeedback feedback = const FormFeedback();

  /// The ledger changed after the preview; it was reloaded and previewed
  /// again.
  bool reloaded = false;

  String amountText = '';
  String destinationAmountText = '';
  String targetText = '';
  CalendarDate? date;
  String note = '';
  String reason = '';

  /// The supplied rate of a transfer: kept (only valid on its own date),
  /// re-entered for the record's date under a new evidence record, or
  /// removed.
  RateChoice rateChoice = RateChoice.keep;
  String rateText = '';
  String rateSource = '';
  DateTime? _rateRecordedAt;

  CorrectionPreview? preview;

  /// The rate supplied with the transfer's current version, if any.
  RateEvidence? get originalRate => operation?.transfer?.suppliedRate;

  bool get missing =>
      !loading && !unavailable && (operation == null || operationId == null);

  bool get editable =>
      !voiding &&
      operation != null &&
      _familyOf(operation!.active) != _Family.none;

  _Family get _family =>
      operation == null ? _Family.none : _familyOf(operation!.active);

  bool get isEntryLike =>
      _family == _Family.entry || _family == _Family.opening;
  bool get isTransfer => _family == _Family.transfer;
  bool get isObservation => _family == _Family.observation;

  /// A transfer between unlike currencies keeps both amounts.
  bool get crossCurrency {
    final t = operation?.transfer;
    return t != null &&
        t.sourceAmount.currency.code != t.destinationAmount.currency.code;
  }

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      LedgerDraft? resumed;
      CommandPayload? kept;
      if (draftId case final id?) {
        if (await _service.lookupDraft(id) case DraftFound(:final draft)) {
          if (draft.body case CommandDraftBody(:final payload)) {
            switch (payload) {
              case ReviseOperationPayload(:final operationId, :final reason):
                this.operationId = operationId;
                this.reason = reason;
                voiding = false;
                resumed = draft;
                kept = payload.replacement;
              case VoidOperationPayload(:final operationId, :final reason):
                this.operationId = operationId;
                this.reason = reason;
                voiding = true;
                resumed = draft;
            }
          }
        }
      }
      final id = operationId;
      if (id != null) {
        operation = await _service.readOperation(id);
        final view = await _service.readLedgerView(asOf: today);
        names = {
          for (final a in view.accounts) a.account.id.value: a.account.name,
        };
        if (operation != null) _fill(operation!.active, kept);
      }
      _drafted ??= DraftedCommand(
        service: _service,
        clock: _clock,
        resumed: resumed,
      );
      unavailable = false;
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Fills the form from the current version, or from a kept replacement.
  void _fill(OperationRevision active, CommandPayload? kept) {
    if (date != null) return; // Keep the user's edits across reloads.
    date = active.effectiveDate.date;
    note = active.note ?? '';
    switch (kept) {
      case EntryPayload p:
        amountText = p.amount.toDecimalString();
        date = p.effectiveDate.date;
        note = p.note ?? '';
        return;
      case OpeningPayload p:
        amountText = p.amount.toDecimalString();
        date = p.effectiveDate.date;
        note = p.note ?? '';
        return;
      case TransferPayload p:
        amountText = p.sourceAmount.toDecimalString();
        destinationAmountText = p.destinationAmount?.toDecimalString() ?? '';
        date = p.effectiveDate.date;
        note = p.note ?? '';
        _fillRate(active.transfer?.suppliedRate, p.suppliedRate);
        return;
      case ObservationPayload p:
        targetText = p.target.toDecimalString();
        date = p.effectiveDate.date;
        note = p.note ?? '';
        return;
      case _:
        break;
    }
    if (active.transfer case final t?) {
      amountText = t.sourceAmount.toDecimalString();
      destinationAmountText = t.destinationAmount.toDecimalString();
      _fillRate(t.suppliedRate, t.suppliedRate);
    } else if (active.observation case final o?) {
      targetText = o.target.toDecimalString();
    } else if (active.movements.isNotEmpty) {
      amountText = _magnitude(active.movements.first.amount);
    }
  }

  /// The rate fields for [original], from a kept replacement [kept].
  void _fillRate(RateEvidence? original, RateEvidence? kept) {
    if (original == null) return;
    rateChoice = kept == null
        ? RateChoice.remove
        : kept.id == original.id
        ? RateChoice.keep
        : RateChoice.edit;
    final shown = kept ?? original;
    rateText = plainDecimal(shown.rate.quotePerBase) ?? '';
    rateSource = shown.source;
  }

  void update(VoidCallback change) {
    change();
    // A changed rate is new evidence recorded now.
    _rateRecordedAt = null;
    preview = null;
    reloaded = false;
    feedback = const FormFeedback();
    _notify();
  }

  /// The effective date: unchanged evidence when the date is unchanged.
  EffectiveDate _effectiveDate(OperationRevision active) {
    final chosen = date ?? active.effectiveDate.date;
    if (chosen == active.effectiveDate.date) return active.effectiveDate;
    return EffectiveDate.dateOnly(
      date: chosen,
      // The record keeps its own time zone; a device time-zone change
      // never rewrites it.
      timeZoneId: active.effectiveDate.timeZoneId,
      source: DateEvidenceSource.userEntered,
    );
  }

  /// The correction or void payload, or null with the reasons in
  /// [feedback].
  CommandPayload? _payload() {
    final op = operation;
    final id = operationId;
    if (op == null || id == null) return null;
    final active = op.active;
    final errors = <String, FieldErrorCode>{};
    final trimmed = reason.trim();
    if (trimmed.isEmpty) errors['reason'] = FieldErrorCode.required;
    if (voiding) {
      if (errors.isNotEmpty) {
        feedback = FormFeedback(fields: errors);
        return null;
      }
      return VoidOperationPayload(
        operationId: id,
        baseRevision: active.revision,
        reason: trimmed,
      );
    }
    Money? parse(String field, String text, Currency currency) {
      if (text.trim().isEmpty) {
        errors[field] = FieldErrorCode.required;
        return null;
      }
      final parsed = field == 'target'
          ? Money.parse(text, currency)
          : Money.parseMagnitude(text, currency);
      switch (parsed) {
        case MoneyOk(:final value):
          return value;
        case MoneyFailure(:final code):
          errors[field] = fieldErrorFromMoney(code);
          return null;
      }
    }

    final effectiveDate = _effectiveDate(active);
    final trimmedNote = note.trim().isEmpty ? null : note.trim();
    CommandPayload? replacement;
    switch (_family) {
      case _Family.entry:
        final m = active.movements.first;
        final amount = parse('amount', amountText, m.amount.currency);
        final type = _routineOf(active.type);
        if (amount != null && type != null) {
          replacement = EntryPayload(
            type: type,
            accountId: m.accountId,
            amount: amount,
            effectiveDate: effectiveDate,
            source: active.source,
            categoryId: active.categoryId,
            note: trimmedNote,
            linkedOperationId: active.linkedOperationId,
            offsetsEntryType: active.offsetsEntryType,
          );
        }
      case _Family.opening:
        final m = active.movements.first;
        final amount = parse('amount', amountText, m.amount.currency);
        if (amount != null) {
          replacement = OpeningPayload(
            accountId: m.accountId,
            amount: amount,
            effectiveDate: effectiveDate,
            coverage: active.openingCoverage,
            note: trimmedNote,
          );
        }
      case _Family.transfer:
        final t = active.transfer!;
        final amount = parse('amount', amountText, t.sourceAmount.currency);
        final received = crossCurrency
            ? parse(
                'destinationAmount',
                destinationAmountText,
                t.destinationAmount.currency,
              )
            : null;
        final supplied = _suppliedRate(t.suppliedRate, effectiveDate, errors);
        if (amount != null && (!crossCurrency || received != null)) {
          replacement = TransferPayload(
            source: t.source,
            destination: t.destination,
            sourceAmount: amount,
            destinationAmount: received,
            effectiveDate: effectiveDate,
            fee: t.fee,
            feeAccountId: t.feeAccountId,
            suppliedRate: supplied,
            note: trimmedNote,
          );
        }
      case _Family.observation:
        final o = active.observation!;
        final target = parse('target', targetText, o.target.currency);
        if (target != null) {
          replacement = ObservationPayload(
            accountId: o.accountId,
            target: target,
            kind: o.kind,
            effectiveDate: effectiveDate,
            coverage: o.coverage,
            note: trimmedNote,
          );
        }
      case _Family.none:
        errors['replacement'] = FieldErrorCode.notAllowedForMode;
    }
    if (errors.isNotEmpty || replacement == null) {
      feedback = FormFeedback(fields: errors);
      return null;
    }
    return ReviseOperationPayload(
      operationId: id,
      baseRevision: active.revision,
      reason: trimmed,
      replacement: replacement,
    );
  }

  /// The rate the corrected transfer carries. A kept rate stays valid only
  /// on its own date; a re-entered one is new evidence for the record's
  /// date under its own ID.
  RateEvidence? _suppliedRate(
    RateEvidence? original,
    EffectiveDate effectiveDate,
    Map<String, FieldErrorCode> errors,
  ) {
    if (original == null) return null;
    switch (rateChoice) {
      case RateChoice.remove:
        return null;
      case RateChoice.keep:
        if (original.asOf != effectiveDate.date) {
          errors['suppliedRate'] = FieldErrorCode.invalidDate;
        }
        return original;
      case RateChoice.edit:
        final ratio = Ratio.parseDecimal(rateText.trim());
        final rate = ratio is MoneyOk<Ratio>
            ? FxRate.of(original.rate.base, original.rate.quote, ratio.value)
            : null;
        if (rate is! MoneyOk<FxRate>) {
          errors['suppliedRateValue'] = FieldErrorCode.invalidFormat;
          return null;
        }
        if (rateSource.trim().isEmpty) {
          errors['rateSource'] = FieldErrorCode.required;
          return null;
        }
        return RateEvidence(
          id: '${_drafted!.commandId.value}fx',
          rate: rate.value,
          asOf: effectiveDate.date,
          origin: RateOrigin.userSupplied,
          source: rateSource.trim(),
          recordedAtUtc: _rateRecordedAt ??= _clock.nowUtc(),
        );
    }
  }

  /// Shows what the change would do. Writes nothing. A preview against an
  /// older ledger reloads the record and previews again.
  Future<void> runPreview() async {
    if (busy) return;
    final payload = _payload();
    final op = operation;
    final drafted = _drafted;
    if (payload == null || op == null || drafted == null) {
      _notify();
      return;
    }
    busy = true;
    _notify();
    try {
      var result = await _service.previewCorrection(
        drafted.command(payload, expectedRevision: op.revision),
      );
      if (_isStale(result.plan)) {
        // Reload (keeping the user's edits) and preview the new ledger.
        await _reloadOperation();
        final again = _payload();
        if (again == null || operation == null) return;
        result = await _service.previewCorrection(
          drafted.command(again, expectedRevision: operation!.revision),
        );
        reloaded = true;
      }
      preview = result;
      final plan = result.plan;
      feedback = plan is PlanRejected
          ? FormFeedback.fromResult(plan.result)
          : const FormFeedback();
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
    } finally {
      busy = false;
      _notify();
    }
  }

  static bool _isStale(CommandPlan plan) =>
      plan is PlanRejected &&
      plan.result is Conflict &&
      (plan.result as Conflict).reason == ConflictReason.staleRevision;

  Future<void> _reloadOperation() async {
    final id = operationId;
    if (id == null) return;
    operation = await _service.readOperation(id);
  }

  /// Saves the previewed change (kept as a draft if it still needs review).
  Future<bool> confirm() async {
    final shown = preview;
    final op = operation;
    final drafted = _drafted;
    if (shown == null || !shown.canSubmit || op == null || drafted == null) {
      return done;
    }
    if (busy || done) return done;
    final payload = _payload();
    if (payload == null) {
      _notify();
      return false;
    }
    busy = true;
    _notify();
    try {
      // An earlier attempt whose outcome was not confirmed may have
      // committed: its receipt answers first, so nothing is applied twice
      // and an edited form never meets a reused command ID.
      if (_uncertain case final earlier?) {
        final check = await _service.previewSubmission(earlier);
        _uncertain = null;
        if (check.plan case PlanRejected(result: AlreadyCommitted())) {
          maybeSaved = false;
          done = true;
          return true;
        }
      }
      final result = await drafted.submit(
        payload,
        expectedRevision: shown.basedOn,
      );
      switch (result) {
        case Committed() || AlreadyCommitted():
          maybeSaved = false;
          done = true;
          return true;
        case StorageUnavailable():
          _markUncertain(
            drafted.command(payload, expectedRevision: shown.basedOn),
          );
          feedback = FormFeedback.fromResult(result);
          return false;
        case Conflict(reason: ConflictReason.staleRevision):
          // Never saved against a ledger the user did not review.
          await _reloadOperation();
          busy = false;
          await runPreview();
          reloaded = true;
          return false;
        default:
          feedback = FormFeedback.fromResult(result);
          return false;
      }
    } on LedgerStoreUnavailable {
      _markUncertain(drafted.command(payload, expectedRevision: shown.basedOn));
      feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// The last attempt whose outcome storage could not confirm.
  LedgerCommand? _uncertain;

  /// Shown after such an attempt: it may already be saved.
  bool maybeSaved = false;

  void _markUncertain(LedgerCommand command) {
    _uncertain = command;
    maybeSaved = true;
  }

  /// The unconfirmed attempt, for tests that make it land.
  @visibleForTesting
  LedgerCommand? get uncertainCommand => _uncertain;

  /// Before the dataset closes for the background: keeps a complete form
  /// as its draft (never submitted), so it can be reopened.
  Future<void> flush() async {
    final drafted = _drafted;
    if (loading || done || busy || drafted == null) return;
    final shown = feedback;
    final payload = _payload();
    feedback = shown;
    if (payload != null) await drafted.save(payload);
  }

  /// The draft to reopen after the dataset reopens, if one is kept.
  String? get reopenDraftId =>
      done ? null : (_drafted?.storedDraftId ?? draftId);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class CorrectionScreen extends StatefulWidget {
  const CorrectionScreen({
    super.key,
    required this.service,
    required this.clock,
    this.operationId,
    this.voiding = false,
    this.draftId,
    this.editors,
    this.editorRoute,
  });

  final LedgerService service;
  final Clock clock;
  final OperationId? operationId;
  final bool voiding;

  /// A kept correction or void draft to resume.
  final String? draftId;

  /// Where the app saves and reopens this editor around backgrounding.
  final OpenEditors? editors;

  /// The route that reopens this editor on a draft ID.
  final String? editorRoute;

  @override
  State<CorrectionScreen> createState() => _CorrectionScreenState();
}

class _CorrectionScreenState extends State<CorrectionScreen> {
  late final CorrectionViewModel _vm = CorrectionViewModel(
    service: widget.service,
    clock: widget.clock,
    operationId: widget.operationId,
    voiding: widget.voiding,
    draftId: widget.draftId,
  )..load();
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
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(_vm.voiding ? l10n.voidTitle : l10n.correctionTitle),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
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

  Widget _rateSection(
    BuildContext context,
    AppLocalizations l10n,
    RateEvidence original,
  ) {
    final vm = _vm;
    final dated = vm.feedback.fields['suppliedRate'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.correctionRateHeading),
        Text(
          l10n.fxRecordLine(
            fxRateText(context, original.rate),
            formatDate(context, original.asOf),
          ),
        ),
        Text(l10n.fxSourceLine(original.source)),
        if (dated != null)
          ErrorLine(
            dated == FieldErrorCode.invalidDate
                ? l10n.correctionRateDated(formatDate(context, original.asOf))
                : fieldErrorText(l10n, dated),
          ),
        RadioGroup<RateChoice>(
          groupValue: vm.rateChoice,
          onChanged: (c) {
            if (c != null) vm.update(() => vm.rateChoice = c);
          },
          child: Column(
            children: [
              RadioListTile<RateChoice>(
                key: CorrectionKeys.rateKeep,
                value: RateChoice.keep,
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.correctionRateKeep),
              ),
              RadioListTile<RateChoice>(
                key: CorrectionKeys.rateEdit,
                value: RateChoice.edit,
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.correctionRateEdit),
              ),
              RadioListTile<RateChoice>(
                key: CorrectionKeys.rateRemove,
                value: RateChoice.remove,
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.correctionRateRemove),
              ),
            ],
          ),
        ),
        if (vm.rateChoice == RateChoice.edit) ...[
          PrivateTextField(
            key: CorrectionKeys.rate,
            initialValue: vm.rateText,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.fxRateLabel(
                original.rate.quote.code,
                original.rate.base.code,
              ),
              errorText: _error(l10n, 'suppliedRateValue'),
            ),
            onChanged: (v) => vm.update(() => vm.rateText = v),
          ),
          PrivateTextField(
            key: CorrectionKeys.rateSource,
            initialValue: vm.rateSource,
            decoration: InputDecoration(
              labelText: l10n.fxSourceLabel,
              errorText: _error(l10n, 'rateSource'),
            ),
            onChanged: (v) => vm.update(() => vm.rateSource = v),
          ),
        ],
      ],
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    if (vm.loading && vm.operation == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    final op = vm.operation;
    if (vm.missing || op == null) return ErrorLine(l10n.auditMissing);
    final active = op.active;
    final preview = vm.preview;
    final currency = switch (active.transfer) {
      final t? => t.sourceAmount.currency.code,
      null =>
        active.observation?.target.currency.code ??
            active.movements.firstOrNull?.amount.currency.code,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(vm.voiding ? l10n.voidExplanation : l10n.correctionExplanation),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeading(l10n.auditCurrentHeading),
                  ...revisionLines(context, active, vm.names),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (vm.reloaded) ErrorLine(l10n.correctionPreviewReloaded),
        if (vm.maybeSaved) ErrorLine(l10n.correctionMaybeSaved),
        FeedbackList(
          vm.feedback.generalMessages(
            l10n,
            shownFields: const {
              'amount',
              'destinationAmount',
              'target',
              'reason',
              'suppliedRate',
              'suppliedRateValue',
              'rateSource',
            },
            subjectNames: vm.names,
          ),
        ),
        if (!vm.voiding && !vm.editable) Text(l10n.correctionNotEditable),
        if (vm.editable) ...[
          if (vm.isEntryLike || vm.isTransfer)
            PrivateTextField(
              key: CorrectionKeys.amount,
              initialValue: vm.amountText,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: vm.crossCurrency
                    ? l10n.transferSentAmountLabel
                    : l10n.entryAmountLabel,
                suffixText: currency,
                errorText: _error(l10n, 'amount'),
              ),
              onChanged: (v) => vm.update(() => vm.amountText = v),
            ),
          if (vm.isTransfer && vm.crossCurrency)
            PrivateTextField(
              key: CorrectionKeys.destinationAmount,
              initialValue: vm.destinationAmountText,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.transferReceivedAmountLabel,
                suffixText: op.transfer!.destinationAmount.currency.code,
                errorText: _error(l10n, 'destinationAmount'),
              ),
              onChanged: (v) => vm.update(() => vm.destinationAmountText = v),
            ),
          if (vm.isTransfer && vm.originalRate != null)
            _rateSection(context, l10n, vm.originalRate!),
          if (vm.isObservation)
            PrivateTextField(
              key: CorrectionKeys.target,
              initialValue: vm.targetText,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.correctionTargetLabel,
                suffixText: currency,
                errorText: _error(l10n, 'target'),
              ),
              onChanged: (v) => vm.update(() => vm.targetText = v),
            ),
          DateChoiceTile(
            label: l10n.entryDateLabel,
            date: vm.date ?? active.effectiveDate.date,
            today: vm.today,
            onChanged: (d) => vm.update(() => vm.date = d),
          ),
          PrivateTextField(
            key: CorrectionKeys.note,
            initialValue: vm.note,
            decoration: InputDecoration(labelText: l10n.rationaleLabel),
            onChanged: (v) => vm.update(() => vm.note = v),
          ),
        ],
        if (vm.voiding || vm.editable) ...[
          PrivateTextField(
            key: CorrectionKeys.reason,
            initialValue: vm.reason,
            decoration: InputDecoration(
              labelText: l10n.correctionReasonLabel,
              errorText: _error(l10n, 'reason'),
            ),
            onChanged: (v) => vm.update(() => vm.reason = v),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            key: CorrectionKeys.preview,
            onPressed: vm.busy ? null : vm.runPreview,
            child: Text(l10n.reviewChangesAction),
          ),
        ],
        if (preview != null) ...[
          const SizedBox(height: 12),
          CorrectionPreviewCard(
            key: CorrectionKeys.previewCard,
            preview: preview,
            names: vm.names,
          ),
          if (preview.canSubmit) ...[
            const SizedBox(height: 12),
            FilledButton(
              key: CorrectionKeys.confirm,
              onPressed: vm.busy ? null : _confirm,
              child: Text(
                vm.voiding
                    ? l10n.confirmVoidAction
                    : l10n.confirmCorrectionAction,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

/// The correction preview: the affected period of each account, derived
/// adjustment changes with the unchanged confirmed totals, selections that
/// go out of date and review items resolved, then the shared change
/// preview (balances, totals, selection values, new review items).
class CorrectionPreviewCard extends StatelessWidget {
  const CorrectionPreviewCard({
    super.key,
    required this.preview,
    required this.names,
  });

  final CorrectionPreview preview;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String name(AccountId id) => names[id.value] ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (preview.canSubmit)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final e in preview.affectedAccounts)
                    Text(
                      e.affectedUntil == null
                          ? l10n.previewAffectedFrom(
                              name(e.accountId),
                              formatDate(context, e.affectedFrom),
                            )
                          : l10n.previewAffectedRange(
                              name(e.accountId),
                              formatDate(context, e.affectedFrom),
                              formatDate(context, e.affectedUntil!),
                            ),
                    ),
                  for (final c in preview.adjustmentChanges)
                    Text(
                      c.afterResolved && c.after != null
                          ? l10n.previewAdjustment(
                              c.before == null
                                  ? l10n.noAmountKnown
                                  : formatMoney(context, c.before!),
                              formatMoney(context, c.after!),
                              formatMoney(context, c.target),
                            )
                          : l10n.previewAdjustmentUnknown(
                              formatMoney(context, c.target),
                            ),
                    ),
                  for (final c in preview.selectionChanges)
                    if (c.after is StaleSpecified &&
                        c.before is! StaleSpecified)
                      Text(l10n.previewStaleSelection(name(c.accountId))),
                  for (final i in preview.resolvedIssues)
                    Text(l10n.previewResolvedIssue(issueText(l10n, i, names))),
                ],
              ),
            ),
          ),
        ChangePreviewCard(preview: preview, names: names),
      ],
    );
  }
}
