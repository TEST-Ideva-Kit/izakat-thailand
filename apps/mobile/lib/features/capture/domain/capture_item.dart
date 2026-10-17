/// Slip capture items, explicit confirmation choices and the inbox state
/// machine.
///
/// ```text
/// (new) -> awaitingReview -> confirming -> posted
///          awaitingReview -> dismissed
///          confirming -> awaitingReview   (definitive non-commit)
///          awaitingReview | dismissed -> deleted
///          posted -> deleted              (only after the operation is voided)
/// ```
///
/// A capture item never contributes to a balance. It reaches `confirming` only
/// with a [ConfirmedCapture], which only [validateConfirmation] produces from
/// explicit user choices: an account (or transfer endpoints), a direction and a
/// confirmed date. Nothing is inferred from the amount.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/ledger_models.dart';
import 'slip_fields.dart';

/// Opaque capture item identity.
extension type const CaptureItemId(String value) {}

/// Opaque attachment identity.
extension type const AttachmentId(String value) {}

/// How the candidate entered the inbox.
enum CaptureSource { manual, imagePick, share, discovery }

/// Inbox state of a candidate. Deletion removes the item rather than being a
/// state.
enum CaptureState { awaitingReview, confirming, posted, dismissed }

/// Outcome of on-device text recognition for the item.
enum OcrStatus { notRun, recognized, unavailable, unsupportedImage, failed }

/// The user's explicit choice of what the slip records. There is no default
/// and it is never derived from the amount's sign or size.
enum CaptureDirection { income, spending, ownTransfer }

/// Stable, non-financial reasons a transition is refused.
enum CaptureError {
  /// The action is not allowed from the item's current state.
  invalidTransition,

  /// The confirmation was validated against another item or other values.
  staleConfirmation,

  /// A command ID and command snapshot are both required to confirm.
  missingCommand,

  /// A posted item stays until its ledger operation is voided.
  postedOperationActive,

  /// Recognition without a matched template produced field values.
  unmatchedTemplateValues,

  /// Recognition claimed a user-supplied field state.
  extractedUserState,

  /// A user edit supplied no value.
  emptyValue,
}

/// Explicit success or refusal of a capture transition.
sealed class CaptureOutcome<T> {
  const CaptureOutcome();
}

final class CaptureOk<T> extends CaptureOutcome<T> {
  const CaptureOk(this.value);

  final T value;
}

final class CaptureRejected<T> extends CaptureOutcome<T> {
  const CaptureRejected(this.error);

  final CaptureError error;

  @override
  String toString() => 'CaptureRejected(${error.name})';
}

/// What a permitted deletion removes. Deleting drops the fingerprint, so a
/// later import of the same bytes is no longer an exact duplicate.
final class CaptureDeletion {
  const CaptureDeletion({
    required this.itemId,
    this.attachmentId,
    this.fingerprint,
  });

  final CaptureItemId itemId;
  final AttachmentId? attachmentId;
  final String? fingerprint;
}

final RegExp _fingerprint = RegExp(r'^[0-9a-f]{64}$');

/// An inbox candidate. Immutable; transitions return a new item.
final class CaptureItem {
  const CaptureItem._({
    required this.id,
    required this.source,
    required this.state,
    required this.ocrStatus,
    required this.fields,
    this.attachmentId,
    this.fingerprint,
    this.ocrEngineId,
    this.ocrEngineVersion,
    this.ocrText,
    this.templateId,
    this.templateVersion,
    this.pendingCommandId,
    this.pendingCommand,
    this.postedOperationId,
  });

  /// A new candidate awaiting review with every field `notRead`.
  factory CaptureItem.create({
    required CaptureItemId id,
    required CaptureSource source,
    AttachmentId? attachmentId,
    String? fingerprint,
  }) {
    if (fingerprint != null && !_fingerprint.hasMatch(fingerprint)) {
      throw ArgumentError.value('<redacted>', 'fingerprint', 'not SHA-256 hex');
    }
    return CaptureItem._(
      id: id,
      source: source,
      state: CaptureState.awaitingReview,
      ocrStatus: OcrStatus.notRun,
      fields: _completeFields(const {}),
      attachmentId: attachmentId,
      fingerprint: fingerprint,
    );
  }

