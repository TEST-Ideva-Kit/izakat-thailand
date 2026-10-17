/// Drafts, categories and entry templates. A template only prefills a
/// draft: an occurrence that has arrived is offered as "create draft" or
/// "dismiss", never posted on its own, so balances never change from a
/// template. Unreadable drafts can be discarded.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/draft_repository.dart';
import '../domain/accounts.dart';
import '../domain/entries.dart';
import '../domain/ledger_models.dart';
import '../domain/revisions.dart';
import '../domain/templates.dart';
import '../domain/transfers.dart';
import 'entry_screen.dart' show entryTypeText;
import 'issue_text.dart';
import 'ledger_format.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class TemplatesKeys {
  static const newTemplate = ValueKey<String>('templates-new');
  static const categoryName = ValueKey<String>('templates-category-name');
  static const addCategory = ValueKey<String>('templates-category-add');
  static const editorName = ValueKey<String>('template-name');
  static const editorAmount = ValueKey<String>('template-amount');
  static const editorNote = ValueKey<String>('template-note');
  static const editorMonthly = ValueKey<String>('template-monthly');
  static const editorDay = ValueKey<String>('template-day');
  static const editorSave = ValueKey<String>('template-save');

  static ValueKey<String> resume(String draftId) =>
      ValueKey<String>('drafts-resume-$draftId');
  static ValueKey<String> discard(String draftId) =>
      ValueKey<String>('drafts-discard-$draftId');
  static ValueKey<String> createDraft(String occurrenceId) =>
      ValueKey<String>('occurrence-draft-$occurrenceId');
  static ValueKey<String> dismiss(String occurrenceId) =>
      ValueKey<String>('occurrence-dismiss-$occurrenceId');
  static ValueKey<String> edit(String templateId) =>
      ValueKey<String>('templates-edit-$templateId');
  static ValueKey<String> archive(String templateId) =>
      ValueKey<String>('templates-archive-$templateId');
  static ValueKey<String> editorType(RoutineEntryType t) =>
      ValueKey<String>('template-type-${t.name}');
  static ValueKey<String> editorAccount(AccountId id) =>
      ValueKey<String>('template-account-${id.value}');
}

class TemplatesViewModel extends ChangeNotifier {
  TemplatesViewModel({required this._service, required this._clock});

  final LedgerService _service;
  final Clock _clock;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  List<LedgerDraft> drafts = const [];
  List<String> unreadable = const [];
  List<EntryTemplate> templates = const [];
  List<CategoryLabel> categories = const [];
  List<(EntryTemplate, TemplateOccurrence)> due = const [];
  Map<AccountId, Account> accounts = const {};
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      final view = await _service.readLedgerView(asOf: today);
      accounts = {for (final a in view.accounts) a.account.id: a.account};
      final listing = await _service.readDrafts();
      drafts = listing.drafts;
      unreadable = listing.unreadableIds;
      templates = [
        for (final t in (await _service.listTemplates()).templates)
          if (!t.archived) t.template,
      ];
      categories = [
        for (final c in await _service.listCategories())
          if (!c.archived) c,
      ];
      final byId = {for (final t in templates) t.id: t};
      due = [
        for (final o in await _service.dueTemplateOccurrences(through: today))
          if (byId[o.templateId] case final t?) (t, o),
      ];
      unavailable = false;
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// The last local write did not save (shown to the user).
  bool writeFailed = false;

  /// Runs one local write; true when it saved.
  Future<bool> _run(Future<bool> Function() body) async {
    if (busy) return false;
    busy = true;
    writeFailed = false;
    _notify();
    var saved = false;
    try {
      saved = await body();
    } on LedgerStoreUnavailable {
      saved = false;
    } finally {
      busy = false;
    }
    writeFailed = !saved;
    await load();
    return saved;
  }

  static bool _ok(LocalWriteResult r) => r == LocalWriteResult.saved;

  Future<bool> discardDraft(String id) =>
      _run(() async => _ok(await _service.discardDraft(id)));

  /// Prefills a draft from an arrived occurrence. Nothing is posted.
  Future<bool> draftOccurrence(TemplateOccurrence occurrence) => _run(
    () async =>
        await _service.draftFromOccurrence(occurrence.id) is OccurrenceDrafted,
  );

  Future<bool> dismiss(TemplateOccurrence occurrence) =>
      _run(() async => _ok(await _service.dismissOccurrence(occurrence.id)));

  Future<bool> archive(EntryTemplate template) =>
      _run(() async => _ok(await _service.archiveTemplate(template.id)));

