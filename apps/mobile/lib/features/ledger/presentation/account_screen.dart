/// Adding a supported personal account with its owned opening value and an
/// explicit selection choice. Holdings are never verified: an investment
/// kind (for example a retirement fund) and ticker are descriptive only.
library;

import 'package:flutter/material.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../domain/accounts.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/observations.dart';
import '../domain/selections.dart';
import 'issue_text.dart';
import 'ledger_format.dart';
import 'command_ids.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class AccountFormKeys {
  static const name = ValueKey<String>('account-name');
  static const subtype = ValueKey<String>('account-subtype');
  static const ticker = ValueKey<String>('account-ticker');
  static const owned = ValueKey<String>('account-owned');
  static const shared = ValueKey<String>('account-shared');
  static const whole = ValueKey<String>('account-whole');
  static const share = ValueKey<String>('account-share');
  static const confirmOwned = ValueKey<String>('account-confirm-owned');
  static const specified = ValueKey<String>('account-specified');
  static const rationale = ValueKey<String>('account-rationale');
  static const save = ValueKey<String>('account-save');

  static ValueKey<String> type(AccountType t) =>
      ValueKey<String>('account-type-${t.name}');
  static ValueKey<String> currency(String code) =>
      ValueKey<String>('account-currency-$code');
  static ValueKey<String> mode(SelectionMode m) =>
      ValueKey<String>('account-mode-${m.name}');
}

/// Form state and the three-step save (account, opening, selection). Each
/// step keeps a stable command ID, so a retry never duplicates a step that
/// already committed; a failed later step is retried on its own.
class AccountFormViewModel extends ChangeNotifier {
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  AccountFormViewModel({required this._service, required this._clock})
    : _ids = StableCommandIds(_service.newId),
      timeZoneId = _clock.timeZoneId,
      openingDate = _clock.today() {
    accountId = AccountId(_service.newId());
    _selectionId = _service.newId();
  }

  final LedgerService _service;
  final Clock _clock;
  final StableCommandIds _ids;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();
  final String timeZoneId;
  late final AccountId accountId;
  late final String _selectionId;

  String name = '';
  AccountType? type;
  String currencyCode = 'THB';
  String subtype = '';
  String ticker = '';
  String ownedText = '';
  CalendarDate openingDate;
  bool shared = false;
  String wholeText = '';
  String shareText = '';
  bool ownedConfirmed = false;
  SelectionMode? mode;
  String specifiedText = '';
  String rationale = '';

  bool _created = false;
  bool _opened = false;
  bool saving = false;
  bool saved = false;
  FormFeedback feedback = const FormFeedback();

  /// Account fields are locked once the account itself was saved.
  bool get accountSaved => _created;

  /// The opening is locked once it was saved.
  bool get openingSaved => _opened;

  List<String> get currencyCodes => _service.currencies.codes;

  Currency get currency => _service.currencies.lookup(currencyCode)!;

  void update(void Function(AccountFormViewModel form) change) {
    final before = derivedOwned?.ownedAmount;
    change(this);
    if (type != AccountType.investment) {
      subtype = '';
      ticker = '';
    }
    // A confirmation applies only to the amount that was shown.
    if (derivedOwned?.ownedAmount != before) ownedConfirmed = false;
    _notify();
  }

  /// The owned amount derived once from whole value and share, or null
  /// while the inputs are incomplete or invalid.
  OwnershipEvidence? get derivedOwned {
    if (!shared) return null;
    final whole = Money.parseMagnitude(wholeText, currency);
    final share = parseOwnershipPercent(shareText);
    if (whole is! MoneyOk<Money> || share is! Valid<Ratio>) return null;
    final derived = deriveOwnedAmount(
      wholeValue: whole.value,
      share: share.value,
    );
    return derived is Valid<OwnershipEvidence> ? derived.value : null;
  }

  EffectiveDate get _date => EffectiveDate.dateOnly(
    date: openingDate,
    timeZoneId: timeZoneId,
    source: DateEvidenceSource.userEntered,
  );