  /// Restores a persisted item; returns null when the stored state violates
  /// an invariant instead of repairing it.
  static CaptureItem? restore({
    required CaptureItemId id,
    required CaptureSource source,
    required CaptureState state,
    required OcrStatus ocrStatus,
    required Map<SlipField, SlipFieldValue> fields,
    AttachmentId? attachmentId,
    String? fingerprint,
    String? ocrEngineId,
    String? ocrEngineVersion,
    String? ocrText,
    String? templateId,
    int? templateVersion,
    CommandId? pendingCommandId,
    String? pendingCommand,
    OperationId? postedOperationId,
  }) {
    final confirming = state == CaptureState.confirming;
    final hasCommand =
        pendingCommandId != null &&
        pendingCommandId.value.isNotEmpty &&
        pendingCommand != null &&
        pendingCommand.isNotEmpty;
    final anyCommand = pendingCommandId != null || pendingCommand != null;
    if (confirming ? !hasCommand : anyCommand) return null;
    if ((state == CaptureState.posted) != (postedOperationId != null)) {
      return null;
    }
    if (fingerprint != null && !_fingerprint.hasMatch(fingerprint)) {
      return null;
    }
    if ((templateId == null) != (templateVersion == null)) return null;
    // Without a matched template nothing can have been read.
    if (templateId == null &&
        fields.values.any((f) => f is FieldRead || f is FieldAmbiguous)) {
      return null;
    }
    return CaptureItem._(
      id: id,
      source: source,
      state: state,
      ocrStatus: ocrStatus,
      fields: _completeFields(fields),
      attachmentId: attachmentId,
      fingerprint: fingerprint,
      ocrEngineId: ocrEngineId,
      ocrEngineVersion: ocrEngineVersion,
      ocrText: ocrText,
      templateId: templateId,
      templateVersion: templateVersion,
      pendingCommandId: pendingCommandId,
      pendingCommand: pendingCommand,
      postedOperationId: postedOperationId,
    );
  }

  final CaptureItemId id;
  final CaptureSource source;
  final CaptureState state;
  final OcrStatus ocrStatus;

  /// Every [SlipField], in declaration order.
  final Map<SlipField, SlipFieldValue> fields;

  final AttachmentId? attachmentId;

  /// SHA-256 of the exact image bytes; kept on dismissal, dropped on delete.
  final String? fingerprint;

  final String? ocrEngineId;
  final String? ocrEngineVersion;

  /// Recognised text. Stored only inside the encrypted database.
  final String? ocrText;

  final String? templateId;
  final int? templateVersion;

  /// Stable command ID persisted before submission; set only while
  /// `confirming`.
  final CommandId? pendingCommandId;

  /// Serialized command snapshot resubmitted unchanged on recovery.
  final String? pendingCommand;

  /// The single ledger operation this item posted.
  final OperationId? postedOperationId;

  CaptureItem _copy({
    CaptureState? state,
    OcrStatus? ocrStatus,
    Map<SlipField, SlipFieldValue>? fields,
    String? ocrEngineId,
    String? ocrEngineVersion,
    String? ocrText,
    String? templateId,
    int? templateVersion,
    bool replaceRecognition = false,
    CommandId? pendingCommandId,
    String? pendingCommand,
    OperationId? postedOperationId,
  }) => CaptureItem._(
    id: id,
    source: source,
    state: state ?? this.state,
    ocrStatus: ocrStatus ?? this.ocrStatus,
    fields: fields ?? this.fields,
    attachmentId: attachmentId,
    fingerprint: fingerprint,
    ocrEngineId: replaceRecognition ? ocrEngineId : this.ocrEngineId,
    ocrEngineVersion: replaceRecognition
        ? ocrEngineVersion
        : this.ocrEngineVersion,
    ocrText: replaceRecognition ? ocrText : this.ocrText,
    templateId: replaceRecognition ? templateId : this.templateId,
    templateVersion: replaceRecognition
        ? templateVersion
        : this.templateVersion,
    pendingCommandId: pendingCommandId,
    pendingCommand: pendingCommand,
    postedOperationId: postedOperationId ?? this.postedOperationId,
  );

