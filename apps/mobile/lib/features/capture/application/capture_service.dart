/// The capture inbox service (005 T009; plan "Capture inbox design").
///
/// Import and recognition only write the inbox. A user confirmation or a
/// validated automatic import changes the ledger through
/// [LedgerService.submit] of an ordinary 002 income, expense or transfer
/// command with `EntrySource.slip`.
///
/// **Import.** Bytes from a port are checked and stored with the item in
/// one transaction (an exact reimport reopens the existing item and writes
/// nothing). Recognition runs outside any transaction; its fields and the
/// probable-duplicate flags are stored in a second one. A termination in
/// between leaves `ocr_status = notRun`, and "Read again" recognizes the
/// stored bytes (or re-parses stored text with the current templates).
///
/// **Confirm.** The explicit choices are validated, the flags recomputed
/// (an open flag needs the user's decision first), a 002 command is built
/// with a new random command ID, and `confirming` is persisted with the ID
/// and the command snapshot *before* submission. Then:
///
/// | Ledger result | Item |
/// |---|---|
/// | `committed` / `alreadyCommitted` | `posted`, with its `capture_links` row, in one transaction |
/// | `validationFailed` / `needsReview` / `conflict` | back to `awaitingReview`, command cleared (the receipt is checked first, so these prove no commit) |
/// | `storageUnavailable`, or a crash | stays `confirming` |
///
/// **Launch recovery** resubmits every `confirming` snapshot unchanged and
/// settles it from the result, so a crash at any point yields exactly one
/// operation. The `capture_tmp/` sweep runs earlier, in the bootstrap.
///
/// Results carry codes only; nothing is logged; no OCR text, amount or
/// reference reaches a result's text or an exception. No Flutter import.
library;

import 'dart:async';
import 'dart:typed_data';

import '../../../core/time/effective_date.dart';
import '../../ledger/application/ledger_service.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/domain/entries.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/transfers.dart';
import '../data/capture_repository.dart';
import '../domain/capture_item.dart';
import '../domain/duplicates.dart';
import '../domain/slip_fields.dart';
import '../domain/slip_templates.dart';
import 'ports.dart';

export '../data/capture_repository.dart'
    show
        CaptureDeleteNotFound,
        CaptureDeleteRefused,
        CaptureDeleteResult,
        CaptureDeleted,
        CaptureImportRefusal,
        CaptureRecord;

/// Boundaries where tests simulate process death (the hook throws).
enum CaptureStep {
  /// The item and its attachment are stored; recognition has not run.
  imported,

  /// `confirming` with the command snapshot is stored; nothing submitted.
  confirmingPersisted,

  /// The ledger committed; the inbox is not settled yet.
  ledgerCommitted,

  /// The item is `posted` and linked.
  settled,
}

// ---------------------------------------------------------------------------
// Results

sealed class CaptureImportOutcome {
  const CaptureImportOutcome();

  /// Manual entry stays available whatever happened (FR-008).
  bool get manualEntryAvailable => true;
}

/// A new item, recognized or not.
final class CaptureImportCreated extends CaptureImportOutcome {
  const CaptureImportCreated(this.record);

  final CaptureRecord record;

  @override
  String toString() => 'CaptureImportCreated(${record.item.ocrStatus.name})';
}

/// The same image is already in the inbox; reopen [existingId].
final class CaptureImportExisting extends CaptureImportOutcome {
  const CaptureImportExisting(this.existingId);

  final CaptureItemId existingId;

  @override
  String toString() => 'CaptureImportExisting';
}

/// The image source returned no image.
final class CaptureImportNoImage extends CaptureImportOutcome {
  const CaptureImportNoImage(this.outcome);

  final ImageSourceOutcome outcome;

  @override
  String toString() => 'CaptureImportNoImage(${outcome.name})';
}

/// The bytes were refused before any write.
final class CaptureImportRejected extends CaptureImportOutcome {
  const CaptureImportRejected(this.reason);

  final CaptureImportRefusal reason;

  @override
  String toString() => 'CaptureImportRejected(${reason.name})';
}

/// The dataset is locked, closed or unavailable; nothing was kept.
final class CaptureImportUnavailable extends CaptureImportOutcome {
  const CaptureImportUnavailable();

