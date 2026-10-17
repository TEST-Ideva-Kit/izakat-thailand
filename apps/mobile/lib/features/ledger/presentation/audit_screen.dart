/// Audit views. A record's details show its current version and every
/// earlier version (original, corrections, void) with reasons, effective
/// dates and when each was saved, its linked refunds/reversals and, for a
/// valuation, the confirmed total with its derived adjustment. An
/// account's details show its revisions, archive and restore (the balance
/// keeps counting), and a dated ownership change. Nothing is rewritten:
/// originals stay visible.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../domain/accounts.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/revisions.dart';
import 'command_ids.dart';
import 'entry_screen.dart' show entryTypeText;
import 'issue_text.dart';
import 'ledger_format.dart';
import 'transfer_screen.dart' show ChangePreviewCard;
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class AuditKeys {
  static const current = ValueKey<String>('audit-current');
  static const correct = ValueKey<String>('audit-correct');
  static const voidRecord = ValueKey<String>('audit-void');
  static const archive = ValueKey<String>('audit-archive');
  static const archiveReason = ValueKey<String>('audit-archive-reason');
  static const archiveConfirm = ValueKey<String>('audit-archive-confirm');
  static const editSelection = ValueKey<String>('audit-edit-selection');
  static const ownershipAmount = ValueKey<String>('audit-ownership-amount');
  static const ownershipReason = ValueKey<String>('audit-ownership-reason');
  static const ownershipSave = ValueKey<String>('audit-ownership-save');
  static const ownershipPreview = ValueKey<String>('audit-ownership-preview');

  static ValueKey<String> version(int revision) =>
      ValueKey<String>('audit-version-$revision');
}

/// The device-local calendar date of an audit time (when it was saved).
CalendarDate _localDate(DateTime utc) {
  final local = utc.toLocal();
  return CalendarDate(local.year, local.month, local.day);
}

/// Whether the correction screen can edit [revision]'s details (others
/// may only be voided).
bool isCorrectable(OperationRevision revision) {
  if (revision.observation != null) return revision.transfer?.sale == null;
  if (revision.transfer != null) return revision.type == EntryType.transfer;
  return switch (revision.type) {
    EntryType.income ||
    EntryType.expense ||
    EntryType.refund ||
    EntryType.reversal ||
    EntryType.opening => true,
    _ => false,
  };
}

/// Movements, the effective date and its zone, as shown for a version.
List<Widget> revisionLines(
  BuildContext context,
  OperationRevision r,
  Map<String, String> names,
) {
  final l10n = AppLocalizations.of(context);
  return [
    for (final m in r.movements)
      Text(
        l10n.historyMovement(
          names[m.accountId.value] ?? '',
          formatMoney(context, m.amount),
        ),
      ),
    Text(
      l10n.auditEffectiveDate(
        formatDate(context, r.effectiveDate.date),
        r.effectiveDate.timeZoneId,
      ),
    ),
    if (r.effectiveDate.precision == TimePrecision.dateOnly)
      Text(l10n.auditDateOnly),
    if (r.transfer?.impliedRate case final implied?)
      Text(l10n.transferImpliedRate(fxRateText(context, implied))),
    if (r.transfer?.suppliedRate case final supplied?) ...[
      Text(
        l10n.fxRecordLine(
          fxRateText(context, supplied.rate),
          formatDate(context, supplied.asOf),
        ),
      ),
      Text(l10n.fxSourceLine(supplied.source)),
    ],
    if (r.observation case final o?)
      Text(l10n.auditTarget(formatMoney(context, o.target))),
    if (r.note case final n? when n.isNotEmpty) Text(n),
  ];
}

class OperationAuditViewModel extends ChangeNotifier {
  OperationAuditViewModel({
    required this._service,
    required this._clock,
    required this.operationId,
  });

  final LedgerService _service;
  final Clock _clock;
  final OperationId operationId;

  OperationView? operation;
  Map<String, String> names = const {};
  bool loading = true;
  bool unavailable = false;
  bool _disposed = false;

  bool get missing => !loading && !unavailable && operation == null;

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      operation = await _service.readOperation(operationId);
      final view = await _service.readLedgerView(asOf: _clock.today());
      names = {
        for (final a in view.accounts) a.account.id.value: a.account.name,
      };
      unavailable = false;
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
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

class OperationAuditScreen extends StatefulWidget {
  const OperationAuditScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.operationId,
    required this.onCorrect,
    required this.onVoid,
  });

  final LedgerService service;
  final Clock clock;
  final OperationId operationId;

  /// Open the correction or void screen; complete when it closes.
  final Future<void> Function(OperationId id) onCorrect;
  final Future<void> Function(OperationId id) onVoid;

  @override
  State<OperationAuditScreen> createState() => _OperationAuditScreenState();
}