  /// Records a recognition attempt and its template extraction. Without a
  /// matched template every extracted field must be `notRead`. Fields the
  /// user already edited are kept.
  CaptureOutcome<CaptureItem> applyRecognition({
    required OcrStatus ocrStatus,
    required Map<SlipField, SlipFieldValue> fields,
    String? engineId,
    String? engineVersion,
    String? ocrText,
    String? templateId,
    int? templateVersion,
  }) {
    if (state != CaptureState.awaitingReview) {
      return const CaptureRejected(CaptureError.invalidTransition);
    }
    if (fields.values.any(
      (f) => f is FieldUserEntered || f is FieldUserCorrected,
    )) {
      return const CaptureRejected(CaptureError.extractedUserState);
    }
    final matched = templateId != null && templateVersion != null;
    if (!matched && fields.values.any((f) => f is! FieldNotRead)) {
      return const CaptureRejected(CaptureError.unmatchedTemplateValues);
    }
    final merged = <SlipField, SlipFieldValue>{
      for (final field in SlipField.values)
        field: switch (this.fields[field]) {
          final FieldUserEntered kept => kept,
          final FieldUserCorrected kept => kept,
          _ => fields[field] ?? const FieldNotRead(),
        },
    };
    return CaptureOk(
      _copy(
        ocrStatus: ocrStatus,
        fields: Map.unmodifiable(merged),
        replaceRecognition: true,
        ocrEngineId: engineId,
        ocrEngineVersion: engineVersion,
        ocrText: ocrText,
        templateId: matched ? templateId : null,
        templateVersion: matched ? templateVersion : null,
      ),
    );
  }

  /// Sets one field from user input during review.
  CaptureOutcome<CaptureItem> editField(SlipField field, String value) {
    if (state != CaptureState.awaitingReview) {
      return const CaptureRejected(CaptureError.invalidTransition);
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) return const CaptureRejected(CaptureError.emptyValue);
    final next = Map<SlipField, SlipFieldValue>.of(fields);
    next[field] = fields[field]!.edit(trimmed);
    return CaptureOk(_copy(fields: Map.unmodifiable(next)));
  }

  /// Persists the command ID and snapshot before submission.
  CaptureOutcome<CaptureItem> beginConfirming(
    ConfirmedCapture confirmed, {
    required CommandId commandId,
    required String commandSnapshot,
  }) {
    if (state != CaptureState.awaitingReview) {
      return const CaptureRejected(CaptureError.invalidTransition);
    }
    if (confirmed.itemId != id || !_sameFields(confirmed.fields, fields)) {
      return const CaptureRejected(CaptureError.staleConfirmation);
    }
    if (commandId.value.isEmpty || commandSnapshot.isEmpty) {
      return const CaptureRejected(CaptureError.missingCommand);
    }
    return CaptureOk(
      _copy(
        state: CaptureState.confirming,
        pendingCommandId: commandId,
        pendingCommand: commandSnapshot,
      ),
    );
  }

  /// Settles a committed (or already committed) submission.
  CaptureOutcome<CaptureItem> settlePosted(OperationId operationId) {
    if (state != CaptureState.confirming) {
      return const CaptureRejected(CaptureError.invalidTransition);
    }
    return CaptureOk(
      _copy(state: CaptureState.posted, postedOperationId: operationId),
    );
  }