  @override
  String toString() => 'CaptureImportUnavailable';
}

/// Result of a review action (edit, decision, dismissal, read again).
sealed class CaptureUpdateOutcome {
  const CaptureUpdateOutcome();
}

final class CaptureUpdated extends CaptureUpdateOutcome {
  const CaptureUpdated(this.record);

  final CaptureRecord record;

  @override
  String toString() => 'CaptureUpdated(${record.item.state.name})';
}

/// Refused by the state machine; nothing was written.
final class CaptureUpdateRejected extends CaptureUpdateOutcome {
  const CaptureUpdateRejected(this.error);

  final CaptureError error;

  @override
  String toString() => 'CaptureUpdateRejected(${error.name})';
}

/// No open dataset, a missing item or a concurrent change; retry after
/// reloading.
final class CaptureUnavailable extends CaptureUpdateOutcome
    implements CaptureConfirmOutcome {
  const CaptureUnavailable();

  @override
  String toString() => 'CaptureUnavailable';
}

sealed class CaptureConfirmOutcome {}

/// Posted as [operationId]; the item is `posted` and linked.
final class CapturePosted implements CaptureConfirmOutcome {
  const CapturePosted(this.operationId, this.record);

  final OperationId operationId;
  final CaptureRecord record;

  @override
  String toString() => 'CapturePosted';
}

/// The choices are incomplete; nothing was written.
final class CaptureNotReady implements CaptureConfirmOutcome {
  CaptureNotReady(List<ConfirmationIssue> issues)
    : issues = List.unmodifiable(issues);

  final List<ConfirmationIssue> issues;

  @override
  String toString() =>
      'CaptureNotReady(${issues.map((i) => i.name).join(', ')})';
}

/// An open probable-duplicate flag needs the user's decision first.
final class CaptureDuplicateDecisionRequired implements CaptureConfirmOutcome {
  const CaptureDuplicateDecisionRequired(this.record);

  final CaptureRecord record;

  @override
  String toString() => 'CaptureDuplicateDecisionRequired';
}

/// Why a submission ended without a commit.
enum CaptureReturnReason { validationFailed, needsReview, conflict }

/// The ledger definitively refused the command; the item is back in review
/// with its command cleared, so a new confirmation gets a new command ID.
final class CaptureReturnedToReview implements CaptureConfirmOutcome {
  const CaptureReturnedToReview(this.reason, this.result);

  final CaptureReturnReason reason;

  /// The ledger's result, for the review screen (codes only).
  final CommandResult result;

  @override
  String toString() => 'CaptureReturnedToReview(${reason.name})';
}

/// The storage became unavailable during submission. The item stays
/// `confirming`; launch recovery settles it.
final class CapturePending implements CaptureConfirmOutcome {
  const CapturePending();

  @override
  String toString() => 'CapturePending';
}

/// What launch recovery did.
final class CaptureRecoverySummary {
  const CaptureRecoverySummary({
    this.posted = 0,
    this.returnedToReview = 0,
    this.pending = 0,
    this.unavailable = false,
  });

  final int posted;
  final int returnedToReview;
  final int pending;

  /// No open dataset; nothing was attempted.
  final bool unavailable;

  @override
  String toString() =>
      'CaptureRecoverySummary(posted: $posted, returned: $returnedToReview, '
      'pending: $pending, unavailable: $unavailable)';
}

// ---------------------------------------------------------------------------

class CaptureService {
  /// [ocr] must declare on-device recognition ([requireOnDeviceOcr]).
  CaptureService({
    required this._store,
    required this._ledger,
    required OcrPort ocr,
    required this._templates,
    required this._clock,
    required this._ids,
    this._currencies = CurrencyRegistry.bundled,
    this._onStep,
  }) : _ocr = requireOnDeviceOcr(ocr);

  final LedgerStoreAccess _store;
  final LedgerService _ledger;
  final OcrPort _ocr;
  final SlipTemplateRegistry _templates;
  final Clock _clock;
  final IdGenerator _ids;
  final CurrencyRegistry _currencies;

  /// Test seam called at each [CaptureStep]; throwing models process
  /// death. Production passes none.
  final Future<void> Function(CaptureStep step)? _onStep;

  CaptureRepository? get _repository {
    final session = _store.session;
    return session == null || !session.isOpen
        ? null
        : CaptureRepository(session.repository);
  }