  Map<String, FieldErrorCode> _validate() {
    final errors = <String, FieldErrorCode>{};
    if (!_created) {
      if (name.trim().isEmpty) errors['name'] = FieldErrorCode.required;
      if (type == null) errors['type'] = FieldErrorCode.required;
    }
    if (!_opened) {
      if (shared) {
        final whole = Money.parseMagnitude(wholeText, currency);
        if (whole is MoneyFailure<Money>) {
          errors['wholeValue'] = fieldErrorFromMoney(whole.code);
        }
        if (parseOwnershipPercent(shareText) is Invalid<Ratio>) {
          errors['ownershipShare'] = FieldErrorCode.invalidShare;
        }
        if (errors.isEmpty && derivedOwned == null) {
          errors['wholeValue'] = FieldErrorCode.overflow;
        }
        if (errors.isEmpty && !ownedConfirmed) {
          errors['confirmOwned'] = FieldErrorCode.required;
        }
      } else if (Money.parseMagnitude(ownedText, currency) case MoneyFailure(
        :final code,
      )) {
        errors['amount'] = fieldErrorFromMoney(code);
      }
    }
    if (mode == null) errors['mode'] = FieldErrorCode.required;
    if (mode == SelectionMode.specified) {
      switch (Money.parseMagnitude(specifiedText, currency)) {
        case MoneyFailure(:final code):
          errors['specifiedAmount'] = fieldErrorFromMoney(code);
        case MoneyOk(:final value):
          final owned = _ownedAmount;
          if (owned != null && value.compareTo(owned) > 0) {
            errors['specifiedAmount'] = FieldErrorCode.exceedsOwnedBalance;
          }
      }
    }
    return errors;
  }

  Money? get _ownedAmount {
    if (shared) return derivedOwned?.ownedAmount;
    final parsed = Money.parseMagnitude(ownedText, currency);
    return parsed is MoneyOk<Money> ? parsed.value : null;
  }

  /// Saves the remaining steps. Returns true when everything committed.
  Future<bool> save() async {
    if (saving || saved) return saved;
    final errors = _validate();
    if (errors.isNotEmpty) {
      feedback = FormFeedback(fields: errors);
      _notify();
      return false;
    }
    saving = true;
    feedback = const FormFeedback();
    _notify();
    try {
      var revision = await _service.currentRevision();
      Future<LedgerRevision?> step(String name, CommandPayload payload) async {
        final result = await _service.submit(
          LedgerCommand(
            id: _ids.forPayload(name, payload),
            expectedRevision: revision,
            payload: payload,
          ),
        );
        switch (result) {
          case Committed(:final receipt) || AlreadyCommitted(:final receipt):
            return receipt.resultingRevision;
          default:
            feedback = FormFeedback.fromResult(result);
            return null;
        }
      }

      if (!_created) {
        final next = await step(
          'create',
          CreateAccountPayload(
            accountId: accountId,
            name: name.trim(),
            typeCode: type!.name,
            currencyCode: currencyCode,
            investmentSubtype: subtype.trim().isEmpty ? null : subtype.trim(),
            tickerLabel: ticker.trim().isEmpty ? null : ticker.trim(),
          ),
        );
        if (next == null) return false;
        revision = next;
        _created = true;
      }
      if (!_opened) {
        final derived = derivedOwned;
        final opening = OpeningPayload(
          accountId: accountId,
          amount: _ownedAmount!,
          effectiveDate: _date,
        );
        final next = await step(
          'opening',
          derived == null
              ? opening
              : ConfirmOwnershipPayload(
                  opening: opening,
                  wholeValue: derived.wholeValue,
                  share: derived.share,
                ),
        );
        if (next == null) return false;
        revision = next;
        _opened = true;
      }
      final specified = mode == SelectionMode.specified
          ? (Money.parseMagnitude(
              specifiedText,
              currency,
            ) as MoneyOk<Money>).value
          : null;
      final next = await step(
        'selection',
        ConfirmSelectionPayload(
          selectionId: _selectionId,
          accountId: accountId,
          effectiveDate: _date,
          mode: mode!,
          specifiedAmount: specified,
          rationale: rationale.trim().isEmpty ? null : rationale.trim(),
        ),
      );
      if (next == null) return false;
      saved = true;
      return true;
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      saving = false;
      _notify();
    }
  }
}

