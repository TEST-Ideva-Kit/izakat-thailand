/// Review of one slip candidate (005 T010; FR-003, FR-004, FR-006, FR-007).
///
/// Every field shows its provenance state in words with an icon: read,
/// not read, several readings, entered or corrected by the user. A field
/// that was not read is never shown as a value or zero. Posting needs the
/// user's direction, account and confirmation of the displayed date.
/// A calendar suggestion never resolves ambiguous day/month order. An open
/// probable-duplicate flag blocks posting until the user decides it.
/// Dismissing keeps the slip (and its fingerprint); deleting removes it.
/// Nothing here logs slip text or amounts.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../../daily/presentation/category_style.dart';
import '../../ledger/application/ledger_service.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/draft_repository.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/date_confirmation.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../../ledger/presentation/private_text_field.dart';
import '../application/capture_service.dart';
import '../domain/capture_item.dart';
import '../domain/duplicates.dart';
import '../domain/slip_fields.dart';
import '../domain/slip_parsing.dart';
import '../domain/slip_templates.dart';
import 'inbox_screen.dart';

/// Convert the year before validating the day (e.g. 29 February 2567 BE).
/// Material keeps the user's locale-specific order and validates the result.
class PaymentCalendar extends GregorianCalendarDelegate {
  const PaymentCalendar(this.currentYear);
  final int currentYear;

  @override
  DateTime? parseCompactDate(
    String? inputString,
    MaterialLocalizations localizations,
  ) {
    if (inputString == null) return null;
    final input = normalizeThaiDigits(inputString.trim());
    final normalized = input.replaceFirstMapped(
      RegExp(r'\b([0-9]{2}|[0-9]{4})$'),
      (match) => paymentYear(match[1]!, currentYear).toString(),
    );
    return super.parseCompactDate(normalized, localizations);
  }
}

/// Keys for tests and accessibility checks (non-financial).
abstract final class CaptureReviewKeys {
  static const today = ValueKey<String>('slip-today');
  static const calendar = ValueKey<String>('slip-calendar');
  static const currencyMenu = ValueKey<String>('slip-currency-menu');
  static const confirm = ValueKey<String>('capture-confirm');
  static const save = ValueKey<String>('capture-save');
  static const dismiss = ValueKey<String>('capture-dismiss');
  static const delete = ValueKey<String>('capture-delete');
  static const dialogConfirm = ValueKey<String>('capture-dialog-confirm');
  static const openEntry = ValueKey<String>('capture-open-entry');
  static const viewSlip = ValueKey<String>('capture-view-slip');
  static const slipDetails = ValueKey<String>('capture-slip-details');
  static const categoryDetails = ValueKey<String>('capture-category-details');
  static const duplicateBanner = ValueKey<String>('capture-duplicates');
  static const note = ValueKey<String>('capture-note');
  static const noCategory = ValueKey<String>('capture-no-category');

  static ValueKey<String> field(SlipField f) =>
      ValueKey<String>('capture-field-${f.storageName}');
  static ValueKey<String> fieldState(SlipField f) =>
      ValueKey<String>('capture-field-state-${f.storageName}');
  static ValueKey<String> direction(CaptureDirection d) =>
      ValueKey<String>('capture-direction-${d.name}');
  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('capture-account-${id.value}');
  static ValueKey<String> fromAccount(AccountId id) =>
      ValueKey<String>('capture-from-${id.value}');
  static ValueKey<String> toAccount(AccountId id) =>
      ValueKey<String>('capture-to-${id.value}');
  static ValueKey<String> category(String id) =>
      ValueKey<String>('capture-category-$id');
  static ValueKey<String> slipDate(DateCandidate c) => ValueKey<String>(
    'capture-slip-date-${c.date.toIso()}-${c.interpretation.calendar.name}-'
    '${c.interpretation.order.name}',
  );
  static ValueKey<String> openOther(int index) =>
      ValueKey<String>('capture-duplicate-open-$index');
  static ValueKey<String> separate(int index) =>
      ValueKey<String>('capture-duplicate-separate-$index');
  static ValueKey<String> same(int index) =>
      ValueKey<String>('capture-duplicate-same-$index');
}

String confirmationIssueText(AppLocalizations l10n, ConfirmationIssue issue) =>
    switch (issue) {
      ConfirmationIssue.notAwaitingReview => l10n.captureIssueNotAwaitingReview,
      ConfirmationIssue.directionRequired => l10n.captureIssueDirectionRequired,
      ConfirmationIssue.accountRequired => l10n.captureIssueAccountRequired,
      ConfirmationIssue.transferAccountsRequired =>
        l10n.captureIssueTransferAccountsRequired,
      ConfirmationIssue.transferAccountsSame =>
        l10n.captureIssueTransferAccountsSame,
      ConfirmationIssue.amountRequired => l10n.captureIssueAmountRequired,
      ConfirmationIssue.amountInvalid => l10n.captureIssueAmountInvalid,
      ConfirmationIssue.currencyRequired => l10n.captureIssueCurrencyRequired,
      ConfirmationIssue.currencyUnsupported =>
        l10n.captureIssueCurrencyUnsupported,
      ConfirmationIssue.dateRequired => l10n.captureIssueDateRequired,
      ConfirmationIssue.dateMismatch => l10n.captureIssueDateMismatch,
    };

