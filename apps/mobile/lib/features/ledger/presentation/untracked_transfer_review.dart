/// Transfers to or from an owned account that is not tracked yet. They
/// leave whole wealth incomplete until the same transfer is linked to an
/// account (never a second movement). Linking needs the account's opening
/// value before the transfer, or an explicit confirmation that a later
/// opening already includes it, so nothing is counted twice; otherwise it
/// stays pending for review.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/draft_repository.dart';
import '../data/ledger_queries.dart';
import '../domain/accounts.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/revisions.dart';
import '../domain/transfers.dart';
import 'command_ids.dart';
import 'issue_text.dart';
import 'ledger_format.dart';
import 'open_editors.dart';
import 'transfer_screen.dart' show ChangePreviewCard;
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class UntrackedKeys {
  static ValueKey<String> row(OperationId id) =>
      ValueKey<String>('untracked-${id.value}');
  static ValueKey<String> account(OperationId id, AccountId account) =>
      ValueKey<String>('untracked-${id.value}-account-${account.value}');
  static ValueKey<String> counterpart(OperationId id) =>
      ValueKey<String>('untracked-${id.value}-counterpart');
  static ValueKey<String> reason(OperationId id) =>
      ValueKey<String>('untracked-${id.value}-reason');
  static ValueKey<String> rebase(OperationId id) =>
      ValueKey<String>('untracked-${id.value}-rebase');
  static ValueKey<String> link(OperationId id) =>
      ValueKey<String>('untracked-${id.value}-link');
  static ValueKey<String> preview(OperationId id) =>
      ValueKey<String>('untracked-${id.value}-preview');
}

/// The link form of one incomplete transfer.
final class LinkForm {
  AccountId? accountId;
  String counterpartText = '';
  String reason = '';
  bool confirmRebase = false;
  FormFeedback feedback = const FormFeedback();

  /// What linking would change; cleared by any edit.
  CorrectionPreview? preview;

  /// The preview asked to confirm that a later opening already includes
  /// this transfer.
  bool rebaseAsked = false;
}

class UntrackedReviewViewModel extends ChangeNotifier {
  UntrackedReviewViewModel({required this._service, required this._clock})
    : _ids = StableCommandIds(_service.newId);

  final LedgerService _service;
  final StableCommandIds _ids;
  final Clock _clock;

  LedgerView? _view;
  List<OperationRevision> transfers = const [];
  final Map<OperationId, LinkForm> forms = {};
  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  bool _disposed = false;

  /// Kept link forms by transfer (half-filled text or a kept command).
  final Map<OperationId, KeptForm> _drafts = {};

  Map<String, String> get names => {
    for (final a in _view?.accounts ?? const <AccountView>[])
      a.account.id.value: a.account.name,
  };

  LinkForm formOf(OperationId id) => forms.putIfAbsent(id, LinkForm.new);

  /// The tracked account of a transfer.
  AccountId? trackedOf(TransferDetails t) =>
      switch ((t.source, t.destination)) {
        (TrackedEndpoint(:final accountId), _) => accountId,
        (_, TrackedEndpoint(:final accountId)) => accountId,
        _ => null,
      };

  String untrackedLabelOf(TransferDetails t) =>
      switch ((t.source, t.destination)) {
        (UntrackedEndpoint(:final label), _) => label,
        (_, UntrackedEndpoint(:final label)) => label,
        _ => '',
      };

  /// The amount on the untracked side.
  Money untrackedAmountOf(TransferDetails t) =>
      t.source is UntrackedEndpoint ? t.sourceAmount : t.destinationAmount;

  /// Accounts the untracked side may be linked to.
  List<Account> candidatesFor(TransferDetails t) => [
    for (final a in _view?.routineAccounts ?? const <AccountView>[])
      if (a.account.id != trackedOf(t)) a.account,
  ]..sort((a, b) => a.name.compareTo(b.name));

