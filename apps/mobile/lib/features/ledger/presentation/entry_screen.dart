/// Quick entry of income, expenses and unlinked refunds. The date defaults
/// to a visible, editable today and the account to the most recent one.
/// Work in progress is kept as an encrypted draft (resumable after a
/// relaunch) that never affects balances; posting uses the draft's stable
/// command ID, so duplicate taps and retries post once. Pasted dates with
/// more than one reading must be confirmed first. Nothing is posted on a
/// schedule and nothing is imported.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/draft_repository.dart';
import '../domain/accounts.dart';
import '../domain/entries.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/templates.dart';
import 'date_confirmation.dart';
import 'issue_text.dart';
import '../../../platform/privacy_cover.dart';
import 'ledger_format.dart';
import 'open_editors.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class EntryKeys {
  static const amount = ValueKey<String>('entry-amount');
  static const note = ValueKey<String>('entry-note');
  static const post = ValueKey<String>('entry-post');
  static const keepDraft = ValueKey<String>('entry-keep-draft');
  static const discard = ValueKey<String>('entry-discard');
  static const noCategory = ValueKey<String>('entry-no-category');
  static const offsetsExpense = ValueKey<String>('entry-offsets-expense');
  static const offsetsUnknown = ValueKey<String>('entry-offsets-unknown');

  static ValueKey<String> type(RoutineEntryType t) =>
      ValueKey<String>('entry-type-${t.name}');
  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('entry-account-${id.value}');
  static ValueKey<String> category(String id) =>
      ValueKey<String>('entry-category-$id');
}

/// Types offered by quick entry. A reversal always needs its original and
/// is entered from history.
const entryTypes = [
  RoutineEntryType.expense,
  RoutineEntryType.income,
  RoutineEntryType.refund,
];

class EntryViewModel extends ChangeNotifier {
  EntryViewModel({
    required this._service,
    required this._clock,
    this.draftId,
    this.saveDelay = const Duration(milliseconds: 400),
  });

  final LedgerService _service;
  final Clock _clock;

  /// The draft to resume, or null for a new entry.
  final String? draftId;

  /// Edits are saved to the encrypted draft after this pause.
  final Duration saveDelay;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  bool loading = true;
  bool unavailable = false;

  /// The draft exists but this build cannot read it (offer discard).
  bool unreadable = false;
  bool posting = false;

  /// Completes when the in-flight post settles.
  Completer<void>? _postSettled;
  bool posted = false;
  bool discarded = false;
  FormFeedback feedback = const FormFeedback();

  List<Account> accounts = const [];
  List<CategoryLabel> categories = const [];
  LedgerRevision? _seen;

  EntryDraft? _draft;
  DateTime? _createdAtUtc;
  String amountText = '';
  DateTextState dateText = const DateTextState();

  /// What an unlinked refund offsets; null is "not sure yet".
  EntryType? refundOffsets;
  Timer? _saveTimer;

  /// Edits not yet saved to the encrypted draft.
  bool _dirty = false;

  /// The draft exists in storage (saved here or resumed).
  bool _stored = false;
  Future<void> _saving = Future<void>.value();
  bool _disposed = false;

  EntryDraft? get draft => _draft;
  RoutineEntryType get type => _draft?.type ?? RoutineEntryType.expense;