/// A message after a review action, as a code localized by the view.
enum CaptureReviewMessage {
  saved,
  editRejected,
  duplicateDecide,
  pending,
  unavailable,
  postedRefused,
  confirmingRefused,
}

/// The field order of the review form (the date has its own section).
const List<SlipField> _textFields = [
  SlipField.amount,
  SlipField.currency,
  SlipField.time,
  SlipField.reference,
  SlipField.counterpartyText,
  SlipField.fee,
];

class CaptureReviewViewModel extends ChangeNotifier {
  CaptureReviewViewModel({
    required this._capture,
    required this._service,
    required this._clock,
    required this.itemId,
  });

  final CaptureService _capture;
  final LedgerService _service;
  final Clock _clock;
  final CaptureItemId itemId;

  bool loading = true;

  /// The item is gone or the dataset is unavailable.
  bool missing = false;
  bool busy = false;
  bool deleted = false;
  CaptureRecord? record;
  List<Account> accounts = const [];
  List<CategoryLabel> categories = const [];

  // Direction and accounts always require explicit choices.
  CaptureDirection? direction;
  AccountId? accountId;
  AccountId? fromAccountId;
  AccountId? toAccountId;
  DateCandidate? slipDate;
  DateCandidate? pickedDate;
  String? categoryId;
  String note = '';

  /// Typed field values not yet saved to the item.
  final Map<SlipField, String> _edits = {};

  /// Bumped when the stored values change, so the view re-seeds its inputs.
  int seed = 0;

  List<ConfirmationIssue> issues = const [];
  FormFeedback ledgerFeedback = const FormFeedback();
  CaptureReviewMessage? message;
  bool _disposed = false;

  CaptureItem? get item => record?.item;
  bool get editable => item?.state == CaptureState.awaitingReview;