/// New-account screen.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.service, required this.clock});

  final LedgerService service;
  final Clock clock;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final AccountFormViewModel _form = AccountFormViewModel(
    service: widget.service,
    clock: widget.clock,
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    if (await _form.save() && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountScreenTitle)),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SizedBox(
              width: double.infinity,
              child: ListenableBuilder(
                listenable: _form,
                builder: (context, _) => FilledButton(
                  key: AccountFormKeys.save,
                  onPressed: _form.saving ? null : _save,
                  child: Text(l10n.saveAccountAction),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _form,
          builder: (context, _) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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

  String? _error(AppLocalizations l10n, String field) {
    final code = _form.feedback.fields[field];
    return code == null ? null : fieldErrorText(l10n, code);
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final form = _form;
    final text = Theme.of(context).textTheme;
    final locked = form.accountSaved || form.saving;
    final openingLocked = form.openingSaved || form.saving;
    final derived = form.derivedOwned;
    const shownFields = {
      'name',
      'type',
      'investmentDetails',
      'amount',
      'wholeValue',
      'ownershipShare',
      'confirmOwned',
      'mode',
      'specifiedAmount',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (form.accountSaved && !form.saved)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(l10n.accountPartiallySaved),
          ),
        FeedbackList(
          form.feedback.generalMessages(l10n, shownFields: shownFields),
        ),
        PrivateTextField(
          key: AccountFormKeys.name,
          enabled: !locked,
          decoration: InputDecoration(
            labelText: l10n.accountNameLabel,
            errorText: _error(l10n, 'name'),
          ),
          textInputAction: TextInputAction.next,
          onChanged: (v) => form.update((f) => f.name = v),
        ),
        const SizedBox(height: 10),
        SectionHeading(l10n.accountTypeLabel),
        if (_error(l10n, 'type') case final e?) ErrorLine(e),
        RadioGroup<AccountType>(
          groupValue: form.type,
          onChanged: (v) {
            if (!locked) form.update((f) => f.type = v);
          },
          child: _ChoiceRows(
            children: [
              for (final t in AccountType.values)
                RadioListTile<AccountType>(
                  key: AccountFormKeys.type(t),
                  value: t,
                  dense: true,
                  minTileHeight: 48,
                  enabled: !locked,
                  contentPadding: EdgeInsets.zero,
                  title: Text(accountTypeText(l10n, t)),
                ),
            ],
          ),
        ),
        if (form.type == AccountType.investment) ...[
          PrivateTextField(
            key: AccountFormKeys.subtype,
            enabled: !locked,
            decoration: InputDecoration(
              labelText: l10n.investmentSubtypeLabel,
              errorText: _error(l10n, 'investmentDetails'),
            ),
            onChanged: (v) => form.update((f) => f.subtype = v),
          ),
          PrivateTextField(
            key: AccountFormKeys.ticker,
            enabled: !locked,
            decoration: InputDecoration(labelText: l10n.tickerLabel),
            onChanged: (v) => form.update((f) => f.ticker = v),
          ),
          const SizedBox(height: 8),
          Text(l10n.investmentDetailsNote),
        ],
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.currencyLabel, style: text.titleMedium),
            for (final code in form.currencyCodes)
              ChoiceChip(
                key: AccountFormKeys.currency(code),
                label: Text(code),
                selected: form.currencyCode == code,
                onSelected: locked
                    ? null
                    : (_) => form.update((f) => f.currencyCode = code),
              ),
          ],
        ),
        const Divider(height: 12),
        DateChoiceTile(
          label: l10n.openingDateLabel,
          date: form.openingDate,
          today: form.today,
          onChanged: openingLocked
              ? null
              : (d) => form.update((f) => f.openingDate = d),
        ),
        SwitchListTile(
          key: AccountFormKeys.shared,
          dense: true,
          minTileHeight: 48,
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.sharedAccountLabel),
          value: form.shared,
          onChanged: openingLocked
              ? null
              : (v) => form.update((f) => f.shared = v),
        ),
        if (!form.shared)
          _AmountField(
            fieldKey: AccountFormKeys.owned,
            label: l10n.openingAmountLabel,
            currency: form.currencyCode,
            enabled: !openingLocked,
            error: _error(l10n, 'amount'),
            onChanged: (v) => form.update((f) => f.ownedText = v),
          )
        else ...[
          _AmountField(
            fieldKey: AccountFormKeys.whole,
            label: l10n.wholeValueLabel,
            currency: form.currencyCode,
            enabled: !openingLocked,
            error: _error(l10n, 'wholeValue'),
            onChanged: (v) => form.update((f) => f.wholeText = v),
          ),
          PrivateTextField(
            key: AccountFormKeys.share,
            enabled: !openingLocked,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.ownershipShareLabel,
              suffixText: '%',
              errorText: _error(l10n, 'ownershipShare'),
            ),
            onChanged: (v) => form.update((f) => f.shareText = v),
          ),
          if (derived != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.derivedOwnedText(
                  formatMoney(context, derived.ownedAmount),
                ),
                style: text.titleMedium,
              ),
            ),
            if (derived.wasRounded) Text(l10n.derivedRoundedText),
            CheckboxListTile(
              key: AccountFormKeys.confirmOwned,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: form.ownedConfirmed,
              onChanged: openingLocked
                  ? null
                  : (v) => form.update((f) => f.ownedConfirmed = v ?? false),
              title: Text(
                l10n.confirmOwnedLabel(
                  formatMoney(context, derived.ownedAmount),
                ),
              ),
              subtitle: _error(l10n, 'confirmOwned') == null
                  ? null
                  : Text(
                      l10n.confirmOwnedRequired,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
            ),
          ],
        ],
        const SizedBox(height: 12),
        SectionHeading(l10n.selectionHeading),
        Text(l10n.selectionExplanation, style: text.bodySmall),
        if (_error(l10n, 'mode') != null) ErrorLine(l10n.selectionRequired),
        SelectionModeChoices(
          mode: form.mode,
          enabled: !form.saving,
          keyFor: AccountFormKeys.mode,
          onChanged: (m) => form.update((f) => f.mode = m),
        ),
        if (form.mode == SelectionMode.specified)
          _AmountField(
            fieldKey: AccountFormKeys.specified,
            label: l10n.specifiedAmountLabel,
            currency: form.currencyCode,
            enabled: !form.saving,
            error: _error(l10n, 'specifiedAmount'),
            onChanged: (v) => form.update((f) => f.specifiedText = v),
          ),
        const SizedBox(height: 8),
        PrivateTextField(
          key: AccountFormKeys.rationale,
          enabled: !form.saving,
          decoration: InputDecoration(labelText: l10n.rationaleLabel),
          onChanged: (v) => form.update((f) => f.rationale = v),
        ),
      ],
    );
  }
}

