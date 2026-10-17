/// Portfolio groups: a portfolio-total account and its holding accounts are
/// declared (never inferred from a ticker) as alternative views of the same
/// money. Exactly one view counts from a date; a switch must reconcile, or
/// the difference must be explained, before totals are complete.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../domain/accounts.dart';
import '../domain/aggregation.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import 'issue_text.dart';
import 'ledger_format.dart';
import 'command_ids.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class AggregationKeys {
  static const createGroup = ValueKey<String>('groups-create');

  static ValueKey<String> total(AccountId id) =>
      ValueKey<String>('groups-total-${id.value}');
  static ValueKey<String> holding(AccountId id) =>
      ValueKey<String>('groups-holding-${id.value}');
  static ValueKey<String> representation(String group, Representation r) =>
      ValueKey<String>('groups-$group-${r.name}');
  static ValueKey<String> adjustAccount(String group, AccountId id) =>
      ValueKey<String>('groups-$group-adjust-${id.value}');
  static ValueKey<String> adjustAmount(String group) =>
      ValueKey<String>('groups-$group-adjust-amount');
  static ValueKey<String> adjustReason(String group) =>
      ValueKey<String>('groups-$group-adjust-reason');
  static ValueKey<String> save(String group) =>
      ValueKey<String>('groups-$group-save');
}

/// The counting-choice form of one group.
final class ChoiceForm {
  ChoiceForm(this.date);

  Representation? representation;
  CalendarDate date;
  AccountId? adjustmentAccount;
  String adjustmentText = '';
  String adjustmentReason = '';

  /// Values that differ at the close of the day before [date].
  SwitchNeedsExplanation? mismatch;
  FormFeedback feedback = const FormFeedback();
  bool saving = false;
}

class AggregationEditorViewModel extends ChangeNotifier {
  AggregationEditorViewModel({required this._service, required this._clock})
    : _ids = StableCommandIds(_service.newId);

  final LedgerService _service;
  final Clock _clock;
  final StableCommandIds _ids;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  /// The ledger as of [today].
  LedgerView? _view;
  bool loading = true;
  bool unavailable = false;
  bool _disposed = false;

  AccountId? newTotal;
  final Set<AccountId> newHoldings = {};
  FormFeedback groupFeedback = const FormFeedback();
  bool creating = false;
  String? _newGroupId;
  final Map<String, ChoiceForm> forms = {};

  Map<AccountId, Account> get accounts => {
    for (final a in _view?.accounts ?? const <AccountView>[])
      a.account.id: a.account,
  };

  List<AggregationGroup> get groups => [
    for (final g in _view?.groups ?? const <GroupView>[]) g.group,
  ];

  /// Accounts in no group, which may form a new one.
  List<Account> get ungrouped => [
    for (final a in _view?.accounts ?? const <AccountView>[])
      if (a.groupId == null) a.account,
  ]..sort((a, b) => a.name.compareTo(b.name));

  AggregationRevision? activeOf(AggregationGroup group) =>
      _view?.groups.where((g) => g.group.id == group.id).firstOrNull?.active;