  Future<void> load() async {
    try {
      final view = await _service.readLedgerView(asOf: _clock.today());
      accounts = [for (final a in view.routineAccounts) a.account]
        ..sort((a, b) => a.name.compareTo(b.name));
      categories = [
        for (final c in await _service.listCategories())
          if (!c.archived) c,
      ];
      await _reload();
    } on LedgerStoreUnavailable {
      missing = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> _reload() async {
    final found = (await _capture.inbox())
        .where((r) => r.item.id == itemId)
        .firstOrNull;
    missing = found == null;
    if (found != null) _setRecord(found);
  }

  void _setRecord(CaptureRecord next) {
    record = next;
    seed++;
    final options = slipDates;
    if (!options.contains(slipDate)) slipDate = options.singleOrNull;
  }

  List<DateCandidate> get slipDates =>
      paymentDateOptions(_readings, _clock.today());

  List<DateCandidate> get _readings {
    final field = item?.fields[SlipField.date];
    if (field == null) return const [];
    final allowed = switch (field) {
      FieldAmbiguous(:final candidates) => candidates.toSet(),
      FieldNotRead() => const <String>{},
      _ => {field.value!},
    };
    if (allowed.isEmpty) return const [];
    final source = switch (field) {
      FieldRead(:final sourceText) ||
      FieldAmbiguous(:final sourceText) ||
      FieldUserEntered(:final sourceText) ||
      FieldUserCorrected(:final sourceText) => sourceText,
      FieldNotRead() => null,
    };
    final parsed = source == null
        ? const <DateCandidate>[]
        : switch (parseSlipDate(source)) {
            DateResolved(:final candidate) => [candidate],
            DateRequiresConfirmation(:final candidates) => candidates,
            DateInvalid() => const <DateCandidate>[],
          };
    final offered = [
      for (final c in parsed)
        if (allowed.contains(c.date.toIso())) c,
    ];
    if (offered.isNotEmpty) return offered;
    // No slip text to read again: offer the stored value as written.
    return [
      for (final iso in allowed)
        if (CalendarDate.tryParseIso(iso) case final date?)
          DateCandidate(
            date: date,
            interpretation: DateInterpretation(
              calendar: DateCalendar.gregorian,
              order: DateFieldOrder.yearMonthDay,
              originalText: iso,
            ),
          ),
    ];
  }

  DateCandidate? get confirmedDate => pickedDate ?? slipDate;

  void edit(SlipField field, String text) {
    _edits[field] = text;
    if (issues.isNotEmpty ||
        message == CaptureReviewMessage.saved ||
        field == SlipField.currency) {
      _clearFeedback();
      _notify();
    }
  }

  void _clearFeedback() {
    issues = const [];
    if (message == CaptureReviewMessage.saved) message = null;
  }

  void choose({
    CaptureDirection? direction,
    AccountId? accountId,
    AccountId? fromAccountId,
    AccountId? toAccountId,
    DateCandidate? slipDate,
    DateCandidate? pickedDate,
    String? categoryId,
    bool clearCategory = false,
    String? note,
  }) {
    if (!editable || busy) return;
    _clearFeedback();
    if (direction != null) this.direction = direction;
    if (accountId != null) this.accountId = accountId;
    if (fromAccountId != null) this.fromAccountId = fromAccountId;
    if (toAccountId != null) this.toAccountId = toAccountId;
    if (slipDate != null) {
      this.slipDate = slipDate;
      this.pickedDate = null;
    }
    if (pickedDate != null) this.pickedDate = pickedDate;
    if (categoryId != null) this.categoryId = categoryId;
    if (clearCategory) this.categoryId = null;
    if (note != null) this.note = note;
    _notify();
  }

  /// Saves typed values without posting.
  Future<void> save() => _run(() async {
    if (await _flushEdits()) message = CaptureReviewMessage.saved;
  });

  /// Saves typed values, then validates and posts through the service.
  Future<void> confirm() => _run(() async {
    if (!await _flushEdits()) return;
    final date = confirmedDate;
    final transfer = direction == CaptureDirection.ownTransfer;
    final trimmed = note.trim();
    final outcome = await _capture.confirm(
      itemId,
      ConfirmationChoices(
        direction: direction,
        accountId: transfer ? null : accountId,
        fromAccountId: transfer ? fromAccountId : null,
        toAccountId: transfer ? toAccountId : null,
        confirmedDate: date,
        categoryId: transfer ? null : categoryId,
        note: trimmed.isEmpty ? null : trimmed,
      ),
    );
    switch (outcome) {
      case CapturePosted(record: final posted):
        _setRecord(posted);
      case CaptureNotReady(issues: final found):
        issues = found;
      case CaptureDuplicateDecisionRequired(record: final flagged):
        _setRecord(flagged);
        message = CaptureReviewMessage.duplicateDecide;
      case CaptureReturnedToReview(:final result):
        ledgerFeedback = FormFeedback.fromResult(result);
        await _reload();
      case CapturePending():
        message = CaptureReviewMessage.pending;
        await _reload();
      case CaptureUnavailable():
        message = CaptureReviewMessage.unavailable;
    }
  });

  /// Records the user's decision on duplicate flag [index].
  Future<void> resolve(int index, DuplicateResolution decision) =>
      _run(() async {
        switch (await _capture.resolveDuplicate(itemId, index, decision)) {
          case CaptureUpdated(record: final next):
            _setRecord(next);
          case CaptureUpdateRejected() || CaptureUnavailable():
            message = CaptureReviewMessage.unavailable;
        }
      });

  Future<void> dismiss() => _run(() async {
    switch (await _capture.dismiss(itemId)) {
      case CaptureUpdated(record: final next):
        _setRecord(next);
      case CaptureUpdateRejected() || CaptureUnavailable():
        message = CaptureReviewMessage.unavailable;
    }
  });

  Future<void> delete() => _run(() async {
    switch (await _capture.delete(itemId)) {
      case CaptureDeleted():
        deleted = true;
      case CaptureDeleteRefused(error: CaptureError.postedOperationActive):
        message = CaptureReviewMessage.postedRefused;
      case CaptureDeleteRefused():
        message = CaptureReviewMessage.confirmingRefused;
      case CaptureDeleteNotFound():
        message = CaptureReviewMessage.unavailable;
    }
  });

  /// Saves every changed typed value; false if one was refused.
  Future<bool> _flushEdits() async {
    // Never post the original OCR amount or currency after the user erased it.
    issues = [
      if (_edits[SlipField.amount]?.trim().isEmpty == true)
        ConfirmationIssue.amountRequired,
      if (_edits[SlipField.currency]?.trim().isEmpty == true)
        ConfirmationIssue.currencyRequired,
    ];
    if (issues.isNotEmpty) return false;
    for (final field in _textFields) {
      final text = _edits[field]?.trim();
      if (text == null || text.isEmpty) continue;
      final value = _canonical(field, text);
      if (item!.fields[field]!.value == value) {
        _edits.remove(field);
        continue;
      }
      if (!await _apply(field, value)) return false;
      _edits.remove(field);
    }
    if (pickedDate case final date?) {
      final iso = date.date.toIso();
      if (item!.fields[SlipField.date]!.value != iso) {
        return _apply(SlipField.date, iso);
      }
    }
    return true;
  }

  Future<bool> _apply(SlipField field, String value) async {
    switch (await _capture.editField(itemId, field, value)) {
      case CaptureUpdated(record: final next):
        _setRecord(next);
        return true;
      case CaptureUpdateRejected():
        message = CaptureReviewMessage.editRejected;
        return false;
      case CaptureUnavailable():
        message = CaptureReviewMessage.unavailable;
        return false;
    }
  }

  /// Currency codes in capitals; amounts as exact decimals at the
  /// currency's precision when they parse (otherwise kept as typed, and
  /// confirmation names the problem).
  String _canonical(SlipField field, String text) {
    switch (field) {
      case SlipField.currency:
        return text.toUpperCase();
      case SlipField.amount || SlipField.fee:
        final code = (_edits[SlipField.currency]?.trim().toUpperCase())
            .orIfEmpty(item!.fields[SlipField.currency]!.value);
        final currency = code == null
            ? null
            : CurrencyRegistry.bundled.lookup(code);
        if (currency != null) {
          if (Money.parseMagnitude(text, currency) case MoneyOk(
            value: final money,
          )) {
            return money.toDecimalString();
          }
        }
        return text;
      case SlipField.date ||
          SlipField.time ||
          SlipField.reference ||
          SlipField.counterpartyText:
        return text;
    }
  }

  Future<void> _run(Future<void> Function() body) async {
    if (busy) return;
    busy = true;
    message = null;
    issues = const [];
    ledgerFeedback = const FormFeedback();
    _notify();
    try {
      await body();
    } on LedgerStoreUnavailable {
      message = CaptureReviewMessage.unavailable;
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

extension on String? {
  String? orIfEmpty(String? other) =>
      this == null || this!.isEmpty ? other : this;
}

class CaptureReviewScreen extends StatefulWidget {
  const CaptureReviewScreen({
    super.key,
    required this.capture,
    required this.service,
    required this.clock,
    required this.itemId,
    this.onOpenCapture,
    this.onOpenEntry,
  });

  final CaptureService capture;
  final LedgerService service;
  final Clock clock;
  final CaptureItemId itemId;

  /// Opens another inbox item (a probable duplicate).
  final Future<void> Function(CaptureItemId id)? onOpenCapture;

  /// Opens a ledger entry (the posted entry or a probable duplicate).
  final Future<void> Function(OperationId id)? onOpenEntry;

  @override
  State<CaptureReviewScreen> createState() => _CaptureReviewScreenState();
}

class _CaptureReviewScreenState extends State<CaptureReviewScreen> {
  late final CaptureReviewViewModel _review = CaptureReviewViewModel(
    capture: widget.capture,
    service: widget.service,
    clock: widget.clock,
    itemId: widget.itemId,
  )..load();
  final Map<SlipField, TextEditingController> _fields = {
    for (final f in _textFields) f: TextEditingController(),
  };
  final TextEditingController _note = TextEditingController();
  final ScrollController _scroll = ScrollController();
  int _seeded = -1;

  @override
  void dispose() {
    _review.dispose();
    for (final c in _fields.values) {
      c.dispose();
    }
    _note.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _act(Future<void> Function() action) =>
      whenSubmissionAllowed(context, action);

  Future<void> _confirmDialog({
    required String title,
    required String body,
    required String action,
    required Future<void> Function() onConfirm,
  }) async {
    if (!PrivacyCover.allowsSubmission(context)) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelAction),
          ),
          FilledButton(
            key: CaptureReviewKeys.dialogConfirm,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _act(onConfirm);
  }

  Future<void> _delete(AppLocalizations l10n) => _confirmDialog(
    title: l10n.captureDeleteTitle,
    body: l10n.captureDeleteBody,
    action: l10n.captureDeleteAction,
    onConfirm: () async {
      await _review.delete();
      if (_review.deleted && mounted) Navigator.of(context).pop();
    },
  );

  Future<void> _dismiss(AppLocalizations l10n) => _confirmDialog(
    title: l10n.captureDismissTitle,
    body: l10n.captureDismissBody,
    action: l10n.captureDismissAction,
    onConfirm: _review.dismiss,
  );

  Future<void> _viewSlip() async {
    if (!PrivacyCover.allowsSubmission(context)) return;
    final bytes = await widget.capture.slipImage(widget.itemId);
    if (!mounted || !PrivacyCover.allowsSubmission(context)) return;
    final l10n = AppLocalizations.of(context);
    final image = bytes == null ? null : MemoryImage(bytes);
    try {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.captureViewImage),
          content: image == null
              ? Text(l10n.captureImageUnavailable)
              : SizedBox(
                  width: 520,
                  height: MediaQuery.sizeOf(context).height * .55,
                  child: InteractiveViewer(
                    child: Image(
                      image: image,
                      fit: BoxFit.contain,
                      semanticLabel: l10n.captureViewImage,
                      errorBuilder: (_, _, _) =>
                          Text(l10n.captureImageUnavailable),
                    ),
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancelAction),
            ),
          ],
        ),
      );
    } finally {
      await image?.evict();
    }
  }

  Future<void> _post() async {
    FocusScope.of(context).unfocus();
    await _act(_review.confirm);
    if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.captureReviewTitle),
        actions: [
          ListenableBuilder(
            listenable: _review,
            builder: (context, _) {
              if (_review.item?.attachmentId == null) {
                return const SizedBox.shrink();
              }
              if (MediaQuery.sizeOf(context).width >=
                  MediaQuery.textScalerOf(context).scale(350)) {
                return TextButton.icon(
                  key: CaptureReviewKeys.viewSlip,
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: Text(l10n.slipView),
                  onPressed: _review.busy ? null : _viewSlip,
                );
              }
              return IconButton(
                key: CaptureReviewKeys.viewSlip,
                tooltip: l10n.captureViewImage,
                onPressed: _review.busy ? null : _viewSlip,
                icon: const Icon(Icons.receipt_long_outlined),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _review,
          builder: (context, _) => Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: _body(context, l10n),
                    ),
                  ),
                ),
              ),
              if (_review.editable)
                Material(
                  elevation: 2,
                  color: Theme.of(context).colorScheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: CaptureReviewKeys.confirm,
                            onPressed: _review.busy ? null : _post,
                            child: Text(l10n.captureConfirmAction),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _messageText(AppLocalizations l10n, CaptureReviewMessage m) =>
      switch (m) {
        CaptureReviewMessage.saved => l10n.captureSaved,
        CaptureReviewMessage.editRejected => l10n.captureEditRejected,
        CaptureReviewMessage.duplicateDecide => l10n.captureDuplicateDecide,
        CaptureReviewMessage.pending => l10n.capturePending,
        CaptureReviewMessage.unavailable => l10n.commandStorageUnavailable,
        CaptureReviewMessage.postedRefused => l10n.captureDeletePostedRefused,
        CaptureReviewMessage.confirmingRefused =>
          l10n.captureDeleteConfirmingRefused,
      };

  void _seed(CaptureItem item) {
    if (_seeded == _review.seed) return;
    _seeded = _review.seed;
    for (final MapEntry(key: field, value: controller) in _fields.entries) {
      controller.text = item.fields[field]!.value ?? '';
    }
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final review = _review;
    if (review.loading) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    final item = review.item;
    if (review.missing || item == null) {
      return ErrorLine(l10n.storageReadFailed);
    }
    _seed(item);
    final editable = review.editable && !review.busy;
    final message = review.message;
    final problems = [
      for (final i in review.issues) confirmationIssueText(l10n, i),
      ...review.ledgerFeedback.generalMessages(l10n),
      if (message case final m? when m != CaptureReviewMessage.saved)
        _messageText(l10n, m),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!review.editable) ...[
          _StatusLine(
            icon: captureStateIcon(item.state),
            text: captureStateText(l10n, item.state),
            bold: true,
          ),
          if (item.state == CaptureState.posted) ..._posted(l10n, item),
        ],
        if (item.attachmentId != null || !review.editable)
          Text(
            _ocrText(l10n, item),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (problems.isNotEmpty) ...[
          const SizedBox(height: 12),
          FeedbackList(problems),
        ],
        if (review.record!.flags.isNotEmpty) ...[
          const SizedBox(height: 12),
          _duplicates(context, l10n, review.record!.flags),
        ],
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final amount = _fieldInput(
              context,
              l10n,
              item,
              SlipField.amount,
              editable,
            );
            final currency = _fieldInput(
              context,
              l10n,
              item,
              SlipField.currency,
              editable,
            );
            if (box.maxWidth < MediaQuery.textScalerOf(context).scale(320)) {
              return Column(children: [amount, currency]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: amount),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: currency),
              ],
            );
          },
        ),
        if (review.editable) ..._choices(context, l10n, editable),
        const SizedBox(height: 12),
        SectionHeading(l10n.captureDateHeading),
        if (review.editable)
          ..._dateChoice(context, l10n, editable)
        else
          _FieldStateRow(item: item, field: SlipField.date),
        const SizedBox(height: 12),
        if (review.editable) _categoryAndNote(l10n, editable),
        ExpansionTile(
          key: CaptureReviewKeys.slipDetails,
          tilePadding: EdgeInsets.zero,
          title: Text(l10n.captureFieldsHeading),
          children: [
            for (final field in _textFields.skip(2))
              _fieldInput(context, l10n, item, field, editable),
          ],
        ),
        if (message == CaptureReviewMessage.saved)
          Semantics(liveRegion: true, child: Text(l10n.captureSaved)),
        if (review.editable) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            key: CaptureReviewKeys.save,
            onPressed: editable ? () => _act(review.save) : null,
            child: Text(l10n.captureSaveAction),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            key: CaptureReviewKeys.dismiss,
            onPressed: editable ? () => _dismiss(l10n) : null,
            icon: const Icon(Icons.do_not_disturb_on_outlined),
            label: Text(l10n.captureDismissAction),
          ),
        ],
        if (item.state != CaptureState.confirming)
          TextButton.icon(
            key: CaptureReviewKeys.delete,
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: review.busy ? null : () => _delete(l10n),
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.captureDeleteAction),
          ),
      ],
    );
  }

  String _ocrText(AppLocalizations l10n, CaptureItem item) {
    if (item.attachmentId == null) return l10n.captureSourceManual;
    return switch (item.ocrStatus) {
      OcrStatus.notRun => l10n.captureOcrNotRun,
      OcrStatus.recognized => l10n.captureOcrRecognized,
      OcrStatus.unavailable => l10n.captureOcrUnavailable,
      OcrStatus.unsupportedImage => l10n.captureOcrUnsupportedImage,
      OcrStatus.failed => l10n.captureOcrFailed,
    };
  }

  List<Widget> _posted(AppLocalizations l10n, CaptureItem item) => [
    const SizedBox(height: 12),
    SectionHeading(l10n.capturePostedTitle),
    Text(l10n.capturePostedCorrections),
    if (widget.onOpenEntry case final open?)
      if (item.postedOperationId case final operation?)
        OutlinedButton.icon(
          key: CaptureReviewKeys.openEntry,
          onPressed: () => open(operation),
          icon: const Icon(Icons.open_in_new),
          label: Text(l10n.captureOpenEntryAction),
        ),
  ];

  Widget _fieldInput(
    BuildContext context,
    AppLocalizations l10n,
    CaptureItem item,
    SlipField field,
    bool editable,
  ) {
    final value = item.fields[field]!;
    final label = captureFieldLabel(l10n, field);
    final hint = editable && field == SlipField.currency && item.ocrText != null
        ? suggestedSlipCurrency(OcrText.fromText(item.ocrText!), item.fields)
        : null;
    final amount = field == SlipField.amount || field == SlipField.fee;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrivateTextField(
            key: CaptureReviewKeys.field(field),
            controller: _fields[field],
            enabled: editable,
            keyboardType: amount
                ? const TextInputType.numberWithOptions(decimal: true)
                : null,
            maxLength: amount || field == SlipField.currency
                ? maxNumberTextLength
                : null,
            decoration: InputDecoration(
              labelText: label,
              hintText: value is FieldNotRead
                  ? l10n.captureFieldNotReadHint
                  : null,
              suffixIcon: field == SlipField.currency && editable
                  ? PopupMenuButton<String>(
                      key: CaptureReviewKeys.currencyMenu,
                      tooltip: l10n.captureFieldCurrencyHelper,
                      icon: const Icon(Icons.expand_more),
                      onSelected: (code) {
                        _fields[field]!.text = code;
                        _review.edit(field, code);
                        FocusScope.of(context).unfocus();
                      },
                      itemBuilder: (_) => [
                        for (final code in widget.service.currencies.codes)
                          PopupMenuItem(value: code, child: Text(code)),
                      ],
                    )
                  : null,
            ),
            onChanged: (text) => _review.edit(field, text),
          ),
          const SizedBox(height: 4),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _fields[field]!,
            builder: (context, input, _) {
              if (input.text.isEmpty && hint != null) {
                return Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ActionChip(
                    label: Text(l10n.slipSuggestedCurrency(hint)),
                    onPressed: () {
                      _fields[field]!.text = hint;
                      _review.edit(field, hint);
                      FocusScope.of(context).unfocus();
                    },
                  ),
                );
              }
              return _FieldStateRow(
                item: item,
                field: field,
                editedText: input.text.trim(),
              );
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _dateChoice(
    BuildContext context,
    AppLocalizations l10n,
    bool editable,
  ) {
    final review = _review;
    final offered = review.slipDates;
    final selected = review.confirmedDate;
    return [
      if (offered.length > 1 && review.pickedDate == null) ...[
        if (selected == null &&
            !review.issues.contains(ConfirmationIssue.dateRequired))
          Text(
            l10n.dateNeedsChoice,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        RadioGroup<DateCandidate>(
          groupValue: review.slipDate,
          onChanged: (c) {
            if (editable && c != null) {
              FocusScope.of(context).unfocus();
              review.choose(slipDate: c);
            }
          },
          child: Column(
            children: [
              for (final c in offered)
                RadioListTile<DateCandidate>(
                  key: CaptureReviewKeys.slipDate(c),
                  value: c,
                  enabled: editable,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(formatDate(context, c.date)),
                  subtitle: Text(
                    l10n.dateCandidateReading(
                      dateOrderText(l10n, c.interpretation.order),
                      dateCalendarText(l10n, c.interpretation.calendar),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
      Wrap(
        spacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (selected != null &&
              (offered.length <= 1 || review.pickedDate != null))
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDate(context, selected.date),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                _FieldStateRow(
                  item: review.item!,
                  field: SlipField.date,
                  editedText: review.pickedDate?.date.toIso(),
                  suggested: review.pickedDate == null,
                ),
              ],
            ),
          if (offered.isEmpty && selected == null)
            ActionChip(
              key: CaptureReviewKeys.today,
              label: Text(l10n.slipToday),
              onPressed: editable
                  ? () => _selectDate(widget.clock.today())
                  : null,
            ),
          ActionChip(
            key: CaptureReviewKeys.calendar,
            avatar: const Icon(Icons.calendar_today_outlined, size: 17),
            label: Text(l10n.slipCalendar),
            onPressed: editable ? _pickDate : null,
          ),
        ],
      ),
      if (offered.isEmpty && selected == null)
        _FieldStateRow(item: review.item!, field: SlipField.date),
    ];
  }

  void _selectDate(CalendarDate date) {
    FocusScope.of(context).unfocus();
    _review.choose(pickedDate: DateTextState.read(date.toIso()).confirmed);
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final today = widget.clock.today();
    final last = DateTime(today.year, today.month, today.day);
    final first = DateTime(today.year - 100);
    final date = _review.confirmedDate?.date ?? today;
    final shown = DateTime(date.year, date.month, date.day);
    final picked = await showDatePicker(
      context: context,
      currentDate: last,
      calendarDelegate: PaymentCalendar(today.year),
      firstDate: first,
      lastDate: last,
      initialDate: shown.isBefore(first) || shown.isAfter(last) ? last : shown,
    );
    if (mounted && picked != null) {
      _selectDate(CalendarDate(picked.year, picked.month, picked.day));
    }
  }

  List<Widget> _choices(
    BuildContext context,
    AppLocalizations l10n,
    bool editable,
  ) {
    final review = _review;
    final direction = review.direction;
    final currency = _fields[SlipField.currency]!.text.trim().toUpperCase();
    final sameCurrency = review.accounts.every(
      (a) => a.currency.code == currency,
    );
    Widget accounts({
      required AccountId? selected,
      required ValueKey<String> Function(AccountId id) key,
      required void Function(AccountId id) onChosen,
    }) => Wrap(
      spacing: 8,
      children: [
        for (final a in review.accounts)
          ChoiceChip(
            key: key(a.id),
            selected: selected == a.id,
            label: Text(
              sameCurrency ? a.name : [a.name, a.currency.code].join(' · '),
            ),
            tooltip: accountTypeText(l10n, a.type),
            onSelected: editable ? (_) => onChosen(a.id) : null,
          ),
      ],
    );
    return [
      const SizedBox(height: 4),
      SectionHeading(l10n.captureDirectionHeading),
      Wrap(
        spacing: 8,
        children: [
          for (final (d, label) in [
            (CaptureDirection.spending, l10n.captureDirectionSpending),
            (CaptureDirection.income, l10n.captureDirectionIncome),
            (CaptureDirection.ownTransfer, l10n.captureDirectionTransfer),
          ])
            ChoiceChip(
              key: CaptureReviewKeys.direction(d),
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              label: Text(label),
              selected: direction == d,
              onSelected: editable
                  ? (_) {
                      FocusScope.of(context).unfocus();
                      review.choose(direction: d);
                    }
                  : null,
            ),
        ],
      ),
      if (direction != null && review.accounts.isEmpty)
        Text(l10n.captureNoAccounts),
      if (direction == CaptureDirection.ownTransfer) ...[
        const SizedBox(height: 12),
        SectionHeading(l10n.captureFromAccountHeading),
        accounts(
          selected: review.fromAccountId,
          key: CaptureReviewKeys.fromAccount,
          onChosen: (id) => review.choose(fromAccountId: id),
        ),
        const SizedBox(height: 12),
        SectionHeading(l10n.captureToAccountHeading),
        accounts(
          selected: review.toAccountId,
          key: CaptureReviewKeys.toAccount,
          onChosen: (id) => review.choose(toAccountId: id),
        ),
      ] else if (direction != null) ...[
        const SizedBox(height: 12),
        SectionHeading(l10n.captureAccountHeading),
        accounts(
          selected: review.accountId,
          key: CaptureReviewKeys.account,
          onChosen: (id) => review.choose(accountId: id),
        ),
      ],
    ];
  }

  Widget _categoryAndNote(AppLocalizations l10n, bool editable) {
    final review = _review;
    return ExpansionTile(
      key: CaptureReviewKeys.categoryDetails,
      tilePadding: EdgeInsets.zero,
      title: Text(
        review.direction == CaptureDirection.ownTransfer
            ? l10n.captureNoteLabel
            : l10n.captureExtraDetails,
      ),
      subtitle:
          review.direction != CaptureDirection.ownTransfer &&
              review.categoryId != null
          ? Text(
              categoryName(
                l10n,
                review.categories.firstWhere((c) => c.id == review.categoryId),
              ),
            )
          : null,
      children: [
        if (review.direction != CaptureDirection.ownTransfer &&
            review.categories.isNotEmpty) ...[
          SectionHeading(l10n.captureCategoryHeading),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                key: CaptureReviewKeys.noCategory,
                selected: review.categoryId == null,
                label: Text(l10n.entryNoCategory),
                onSelected: editable
                    ? (_) => review.choose(clearCategory: true)
                    : null,
              ),
              for (final c in review.categories)
                ChoiceChip(
                  key: CaptureReviewKeys.category(c.id),
                  selected: review.categoryId == c.id,
                  avatar: review.categoryId == c.id
                      ? null
                      : Icon(categoryStyle(c.id).icon, size: 18),
                  label: Text(categoryName(l10n, c)),
                  onSelected: editable
                      ? (_) => review.choose(categoryId: c.id)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        PrivateTextField(
          key: CaptureReviewKeys.note,
          controller: _note,
          enabled: editable,
          decoration: InputDecoration(labelText: l10n.captureNoteLabel),
          onChanged: (v) => review.choose(note: v),
        ),
      ],
    );
  }

  Widget _duplicates(
    BuildContext context,
    AppLocalizations l10n,
    List<DuplicateFlag> flags,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final review = _review;
    return Card(
      key: CaptureReviewKeys.duplicateBanner,
      margin: EdgeInsets.zero,
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatusLine(
              icon: Icons.content_copy,
              text: l10n.captureDuplicateTitle,
              bold: true,
            ),
            Text(l10n.captureDuplicateIntro),
            for (var i = 0; i < flags.length; i++) ...[
              const Divider(),
              Text(
                flags[i].kind == DuplicateKind.probableCandidate
                    ? l10n.captureDuplicateOtherSlip
                    : l10n.captureDuplicateOtherEntry,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                flags[i].rule == DuplicateRule.amountDate
                    ? l10n.captureDuplicateAmountDate
                    : l10n.captureDuplicateReference,
              ),
              if (_openOther(flags[i]) case final open?)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: CaptureReviewKeys.openOther(i),
                    onPressed: open,
                    icon: const Icon(Icons.open_in_new),
                    label: Text(
                      flags[i].kind == DuplicateKind.probableCandidate
                          ? l10n.captureOpenOtherSlipAction
                          : l10n.captureOpenEntryAction,
                    ),
                  ),
                ),
              switch (flags[i].resolution) {
                DuplicateResolution.open when review.editable => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      key: CaptureReviewKeys.separate(i),
                      onPressed: review.busy
                          ? null
                          : () => _act(
                              () => review.resolve(
                                i,
                                DuplicateResolution.confirmedDistinct,
                              ),
                            ),
                      child: Text(l10n.captureSeparateAction),
                    ),
                    OutlinedButton(
                      key: CaptureReviewKeys.same(i),
                      onPressed: review.busy
                          ? null
                          : () => _act(
                              () => review.resolve(
                                i,
                                DuplicateResolution.dismissedAsDuplicate,
                              ),
                            ),
                      child: Text(l10n.captureSameAction),
                    ),
                  ],
                ),
                DuplicateResolution.open => const SizedBox.shrink(),
                DuplicateResolution.confirmedDistinct => _StatusLine(
                  icon: Icons.check,
                  text: l10n.captureDuplicateSeparateRecorded,
                ),
                DuplicateResolution.dismissedAsDuplicate => _StatusLine(
                  icon: Icons.check,
                  text: l10n.captureDuplicateSameRecorded,
                ),
              },
            ],
          ],
        ),
      ),
    );
  }

  VoidCallback? _openOther(DuplicateFlag flag) {
    if (flag.otherItemId case final other?) {
      final open = widget.onOpenCapture;
      return open == null ? null : () => unawaited(open(other));
    }
    if (flag.otherOperationId case final other?) {
      final open = widget.onOpenEntry;
      return open == null ? null : () => unawaited(open(other));
    }
    return null;
  }
}