class _OperationAuditScreenState extends State<OperationAuditScreen> {
  late final OperationAuditViewModel _vm = OperationAuditViewModel(
    service: widget.service,
    clock: widget.clock,
    operationId: widget.operationId,
  )..load();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _then(Future<void> navigation) async {
    await navigation;
    if (mounted) await _vm.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.auditTitle)),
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

  String _versionLabel(AppLocalizations l10n, OperationRevision r) =>
      r.state == RecordState.voided
      ? l10n.auditVersionVoid(r.revision.toString())
      : r.parentRevision == null
      ? l10n.auditVersionOriginal(r.revision.toString())
      : l10n.auditVersionCorrection(r.revision.toString());

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    final op = vm.operation;
    if (vm.loading && op == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    if (op == null) return ErrorLine(l10n.auditMissing);
    final active = op.active;
    final adjustment = op.adjustment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: AuditKeys.current,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeading(l10n.auditCurrentHeading),
                Text(
                  entryTypeText(l10n, active.type),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (!active.isActive) ErrorLine(l10n.auditVoidedState),
                ...revisionLines(context, active, vm.names),
                if (active.isActive && adjustment != null)
                  Text(
                    adjustment.resolved && adjustment.delta != null
                        ? l10n.auditAdjustment(
                            formatMoney(context, adjustment.delta!),
                          )
                        : l10n.auditAdjustmentUnknown,
                  ),
                if (active.isActive)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (isCorrectable(active))
                        OutlinedButton(
                          key: AuditKeys.correct,
                          onPressed: () =>
                              _then(widget.onCorrect(widget.operationId)),
                          child: Text(l10n.correctAction),
                        ),
                      OutlinedButton(
                        key: AuditKeys.voidRecord,
                        onPressed: () =>
                            _then(widget.onVoid(widget.operationId)),
                        child: Text(l10n.voidAction),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SectionHeading(l10n.auditHistoryHeading),
        for (final r in op.history.reversed)
          Card(
            key: AuditKeys.version(r.revision),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _versionLabel(l10n, r),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    ...revisionLines(context, r, vm.names),
                    if (r.reason case final reason? when reason.isNotEmpty)
                      Text(l10n.auditReason(reason)),
                    Text(
                      l10n.auditRecordedAt(
                        formatDate(context, _localDate(r.recordedAtUtc)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (op.dependents.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionHeading(l10n.auditDependentsHeading),
          for (final d in op.dependents)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(entryTypeText(l10n, d.type)),
                      ...revisionLines(context, d, vm.names),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class AccountAuditViewModel extends ChangeNotifier {
  AccountAuditViewModel({
    required this._service,
    required this._clock,
    required this.accountId,
  }) : _ids = StableCommandIds(_service.newId),
       ownershipDate = _clock.today();

  final LedgerService _service;
  final Clock _clock;
  final AccountId accountId;
  final StableCommandIds _ids;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  List<AccountRevisionView> history = const [];
  AccountView? account;

  /// Account names for the preview.
  Map<String, String> get names => {
    if (account case final a?) a.account.id.value: a.account.name,
  };
  LedgerRevision? _revision;
  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  bool _disposed = false;
  FormFeedback feedback = const FormFeedback();

  CalendarDate ownershipDate;
  String ownershipText = '';
  String ownershipReason = '';
  FormFeedback ownershipFeedback = const FormFeedback();
  bool ownershipSaved = false;

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      history = await _service.readAccountHistory(accountId);
      final view = await _service.readLedgerView(asOf: today);
      account = view.account(accountId);
      _revision = view.revision;
      unavailable = false;
      await _loadOwned();
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  void update(VoidCallback change) {
    change();
    ownershipFeedback = const FormFeedback();
    ownershipSaved = false;
    ownershipPreview = null;
    _notify();
  }

  /// Archives or restores the account with [reason]. Its balance keeps
  /// counting either way.
  Future<bool> setArchived(String reason) async {
    final a = account;
    final revision = _revision;
    if (a == null || revision == null || history.isEmpty || busy) return false;
    final payload = ArchiveAccountPayload(
      accountId: accountId,
      baseRevision: history.last.revision,
      reason: reason.trim(),
      archived: !a.account.archived,
    );
    return _submit('archive', payload, revision, (f) => feedback = f);
  }

  /// The owned balance at the close of [ownershipDate], read with the
  /// ledger revision a change is checked against.
  AccountBalance? ownedAtDate;
  LedgerRevision? _ownedRevision;
  int _ownedRequest = 0;
  CorrectionPreview? ownershipPreview;

  Future<void> _loadOwned() async {
    final request = ++_ownedRequest;
    try {
      final at = await _service.readLedgerView(asOf: ownershipDate);
      if (request != _ownedRequest) return;
      ownedAtDate = at.account(accountId)?.balance;
      _ownedRevision = at.revision;
    } on LedgerStoreUnavailable {
      if (request == _ownedRequest) unavailable = true;
    }
    _notify();
  }

  /// Changes the change date: the owned balance shown is read again.
  void setOwnershipDate(CalendarDate date) {
    update(() => ownershipDate = date);
    ownedAtDate = null;
    unawaited(_loadOwned());
  }

  /// The ownership change of the form, or null with the reasons.
  OwnershipAdjustmentPayload? _ownershipPayload() {
    final a = account;
    if (a == null) return null;
    final errors = <String, FieldErrorCode>{};
    Money? owned;
    switch (Money.parse(ownershipText, a.account.currency)) {
      case MoneyOk(:final value):
        owned = value;
      case MoneyFailure(:final code):
        errors['newOwnedAmount'] = fieldErrorFromMoney(code);
    }
    if (ownershipReason.trim().isEmpty) {
      errors['reason'] = FieldErrorCode.required;
    }
    final balance = ownedAtDate;
    if (errors.isNotEmpty || owned == null) {
      ownershipFeedback = FormFeedback(fields: errors);
      return null;
    }
    if (balance is! KnownBalance) {
      ownershipFeedback = FormFeedback(
        issues: [
          ReviewIssue(ReviewIssueCode.unknownBalance, [accountId.value]),
        ],
      );
      return null;
    }
    return OwnershipAdjustmentPayload(
      accountId: accountId,
      effectiveDate: EffectiveDate.dateOnly(
        date: ownershipDate,
        timeZoneId: _clock.timeZoneId,
        source: DateEvidenceSource.userEntered,
      ),
      // The balance the user saw for the change date.
      recordedBalance: balance.amount,
      newOwnedAmount: owned,
      reason: ownershipReason.trim(),
    );
  }

  /// Shows what the ownership change would do. Writes nothing.
  Future<void> previewOwnership() async {
    final payload = _ownershipPayload();
    final revision = _ownedRevision;
    if (payload == null || revision == null || busy) {
      _notify();
      return;
    }
    busy = true;
    _notify();
    try {
      ownershipPreview = await _service.previewSubmission(
        LedgerCommand(
          id: _ids.forPayload('ownership', payload),
          expectedRevision: revision,
          payload: payload,
        ),
      );
      final plan = ownershipPreview!.plan;
      ownershipFeedback = plan is PlanRejected
          ? FormFeedback.fromResult(plan.result)
          : const FormFeedback();
    } on LedgerStoreUnavailable {
      ownershipFeedback = const FormFeedback(storageUnavailable: true);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Records the previewed change against the ledger revision it showed.
  Future<bool> saveOwnership() async {
    final shown = ownershipPreview;
    final revision = _ownedRevision;
    if (shown == null || !shown.canSubmit || revision == null || busy) {
      return false;
    }
    final payload = _ownershipPayload();
    if (payload == null) {
      _notify();
      return false;
    }
    final ok = await _submit(
      'ownership',
      payload,
      shown.basedOn,
      (f) => ownershipFeedback = f,
    );
    if (ok) {
      ownershipSaved = true;
      ownershipText = '';
      ownershipReason = '';
      ownershipPreview = null;
      await _loadOwned();
    }
    return ok;
  }

  Future<bool> _submit(
    String step,
    CommandPayload payload,
    LedgerRevision revision,
    void Function(FormFeedback) report,
  ) async {
    busy = true;
    report(const FormFeedback());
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
        busy = false;
        await load();
        return true;
      }
      report(FormFeedback.fromResult(result));
      if (result is Conflict) {
        busy = false;
        await load();
      }
      return false;
    } on LedgerStoreUnavailable {
      report(const FormFeedback(storageUnavailable: true));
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

class AccountAuditScreen extends StatefulWidget {
  const AccountAuditScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.accountId,
    required this.onEditSelection,
  });

  final LedgerService service;
  final Clock clock;
  final AccountId accountId;

  /// Opens the selection editor; completes when it closes.
  final Future<void> Function(AccountId id) onEditSelection;

  @override
  State<AccountAuditScreen> createState() => _AccountAuditScreenState();
}

class _AccountAuditScreenState extends State<AccountAuditScreen> {
  late final AccountAuditViewModel _vm = AccountAuditViewModel(
    service: widget.service,
    clock: widget.clock,
    accountId: widget.accountId,
  )..load();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _reason = TextEditingController();

  @override
  void dispose() {
    _vm.dispose();
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _archive() async {
    final archived = _vm.account?.account.archived ?? false;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _ReasonDialog(
        title: archived
            ? AppLocalizations.of(context).restoreAction
            : AppLocalizations.of(context).archiveAction,
      ),
    );
    if (reason == null || !mounted) return;
    await whenSubmissionAllowed(context, () => _vm.setArchived(reason));
  }

  Future<void> _saveOwnership() async {
    await whenSubmissionAllowed(context, () async {
      final saved = await _vm.saveOwnership();
      if (saved) {
        _amount.clear();
        _reason.clear();
      }
      return saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountDetailsTitle)),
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
    final a = vm.account;
    if (vm.loading && a == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    if (a == null) return ErrorLine(l10n.auditMissing);
    final archived = a.account.archived;
    String? error(String field) => switch (vm.ownershipFeedback.fields[field]) {
      final code? => fieldErrorText(l10n, code),
      null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(a.account.name, style: Theme.of(context).textTheme.titleMedium),
        Text(accountTypeText(l10n, a.account.type)),
        Text(l10n.ownedBalanceText(balanceText(context, a.balance))),
        Text(selectionValueText(context, a.selectionValue)),
        Text(archived ? l10n.accountArchivedState : l10n.accountActiveState),
        const SizedBox(height: 8),
        FeedbackList(vm.feedback.generalMessages(l10n)),
        Text(l10n.archiveExplanation),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              key: AuditKeys.archive,
              onPressed: vm.busy ? null : _archive,
              child: Text(archived ? l10n.restoreAction : l10n.archiveAction),
            ),
            OutlinedButton(
              key: AuditKeys.editSelection,
              onPressed: vm.busy
                  ? null
                  : () async {
                      await widget.onEditSelection(widget.accountId);
                      if (mounted) await vm.load();
                    },
              child: Text(l10n.accountEditSelectionAction),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionHeading(l10n.ownershipHeading),
        Text(l10n.ownershipExplanation),
        FeedbackList(
          vm.ownershipFeedback.generalMessages(
            l10n,
            shownFields: const {'newOwnedAmount', 'reason'},
            subjectNames: {a.account.id.value: a.account.name},
          ),
        ),
        DateChoiceTile(
          label: l10n.entryDateLabel,
          date: vm.ownershipDate,
          today: vm.today,
          onChanged: vm.setOwnershipDate,
        ),
        if (vm.ownedAtDate case final owned?)
          Text(
            l10n.ownershipOwnedOn(
              formatDate(context, vm.ownershipDate),
              balanceText(context, owned),
            ),
          ),
        PrivateTextField(
          key: AuditKeys.ownershipAmount,
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.ownershipNewAmountLabel,
            suffixText: a.account.currency.code,
            errorText: error('newOwnedAmount'),
          ),
          onChanged: (v) => vm.update(() => vm.ownershipText = v),
        ),
        PrivateTextField(
          key: AuditKeys.ownershipReason,
          controller: _reason,
          decoration: InputDecoration(
            labelText: l10n.correctionReasonLabel,
            errorText: error('reason'),
          ),
          onChanged: (v) => vm.update(() => vm.ownershipReason = v),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: AuditKeys.ownershipPreview,
          onPressed: vm.busy ? null : vm.previewOwnership,
          child: Text(l10n.reviewChangesAction),
        ),
        if (vm.ownershipPreview case final preview?) ...[
          const SizedBox(height: 8),
          ChangePreviewCard(preview: preview, names: vm.names),
          if (preview.canSubmit)
            FilledButton(
              key: AuditKeys.ownershipSave,
              onPressed: vm.busy ? null : _saveOwnership,
              child: Text(l10n.ownershipSaveAction),
            ),
        ],
        if (vm.ownershipSaved)
          Semantics(liveRegion: true, child: Text(l10n.ownershipSaved)),
        const SizedBox(height: 16),
        SectionHeading(l10n.accountHistoryHeading),
        for (final r in vm.history.reversed)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.accountVersion(
                        r.revision.toString(),
                        r.account.name,
                      ),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (r.account.archived) Text(l10n.accountVersionArchived),
                    if (r.reason case final reason? when reason.isNotEmpty)
                      Text(l10n.auditReason(reason)),
                    Text(
                      l10n.auditRecordedAt(
                        formatDate(context, _localDate(r.recordedAtUtc)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Asks for the required reason of an archive or restore.
class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.title});

  final String title;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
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
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.archiveExplanation),
            PrivateTextField(
              key: AuditKeys.archiveReason,
              controller: _reason,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.correctionReasonLabel,
              ),
              onChanged: (_) => setState(() {}),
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
          key: AuditKeys.archiveConfirm,
          onPressed: _reason.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_reason.text),
          child: Text(widget.title),
        ),
      ],
    );
  }
}