  Future<bool> addCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    return _run(
      () async =>
          _ok(await _service.saveCategory(id: _service.newId(), name: trimmed)),
    );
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

/// Drafts, arrived template occurrences, templates and categories.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.onResumeDraft,
    required this.onEditTemplate,
  });

  final LedgerService service;
  final Clock clock;

  /// Opens the entry screen on a draft; completes when it closes.
  final Future<void> Function(String draftId) onResumeDraft;

  /// Opens the template editor (null for a new template).
  final Future<void> Function(EntryTemplate? template) onEditTemplate;

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  late final TemplatesViewModel _vm = TemplatesViewModel(
    service: widget.service,
    clock: widget.clock,
  )..load();
  final TextEditingController _category = TextEditingController();

  @override
  void dispose() {
    _vm.dispose();
    _category.dispose();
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
      appBar: AppBar(title: Text(l10n.templatesTitle)),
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
    if (vm.loading && vm.drafts.isEmpty && vm.templates.isEmpty) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.templatesIntro),
        if (vm.writeFailed) ErrorLine(l10n.commandStorageUnavailable),
        const SizedBox(height: 16),
        SectionHeading(l10n.draftsHeading),
        if (vm.drafts.isEmpty && vm.unreadable.isEmpty) Text(l10n.draftsEmpty),
        for (final d in vm.drafts)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_draftSummary(context, l10n, d)),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        key: TemplatesKeys.resume(d.id),
                        onPressed: vm.busy
                            ? null
                            : () => _then(widget.onResumeDraft(d.id)),
                        child: Text(l10n.resumeDraftAction),
                      ),
                      TextButton(
                        key: TemplatesKeys.discard(d.id),
                        onPressed: vm.busy
                            ? null
                            : () => whenSubmissionAllowed(
                                context,
                                () => vm.discardDraft(d.id),
                              ),
                        child: Text(l10n.discardDraftAction),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        for (final id in vm.unreadable)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ErrorLine(l10n.draftUnreadable),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: TemplatesKeys.discard(id),
                      onPressed: vm.busy
                          ? null
                          : () => whenSubmissionAllowed(
                              context,
                              () => vm.discardDraft(id),
                            ),
                      child: Text(l10n.discardDraftAction),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ...[
          const SizedBox(height: 16),
          SectionHeading(l10n.dueHeading),
          if (vm.due.isEmpty) Text(l10n.dueEmpty),
          for (final (template, occurrence) in vm.due)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.dueOccurrence(
                        template.name,
                        formatDate(context, occurrence.date),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          key: TemplatesKeys.createDraft(occurrence.id),
                          onPressed: vm.busy
                              ? null
                              : () => whenSubmissionAllowed(
                                  context,
                                  () => vm.draftOccurrence(occurrence),
                                ),
                          child: Text(l10n.createDraftAction),
                        ),
                        TextButton(
                          key: TemplatesKeys.dismiss(occurrence.id),
                          onPressed: vm.busy
                              ? null
                              : () => whenSubmissionAllowed(
                                  context,
                                  () => vm.dismiss(occurrence),
                                ),
                          child: Text(l10n.dismissAction),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          SectionHeading(l10n.templatesHeading),
          if (vm.templates.isEmpty) Text(l10n.templatesEmpty),
          for (final t in vm.templates)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(t.name, style: Theme.of(context).textTheme.titleSmall),
                    Text(_templateSummary(context, l10n, t)),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          key: TemplatesKeys.edit(t.id),
                          onPressed: vm.busy
                              ? null
                              : () => _then(widget.onEditTemplate(t)),
                          child: Text(l10n.editTemplateAction),
                        ),
                        TextButton(
                          key: TemplatesKeys.archive(t.id),
                          onPressed: vm.busy
                              ? null
                              : () => whenSubmissionAllowed(
                                  context,
                                  () => vm.archive(t),
                                ),
                          child: Text(l10n.archiveTemplateAction),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          FilledButton.icon(
            key: TemplatesKeys.newTemplate,
            onPressed: vm.busy
                ? null
                : () => _then(widget.onEditTemplate(null)),
            icon: const Icon(Icons.add),
            label: Text(l10n.newTemplateAction),
          ),
          const SizedBox(height: 16),
          SectionHeading(l10n.categoriesHeading),
          if (vm.categories.isEmpty) Text(l10n.categoriesEmpty),
          for (final c in vm.categories) Text(c.name),
          PrivateTextField(
            key: TemplatesKeys.categoryName,
            controller: _category,
            decoration: InputDecoration(labelText: l10n.categoryNameLabel),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: TemplatesKeys.addCategory,
            onPressed: vm.busy
                ? null
                : () async {
                    if (!PrivacyCover.allowsSubmission(context)) return;
                    if (await vm.addCategory(_category.text)) {
                      _category.clear();
                    }
                  },
            child: Text(l10n.addCategoryAction),
          ),
        ],
      ],
    );
  }

  String _draftSummary(
    BuildContext context,
    AppLocalizations l10n,
    LedgerDraft d,
  ) {
    String account(AccountId? id) =>
        _vm.accounts[id]?.name ?? l10n.draftNoAccount;
    return switch (d.body) {
      EntryDraftBody(:final draft, :final pendingDateText) => [
        entryTypeText(l10n, draft.type.entryType),
        draft.amount == null
            ? l10n.draftNoAmount
            : formatMoney(context, draft.amount!),
        account(draft.accountId),
        pendingDateText == null
            ? formatDate(context, draft.date)
            : l10n.draftDateToConfirm(pendingDateText),
      ].join(' · '),
      CommandDraftBody(payload: final EntryPayload p) => [
        entryTypeText(l10n, p.type.entryType),
        formatMoney(context, p.amount),
        account(p.accountId),
        formatDate(context, p.effectiveDate.date),
      ].join(' · '),
      CommandDraftBody(payload: final TransferPayload p) => [
        entryTypeText(l10n, EntryType.transfer),
        formatMoney(context, p.sourceAmount),
        formatDate(context, p.effectiveDate.date),
      ].join(' · '),
      CommandDraftBody(payload: final ResolveTransferPayload p) => [
        l10n.untrackedLinkHeading,
        account(p.accountId),
      ].join(' · '),
      CommandDraftBody(payload: final ReviseOperationPayload p) => [
        l10n.correctionTitle,
        p.reason,
      ].join(' · '),
      CommandDraftBody(payload: final VoidOperationPayload p) => [
        l10n.voidTitle,
        p.reason,
      ].join(' · '),
      CommandDraftBody() => l10n.draftOther,
      FormDraftBody(:final editor) => l10n.draftUnfinished(switch (editor) {
        FormEditorKind.transfer => l10n.overviewTransfer,
        FormEditorKind.fxEvidence => l10n.overviewFx,
        FormEditorKind.untrackedLink => l10n.overviewUntracked,
        FormEditorKind.sale => l10n.overviewSale,
        FormEditorKind.observation => l10n.overviewObservation,
      }),
    };
  }

  String _templateSummary(
    BuildContext context,
    AppLocalizations l10n,
    EntryTemplate t,
  ) => [
    entryTypeText(l10n, t.type.entryType),
    if (t.amount case final a?) formatMoney(context, a),
    if (_vm.accounts[t.accountId] case final a?) a.name,
    if (t.recurrence case final r?)
      l10n.monthlyOn(r.dayOfMonth, formatDate(context, r.startsOn)),
  ].join(' · ');
}