  Account? account(AccountId? id) =>
      id == null ? null : _view?.account(id)?.account;

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      _view = await _service.readLedgerView(asOf: _clock.today());
      final found = <OperationRevision>[];
      HistoryCursor? cursor;
      while (true) {
        final page = await _service.queryHistory(
          HistoryFilter(types: const {EntryType.transfer}),
          cursor: cursor,
        );
        switch (page) {
          case HistoryPage(:final entries, :final next):
            found.addAll([
              for (final e in entries)
                if (e.transfer case final t? when !t.isComplete) e,
            ]);
            cursor = next;
          case HistoryRevisionChanged():
            // Changed while paging: start again from the first page.
            found.clear();
            cursor = null;
            continue;
          case HistoryUnavailable():
            throw const LedgerStoreUnavailable();
        }
        if (cursor == null) break;
      }
      transfers = found;
      await _restoreDrafts();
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
    for (final form in forms.values) {
      form.preview = null;
    }
    _notify();
  }

  /// The command ID a link is previewed and submitted under.
  CommandId _commandIdFor(OperationId id, ResolveTransferPayload payload) =>
      _drafts[id]?.commandId ?? _ids.forPayload('link-${id.value}', payload);

  /// Shows what linking would change. Writes nothing.
  Future<void> previewLink(OperationRevision transfer) async {
    final view = _view;
    if (view == null || busy) return;
    final form = formOf(transfer.operationId);
    final payload = _payloadFor(transfer);
    if (payload == null) {
      _notify();
      return;
    }
    busy = true;
    form.feedback = const FormFeedback();
    _notify();
    try {
      final preview = await _service.previewSubmission(
        LedgerCommand(
          id: _commandIdFor(transfer.operationId, payload),
          expectedRevision: view.revision,
          payload: payload,
        ),
      );
      form.preview = preview;
      if (preview.plan case PlanRejected(:final result)) {
        form.feedback = FormFeedback.fromResult(result);
        if (result case NeedsReview(:final issues)
            when issues.any(
              (i) => i.code == ReviewIssueCode.rebaseConfirmationRequired,
            )) {
          form.rebaseAsked = true;
        }
      }
    } on LedgerStoreUnavailable {
      form.feedback = const FormFeedback(storageUnavailable: true);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Refills link forms from kept drafts (same command IDs).
  Future<void> _restoreDrafts() async {
    final shown = {for (final t in transfers) t.operationId};
    for (final d in (await _service.readDrafts()).drafts) {
      switch (d.body) {
        case CommandDraftBody(payload: final ResolveTransferPayload p)
            when shown.contains(p.operationId) &&
                !_drafts.containsKey(p.operationId):
          _drafts[p.operationId] = _keptFor(d);
          formOf(p.operationId)
            ..accountId = p.accountId
            ..counterpartText = p.counterpartAmount?.toDecimalString() ?? ''
            ..reason = p.reason
            ..confirmRebase = p.confirmRebase;
        case FormDraftBody(editor: FormEditorKind.untrackedLink, :final fields):
          final id = OperationId(fields['operation'] ?? '');
          if (!shown.contains(id) || _drafts.containsKey(id)) continue;
          _drafts[id] = _keptFor(d);
          formOf(id)
            ..accountId = switch (fields['account']) {
              final v? => AccountId(v),
              null => null,
            }
            ..counterpartText = fields['counterpart'] ?? ''
            ..reason = fields['reason'] ?? ''
            ..confirmRebase = fields['rebase'] == 'true';
        case _:
          break;
      }
    }
  }

  KeptForm _keptFor(LedgerDraft? draft) =>
      KeptForm(_service, _clock, FormEditorKind.untrackedLink, resumed: draft);

  /// Before the dataset closes for the background: keeps every link form
  /// with input, even half-filled, as an encrypted draft (never submitted).
  Future<void> flush() async {
    if (loading || busy || _view == null) return;
    for (final MapEntry(key: id, value: form) in forms.entries.toList()) {
      final touched =
          form.accountId != null ||
          form.counterpartText.isNotEmpty ||
          form.reason.isNotEmpty ||
          form.confirmRebase;
      if (!touched && !_drafts.containsKey(id)) continue;
      await _drafts.putIfAbsent(id, () => _keptFor(null)).keep({
        'operation': id.value,
        'account': ?form.accountId?.value,
        'counterpart': form.counterpartText,
        'reason': form.reason,
        'rebase': form.confirmRebase ? 'true' : '',
      });
    }
  }

  /// A kept link draft to reopen after the dataset reopens, if any.
  String? get reopenDraftId =>
      [for (final k in _drafts.values) ?k.draftId].firstOrNull;

  /// The link payload of [transfer]'s form, or null (with the reasons in
  /// the form's feedback).
  ResolveTransferPayload? _payloadFor(OperationRevision transfer) {
    final details = transfer.transfer;
    if (details == null) return null;
    final form = formOf(transfer.operationId);
    final target = account(form.accountId);
    final errors = <String, FieldErrorCode>{};
    if (target == null) errors['accountId'] = FieldErrorCode.required;
    if (form.reason.trim().isEmpty) errors['reason'] = FieldErrorCode.required;
    Money? counterpart;
    if (target != null &&
        target.currency != untrackedAmountOf(details).currency) {
      switch (Money.parseMagnitude(form.counterpartText, target.currency)) {
        case MoneyOk(:final value):
          counterpart = value;
        case MoneyFailure(:final code):
          errors['counterpartAmount'] = fieldErrorFromMoney(code);
      }
    }
    if (errors.isNotEmpty) {
      form.feedback = FormFeedback(fields: errors);
      return null;
    }
    return ResolveTransferPayload(
      operationId: transfer.operationId,
      baseRevision: transfer.revision,
      accountId: target!.id,
      reason: form.reason.trim(),
      counterpartAmount: counterpart,
      confirmRebase: form.confirmRebase,
    );
  }

  Future<bool> link(OperationRevision transfer) async {
    final view = _view;
    if (view == null || transfer.transfer == null || busy) return false;
    final form = formOf(transfer.operationId);
    final payload = _payloadFor(transfer);
    if (payload == null) {
      _notify();
      return false;
    }
    busy = true;
    form.feedback = const FormFeedback();
    _notify();
    try {
      final CommandResult result;
      final kept = _drafts[transfer.operationId];
      final keptId = kept?.draftId;
      if (kept != null && keptId != null) {
        // Submitted as its kept draft under the draft's command ID, so the
        // commit removes the draft.
        final now = _clock.nowUtc();
        final saved = await _service.saveDraft(
          LedgerDraft(
            id: keptId,
            commandId: kept.commandId!,
            body: CommandDraftBody(payload),
            createdAtUtc: kept.createdAtUtc ?? now,
            updatedAtUtc: now,
          ),
        );
        result = saved == DraftSaveResult.storageUnavailable
            ? const StorageUnavailable()
            : await _service.submitDraft(
                keptId,
                expectedRevision: view.revision,
              );
      } else {
        result = await _service.submit(
          LedgerCommand(
            id: _commandIdFor(transfer.operationId, payload),
            expectedRevision: view.revision,
            payload: payload,
          ),
        );
      }
      if (result is Committed || result is AlreadyCommitted) {
        _drafts.remove(transfer.operationId);
        forms.remove(transfer.operationId);
        busy = false;
        await load();
        return true;
      }
      form.feedback = FormFeedback.fromResult(result);
      if (result is Conflict) {
        busy = false;
        await load();
      }
      return false;
    } on LedgerStoreUnavailable {
      form.feedback = const FormFeedback(storageUnavailable: true);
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

class UntrackedTransferReviewScreen extends StatefulWidget {
  const UntrackedTransferReviewScreen({
    super.key,
    required this.service,
    required this.clock,
    this.editors,
    this.editorRoute,
  });

  final LedgerService service;
  final Clock clock;

  /// Where the app saves and reopens this editor around backgrounding.
  final OpenEditors? editors;

  /// The route that reopens this editor (kept drafts reload with it).
  final String? editorRoute;

  @override
  State<UntrackedTransferReviewScreen> createState() =>
      _UntrackedTransferReviewScreenState();
}

class _UntrackedTransferReviewScreenState
    extends State<UntrackedTransferReviewScreen> {
  late final UntrackedReviewViewModel _vm = UntrackedReviewViewModel(
    service: widget.service,
    clock: widget.clock,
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.untrackedTitle)),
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
    if (vm.loading && vm.transfers.isEmpty) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.untrackedIntro),
        const SizedBox(height: 16),
        if (vm.transfers.isEmpty) Text(l10n.untrackedEmpty),
        for (final t in vm.transfers) _TransferCard(vm, t),
      ],
    );
  }
}

