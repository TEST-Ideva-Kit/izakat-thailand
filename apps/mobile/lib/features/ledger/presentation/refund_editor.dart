/// A refund or reversal linked to its original entry. A refund offsets an
/// expense (it is never income); a reversal undoes part of an income or
/// expense on the original's account. Together they cannot exceed the
/// original, and the remaining amount is shown before posting.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../domain/accounts.dart';
import '../domain/entries.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import 'entry_screen.dart' show entryTypeText;
import 'issue_text.dart';
import 'ledger_format.dart';
import 'command_ids.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class RefundKeys {
  static const amount = ValueKey<String>('refund-amount');
  static const note = ValueKey<String>('refund-note');
  static const post = ValueKey<String>('refund-post');

  static ValueKey<String> kind(RoutineEntryType t) =>
      ValueKey<String>('refund-kind-${t.name}');
  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('refund-account-${id.value}');
}

class RefundEditorViewModel extends ChangeNotifier {
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  RefundEditorViewModel({
    required this._service,
    required this._clock,
    required this.original,
  }) : _ids = StableCommandIds(_service.newId),
       date = _clock.today();

  final LedgerService _service;
  final Clock _clock;
  final StableCommandIds _ids;
  final OperationId original;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  OperationView? _operation;
  LedgerView? _ledger;
  bool loading = true;
  bool unavailable = false;
  bool posting = false;
  bool posted = false;
  FormFeedback feedback = const FormFeedback();

  RoutineEntryType? kind;
  AccountId? accountId;
  CalendarDate date;
  String amountText = '';
  String note = '';

  /// The original's current revision, or null when it cannot be offset.
  OperationRevision? get entry {
    final tip = _operation?.active;
    return tip != null && offsettableMovement(tip) != null ? tip : null;
  }

  Movement? get _movement {
    final e = entry;
    return e == null ? null : offsettableMovement(e);
  }

  /// The original's magnitude.
  Money? get originalAmount {
    final m = _movement;
    if (m == null) return null;
    final magnitude = Money.fromMinor(
      m.amount.currency,
      m.amount.wideMinorUnits.abs(),
    );
    return magnitude is MoneyOk<Money> ? magnitude.value : null;
  }

  /// What active linked refunds and reversals have not yet offset; null
  /// is unknown (never zero).
  Money? get remaining => _operation?.remainingReversible;

  /// A refund offsets an expense only; a reversal either.
  List<RoutineEntryType> get kinds => entry?.type == EntryType.expense
      ? const [RoutineEntryType.refund, RoutineEntryType.reversal]
      : const [RoutineEntryType.reversal];