/// An icon and words; the state never depends on colour alone.
class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.icon,
    required this.text,
    this.bold = false,
  });

  final IconData icon;
  final String text;
  final bool bold;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: Icon(icon)),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null,
        ),
      ),
    ],
  );
}

/// The provenance state of one field, plus the original read value of a
/// corrected field.
class _FieldStateRow extends StatelessWidget {
  const _FieldStateRow({
    required this.item,
    required this.field,
    this.editedText,
    this.suggested = false,
  });
  final String? editedText;
  final bool suggested;

  final CaptureItem item;
  final SlipField field;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stored = item.fields[field]!;
    final edited = editedText;
    final value = edited == null || edited.isEmpty
        ? stored
        : stored.edit(edited);
    final shown = field == SlipField.date && edited == null && !suggested
        ? captureValueText(context, item, field)
        : null;
    final inferred = suggested && stored is FieldAmbiguous;
    final state = inferred ? FieldState.read : value.state;
    return MergeSemantics(
      child: Row(
        key: CaptureReviewKeys.fieldState(field),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(captureFieldStateIcon(state), size: 16)),
          const SizedBox(width: 4),
          Flexible(
            child: DefaultTextStyle.merge(
              style: Theme.of(context).textTheme.bodySmall,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (field == SlipField.date && shown != null) Text(shown),
                  Text(
                    inferred
                        ? l10n.slipSuggestedDate
                        : captureFieldStateText(l10n, state),
                  ),
                  if (value case FieldUserCorrected(:final originalReadValue))
                    Text(l10n.captureFieldOriginal(originalReadValue)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