class _TransferCard extends StatelessWidget {
  const _TransferCard(this.vm, this.transfer);

  final UntrackedReviewViewModel vm;
  final OperationRevision transfer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final details = transfer.transfer!;
    final id = transfer.operationId;
    final form = vm.formOf(id);
    final tracked = vm.account(vm.trackedOf(details));
    final target = vm.account(form.accountId);
    final needsCounterpart =
        target != null &&
        target.currency != vm.untrackedAmountOf(details).currency;
    String? error(String field) => switch (form.feedback.fields[field]) {
      final code? => fieldErrorText(l10n, code),
      null => null,
    };
    return Card(
      key: UntrackedKeys.row(id),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              details.source is UntrackedEndpoint
                  ? l10n.untrackedIncoming(
                      vm.untrackedLabelOf(details),
                      tracked?.name ?? '',
                      formatMoney(context, details.destinationAmount),
                    )
                  : l10n.untrackedOutgoing(
                      tracked?.name ?? '',
                      vm.untrackedLabelOf(details),
                      formatMoney(context, details.sourceAmount),
                    ),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(formatDate(context, transfer.effectiveDate.date)),
            const SizedBox(height: 8),
            FeedbackList(
              form.feedback.generalMessages(
                l10n,
                shownFields: const {'accountId', 'reason', 'counterpartAmount'},
                subjectNames: vm.names,
              ),
            ),
            SectionHeading(l10n.untrackedLinkHeading),
            if (error('accountId') case final e?) ErrorLine(e),
            RadioGroup<AccountId>(
              groupValue: form.accountId,
              onChanged: (a) => vm.update(() => form.accountId = a),
              child: Column(
                children: [
                  for (final a in vm.candidatesFor(details))
                    RadioListTile<AccountId>(
                      key: UntrackedKeys.account(id, a.id),
                      value: a.id,
                      contentPadding: EdgeInsets.zero,
                      title: Text(a.name),
                      subtitle: Text(a.currency.code),
                    ),
                ],
              ),
            ),
            if (needsCounterpart)
              PrivateTextField(
                key: UntrackedKeys.counterpart(id),
                initialValue: form.counterpartText,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.untrackedCounterpartLabel,
                  suffixText: target.currency.code,
                  errorText: error('counterpartAmount'),
                ),
                onChanged: (v) => vm.update(() => form.counterpartText = v),
              ),
            // Asked only when the preview needs it.
            if (form.rebaseAsked || form.confirmRebase)
              CheckboxListTile(
                key: UntrackedKeys.rebase(id),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: form.confirmRebase,
                onChanged: (v) =>
                    vm.update(() => form.confirmRebase = v ?? false),
                title: Text(l10n.untrackedRebaseLabel),
              ),
            PrivateTextField(
              key: UntrackedKeys.reason(id),
              initialValue: form.reason,
              decoration: InputDecoration(
                labelText: l10n.adjustmentReasonLabel,
                errorText: error('reason'),
              ),
              onChanged: (v) => vm.update(() => form.reason = v),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              key: UntrackedKeys.preview(id),
              onPressed: vm.busy ? null : () => vm.previewLink(transfer),
              child: Text(l10n.reviewChangesAction),
            ),
            if (form.preview case final preview?) ...[
              const SizedBox(height: 12),
              ChangePreviewCard(preview: preview, names: vm.names),
              if (preview.canSubmit) ...[
                const SizedBox(height: 12),
                FilledButton(
                  key: UntrackedKeys.link(id),
                  onPressed: vm.busy
                      ? null
                      : () => whenSubmissionAllowed(
                          context,
                          () => vm.link(transfer),
                        ),
                  child: Text(l10n.untrackedLinkAction),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
