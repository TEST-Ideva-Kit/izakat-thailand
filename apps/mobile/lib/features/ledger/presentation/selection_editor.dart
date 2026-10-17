/// Editing one account's dated selection choice: full balance, a specified
/// amount (from zero up to the owned balance), excluded, or not decided.
/// The choice is the user's, not a ruling on what is zakatable.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../domain/accounts.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/selections.dart';
import 'account_screen.dart' show SelectionModeChoices;
import 'issue_text.dart';
import 'ledger_format.dart';
import 'command_ids.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class SelectionEditorKeys {
  static const specified = ValueKey<String>('selection-specified');
  static const rationale = ValueKey<String>('selection-rationale');
  static const save = ValueKey<String>('selection-save');

  static ValueKey<String> mode(SelectionMode m) =>
      ValueKey<String>('selection-mode-${m.name}');
}

class SelectionEditorViewModel extends ChangeNotifier {
  SelectionEditorViewModel({
    required this._service,
    required this._clock,
    required this.accountId,
  }) : _ids = StableCommandIds(_service.newId),
       date = _clock.today() {
    _selectionId = _service.newId();
  }

  final LedgerService _service;
  final Clock _clock;
  final StableCommandIds _ids;
  final AccountId accountId;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();
  late final String _selectionId;

  /// The ledger as of [date]; every figure below belongs to it.
  LedgerView? _view;
  bool loading = true;
  bool unavailable = false;
  bool saving = false;
  bool saved = false;
  bool _disposed = false;
  FormFeedback feedback = const FormFeedback();

  CalendarDate date;
  SelectionMode? mode;
  String specifiedText = '';
  String rationale = '';

  AccountView? get _account => _view?.account(accountId);

  Account? get account => _account?.account;

  /// Owned balance at the close of [date] (unknown is explained, never 0).
  AccountBalance? get balance => _account?.balance;

  SelectionValue? get current => _account?.selectionValue;

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      _view = await _service.readLedgerView(asOf: date);
      unavailable = false;
      final governing = _account?.governingSelection;
      if (governing != null && mode == null) {
        mode = governing.mode;
        specifiedText = governing.specifiedAmount?.toDecimalString() ?? '';
      }
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  void update(void Function(SelectionEditorViewModel editor) change) {
    final before = date;
    change(this);
    _notify();
    // Balance and governing choice are read again for a new date.
    if (date != before) load();
  }