  /// Returns to review after a definitive non-commit (validation error,
  /// needs review or conflict); the command ID is cleared.
  CaptureOutcome<CaptureItem> returnToReview() {
    if (state != CaptureState.confirming) {
      return const CaptureRejected(CaptureError.invalidTransition);
    }
    return CaptureOk(_copy(state: CaptureState.awaitingReview));
  }

  /// Dismisses a candidate. Its fingerprint and attachment are kept.
  CaptureOutcome<CaptureItem> dismiss() {
    if (state != CaptureState.awaitingReview) {
      return const CaptureRejected(CaptureError.invalidTransition);
    }
    return CaptureOk(_copy(state: CaptureState.dismissed));
  }

  /// Plans deletion. A `confirming` item is resolved by launch recovery
  /// first, because its submission may already have committed. A posted item
  /// is deletable only once its ledger operation is voided.
  CaptureOutcome<CaptureDeletion> delete({
    required bool postedOperationVoided,
  }) {
    switch (state) {
      case CaptureState.confirming:
        return const CaptureRejected(CaptureError.invalidTransition);
      case CaptureState.posted when !postedOperationVoided:
        return const CaptureRejected(CaptureError.postedOperationActive);
      case CaptureState.posted ||
          CaptureState.awaitingReview ||
          CaptureState.dismissed:
        return CaptureOk(
          CaptureDeletion(
            itemId: id,
            attachmentId: attachmentId,
            fingerprint: fingerprint,
          ),
        );
    }
  }

  @override
  String toString() => 'CaptureItem(${state.name})';
}

Map<SlipField, SlipFieldValue> _completeFields(
  Map<SlipField, SlipFieldValue> fields,
) => Map.unmodifiable({
  for (final field in SlipField.values)
    field: fields[field] ?? const FieldNotRead(),
});

bool _sameFields(
  Map<SlipField, SlipFieldValue> a,
  Map<SlipField, SlipFieldValue> b,
) {
  for (final field in SlipField.values) {
    if (a[field] != b[field]) return false;
  }
  return true;
}

/// The user's explicit posting choices for one candidate. Nothing is
/// preselected.
final class ConfirmationChoices {
  const ConfirmationChoices({
    this.direction,
    this.accountId,
    this.fromAccountId,
    this.toAccountId,
    this.confirmedDate,
    this.categoryId,
    this.note,
  });

  final CaptureDirection? direction;

  /// The owned account for income or spending.
  final AccountId? accountId;

  /// Transfer endpoints for an own-account transfer.
  final AccountId? fromAccountId;
  final AccountId? toAccountId;

  /// The date reading the user explicitly confirmed, with its original text.
  final DateCandidate? confirmedDate;

  final String? categoryId;
  final String? note;
}

/// Stable, non-financial reasons a confirmation is not ready.
enum ConfirmationIssue {
  notAwaitingReview,
  directionRequired,
  accountRequired,
  transferAccountsRequired,
  transferAccountsSame,
  amountRequired,
  amountInvalid,
  currencyRequired,
  currencyUnsupported,
  dateRequired,
  dateMismatch,
}

/// Validated choices for one item. Only [validateConfirmation] creates it.
final class ConfirmedCapture {
  const ConfirmedCapture._({
    required this.itemId,
    required this.fields,
    required this.direction,
    required this.amount,
    required this.date,
    this.accountId,
    this.fromAccountId,
    this.toAccountId,
    this.categoryId,
    this.note,
  });

  final CaptureItemId itemId;

  /// The field values this confirmation was validated against.
  final Map<SlipField, SlipFieldValue> fields;

  final CaptureDirection direction;

  /// Positive magnitude in the confirmed currency.
  final Money amount;

  final DateCandidate date;
  final AccountId? accountId;
  final AccountId? fromAccountId;
  final AccountId? toAccountId;
  final String? categoryId;
  final String? note;