  // ---------------------------------------------------------------------
  // Import

  /// Asks [port] for an image and imports it.
  Future<CaptureImportOutcome> pickAndImport(ImageSourcePort port) async =>
      importImage(await port.pick(), source: CaptureSource.imagePick);

  /// Imports the result of any image port.
  Future<CaptureImportOutcome> importImage(
    ImageSourceResult result, {
    required CaptureSource source,
    bool Function()? canRecognize,
  }) async {
    final ImagePicked picked;
    switch (result) {
      case ImageSourceRefused(:final outcome):
        return CaptureImportNoImage(outcome);
      case final ImagePicked image:
        picked = image;
    }
    final repository = _repository;
    if (repository == null) return const CaptureImportUnavailable();
    try {
      final stored = await repository.importImage(
        itemId: CaptureItemId(_ids.newId()),
        attachmentId: AttachmentId(_ids.newId()),
        bytes: picked.bytes,
        mediaType: picked.mediaType.mimeType,
        source: source,
        nowUtc: _clock.nowUtc(),
      );
      switch (stored) {
        case CaptureImportRefused(:final reason):
          return CaptureImportRejected(reason);
        case CaptureImportDuplicate(:final existingId):
          return CaptureImportExisting(existingId);
        case CaptureImported(:final record):
          await _step(CaptureStep.imported);
          return CaptureImportCreated(
            canRecognize?.call() == false
                ? record
                : await _recognize(repository, record, picked.bytes),
          );
      }
    } on Object catch (error) {
      if (_isUnavailable(error)) return const CaptureImportUnavailable();
      rethrow;
    }
  }

  /// A manual candidate without an image (always available while the
  /// dataset is open).
  Future<CaptureUpdateOutcome> createManual() => _guard(
    (repository) async => CaptureUpdated(
      await repository.createManual(
        itemId: CaptureItemId(_ids.newId()),
        nowUtc: _clock.nowUtc(),
      ),
    ),
  );

  /// Recognizes the stored image again, or re-parses stored text with the
  /// current templates. Fields the user edited are kept.
  Future<CaptureUpdateOutcome> readAgain(CaptureItemId id) =>
      _guard((repository) async {
        final record = await repository.load(id);
        if (record == null) return const CaptureUnavailable();
        if (record.item.state != CaptureState.awaitingReview) {
          return const CaptureUpdateRejected(CaptureError.invalidTransition);
        }
        final text = record.item.ocrText;
        if (text != null) {
          final next = _extracted(
            record.item,
            OcrText.fromText(text),
            record.item.ocrEngineId!,
            record.item.ocrEngineVersion!,
          );
          return _saveWithFlags(repository, record, next);
        }
        final attachment = record.item.attachmentId;
        final bytes = attachment == null
            ? null
            : await repository.attachmentBytes(attachment);
        if (bytes == null) {
          return const CaptureUpdateRejected(CaptureError.invalidTransition);
        }
        return CaptureUpdated(await _recognize(repository, record, bytes));
      });

  // ---------------------------------------------------------------------
  // Review

  /// Reads one local attachment on demand for the review screen.
  Future<Uint8List?> slipImage(CaptureItemId id) async {
    final repository = _repository;
    if (repository == null) return null;
    try {
      final record = await repository.load(id);
      final attachment = record?.item.attachmentId;
      return attachment == null
          ? null
          : await repository.attachmentBytes(attachment);
    } on Object catch (error) {
      if (_isUnavailable(error)) return null;
      rethrow;
    }
  }

  Future<List<CaptureRecord>> inbox() async {
    final repository = _repository;
    if (repository == null) return const [];
    try {
      return await repository.listItems();
    } on Object catch (error) {
      if (_isUnavailable(error)) return const [];
      rethrow;
    }
  }

  Future<CaptureRecord?> pendingDiscovery(CaptureItemId id) async {
    final record = await _repository?.load(id);
    return record?.item.source == CaptureSource.discovery &&
            record?.item.state == CaptureState.awaitingReview
        ? record
        : null;
  }

  /// Sets [field] from user input; the flags are recomputed.
  Future<CaptureUpdateOutcome> editField(
    CaptureItemId id,
    SlipField field,
    String value,
  ) => _transition(id, (item) => item.editField(field, value));