/// Creates or edits a template. Editing never changes drafts already made
/// or entries already posted.
class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({
    super.key,
    required this.service,
    required this.clock,
    this.template,
  });

  final LedgerService service;
  final Clock clock;
  final EntryTemplate? template;

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  late final EntryTemplate? _original = widget.template;
  late final TextEditingController _name = TextEditingController(
    text: _original?.name,
  );
  late final TextEditingController _amount = TextEditingController(
    text: _original?.amount?.toDecimalString(),
  );
  late final TextEditingController _note = TextEditingController(
    text: _original?.note,
  );
  late final TextEditingController _day = TextEditingController(
    text: _original?.recurrence?.dayOfMonth.toString(),
  );
  late RoutineEntryType _type = _original?.type ?? RoutineEntryType.expense;
  late AccountId? _account = _original?.accountId;
  late bool _monthly = _original?.recurrence != null;
  late CalendarDate _startsOn =
      _original?.recurrence?.startsOn ?? widget.clock.today();
  List<Account> _accounts = const [];
  Map<String, FieldErrorCode> _errors = const {};
  bool _saving = false;
  bool _storageFailed = false;
  bool _readFailed = false;

  @override
  void initState() {
    super.initState();
    widget.service
        .readLedgerView(asOf: widget.clock.today())
        .then(
          (view) {
            if (!mounted) return;
            setState(
              () =>
                  _accounts = [for (final a in view.routineAccounts) a.account]
                    ..sort((a, b) => a.name.compareTo(b.name)),
            );
          },
          onError: (Object _) {
            if (mounted) setState(() => _readFailed = true);
          },
        );
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    _day.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    final errors = <String, FieldErrorCode>{};
    Money? amount;
    final account = _accounts.where((a) => a.id == _account).firstOrNull;
    if (_amount.text.trim().isNotEmpty) {
      if (account == null) {
        errors['accountId'] = FieldErrorCode.required;
      } else {
        switch (Money.parseMagnitude(_amount.text, account.currency)) {
          case MoneyOk(:final value):
            amount = value;
          case MoneyFailure(:final code):
            errors['amount'] = fieldErrorFromMoney(code);
        }
      }
    }
    MonthlyRecurrence? recurrence;
    if (_monthly) {
      final day = int.tryParse(_day.text.trim());
      if (day == null) {
        errors['recurrence'] = FieldErrorCode.invalidRecurrence;
      } else {
        recurrence = MonthlyRecurrence(dayOfMonth: day, startsOn: _startsOn);
      }
    }
    final validated = errors.isNotEmpty
        ? null
        : validateTemplate(
            id: _original?.id ?? widget.service.newId(),
            name: _name.text,
            type: _type,
            accountId: _account,
            amount: amount,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
            categoryId: _original?.categoryId,
            recurrence: recurrence,
          );
    if (validated case Invalid(errors: final invalid)) {
      for (final e in invalid) {
        errors[e.field] = e.code;
      }
    }
    if (errors.isNotEmpty || validated is! Valid<EntryTemplate>) {
      setState(() => _errors = errors);
      return;
    }
    setState(() => _saving = true);
    final result = await widget.service.saveTemplate(validated.value);
    if (!mounted) return;
    if (result == LocalWriteResult.saved) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = false;
      _storageFailed = result == LocalWriteResult.storageUnavailable;
      if (result == LocalWriteResult.invalid) {
        _errors = const {'accountId': FieldErrorCode.invalidLink};
      }
    });
  }

  String? _error(AppLocalizations l10n, String field) =>
      switch (_errors[field]) {
        final code? => fieldErrorText(l10n, code),
        null => null,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _original == null ? l10n.newTemplateAction : l10n.editTemplateAction,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.templateNeverPosts),
                  if (_readFailed) ErrorLine(l10n.storageReadFailed),
                  if (_storageFailed) ErrorLine(l10n.commandStorageUnavailable),
                  PrivateTextField(
                    key: TemplatesKeys.editorName,
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: l10n.templateNameLabel,
                      errorText: _error(l10n, 'name'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionHeading(l10n.entryTypeLabel),
                  RadioGroup<RoutineEntryType>(
                    groupValue: _type,
                    onChanged: (t) {
                      if (t != null && _original == null) {
                        setState(() => _type = t);
                      }
                    },
                    child: Column(
                      children: [
                        for (final t in const [
                          RoutineEntryType.expense,
                          RoutineEntryType.income,
                        ])
                          RadioListTile<RoutineEntryType>(
                            key: TemplatesKeys.editorType(t),
                            value: t,
                            enabled: _original == null,
                            contentPadding: EdgeInsets.zero,
                            title: Text(entryTypeText(l10n, t.entryType)),
                          ),
                      ],
                    ),
                  ),
                  SectionHeading(l10n.entryAccountLabel),
                  if (_error(l10n, 'accountId') case final e?) ErrorLine(e),
                  RadioGroup<AccountId>(
                    groupValue: _account,
                    onChanged: (id) => setState(() => _account = id),
                    child: Column(
                      children: [
                        for (final a in _accounts)
                          RadioListTile<AccountId>(
                            key: TemplatesKeys.editorAccount(a.id),
                            value: a.id,
                            contentPadding: EdgeInsets.zero,
                            title: Text(a.name),
                          ),
                      ],
                    ),
                  ),
                  PrivateTextField(
                    key: TemplatesKeys.editorAmount,
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.templateAmountLabel,
                      errorText: _error(l10n, 'amount'),
                    ),
                  ),
                  PrivateTextField(
                    key: TemplatesKeys.editorNote,
                    controller: _note,
                    decoration: InputDecoration(labelText: l10n.rationaleLabel),
                  ),
                  SwitchListTile(
                    key: TemplatesKeys.editorMonthly,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.templateMonthlyLabel),
                    value: _monthly,
                    onChanged: (v) => setState(() => _monthly = v),
                  ),
                  if (_monthly) ...[
                    PrivateTextField(
                      key: TemplatesKeys.editorDay,
                      controller: _day,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.templateDayLabel,
                        errorText: _error(l10n, 'recurrence'),
                      ),
                    ),
                    DateChoiceTile(
                      label: l10n.templateStartsLabel,
                      date: _startsOn,
                      today: widget.clock.today(),
                      // A schedule may start later; nothing posts by itself.
                      lastDate: _yearAfter(widget.clock.today()),
                      onChanged: (d) => setState(() => _startsOn = d),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    key: TemplatesKeys.editorSave,
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.saveTemplateAction),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

CalendarDate _yearAfter(CalendarDate d) =>
    CalendarDate.tryCreate(d.year + 1, d.month, d.day) ??
    CalendarDate(d.year + 1, d.month, 28);