  Future<bool> save() async {
    final view = _view;
    final a = account;
    if (view == null || a == null || saving || saved || loading) {
      return saved;
    }
    final errors = <String, FieldErrorCode>{};
    Money? specified;
    if (mode == null) errors['mode'] = FieldErrorCode.required;
    if (mode == SelectionMode.specified) {
      switch (Money.parseMagnitude(specifiedText, a.currency)) {
        case MoneyOk(:final value):
          specified = value;
        case MoneyFailure(:final code):
          errors['specifiedAmount'] = fieldErrorFromMoney(code);
      }
    }
    if (errors.isNotEmpty) {
      feedback = FormFeedback(fields: errors);
      _notify();
      return false;
    }
    saving = true;
    feedback = const FormFeedback();
    _notify();
    try {
      final payload = ConfirmSelectionPayload(
        selectionId: _selectionId,
        accountId: accountId,
        effectiveDate: EffectiveDate.dateOnly(
          date: date,
          timeZoneId: _clock.timeZoneId,
          source: DateEvidenceSource.userEntered,
        ),
        mode: mode!,
        specifiedAmount: specified,
        rationale: rationale.trim().isEmpty ? null : rationale.trim(),
        // A same-date change replaces the governing choice explicitly.
        priorRevisionId: _account?.governingSelection?.id,
      );
      final result = await _service.submit(
        LedgerCommand(
          id: _ids.forPayload('selection', payload),
          expectedRevision: view.revision,
          payload: payload,
        ),
      );
      if (result is Committed || result is AlreadyCommitted) {
        saved = true;
        return true;
      }
      feedback = FormFeedback.fromResult(result);
      if (result is Conflict) {
        // Show the newer ledger before the user confirms again.
        _view = await _service.readLedgerView(asOf: date);
      }
      return false;
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      saving = false;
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

class SelectionEditorScreen extends StatefulWidget {
  const SelectionEditorScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.accountId,
  });

  final LedgerService service;
  final Clock clock;
  final AccountId accountId;

  @override
  State<SelectionEditorScreen> createState() => _SelectionEditorScreenState();
}

class _SelectionEditorScreenState extends State<SelectionEditorScreen> {
  late final SelectionEditorViewModel _editor = SelectionEditorViewModel(
    service: widget.service,
    clock: widget.clock,
    accountId: widget.accountId,
  )..load();
  late final TextEditingController _specified = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _editor.dispose();
    _specified.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    if (await _editor.save() && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _editor,
      builder: (context, _) {
        final account = _editor.account;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              account == null
                  ? l10n.selectionHeading
                  : l10n.selectionEditorTitle(account.name),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: _body(context, l10n, account),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n, Account? account) {
    final editor = _editor;
    if (editor.loading && account == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (editor.unavailable || account == null) {
      return ErrorLine(l10n.storageReadFailed);
    }
    if (!_seeded) {
      _seeded = true;
      _specified.text = editor.specifiedText;
    }
    final balance = editor.balance!;
    final specifiedError = editor.feedback.fields['specifiedAmount'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FeedbackList(
          editor.feedback.generalMessages(
            l10n,
            shownFields: const {'specifiedAmount', 'mode'},
            subjectNames: {account.id.value: account.name},
          ),
        ),
        // While a new date is read, the old balance is not shown under it.
        if (editor.loading)
          Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading))
        else
          Text(
            l10n.ownedBalanceOn(
              formatDate(context, editor.date),
              balanceText(context, balance),
            ),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        const SizedBox(height: 8),
        if (!editor.loading)
          Text(
            l10n.currentSelectionLabel(
              selectionValueText(context, editor.current!),
            ),
          ),
        DateChoiceTile(
          label: l10n.selectionDateLabel,
          date: editor.date,
          today: editor.today,
          onChanged: editor.saving
              ? null
              : (d) => editor.update((e) => e.date = d),
        ),
        const SizedBox(height: 8),
        SectionHeading(l10n.selectionHeading),
        Text(l10n.selectionExplanation),
        if (editor.feedback.fields.containsKey('mode'))
          ErrorLine(l10n.selectionRequired),
        SelectionModeChoices(
          mode: editor.mode,
          enabled: !editor.saving,
          keyFor: SelectionEditorKeys.mode,
          onChanged: (m) => editor.update((e) => e.mode = m),
        ),
        if (editor.mode == SelectionMode.specified)
          PrivateTextField(
            key: SelectionEditorKeys.specified,
            controller: _specified,
            enabled: !editor.saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.specifiedAmountLabel,
              suffixText: account.currency.code,
              helperText: balance is KnownBalance
                  ? l10n.specifiedBoundsHint(
                      formatMoney(context, balance.amount),
                    )
                  : null,
              errorText: specifiedError == null
                  ? null
                  : fieldErrorText(l10n, specifiedError),
            ),
            onChanged: (v) => editor.update((e) => e.specifiedText = v),
          ),
        PrivateTextField(
          key: SelectionEditorKeys.rationale,
          enabled: !editor.saving,
          decoration: InputDecoration(labelText: l10n.rationaleLabel),
          onChanged: (v) => editor.update((e) => e.rationale = v),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: SelectionEditorKeys.save,
          onPressed: editor.saving || editor.loading ? null : _save,
          child: Text(l10n.saveSelectionAction),
        ),
      ],
    );
  }
}