  /// Records the user's decision on flag [index] of item [id].
  Future<CaptureUpdateOutcome> resolveDuplicate(
    CaptureItemId id,
    int index,
    DuplicateResolution decision,
  ) => _guard((repository) async {
    final record = await repository.load(id);
    if (record == null) return const CaptureUnavailable();
    if (index < 0 || index >= record.flags.length) {
      return const CaptureUpdateRejected(CaptureError.invalidTransition);
    }
    switch (record.flags[index].resolve(decision)) {
      case CaptureRejected(:final error):
        return CaptureUpdateRejected(error);
      case CaptureOk(value: final resolved):
        final flags = [...record.flags]..[index] = resolved;
        return CaptureUpdated(
          await repository.save(
            record,
            record.item,
            flags: flags,
            nowUtc: _clock.nowUtc(),
          ),
        );
    }
  });

  /// Dismisses a candidate; its fingerprint is kept.
  Future<CaptureUpdateOutcome> dismiss(CaptureItemId id) =>
      _transition(id, (item) => item.dismiss(), recomputeFlags: false);

  /// Deletes a candidate per the domain rules.
  Future<CaptureDeleteResult> delete(CaptureItemId id) async {
    final repository = _repository;
    if (repository == null) return const CaptureDeleteNotFound();
    try {
      return await repository.delete(id);
    } on Object catch (error) {
      if (_isUnavailable(error)) return const CaptureDeleteNotFound();
      rethrow;
    }
  }

  // ---------------------------------------------------------------------
  // Confirm and recovery

  /// Validates [choices], persists `confirming` and submits. See the
  /// library documentation.
  Future<CaptureConfirmOutcome> confirm(
    CaptureItemId id,
    ConfirmationChoices choices, {
    LedgerRevision? automaticAtRevision,
    bool Function()? canPost,
  }) async {
    final repository = _repository;
    if (repository == null) return const CaptureUnavailable();
    try {
      var record = await repository.load(id);
      if (record == null) return const CaptureUnavailable();
      if (record.item.state == CaptureState.confirming) {
        if (automaticAtRevision != null) return const CapturePending();
        return await _submitAndSettle(repository, record);
      }
      final ConfirmedCapture confirmed;
      switch (validateConfirmation(record.item, choices, _currencies)) {
        case ConfirmationRejected(:final issues):
          return CaptureNotReady(issues);
        case ConfirmationReady(confirmed: final ready):
          confirmed = ready;
      }
      final flags = await _flags(repository, record.item, record.flags);
      if (!_sameFlags(flags, record.flags)) {
        record = await repository.save(
          record,
          record.item,
          flags: flags,
          nowUtc: _clock.nowUtc(),
        );
      }
      if (needsDuplicateDecision(record.flags)) {
        return CaptureDuplicateDecisionRequired(record);
      }
      if (canPost?.call() == false) return const CapturePending();
      final command = LedgerCommand(
        id: CommandId(_ids.newId()),
        expectedRevision:
            automaticAtRevision ?? await _ledger.currentRevision(),
        payload: _payload(confirmed, automatic: automaticAtRevision != null),
      );
      final next = record.item.beginConfirming(
        confirmed,
        commandId: command.id,
        commandSnapshot: encodePendingCommand(command),
      );
      switch (next) {
        case CaptureRejected():
          return const CaptureUnavailable();
        case CaptureOk(value: final confirming):
          final saved = await repository.save(
            record,
            confirming,
            nowUtc: _clock.nowUtc(),
          );
          await _step(CaptureStep.confirmingPersisted);
          return await _submitAndSettle(repository, saved, canSubmit: canPost);
      }
    } on Object catch (error) {
      if (_isUnavailable(error)) return const CaptureUnavailable();
      rethrow;
    }
  }

