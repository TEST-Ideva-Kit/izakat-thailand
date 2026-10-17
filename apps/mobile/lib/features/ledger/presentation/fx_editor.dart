/// Manual exchange-rate evidence. Each rate is supplied by the user with a
/// stated source and applies only to its exact date: a missing rate is
/// never filled from another date, and totals stay per currency instead.
/// A different rate for the same pair and date needs review; a record is
/// corrected by replacing it or retired with a reason, and stays stored for
/// audit either way.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/draft_repository.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import 'command_ids.dart';
import 'issue_text.dart';
import 'ledger_format.dart';
import 'open_editors.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class FxKeys {
  static const rate = ValueKey<String>('fx-rate');
  static const source = ValueKey<String>('fx-source');
  static const save = ValueKey<String>('fx-save');
  static const retireReason = ValueKey<String>('fx-retire-reason');
  static const retireConfirm = ValueKey<String>('fx-retire-confirm');

  static ValueKey<String> base(String code) =>
      ValueKey<String>('fx-base-$code');
  static ValueKey<String> quote(String code) =>
      ValueKey<String>('fx-quote-$code');
  static ValueKey<String> replace(String id) =>
      ValueKey<String>('fx-replace-$id');
  static ValueKey<String> retire(String id) =>
      ValueKey<String>('fx-retire-$id');
  static ValueKey<String> row(String id) => ValueKey<String>('fx-row-$id');
}

class FxEditorViewModel extends ChangeNotifier {
  FxEditorViewModel({
    required this._service,
    required this._clock,
    this.draftId,
  }) : _ids = StableCommandIds(_service.newId),
       date = _clock.today();

  final LedgerService _service;
  final Clock _clock;
  final StableCommandIds _ids;

  /// A kept half-filled form to resume, if any.
  final String? draftId;

  /// Keeps the half-filled form across backgrounding and relaunch.
  late KeptForm _kept = KeptForm(_service, _clock, FormEditorKind.fxEvidence);
  String? _replacingId;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  LedgerView? _view;
  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  bool _disposed = false;
  FormFeedback feedback = const FormFeedback();

  String? baseCode;
  String? quoteCode;
  String rateText = '';
  String source = '';
  CalendarDate date;

  /// The record being replaced, if any.
  FxEvidenceView? replacing;

  /// One evidence ID per new record, kept until it commits so a retry
  /// records it once.
  String? _evidenceId;

  List<String> get codes => _service.currencies.codes;

  /// Newest first.
  List<FxEvidenceView> get evidence =>
      (_view?.fxEvidence ?? const <FxEvidenceView>[]).toList()
        ..sort((a, b) => b.evidence.asOf.compareTo(a.evidence.asOf));