  /// Fields the user corrected after a read, for provenance.
  Set<SlipField> get correctedFields => {
    for (final MapEntry(:key, :value) in fields.entries)
      if (value.state == FieldState.userCorrected) key,
  };
}

/// Ready to persist `confirming`, or refused with every issue found.
sealed class ConfirmationValidation {
  const ConfirmationValidation();
}

final class ConfirmationReady extends ConfirmationValidation {
  const ConfirmationReady(this.confirmed);

  final ConfirmedCapture confirmed;
}

final class ConfirmationRejected extends ConfirmationValidation {
  const ConfirmationRejected(this.issues);

  final List<ConfirmationIssue> issues;

  @override
  String toString() =>
      'ConfirmationRejected(${issues.map((i) => i.name).join(', ')})';
}

/// Checks the explicit choices against the item's settled field values.
/// Account ownership, posting-date rules and balances are checked later by
/// the ledger service.
ConfirmationValidation validateConfirmation(
  CaptureItem item,
  ConfirmationChoices choices,
  CurrencyRegistry registry,
) {
  if (item.state != CaptureState.awaitingReview) {
    return const ConfirmationRejected([ConfirmationIssue.notAwaitingReview]);
  }
  final issues = <ConfirmationIssue>[];

  final direction = choices.direction;
  switch (direction) {
    case null:
      issues.add(ConfirmationIssue.directionRequired);
    case CaptureDirection.income || CaptureDirection.spending:
      if (choices.accountId == null) {
        issues.add(ConfirmationIssue.accountRequired);
      }
    case CaptureDirection.ownTransfer:
      final from = choices.fromAccountId;
      final to = choices.toAccountId;
      if (from == null || to == null) {
        issues.add(ConfirmationIssue.transferAccountsRequired);
      } else if (from == to) {
        issues.add(ConfirmationIssue.transferAccountsSame);
      }
  }

  Currency? currency;
  final currencyCode = item.fields[SlipField.currency]!.value;
  if (currencyCode == null) {
    issues.add(ConfirmationIssue.currencyRequired);
  } else {
    currency = registry.lookup(currencyCode);
    if (currency == null) issues.add(ConfirmationIssue.currencyUnsupported);
  }

  Money? amount;
  final amountText = item.fields[SlipField.amount]!.value;
  if (amountText == null) {
    issues.add(ConfirmationIssue.amountRequired);
  } else if (currency != null) {
    final parsed = Money.parseMagnitude(amountText, currency);
    if (parsed is MoneyOk<Money> && parsed.value.isPositive) {
      amount = parsed.value;
    } else {
      issues.add(ConfirmationIssue.amountInvalid);
    }
  }

  final date = choices.confirmedDate;
  if (date == null) {
    issues.add(ConfirmationIssue.dateRequired);
  } else if (!_dateAgrees(item.fields[SlipField.date]!, date.date)) {
    issues.add(ConfirmationIssue.dateMismatch);
  }

  if (issues.isNotEmpty) return ConfirmationRejected(List.unmodifiable(issues));
  final isTransfer = direction == CaptureDirection.ownTransfer;
  return ConfirmationReady(
    ConfirmedCapture._(
      itemId: item.id,
      fields: item.fields,
      direction: direction!,
      amount: amount!,
      date: date!,
      accountId: isTransfer ? null : choices.accountId,
      fromAccountId: isTransfer ? choices.fromAccountId : null,
      toAccountId: isTransfer ? choices.toAccountId : null,
      categoryId: choices.categoryId,
      note: choices.note,
    ),
  );
}

/// The confirmed date must be the settled date value or one of the offered
/// readings. An unread date must first be entered by the user.
bool _dateAgrees(SlipFieldValue field, CalendarDate confirmed) {
  final iso = confirmed.toIso();
  return switch (field) {
    FieldAmbiguous(:final candidates) => candidates.contains(iso),
    FieldNotRead() => false,
    _ => field.value == iso,
  };
}