  /// Resubmits every `confirming` item's stored command unchanged and
  /// settles it. Run after the dataset opens, before showing the inbox.
  Future<CaptureRecoverySummary> recoverOnLaunch({
    bool Function()? canSubmit,
  }) async {
    final repository = _repository;
    if (repository == null) {
      return const CaptureRecoverySummary(unavailable: true);
    }
    var posted = 0;
    var returned = 0;
    var pending = 0;
    try {
      final confirming = (await repository.listItems()).where(
        (r) => r.item.state == CaptureState.confirming,
      );
      for (final record in confirming) {
        switch (await _submitAndSettle(
          repository,
          record,
          canSubmit: canSubmit,
        )) {
          case CapturePosted():
            posted++;
          case CaptureReturnedToReview():
            returned++;
          case _:
            pending++;
        }
      }
    } on Object catch (error) {
      if (!_isUnavailable(error)) rethrow;
      return CaptureRecoverySummary(
        posted: posted,
        returnedToReview: returned,
        pending: pending,
        unavailable: true,
      );
    }
    return CaptureRecoverySummary(
      posted: posted,
      returnedToReview: returned,
      pending: pending,
    );
  }

  // ---------------------------------------------------------------------
  // Helpers

  Future<CaptureConfirmOutcome> _submitAndSettle(
    CaptureRepository repository,
    CaptureRecord record, {
    bool Function()? canSubmit,
  }) async {
    if (canSubmit?.call() == false) return const CapturePending();
    final id = record.item.pendingCommandId!;
    final command = decodePendingCommand(id, record.item.pendingCommand!);
    final CommandResult result;
    if (command == null) {
      // Not a snapshot this build wrote: settle only from a receipt.
      final receipt = await _receipt(id);
      if (receipt == null) return const CapturePending();
      result = AlreadyCommitted(receipt);
    } else {
      result = await _ledger.submit(command);
    }
    switch (result) {
      case Committed(:final receipt) || AlreadyCommitted(:final receipt):
        await _step(CaptureStep.ledgerCommitted);
        final operation = receipt.operationIds.first;
        final posted = record.item.settlePosted(operation);
        if (posted is! CaptureOk<CaptureItem>) return const CapturePending();
        final saved = await repository.settlePosted(
          record,
          posted.value,
          nowUtc: _clock.nowUtc(),
        );
        await _step(CaptureStep.settled);
        return CapturePosted(operation, saved);
      case ValidationFailed():
        return _returnToReview(
          repository,
          record,
          CaptureReturnReason.validationFailed,
          result,
        );
      case NeedsReview():
        return _returnToReview(
          repository,
          record,
          CaptureReturnReason.needsReview,
          result,
        );
      case Conflict():
        return _returnToReview(
          repository,
          record,
          CaptureReturnReason.conflict,
          result,
        );
      case StorageUnavailable():
        return const CapturePending();
    }
  }

  Future<CaptureConfirmOutcome> _returnToReview(
    CaptureRepository repository,
    CaptureRecord record,
    CaptureReturnReason reason,
    CommandResult result,
  ) async {
    final back = record.item.returnToReview();
    if (back is! CaptureOk<CaptureItem>) return const CapturePending();
    await repository.save(record, back.value, nowUtc: _clock.nowUtc());
    return CaptureReturnedToReview(reason, result);
  }

  Future<CommandReceipt?> _receipt(CommandId id) async {
    return _store.session?.repository.receiptFor(id);
  }

  /// The 002 command for [c]: a date-only effective date with the slip's
  /// original date text and the reading the user confirmed.
  CommandPayload _payload(ConfirmedCapture c, {required bool automatic}) {
    final date = EffectiveDate.dateOnly(
      date: c.date.date,
      timeZoneId: _clock.timeZoneId,
      source: automatic
          ? DateEvidenceSource.template
          : DateEvidenceSource.userEntered,
      interpretation: c.date.interpretation,
    );
    return switch (c.direction) {
      CaptureDirection.income || CaptureDirection.spending => EntryPayload(
        type: c.direction == CaptureDirection.income
            ? RoutineEntryType.income
            : RoutineEntryType.expense,
        accountId: c.accountId!,
        amount: c.amount,
        effectiveDate: date,
        source: EntrySource.slip,
        categoryId: c.categoryId,
        note: c.note,
      ),
      CaptureDirection.ownTransfer => TransferPayload(
        source: TrackedEndpoint(c.fromAccountId!),
        destination: TrackedEndpoint(c.toAccountId!),
        sourceAmount: c.amount,
        effectiveDate: date,
        note: c.note,
        entrySource: EntrySource.slip,
      ),
    };
  }