  List<Account> get accounts {
    final ledger = _ledger;
    if (ledger == null) return const [];
    final m = _movement;
    if (kind == RoutineEntryType.reversal && m != null) {
      // A reversal stays on the original's account.
      return [?ledger.account(m.accountId)?.account];
    }
    return [for (final a in ledger.routineAccounts) a.account]
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Account? get account {
    final id = accountId ?? _movement?.accountId;
    return id == null ? null : _ledger?.account(id)?.account;
  }

  Map<String, String> get names => {
    for (final a in _ledger?.accounts ?? const <AccountView>[])
      a.account.id.value: a.account.name,
  };

  Future<void> load() async {
    try {
      _operation = await _service.readOperation(original);
      _ledger = await _service.readLedgerView(asOf: today);
      kind ??= kinds.first;
      accountId ??= _movement?.accountId;
      final e = entry;
      if (e != null && date.isBefore(e.effectiveDate.date)) {
        date = e.effectiveDate.date;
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
    if (kind == RoutineEntryType.reversal) accountId = _movement?.accountId;
    feedback = const FormFeedback();
    _notify();
  }

  Future<bool> post() async {
    final s = _operation;
    final a = account;
    final k = kind;
    if (s == null || a == null || k == null || posting || posted) {
      return posted;
    }
    final Money amount;
    switch (Money.parseMagnitude(amountText, a.currency)) {
      case MoneyOk(:final value) when value.isPositive:
        amount = value;
      case MoneyOk():
        feedback = const FormFeedback(
          fields: {'amount': FieldErrorCode.mustBePositive},
        );
        _notify();
        return false;
      case MoneyFailure(:final code):
        feedback = FormFeedback(fields: {'amount': fieldErrorFromMoney(code)});
        _notify();
        return false;
    }
    posting = true;
    _notify();
    try {
      final payload = EntryPayload(
        type: k,
        accountId: a.id,
        amount: amount,
        effectiveDate: EffectiveDate.dateOnly(
          date: date,
          timeZoneId: _clock.timeZoneId,
          source: DateEvidenceSource.userEntered,
        ),
        note: note.trim().isEmpty ? null : note.trim(),
        linkedOperationId: original,
      );
      final result = await _service.submit(
        LedgerCommand(
          id: _ids.forPayload('offset', payload),
          expectedRevision: s.revision,
          payload: payload,
        ),
      );
      if (result is Committed || result is AlreadyCommitted) {
        posted = true;
        return true;
      }
      feedback = FormFeedback.fromResult(result);
      if (result is Conflict) await load();
      return false;
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      posting = false;
      _notify();
    }
  }
}

class RefundEditorScreen extends StatefulWidget {
  const RefundEditorScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.original,
  });

  final LedgerService service;
  final Clock clock;
  final OperationId original;

  @override
  State<RefundEditorScreen> createState() => _RefundEditorScreenState();
}

class _RefundEditorScreenState extends State<RefundEditorScreen> {
  late final RefundEditorViewModel _vm = RefundEditorViewModel(
    service: widget.service,
    clock: widget.clock,
    original: widget.original,
  )..load();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    if (await _vm.post() && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.refundTitle)),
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

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    if (vm.loading) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    final entry = vm.entry;
    final originalAmount = vm.originalAmount;
    if (entry == null || originalAmount == null) {
      return ErrorLine(l10n.refundNotPossible);
    }
    final remaining = vm.remaining;
    final amountError = vm.feedback.fields['amount'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.refundOriginal(
            entryTypeText(l10n, entry.type),
            formatMoney(context, originalAmount),
            formatDate(context, entry.effectiveDate.date),
          ),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          remaining == null
              ? l10n.refundRemainingUnknown
              : l10n.refundRemaining(formatMoney(context, remaining)),
        ),
        const SizedBox(height: 8),
        FeedbackList(
          vm.feedback.generalMessages(
            l10n,
            shownFields: const {'amount'},
            subjectNames: vm.names,
          ),
        ),
        SectionHeading(l10n.refundKindLabel),
        RadioGroup<RoutineEntryType>(
          groupValue: vm.kind,
          onChanged: (k) => vm.update(() => vm.kind = k),
          child: Column(
            children: [
              for (final k in vm.kinds)
                RadioListTile<RoutineEntryType>(
                  key: RefundKeys.kind(k),
                  value: k,
                  contentPadding: EdgeInsets.zero,
                  title: Text(entryTypeText(l10n, k.entryType)),
                  subtitle: Text(
                    k == RoutineEntryType.refund
                        ? l10n.refundKindRefundHint
                        : l10n.refundKindReversalHint,
                  ),
                ),
            ],
          ),
        ),
        SectionHeading(l10n.entryAccountLabel),
        RadioGroup<AccountId>(
          groupValue: vm.account?.id,
          onChanged: (id) => vm.update(() => vm.accountId = id),
          child: Column(
            children: [
              for (final a in vm.accounts)
                RadioListTile<AccountId>(
                  key: RefundKeys.account(a.id),
                  value: a.id,
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.name),
                ),
            ],
          ),
        ),
        PrivateTextField(
          key: RefundKeys.amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.entryAmountLabel,
            suffixText: vm.account?.currency.code,
            errorText: amountError == null
                ? null
                : fieldErrorText(l10n, amountError),
          ),
          onChanged: (v) => vm.update(() => vm.amountText = v),
        ),
        DateChoiceTile(
          label: l10n.entryDateLabel,
          date: vm.date,
          today: vm.today,
          firstDate: entry.effectiveDate.date,
          onChanged: (d) => vm.update(() => vm.date = d),
        ),
        PrivateTextField(
          key: RefundKeys.note,
          decoration: InputDecoration(labelText: l10n.rationaleLabel),
          onChanged: (v) => vm.update(() => vm.note = v),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: RefundKeys.post,
          onPressed: vm.posting ? null : _post,
          child: Text(l10n.postEntryAction),
        ),
      ],
    );
  }
}