/// Keep whole radio labels readable at larger text sizes.
class _ChoiceRows extends StatelessWidget {
  const _ChoiceRows({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final paired =
          box.maxWidth >= MediaQuery.textScalerOf(context).scale(324);
      if (!paired) return Column(children: children);
      return Wrap(
        children: [
          for (final child in children)
            SizedBox(width: box.maxWidth / 2, child: child),
        ],
      );
    },
  );
}

/// The four explicit selection options; nothing is preselected.
class SelectionModeChoices extends StatelessWidget {
  const SelectionModeChoices({
    super.key,
    required this.mode,
    required this.enabled,
    required this.onChanged,
    required this.keyFor,
  });

  final SelectionMode? mode;
  final bool enabled;
  final ValueChanged<SelectionMode> onChanged;
  final Key Function(SelectionMode mode) keyFor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RadioGroup<SelectionMode>(
      groupValue: mode,
      onChanged: (v) {
        if (enabled && v != null) onChanged(v);
      },
      child: _ChoiceRows(
        children: [
          for (final m in SelectionMode.values)
            RadioListTile<SelectionMode>(
              key: keyFor(m),
              value: m,
              dense: true,
              minTileHeight: 48,
              enabled: enabled,
              contentPadding: EdgeInsets.zero,
              title: Text(selectionModeText(l10n, m)),
            ),
        ],
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.fieldKey,
    required this.label,
    required this.currency,
    required this.enabled,
    required this.error,
    required this.onChanged,
  });

  final Key fieldKey;
  final String label;
  final String currency;
  final bool enabled;
  final String? error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => PrivateTextField(
    key: fieldKey,
    enabled: enabled,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      suffixText: currency,
      errorText: error,
    ),
    onChanged: onChanged,
  );
}