  /// Runs recognition (outside any transaction) and stores its fields and
  /// the probable-duplicate flags.
  Future<CaptureRecord> _recognize(
    CaptureRepository repository,
    CaptureRecord record,
    Uint8List bytes,
  ) async {
    OcrResult result;
    try {
      result = await _ocr.recognize(bytes);
    } on Object {
      result = const OcrNotRecognized(OcrFailure.failed);
    }
    final next = switch (result) {
      OcrRecognized(:final text, :final engineId, :final engineVersion) =>
        _extracted(record.item, text, engineId, engineVersion),
      OcrNotRecognized(:final outcome) => record.item.applyRecognition(
        ocrStatus: outcome.status,
        fields: const {},
      ),
    };
    final item = switch (next) {
      CaptureOk(:final value) => value,
      CaptureRejected() => record.item,
    };
    return repository.save(
      record,
      item,
      flags: await _flags(repository, item, record.flags),
      nowUtc: _clock.nowUtc(),
    );
  }

  CaptureOutcome<CaptureItem> _extracted(
    CaptureItem item,
    OcrText text,
    String engineId,
    String engineVersion,
  ) {
    final extraction = _templates.extract(text);
    return item.applyRecognition(
      ocrStatus: OcrStatus.recognized,
      fields: extraction.fields,
      engineId: engineId,
      engineVersion: engineVersion,
      ocrText: text.text,
      templateId: extraction.templateId,
      templateVersion: extraction.templateVersion,
    );
  }

  /// Current flags for [item], keeping earlier decisions on the same link.
  Future<List<DuplicateFlag>> _flags(
    CaptureRepository repository,
    CaptureItem item,
    List<DuplicateFlag> previous,
  ) async => [
    for (final flag in await repository.probableDuplicatesOf(item, _currencies))
      switch (previous
          .where(
            (p) => p.sameLink(flag) && p.resolution != DuplicateResolution.open,
          )
          .firstOrNull) {
        final decided? => switch (flag.resolve(decided.resolution)) {
          CaptureOk(:final value) => value,
          CaptureRejected() => flag,
        },
        null => flag,
      },
  ];

  static bool _sameFlags(List<DuplicateFlag> a, List<DuplicateFlag> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!a[i].sameLink(b[i]) || a[i].resolution != b[i].resolution) {
        return false;
      }
    }
    return true;
  }

  Future<CaptureUpdateOutcome> _transition(
    CaptureItemId id,
    CaptureOutcome<CaptureItem> Function(CaptureItem item) change, {
    bool recomputeFlags = true,
  }) => _guard((repository) async {
    final record = await repository.load(id);
    if (record == null) return const CaptureUnavailable();
    final next = change(record.item);
    if (!recomputeFlags) {
      return switch (next) {
        CaptureRejected(:final error) => CaptureUpdateRejected(error),
        CaptureOk(:final value) => CaptureUpdated(
          await repository.save(record, value, nowUtc: _clock.nowUtc()),
        ),
      };
    }
    return _saveWithFlags(repository, record, next);
  });

  Future<CaptureUpdateOutcome> _saveWithFlags(
    CaptureRepository repository,
    CaptureRecord record,
    CaptureOutcome<CaptureItem> next,
  ) async => switch (next) {
    CaptureRejected(:final error) => CaptureUpdateRejected(error),
    CaptureOk(:final value) => CaptureUpdated(
      await repository.save(
        record,
        value,
        flags: await _flags(repository, value, record.flags),
        nowUtc: _clock.nowUtc(),
      ),
    ),
  };

  Future<CaptureUpdateOutcome> _guard(
    Future<CaptureUpdateOutcome> Function(CaptureRepository repository) body,
  ) async {
    final repository = _repository;
    if (repository == null) return const CaptureUnavailable();
    try {
      return await body(repository);
    } on Object catch (error) {
      if (_isUnavailable(error)) return const CaptureUnavailable();
      rethrow;
    }
  }

  /// A closed or failed store, or a stale or refused inbox write: report
  /// unavailable. Anything else (an injected test crash) propagates.
  static bool _isUnavailable(Object error) =>
      error is LedgerStorageFailure ||
      error is LedgerStoreClosed ||
      error is CaptureWriteRejected;

  Future<void> _step(CaptureStep step) async => _onStep?.call(step);
}