  Account? get account {
    final id = _draft?.accountId;
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// The effective date the entry will post with.
  CalendarDate get date => _draft?.date ?? today;

  Future<void> load() async {
    try {
      await _refreshLedger();
      final id = draftId;
      if (id != null) {
        switch (await _service.lookupDraft(id)) {
          case DraftFound(:final draft):
            _restore(draft);
            _stored = true;
          case DraftUnreadable():
            unreadable = true;
          case DraftMissing():
            await _newDraft();
        }
      } else {
        await _newDraft();
      }
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// The revision the user sees, with its accounts and categories.
  Future<void> _refreshLedger() async {
    final view = await _service.readLedgerView(asOf: today);
    _seen = view.revision;
    accounts = [for (final a in view.routineAccounts) a.account]
      ..sort((a, b) => a.name.compareTo(b.name));
    categories = [
      for (final c in await _service.listCategories())
        if (!c.archived) c,
    ];
  }

  Future<void> _newDraft() async {
    final recent = await _service.readSetting(LocalSetting.lastAccountId);
    final known = accounts.where((a) => a.id.value == recent).firstOrNull;
    final fresh = _service.newEntryDraft(
      RoutineEntryType.expense,
      recentAccount: known?.id,
    );
    _createdAtUtc = fresh.createdAtUtc;
    var entry = (fresh.body as EntryDraftBody).draft;
    final category = await _service.readSetting(LocalSetting.lastCategoryId);
    if (category != null && categories.any((c) => c.id == category)) {
      entry = entry.edit(categoryId: category);
    }
    _draft = entry;
  }

  void _restore(LedgerDraft stored) {
    _createdAtUtc = stored.createdAtUtc;
    switch (stored.body) {
      case EntryDraftBody(
        :final draft,
        :final pendingDateText,
        :final pendingCandidates,
        :final pendingSuggested,
      ):
        _draft = draft;
        amountText = draft.amount?.toDecimalString() ?? '';
        if (pendingDateText != null) {
          // Still unconfirmed: offer the same readings again.
          dateText = pendingCandidates.isEmpty
              ? DateTextState.read(pendingDateText)
              : DateTextState(
                  text: pendingDateText,
                  result: DateRequiresConfirmation(
                    originalText: pendingDateText,
                    candidates: pendingCandidates,
                    suggested: pendingSuggested,
                  ),
                );
        } else {
          dateText = _confirmedText(draft.effectiveDate);
        }
      case CommandDraftBody(payload: final EntryPayload p):
        // A post that was kept as a draft (for example needs review).
        _draft = EntryDraft.restore(
          id: stored.id,
          commandId: stored.commandId,
          type: p.type,
          date: p.effectiveDate.date,
          timeZoneId: p.effectiveDate.timeZoneId,
          dateSource: p.effectiveDate.source,
          source: p.source,
          accountId: p.accountId,
          amount: p.amount,
          categoryId: p.categoryId,
          note: p.note,
        ).withEffectiveDate(p.effectiveDate);
        dateText = _confirmedText(p.effectiveDate);
        amountText = p.amount.toDecimalString();
        refundOffsets = p.offsetsEntryType;
      case CommandDraftBody() || FormDraftBody():
        // Not a quick entry (another editor's draft).
        unreadable = true;
    }
  }

  /// The text field state for a date confirmed from typed or pasted text
  /// (its reading shown as chosen), or empty for other dates.
  static DateTextState _confirmedText(EffectiveDate date) {
    final reading = date.interpretation;
    if (date.source != DateEvidenceSource.pasted || reading == null) {
      return const DateTextState();
    }
    final candidate = DateCandidate(date: date.date, interpretation: reading);
    final read = parseDateText(
      reading.originalText,
      calendar: reading.calendar,
    );
    return switch (read) {
      DateRequiresConfirmation(:final candidates)
          when candidates.contains(candidate) =>
        DateTextState(
          text: reading.originalText,
          result: read,
          chosen: candidate,
        ),
      _ => DateTextState(
        text: reading.originalText,
        result: DateResolved(candidate),
      ),
    };
  }

  /// Applies an edit and schedules saving the encrypted draft.
  void update({
    RoutineEntryType? type,
    AccountId? accountId,
    String? amount,
    CalendarDate? date,
    String? categoryId,
    bool clearCategory = false,
    String? note,
    DateTextState? pastedDate,
    EntryType? offsets,
    bool clearOffsets = false,
  }) {
    final d = _draft;
    if (d == null || posting || posted) return;
    var next = d.edit(
      accountId: accountId,
      date: date,
      note: note,
      type: type,
      categoryId: categoryId,
      clearCategory: clearCategory,
    );
    // A date picked on the calendar replaces any typed or pasted reading.
    if (date != null) dateText = const DateTextState();
    if (amount != null) amountText = amount;
    if (pastedDate != null) {
      dateText = pastedDate;
      final chosen = pastedDate.confirmed;
      if (chosen != null) {
        // Keeps the pasted text, its reading and the source.
        next = next.confirmPastedDate(chosen);
      } else if (d.dateSource == DateEvidenceSource.pasted) {
        // The confirmed reading no longer applies to the edited text.
        next = next.edit(date: next.date);
      }
    }
    if (offsets != null) refundOffsets = offsets;
    if (clearOffsets) refundOffsets = null;
    _draft = next;
    _dirty = true;
    feedback = const FormFeedback();
    _notify();
    _saveTimer?.cancel();
    _saveTimer = Timer(saveDelay, () => unawaited(saveDraft()));
  }

  Money? get _amount {
    final currency = account?.currency;
    if (currency == null) return null;
    final parsed = Money.parseMagnitude(amountText, currency);
    return parsed is MoneyOk<Money> ? parsed.value : null;
  }

  /// Saves the current form as an encrypted draft. Never posts.
  Future<DraftSaveResult> saveDraft() {
    _saveTimer?.cancel();
    final d = _draft;
    // A post in flight owns the draft (its command body); never overwrite
    // it or bring back a committed draft.
    if (d == null || posted || discarded || posting) {
      return Future.value(DraftSaveResult.saved);
    }
    final amount = _amount;
    final entry = amount == null || amount == d.amount
        ? d
        : d.edit(amount: amount);
    final pending = dateText.isEmpty ? null : dateText.text;
    final result = _saving.then(
      (_) => _service.saveDraft(
        LedgerDraft(
          id: entry.id,
          commandId: entry.commandId,
          body: EntryDraftBody(
            entry,
            pendingDateText: dateText.confirmed == null ? pending : null,
            pendingCandidates: switch (dateText.result) {
              DateRequiresConfirmation(:final candidates)
                  when dateText.confirmed == null =>
                candidates,
              _ => const [],
            },
            pendingSuggested: switch (dateText.result) {
              DateRequiresConfirmation(:final suggested)
                  when dateText.confirmed == null =>
                suggested,
              _ => null,
            },
          ),
          createdAtUtc: _createdAtUtc ?? _clock.nowUtc(),
          updatedAtUtc: _clock.nowUtc(),
        ),
      ),
    );
    _saving = result.then<void>((saved) {
      if (saved == DraftSaveResult.saved) {
        _stored = true;
        _dirty = false;
      }
    }, onError: (Object _) {});
    return result;
  }

  /// Saves pending edits now (before the dataset closes).
  Future<void> flush() async {
    // Let a post in flight settle first; it keeps or removes the draft.
    await _postSettled?.future;
    if (_dirty || (_saveTimer?.isActive ?? false)) await saveDraft();
    await _saving;
  }

  /// The stored draft to reopen this editor on, if any.
  String? get reopenDraftId =>
      posted || discarded || !_stored ? null : _draft?.id;

  Map<String, FieldErrorCode> _validate() {
    final errors = <String, FieldErrorCode>{};
    final a = account;
    if (a == null) errors['accountId'] = FieldErrorCode.required;
    if (a != null) {
      switch (Money.parseMagnitude(amountText, a.currency)) {
        case MoneyFailure(:final code):
          errors['amount'] = fieldErrorFromMoney(code);
        case MoneyOk(:final value) when !value.isPositive:
          errors['amount'] = FieldErrorCode.mustBePositive;
        case MoneyOk():
          break;
      }
    }
    if (dateText.blocksPosting) {
      errors['effectiveDate'] = dateText.result is DateInvalid
          ? FieldErrorCode.invalidDate
          : FieldErrorCode.required;
    }
    return errors;
  }

  /// Posts the entry under the draft's stable command ID against the
  /// revision the user saw. A rejection keeps the draft.
  Future<bool> post() async {
    final d = _draft;
    if (d == null || posting || posted) return posted;
    final errors = _validate();
    if (errors.isNotEmpty) {
      feedback = FormFeedback(fields: errors);
      _notify();
      return false;
    }
    posting = true;
    _postSettled = Completer<void>();
    _saveTimer?.cancel();
    _notify();
    try {
      final payload = EntryPayload(
        type: d.type,
        accountId: d.accountId!,
        amount: _amount!,
        effectiveDate: d.effectiveDate,
        source: d.source,
        categoryId: d.categoryId,
        note: d.note?.trim().isEmpty ?? true ? null : d.note!.trim(),
        offsetsEntryType: d.type == RoutineEntryType.refund
            ? refundOffsets
            : null,
      );
      await _saving;
      final saved = await _service.saveDraft(
        LedgerDraft(
          id: d.id,
          commandId: d.commandId,
          body: CommandDraftBody(payload),
          createdAtUtc: _createdAtUtc ?? _clock.nowUtc(),
          updatedAtUtc: _clock.nowUtc(),
        ),
      );
      if (saved == DraftSaveResult.storageUnavailable) {
        feedback = const FormFeedback(storageUnavailable: true);
        return false;
      }
      final result = await _service.submitDraft(
        d.id,
        expectedRevision: _seen ?? LedgerRevision.initial,
      );
      switch (result) {
        case Committed() || AlreadyCommitted():
          posted = true;
          await _service.writeSetting(
            LocalSetting.lastAccountId,
            payload.accountId.value,
          );
          final category = payload.categoryId;
          if (category != null) {
            await _service.writeSetting(LocalSetting.lastCategoryId, category);
          }
          return true;
        case Conflict():
          feedback = FormFeedback.fromResult(result);
          // Show the newer ledger; the next post is against it.
          await _refreshLedger();
          return false;
        default:
          feedback = FormFeedback.fromResult(result);
          return false;
      }
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      posting = false;
      _postSettled?.complete();
      _postSettled = null;
      _notify();
    }
  }

  /// Removes the draft without posting anything.
  Future<bool> discard() async {
    final id = _draft?.id ?? draftId;
    if (id == null) return false;
    _saveTimer?.cancel();
    await _saving;
    discarded = await _service.discardDraft(id) == LocalWriteResult.saved;
    _notify();
    return discarded;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    // Leaving the screen keeps the work as an encrypted draft.
    if (_saveTimer?.isActive ?? false) unawaited(saveDraft());
    _saveTimer?.cancel();
    super.dispose();
  }
}

class EntryScreen extends StatefulWidget {
  const EntryScreen({
    super.key,
    required this.service,
    required this.clock,
    this.draftId,
    this.editors,
    this.editorRoute,
  });

  final LedgerService service;
  final Clock clock;
  final String? draftId;

  /// Where the app saves and reopens this editor around backgrounding.
  final OpenEditors? editors;

  /// The route that reopens this editor on a draft ID.
  final String? editorRoute;

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  late final EntryViewModel _entry = EntryViewModel(
    service: widget.service,
    clock: widget.clock,
    draftId: widget.draftId,
  )..load();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  bool _seeded = false;
  void Function()? _unregister;

  @override
  void initState() {
    super.initState();
    final route = widget.editorRoute;
    if (route != null) {
      _unregister = widget.editors?.register(
        route: route,
        flush: _entry.flush,
        draftId: () => _entry.reopenDraftId,
      );
    }
  }

  @override
  void dispose() {
    _unregister?.call();
    _entry.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    final view = View.of(context);
    final l10n = AppLocalizations.of(context);
    final direction = Directionality.of(context);
    if (await _entry.post()) {
      // Spoken confirmation; the screen closes right after.
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          l10n.entrySavedAnnouncement,
          direction,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } else if (_entry.feedback.fields.isNotEmpty) {
      // Field errors are otherwise read only when a field gets focus.
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          l10n.formCheckFields,
          direction,
        ),
      );
    }
  }

  Future<void> _keepDraft() async {
    if (!PrivacyCover.allowsSubmission(context)) return;
    await _entry.saveDraft();
    if (mounted) Navigator.of(context).pop(false);
  }

  Future<void> _discard() async {
    if (!PrivacyCover.allowsSubmission(context)) return;
    if (await _entry.discard() && mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.entryTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _entry,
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

  String? _error(AppLocalizations l10n, String field) {
    final code = _entry.feedback.fields[field];
    return code == null ? null : fieldErrorText(l10n, code);
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final entry = _entry;
    if (entry.loading) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (entry.unavailable) return ErrorLine(l10n.storageReadFailed);
    if (entry.unreadable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorLine(l10n.draftUnreadable),
          const SizedBox(height: 16),
          FilledButton(
            key: EntryKeys.discard,
            onPressed: _discard,
            child: Text(l10n.discardDraftAction),
          ),
        ],
      );
    }
    final draft = entry.draft!;
    if (!_seeded) {
      _seeded = true;
      _amount.text = entry.amountText;
      _note.text = draft.note ?? '';
    }
    final busy = entry.posting;
    final theme = Theme.of(context);
    final names = {for (final a in entry.accounts) a.id.value: a.name};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FeedbackList(
          entry.feedback.generalMessages(
            l10n,
            shownFields: const {'amount', 'accountId', 'effectiveDate'},
            subjectNames: names,
          ),
        ),
        PrivateTextField(
          key: EntryKeys.amount,
          autofocus:
              widget.draftId == null &&
              entry.accounts.isNotEmpty &&
              entry.amountText.isEmpty,
          controller: _amount,
          enabled: !busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 20,
            ),
            fillColor: theme.colorScheme.primaryContainer,
            labelText: l10n.entryAmountLabel,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            suffixText: entry.account?.currency.code,
            errorText: _error(l10n, 'amount'),
          ),
          onChanged: (v) => entry.update(amount: v),
        ),
        const SizedBox(height: 20),
        SectionHeading(l10n.entryTypeLabel),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () => FocusScope.of(context).unfocus(),
            child: Text(
              Localizations.localeOf(context).languageCode == 'th'
                  ? 'ซ่อนคีย์บอร์ด'
                  : 'Hide keyboard',
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final t in entryTypes)
              ChoiceChip(
                key: EntryKeys.type(t),
                label: Text(entryTypeText(l10n, t.entryType)),
                selected: draft.type == t,
                onSelected: busy
                    ? null
                    : (selected) {
                        if (selected) entry.update(type: t);
                      },
              ),
          ],
        ),
        if (draft.type == RoutineEntryType.refund) ...[
          SectionHeading(l10n.refundOffsetsLabel),
          Text(l10n.refundFromHistoryHint),
          RadioGroup<EntryType?>(
            groupValue: entry.refundOffsets,
            onChanged: (v) => v == null
                ? entry.update(clearOffsets: true)
                : entry.update(offsets: v),
            child: Column(
              children: [
                RadioListTile<EntryType?>(
                  key: EntryKeys.offsetsExpense,
                  value: EntryType.expense,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.refundOffsetsExpense),
                ),
                RadioListTile<EntryType?>(
                  key: EntryKeys.offsetsUnknown,
                  value: null,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.refundOffsetsUnknown),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 12),
        SectionHeading(l10n.entryAccountLabel),
        if (_error(l10n, 'accountId') case final e?) ErrorLine(e),
        if (entry.accounts.isEmpty) Text(l10n.entryNoAccounts),
        RadioGroup<AccountId>(
          groupValue: draft.accountId,
          onChanged: (id) {
            if (id != null && !busy) entry.update(accountId: id);
          },
          child: Column(
            children: [
              for (final a in entry.accounts)
                RadioListTile<AccountId>(
                  key: EntryKeys.account(a.id),
                  value: a.id,
                  enabled: !busy,
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.name),
                  subtitle: Text(accountTypeText(l10n, a.type)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DateChoiceTile(
          label: l10n.entryDateLabel,
          date: entry.date,
          today: entry.today,
          onChanged: busy || entry.dateText.confirmed != null
              ? null
              : (d) => entry.update(date: d),
        ),
        if (_error(l10n, 'effectiveDate') case final e?) ErrorLine(e),
        // A resumed draft may carry a date that is still in the future
        // (shown once, also after a post kept it as a draft).
        if (entry.date.isAfter(entry.today) &&
            !entry.feedback.issues.any(
              (i) => i.code == ReviewIssueCode.futureDate,
            ))
          ErrorLine(l10n.issueFutureDate),
        DateTextField(
          state: entry.dateText,
          enabled: !busy,
          onChanged: (s) => entry.update(pastedDate: s),
        ),
        if (entry.categories.isNotEmpty) ...[
          const SizedBox(height: 16),
          SectionHeading(l10n.entryCategoryLabel),
          RadioGroup<String?>(
            groupValue: draft.categoryId,
            onChanged: (id) => id == null
                ? entry.update(clearCategory: true)
                : entry.update(categoryId: id),
            child: Column(
              children: [
                RadioListTile<String?>(
                  key: EntryKeys.noCategory,
                  value: null,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.entryNoCategory),
                ),
                for (final c in entry.categories)
                  RadioListTile<String?>(
                    key: EntryKeys.category(c.id),
                    value: c.id,
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.name),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        PrivateTextField(
          key: EntryKeys.note,
          controller: _note,
          enabled: !busy,
          decoration: InputDecoration(labelText: l10n.rationaleLabel),
          onChanged: (v) => entry.update(note: v),
        ),
        const SizedBox(height: 20),
        FilledButton(
          key: EntryKeys.post,
          onPressed: busy ? null : _post,
          child: Text(l10n.postEntryAction),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.lock_outline,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.entryDraftNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: EntryKeys.keepDraft,
          onPressed: busy ? null : _keepDraft,
          child: Text(l10n.keepDraftAction),
        ),
        TextButton(
          key: EntryKeys.discard,
          onPressed: busy ? null : _discard,
          child: Text(l10n.discardDraftAction),
        ),
      ],
    );
  }
}

/// The explicit type of an entry, in words.
String entryTypeText(AppLocalizations l10n, EntryType type) => switch (type) {
  EntryType.income => l10n.entryTypeIncome,
  EntryType.expense => l10n.entryTypeExpense,
  EntryType.refund => l10n.entryTypeRefund,
  EntryType.reversal => l10n.entryTypeReversal,
  EntryType.transfer => l10n.entryTypeTransfer,
  EntryType.opening => l10n.entryTypeOpening,
  EntryType.valuation => l10n.entryTypeValuation,
  EntryType.reconciliation => l10n.entryTypeReconciliation,
  EntryType.ownershipAdjustment => l10n.entryTypeOwnershipAdjustment,
};