  Future<void> load() async {
    try {
      if (draftId case final id?) await _restore(id);
      _view = await _service.readLedgerView(asOf: today);
      if (_replacingId case final id?) {
        replacing = _view!.fxEvidence
            .where((e) => e.evidence.id == id && e.usedForReporting)
            .firstOrNull;
        _replacingId = null;
      }
      unavailable = false;
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  void update(VoidCallback change) {
    change();
    feedback = const FormFeedback();
    _notify();
  }

  Future<void> _restore(String id) async {
    if (await _service.lookupDraft(id) case DraftFound(
      draft: LedgerDraft(
            body: FormDraftBody(
              editor: FormEditorKind.fxEvidence,
              :final fields,
            ),
          ) &&
          final draft,
    )) {
      baseCode = fields['base'];
      quoteCode = fields['quote'];
      rateText = fields['rate'] ?? '';
      source = fields['source'] ?? '';
      date = CalendarDate.tryParseIso(fields['date'] ?? '') ?? date;
      _replacingId = fields['replaces'];
      _kept = KeptForm(
        _service,
        _clock,
        FormEditorKind.fxEvidence,
        resumed: draft,
      );
    }
  }

  /// Before the dataset closes for the background: keeps the form, even
  /// half-filled, as an encrypted draft (never submitted).
  Future<void> flush() async {
    if (loading || busy || _view == null) return;
    final touched =
        baseCode != null ||
        quoteCode != null ||
        rateText.isNotEmpty ||
        source.isNotEmpty;
    if (!touched && _kept.draftId == null) return;
    await _kept.keep({
      'base': ?baseCode,
      'quote': ?quoteCode,
      'rate': rateText,
      'source': source,
      'date': dateField(date),
      'replaces': ?replacing?.evidence.id,
    });
  }

  /// The draft to reopen after the dataset reopens, if one is kept.
  String? get reopenDraftId => _kept.draftId;

  void startReplacing(FxEvidenceView record) => update(() {
    replacing = record;
    baseCode = record.evidence.rate.base.code;
    quoteCode = record.evidence.rate.quote.code;
    date = record.evidence.asOf;
    _evidenceId = null;
  });

  Future<bool> save() async {
    final view = _view;
    if (view == null || busy) return false;
    final errors = <String, FieldErrorCode>{};
    if (baseCode == null) errors['base'] = FieldErrorCode.required;
    if (quoteCode == null) errors['quote'] = FieldErrorCode.required;
    final parsed = Ratio.parseDecimal(rateText.trim());
    if (parsed is! MoneyOk<Ratio>) {
      errors['rate'] = FieldErrorCode.invalidFormat;
    }
    if (source.trim().isEmpty) errors['source'] = FieldErrorCode.required;
    if (errors.isNotEmpty) {
      feedback = FormFeedback(fields: errors);
      _notify();
      return false;
    }
    final payload = RecordFxEvidencePayload(
      evidenceId: _evidenceId ??= _service.newId(),
      baseCode: baseCode!,
      quoteCode: quoteCode!,
      quotePerBase: (parsed as MoneyOk<Ratio>).value,
      asOf: date,
      source: source.trim(),
      replacesEvidenceId: replacing?.evidence.id,
    );
    final ok = await _submit('record', payload, view.revision);
    if (ok) {
      _evidenceId = null;
      replacing = null;
      rateText = '';
      source = '';
      // The kept form is done with.
      try {
        await _kept.discard();
      } on LedgerStoreUnavailable {
        // The draft stays listed; the user may discard it later.
      }
    }
    return ok;
  }

  Future<bool> retire(FxEvidenceView record, String reason) async {
    final view = _view;
    if (view == null || busy) return false;
    if (reason.trim().isEmpty) {
      feedback = const FormFeedback(
        fields: {'reason': FieldErrorCode.required},
      );
      _notify();
      return false;
    }
    return _submit(
      'retire-${record.evidence.id}',
      RetireFxEvidencePayload(
        evidenceId: record.evidence.id,
        reason: reason.trim(),
      ),
      view.revision,
    );
  }

  Future<bool> _submit(
    String step,
    CommandPayload payload,
    LedgerRevision revision,
  ) async {
    busy = true;
    feedback = const FormFeedback();
    _notify();
    try {
      final result = await _service.submit(
        LedgerCommand(
          id: _ids.forPayload(step, payload),
          expectedRevision: revision,
          payload: payload,
        ),
      );
      if (result is Committed || result is AlreadyCommitted) {
        _view = await _service.readLedgerView(asOf: today);
        return true;
      }
      feedback = FormFeedback.fromResult(result);
      if (result is Conflict) {
        _view = await _service.readLedgerView(asOf: today);
      }
      return false;
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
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

class FxEditorScreen extends StatefulWidget {
  const FxEditorScreen({
    super.key,
    required this.service,
    required this.clock,
    this.draftId,
    this.editors,
    this.editorRoute,
  });

  final LedgerService service;
  final Clock clock;

  /// A kept half-filled form to resume.
  final String? draftId;

  /// Where the app saves and reopens this editor around backgrounding.
  final OpenEditors? editors;

  /// The route that reopens this editor on a draft ID.
  final String? editorRoute;

  @override
  State<FxEditorScreen> createState() => _FxEditorScreenState();
}

class _FxEditorScreenState extends State<FxEditorScreen> {
  late final FxEditorViewModel _vm = FxEditorViewModel(
    service: widget.service,
    clock: widget.clock,
    draftId: widget.draftId,
  )..load();
  final TextEditingController _rate = TextEditingController();
  final TextEditingController _source = TextEditingController();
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
    _rate.dispose();
    _source.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    if (await _vm.save()) {
      _rate.clear();
      _source.clear();
    }
  }

  Future<void> _retire(FxEvidenceView record) async {
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RetireDialog(),
    );
    // The app may have been backgrounded while the dialog was open.
    if (reason == null || !mounted) return;
    if (!PrivacyCover.allowsSubmission(context)) return;
    await _vm.retire(record, reason);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fxTitle)),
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

  Widget _currencies(
    AppLocalizations l10n, {
    required String heading,
    required String field,
    required String? value,
    required ValueChanged<String?> onChanged,
    required Key Function(String) keyFor,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading(heading),
      if (_error(l10n, field) case final e?) ErrorLine(e),
      RadioGroup<String>(
        groupValue: value,
        onChanged: onChanged,
        child: Column(
          children: [
            for (final code in _vm.codes)
              RadioListTile<String>(
                key: keyFor(code),
                value: code,
                enabled: _vm.replacing == null,
                contentPadding: EdgeInsets.zero,
                title: Text(code),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    if (vm.loading) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (!_seeded) {
      // A resumed form shows its kept text.
      _seeded = true;
      _rate.text = vm.rateText;
      _source.text = vm.source;
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    final replacing = vm.replacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.fxIntro),
        const SizedBox(height: 16),
        SectionHeading(l10n.fxRecordsHeading),
        if (vm.evidence.isEmpty) Text(l10n.fxEmpty),
        for (final record in vm.evidence)
          Card(
            key: FxKeys.row(record.evidence.id),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.fxRecordLine(
                      fxRateText(context, record.evidence.rate),
                      formatDate(context, record.evidence.asOf),
                    ),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(l10n.fxSourceLine(record.evidence.source)),
                  Text(switch (record) {
                    FxEvidenceView(:final retirementReason?) => l10n.fxRetired(
                      retirementReason,
                    ),
                    FxEvidenceView(replacedBy: _?) => l10n.fxReplaced,
                    FxEvidenceView(withTransfer: true) => l10n.fxWithTransfer,
                    _ => l10n.fxInUse,
                  }),
                  if (record.usedForReporting && !record.withTransfer)
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          key: FxKeys.replace(record.evidence.id),
                          onPressed: vm.busy
                              ? null
                              : () => vm.startReplacing(record),
                          child: Text(l10n.fxReplaceAction),
                        ),
                        TextButton(
                          key: FxKeys.retire(record.evidence.id),
                          onPressed: vm.busy ? null : () => _retire(record),
                          child: Text(l10n.fxRetireAction),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        SectionHeading(
          replacing == null ? l10n.fxNewHeading : l10n.fxReplaceHeading,
        ),
        FeedbackList(
          vm.feedback.generalMessages(
            l10n,
            shownFields: const {'base', 'quote', 'rate', 'source'},
          ),
        ),
        _currencies(
          l10n,
          heading: l10n.fxBaseLabel,
          field: 'base',
          value: vm.baseCode,
          onChanged: (c) => vm.update(() => vm.baseCode = c),
          keyFor: FxKeys.base,
        ),
        _currencies(
          l10n,
          heading: l10n.fxQuoteLabel,
          field: 'quote',
          value: vm.quoteCode,
          onChanged: (c) => vm.update(() => vm.quoteCode = c),
          keyFor: FxKeys.quote,
        ),
        PrivateTextField(
          key: FxKeys.rate,
          controller: _rate,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.fxRateLabel(
              vm.quoteCode ?? l10n.fxCurrencyPending,
              vm.baseCode ?? l10n.fxCurrencyPending,
            ),
            errorText: _error(l10n, 'rate'),
          ),
          onChanged: (v) => vm.update(() => vm.rateText = v),
        ),
        DateChoiceTile(
          label: l10n.fxDateLabel,
          date: vm.date,
          today: vm.today,
          onChanged: (d) => vm.update(() => vm.date = d),
        ),
        PrivateTextField(
          key: FxKeys.source,
          controller: _source,
          decoration: InputDecoration(
            labelText: l10n.fxSourceLabel,
            errorText: _error(l10n, 'source'),
          ),
          onChanged: (v) => vm.update(() => vm.source = v),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: FxKeys.save,
          onPressed: vm.busy ? null : _save,
          child: Text(l10n.fxSaveAction),
        ),
      ],
    );
  }
}

/// Asks for the reason a rate is retired; pops with it (null on cancel).
class _RetireDialog extends StatefulWidget {
  const _RetireDialog();

  @override
  State<_RetireDialog> createState() => _RetireDialogState();
}

class _RetireDialogState extends State<_RetireDialog> {
  final TextEditingController _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.fxRetireTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.fxRetireBody),
            PrivateTextField(
              key: FxKeys.retireReason,
              controller: _reason,
              decoration: InputDecoration(
                labelText: l10n.adjustmentReasonLabel,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelAction),
        ),
        FilledButton(
          key: FxKeys.retireConfirm,
          onPressed: () => Navigator.of(context).pop(_reason.text),
          child: Text(l10n.fxRetireAction),
        ),
      ],
    );
  }
}