  ChoiceForm formOf(AggregationGroup group) =>
      forms.putIfAbsent(group.id, () => ChoiceForm(today));

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      _view = await _service.readLedgerView(asOf: today);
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
    _notify();
  }

  Future<bool> createGroup() async {
    final s = _view;
    if (s == null || creating) return false;
    final total = newTotal;
    if (total == null || newHoldings.isEmpty) {
      groupFeedback = const FormFeedback(
        fields: {'holdingAccountIds': FieldErrorCode.invalidGroup},
      );
      _notify();
      return false;
    }
    creating = true;
    groupFeedback = const FormFeedback();
    _notify();
    try {
      final payload = ConfigureAggregationPayload(
        groupId: _newGroupId ??= _service.newId(),
        totalAccountId: total,
        holdingAccountIds: [
          for (final a in ungrouped)
            if (newHoldings.contains(a.id)) a.id,
        ],
      );
      final result = await _service.submit(
        LedgerCommand(
          id: _ids.forPayload('group', payload),
          expectedRevision: s.revision,
          payload: payload,
        ),
      );
      if (result is Committed || result is AlreadyCommitted) {
        newTotal = null;
        newHoldings.clear();
        _newGroupId = null;
        await load();
        return true;
      }
      groupFeedback = FormFeedback.fromResult(result);
      if (result is Conflict) await load();
      return false;
    } on LedgerStoreUnavailable {
      groupFeedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      creating = false;
      _notify();
    }
  }

  /// Saves the counting choice of [group]. A switch that does not
  /// reconcile returns the compared values for an explained adjustment.
  Future<bool> saveChoice(AggregationGroup group) async {
    final s = _view;
    final form = formOf(group);
    if (s == null || form.saving) return false;
    final representation = form.representation;
    if (representation == null) {
      form.feedback = const FormFeedback(
        fields: {'representation': FieldErrorCode.required},
      );
      _notify();
      return false;
    }
    ExplainedAdjustment? adjustment;
    if (form.mismatch != null && form.adjustmentText.trim().isNotEmpty) {
      final account = accounts[form.adjustmentAccount];
      final reason = form.adjustmentReason.trim();
      final errors = <String, FieldErrorCode>{};
      if (account == null) {
        errors['adjustmentAccount'] = FieldErrorCode.required;
      }
      if (reason.isEmpty) errors['adjustmentReason'] = FieldErrorCode.required;
      final currency = account?.currency ?? form.mismatch!.difference.currency;
      switch (Money.parse(form.adjustmentText, currency)) {
        case MoneyOk(:final value) when account != null && reason.isNotEmpty:
          adjustment = ExplainedAdjustment(
            accountId: account.id,
            amount: value,
            reason: reason,
          );
        case MoneyOk():
          break;
        case MoneyFailure(:final code):
          errors['adjustmentAmount'] = fieldErrorFromMoney(code);
      }
      if (errors.isNotEmpty) {
        form.feedback = FormFeedback(fields: errors);
        _notify();
        return false;
      }
    }
    form.saving = true;
    form.feedback = const FormFeedback();
    _notify();
    try {
      // One command (and revision ID) per distinct choice, so a retry of
      // the same choice reuses both and stays idempotent.
      final id = _ids.forPayload(
        'switch-${group.id}',
        SwitchAggregationPayload(
          revisionId: 'choice',
          groupId: group.id,
          effectiveDate: form.date,
          representation: representation,
          adjustment: adjustment,
          reason: adjustment?.reason,
        ),
      );
      final command = LedgerCommand(
        id: id,
        expectedRevision: s.revision,
        payload: SwitchAggregationPayload(
          revisionId: id.value,
          groupId: group.id,
          effectiveDate: form.date,
          representation: representation,
          adjustment: adjustment,
          reason: adjustment?.reason,
        ),
      );
      final result = await _service.submit(command);
      switch (result) {
        case Committed() || AlreadyCommitted():
          forms.remove(group.id);
          await load();
          return true;
        case NeedsReview(:final issues)
            when issues.any(
              (i) => i.code == ReviewIssueCode.representationSwitchUnreconciled,
            ):
          form.mismatch = await _compare(group, form.date);
          form.feedback = FormFeedback.fromResult(result);
        default:
          form.feedback = FormFeedback.fromResult(result);
          if (result is Conflict) await load();
      }
      return false;
    } on LedgerStoreUnavailable {
      form.feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      form.saving = false;
      _notify();
    }
  }

  /// Both views at the close of the day before [date] (how the switch is
  /// checked).
  Future<SwitchNeedsExplanation?> _compare(
    AggregationGroup group,
    CalendarDate date,
  ) async {
    final dayBefore = previousDay(date);
    if (dayBefore == null) return null;
    final before = await _service.readLedgerView(asOf: dayBefore);
    final evaluation = evaluateSwitch(
      group: group,
      balances: {
        for (final id in group.members)
          id:
              before.account(id)?.balance ??
              const UnknownBalance(UnknownBalanceReason.noOpeningValue),
      },
    );
    return evaluation is SwitchNeedsExplanation ? evaluation : null;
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

class AggregationEditorScreen extends StatefulWidget {
  const AggregationEditorScreen({
    super.key,
    required this.service,
    required this.clock,
  });

  final LedgerService service;
  final Clock clock;

  @override
  State<AggregationEditorScreen> createState() =>
      _AggregationEditorScreenState();
}

class _AggregationEditorScreenState extends State<AggregationEditorScreen> {
  late final AggregationEditorViewModel _editor = AggregationEditorViewModel(
    service: widget.service,
    clock: widget.clock,
  )..load();

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.groupsTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _editor,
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
    final editor = _editor;
    if (editor.loading && editor.accounts.isEmpty) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (editor.unavailable) return ErrorLine(l10n.storageReadFailed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.groupsIntro),
        const SizedBox(height: 16),
        if (editor.groups.isEmpty) Text(l10n.groupsEmpty),
        for (final group in editor.groups) _GroupCard(editor, group),
        const SizedBox(height: 16),
        _NewGroup(editor),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard(this.editor, this.group);

  final AggregationEditorViewModel editor;
  final AggregationGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accounts = editor.accounts;
    final active = editor.activeOf(group);
    final form = editor.formOf(group);
    final mismatch = form.mismatch;
    String nameOf(AccountId id) => accounts[id]?.name ?? '';
    final names = {
      for (final a in accounts.values) a.id.value: a.name,
      group.id: l10n.groupName(nameOf(group.totalAccountId)),
    };
    String? error(String field) => switch (form.feedback.fields[field]) {
      final code? => fieldErrorText(l10n, code),
      null => null,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.groupName(nameOf(group.totalAccountId))),
            Text(
              l10n.groupMembers(
                nameOf(group.totalAccountId),
                group.holdingAccountIds.map(nameOf).join(', '),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              active == null
                  ? l10n.representationNone
                  : l10n.representationActive(
                      representationText(l10n, active.representation),
                      formatDate(context, active.effectiveDate),
                    ),
            ),
            FeedbackList(
              form.feedback.generalMessages(
                l10n,
                shownFields: const {
                  'adjustmentAccount',
                  'adjustmentAmount',
                  'adjustmentReason',
                },
                subjectNames: names,
              ),
            ),
            RadioGroup<Representation>(
              groupValue: form.representation,
              onChanged: (r) => editor.update(() => form.representation = r),
              child: Column(
                children: [
                  for (final r in Representation.values)
                    RadioListTile<Representation>(
                      key: AggregationKeys.representation(group.id, r),
                      value: r,
                      contentPadding: EdgeInsets.zero,
                      title: Text(representationText(l10n, r)),
                    ),
                ],
              ),
            ),
            DateChoiceTile(
              label: l10n.switchDateLabel,
              date: form.date,
              today: editor.today,
              onChanged: (d) => editor.update(() {
                form.date = d;
                form.mismatch = null;
              }),
            ),
            if (mismatch != null) ...[
              Text(
                l10n.switchMismatch(
                  formatDate(context, previousDay(form.date) ?? form.date),
                  formatMoney(context, mismatch.totalValue),
                  formatMoney(context, mismatch.holdingsValue),
                  formatMoney(context, mismatch.difference),
                ),
              ),
              const SizedBox(height: 8),
              SectionHeading(l10n.adjustmentAccountLabel),
              if (error('adjustmentAccount') case final e?) ErrorLine(e),
              RadioGroup<AccountId>(
                groupValue: form.adjustmentAccount,
                onChanged: (id) =>
                    editor.update(() => form.adjustmentAccount = id),
                child: Column(
                  children: [
                    for (final id in group.members)
                      RadioListTile<AccountId>(
                        key: AggregationKeys.adjustAccount(group.id, id),
                        value: id,
                        contentPadding: EdgeInsets.zero,
                        title: Text(nameOf(id)),
                      ),
                  ],
                ),
              ),
              PrivateTextField(
                key: AggregationKeys.adjustAmount(group.id),
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.adjustmentAmountLabel,
                  errorText: error('adjustmentAmount'),
                ),
                onChanged: (v) => editor.update(() => form.adjustmentText = v),
              ),
              PrivateTextField(
                key: AggregationKeys.adjustReason(group.id),
                decoration: InputDecoration(
                  labelText: l10n.adjustmentReasonLabel,
                  errorText: error('adjustmentReason'),
                ),
                onChanged: (v) =>
                    editor.update(() => form.adjustmentReason = v),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              key: AggregationKeys.save(group.id),
              onPressed: form.saving
                  ? null
                  : () => whenSubmissionAllowed(
                      context,
                      () => editor.saveChoice(group),
                    ),
              child: Text(l10n.chooseRepresentationAction),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewGroup extends StatelessWidget {
  const _NewGroup(this.editor);

  final AggregationEditorViewModel editor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final candidates = editor.ungrouped;
    if (candidates.length < 2) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.newGroupHeading),
            FeedbackList(editor.groupFeedback.generalMessages(l10n)),
            SectionHeading(l10n.groupTotalLabel),
            RadioGroup<AccountId>(
              groupValue: editor.newTotal,
              onChanged: (id) => editor.update(() {
                editor.newTotal = id;
                if (id != null) editor.newHoldings.remove(id);
              }),
              child: Column(
                children: [
                  for (final a in candidates)
                    RadioListTile<AccountId>(
                      key: AggregationKeys.total(a.id),
                      value: a.id,
                      contentPadding: EdgeInsets.zero,
                      title: Text(a.name),
                    ),
                ],
              ),
            ),
            SectionHeading(l10n.groupHoldingsLabel),
            for (final a in candidates)
              if (a.id != editor.newTotal)
                CheckboxListTile(
                  key: AggregationKeys.holding(a.id),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: editor.newHoldings.contains(a.id),
                  title: Text(a.name),
                  onChanged: (v) => editor.update(() {
                    if (v ?? false) {
                      editor.newHoldings.add(a.id);
                    } else {
                      editor.newHoldings.remove(a.id);
                    }
                  }),
                ),
            const SizedBox(height: 12),
            FilledButton(
              key: AggregationKeys.createGroup,
              onPressed: editor.creating
                  ? null
                  : () => whenSubmissionAllowed(context, editor.createGroup),
              child: Text(l10n.createGroupAction),
            ),
          ],
        ),
      ),
    );
  }
}
