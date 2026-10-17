/// The capture inbox on the encrypted database (005 T008; data-model
/// "Capture item state and invariants").
///
/// Every access runs on the 002 DB owner's serial queue in one Drift
/// transaction (`LedgerRepository.exclusiveLocal`), so inbox writes never
/// interleave with ledger or planning writes. Capture rows are local state:
/// they never change the ledger revision or a balance.
///
/// - **Import** checks size, emptiness and the media-type allowlist before
///   any write, then in one transaction: an exact fingerprint match returns
///   the existing item and writes nothing; otherwise the attachment (reused
///   when an audit link kept the same bytes) and a `notRun` item with every
///   field `notRead` are inserted together.
/// - **Updates** are optimistic: each names the row version it read and
///   advances it by one (schema trigger); a stale version writes nothing.
/// - **Settling a post** writes the `posted` item and its `capture_links`
///   row in one transaction, after the ledger receipt exists.
/// - **Deletion** follows the domain rules (no `confirming` item; a posted
///   item only once its operation is voided) and removes the item, its
///   fields, the flags naming it in either direction, its fingerprint and
///   its attachment unless a link still references it.
///
/// Errors and results carry codes only: SQL errors are replaced by
/// [CaptureWriteRejected], whose text names no SQL, value or OCR text.
/// Nothing is logged. No Flutter import.
library;

import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/data/draft_repository.dart'
    show decodePayload, encodePayload;
import '../../ledger/data/ledger_database.dart';
import '../../ledger/data/ledger_mapping.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../application/ports.dart' show ImageMediaType, maxImageBytes;
import '../domain/capture_item.dart';
import '../domain/duplicates.dart';
import '../domain/slip_fields.dart';

/// Why bytes were refused before any write.
enum CaptureImportRefusal { empty, tooLarge, unsupportedMediaType }

sealed class CaptureImportResult {
  const CaptureImportResult();
}

/// A new item and its attachment were stored.
final class CaptureImported extends CaptureImportResult {
  const CaptureImported(this.record);

  final CaptureRecord record;

  @override
  String toString() => 'CaptureImported';
}

/// The same bytes belong to [existingId]; nothing was written.
final class CaptureImportDuplicate extends CaptureImportResult {
  const CaptureImportDuplicate(this.existingId);

  final CaptureItemId existingId;

  @override
  String toString() => 'CaptureImportDuplicate';
}

final class CaptureImportRefused extends CaptureImportResult {
  const CaptureImportRefused(this.reason);

  final CaptureImportRefusal reason;

  @override
  String toString() => 'CaptureImportRefused(${reason.name})';
}

/// A stored item with its row version and probable-duplicate flags.
final class CaptureRecord {
  CaptureRecord({
    required this.item,
    required this.rowVersion,
    required List<DuplicateFlag> flags,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  }) : flags = List.unmodifiable(flags);

  final CaptureItem item;

  /// The version an update must name (optimistic concurrency).
  final int rowVersion;
  final List<DuplicateFlag> flags;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  @override
  String toString() => 'CaptureRecord(${item.state.name}, v$rowVersion)';
}

/// Why a capture write was refused.
enum CaptureWriteFailure {
  /// The item does not exist (deleted meanwhile).
  notFound,

  /// The item changed since it was read.
  stale,

  /// The schema refused the write (a constraint or trigger).
  refused,
}

/// A refused capture write. Nothing was written.
final class CaptureWriteRejected implements Exception {
  const CaptureWriteRejected(this.reason);

  final CaptureWriteFailure reason;

  @override
  String toString() => 'CaptureWriteRejected(${reason.name})';
}

sealed class CaptureDeleteResult {
  const CaptureDeleteResult();
}

final class CaptureDeleted extends CaptureDeleteResult {
  const CaptureDeleted();

  @override
  String toString() => 'CaptureDeleted';
}

/// Refused by the domain rules; nothing was deleted.
final class CaptureDeleteRefused extends CaptureDeleteResult {
  const CaptureDeleteRefused(this.error);

  final CaptureError error;

  @override
  String toString() => 'CaptureDeleteRefused(${error.name})';
}

final class CaptureDeleteNotFound extends CaptureDeleteResult {
  const CaptureDeleteNotFound();

  @override
  String toString() => 'CaptureDeleteNotFound';
}

/// Storage boundaries where tests inject a failure.
enum CaptureFaultPoint {
  /// Import: the attachment row is written, the item is not.
  afterAttachment,
}

/// Test hook; production passes none. Throwing models a failure.
typedef CaptureFaultInjector = FutureOr<void> Function(CaptureFaultPoint point);

/// The pending command snapshot format (`capture_items.pending_command`).
const int _pendingFormat = 1;

/// Serializes [command] for `confirming`: the expected revision and the
/// 002 payload codec, which keeps the canonical digest, so a resubmission
/// is recognized by its receipt.
String encodePendingCommand(LedgerCommand command) => jsonEncode({
  'format': _pendingFormat,
  'expectedRevision': command.expectedRevision.value,
  'payload': encodePayload(command.payload),
});

/// The command stored by [encodePendingCommand] under [id], or null when
/// the text is not a snapshot this build wrote.
LedgerCommand? decodePendingCommand(CommandId id, String text) {
  try {
    final json = jsonDecode(text);
    if (json is! Map<String, Object?> || json['format'] != _pendingFormat) {
      return null;
    }
    final revision = json['expectedRevision'];
    final payload = json['payload'];
    if (revision is! int || revision < 0 || payload is! Map<String, Object?>) {
      return null;
    }
    return LedgerCommand(
      id: id,
      expectedRevision: LedgerRevision(revision),
      payload: decodePayload(payload),
    );
  } on Object {
    return null;
  }
}

class CaptureRepository {
  CaptureRepository(this._ledger, {CaptureFaultInjector? faultInjector})
    : _faults = faultInjector;

  final LedgerRepository _ledger;
  final CaptureFaultInjector? _faults;

  // ---------------------------------------------------------------------
  // Writes

  /// Stores imported image [bytes] as a new item, or reports the existing
  /// item with the same fingerprint. See the library documentation.
  Future<CaptureImportResult> importImage({
    required CaptureItemId itemId,
    required AttachmentId attachmentId,
    required Uint8List bytes,
    required String mediaType,
    required CaptureSource source,
    required DateTime nowUtc,
  }) async {
    if (bytes.isEmpty) {
      return const CaptureImportRefused(CaptureImportRefusal.empty);
    }
    if (bytes.length > maxImageBytes) {
      return const CaptureImportRefused(CaptureImportRefusal.tooLarge);
    }
    if (ImageMediaType.fromMimeType(mediaType) == null) {
      return const CaptureImportRefused(
        CaptureImportRefusal.unsupportedMediaType,
      );
    }
    final fingerprint = captureFingerprint(bytes);
    final now = encodeInstant(nowUtc);
    return _sanitized(
      () => _ledger.exclusiveLocal((db) async {
        final existing = await (db.select(
          db.captureItems,
        )..where((c) => c.fingerprint.equals(fingerprint))).getSingleOrNull();
        if (existing != null) {
          return CaptureImportDuplicate(CaptureItemId(existing.id));
        }
        // An audit link may have kept the same bytes after an item was
        // deleted; reuse that attachment.
        final kept = await (db.select(
          db.attachments,
        )..where((a) => a.sha256.equals(fingerprint))).getSingleOrNull();
        final attachment = kept?.id ?? attachmentId.value;
        if (kept == null) {
          await db
              .into(db.attachments)
              .insert(
                AttachmentsCompanion.insert(
                  id: attachment,
                  mediaType: mediaType,
                  byteLength: bytes.length,
                  sha256: fingerprint,
                  bytes: bytes,
                  createdAtUtc: now,
                ),
              );
        }
        await _faults?.call(CaptureFaultPoint.afterAttachment);
        final item = CaptureItem.create(
          id: itemId,
          source: source,
          attachmentId: AttachmentId(attachment),
          fingerprint: fingerprint,
        );
        return CaptureImported(await _insert(db, item, now));
      }),
    );
  }

  /// A manual candidate without an image.
  Future<CaptureRecord> createManual({
    required CaptureItemId itemId,
    required DateTime nowUtc,
  }) => _sanitized(
    () => _ledger.exclusiveLocal(
      (db) => _insert(
        db,
        CaptureItem.create(id: itemId, source: CaptureSource.manual),
        encodeInstant(nowUtc),
      ),
    ),
  );

  /// Writes [next] over [record] (same item) if it is still at
  /// `record.rowVersion`, replacing every field and, when given, every
  /// flag. Throws [CaptureWriteRejected] otherwise.
  Future<CaptureRecord> save(
    CaptureRecord record,
    CaptureItem next, {
    List<DuplicateFlag>? flags,
    required DateTime nowUtc,
  }) => _sanitized(
    () => _ledger.exclusiveLocal(
      (db) => _update(db, record, next, flags, encodeInstant(nowUtc)),
    ),
  );

  /// Writes the `posted` [posted] item and its `capture_links` row in one
  /// transaction. The ledger operation must already be committed.
  Future<CaptureRecord> settlePosted(
    CaptureRecord record,
    CaptureItem posted, {
    required DateTime nowUtc,
  }) {
    final operation = posted.postedOperationId;
    if (posted.state != CaptureState.posted || operation == null) {
      throw ArgumentError.value(posted.state.name, 'posted');
    }
    final now = encodeInstant(nowUtc);
    return _sanitized(
      () => _ledger.exclusiveLocal((db) async {
        final saved = await _update(db, record, posted, null, now);
        await db
            .into(db.captureLinks)
            .insert(
              CaptureLinksCompanion.insert(
                captureItemId: posted.id.value,
                operationId: operation.value,
                attachmentId: Value(posted.attachmentId?.value),
                linkedAtUtc: now,
              ),
            );
        return saved;
      }),
    );
  }

  /// Deletes item [id] per the domain rules. See the library documentation.
  Future<CaptureDeleteResult> delete(CaptureItemId id) => _sanitized(
    () => _ledger.exclusiveLocal((db) async {
      final record = await _load(db, id.value);
      if (record == null) return const CaptureDeleteNotFound();
      final operation = record.item.postedOperationId;
      final voided = operation != null && await _isVoided(db, operation);
      switch (record.item.delete(postedOperationVoided: voided)) {
        case CaptureRejected(:final error):
          return CaptureDeleteRefused(error);
        case CaptureOk(value: final deletion):
          await (db.delete(db.captureDuplicateFlags)..where(
                (f) =>
                    f.itemId.equals(id.value) | f.otherItemId.equals(id.value),
              ))
              .go();
          await (db.delete(
            db.captureFields,
          )..where((f) => f.itemId.equals(id.value))).go();
          await (db.delete(
            db.captureItems,
          )..where((c) => c.id.equals(id.value))).go();
          final attachment = deletion.attachmentId;
          if (attachment != null && !await _isLinked(db, attachment.value)) {
            await (db.delete(
              db.attachments,
            )..where((a) => a.id.equals(attachment.value))).go();
          }
          return const CaptureDeleted();
      }
    }),
  );

  // ---------------------------------------------------------------------
  // Reads

  Future<CaptureRecord?> load(CaptureItemId id) =>
      _ledger.exclusiveLocal((db) => _load(db, id.value));

  /// Every stored (non-deleted) item, oldest first.
  Future<List<CaptureRecord>> listItems() => _ledger.exclusiveLocal(_loadAll);

  Future<Uint8List?> attachmentBytes(AttachmentId id) =>
      _ledger.exclusiveLocal((db) async {
        final row = await (db.select(
          db.attachments,
        )..where((a) => a.id.equals(id.value))).getSingleOrNull();
        return row?.bytes;
      });

  /// The comparable facts of every active confirmed income, expense and
  /// transfer, with the reference of the slip that posted it, if any.
  Future<List<PostedOperationFacts>> activeOperationFacts() =>
      _ledger.exclusiveLocal(_activeFacts);

  /// Open probable-duplicate flags for [item] against the other stored
  /// items and the active operations, read in one transaction. Evidence
  /// only: nothing is written.
  Future<List<DuplicateFlag>> probableDuplicatesOf(
    CaptureItem item,
    CurrencyRegistry registry,
  ) => _ledger.exclusiveLocal(
    (db) async => probableDuplicates(
      item,
      otherItems: [for (final r in await _loadAll(db)) r.item],
      activeOperations: await _activeFacts(db),
      registry: registry,
    ),
  );

  // ---------------------------------------------------------------------
  // Helpers

  Future<CaptureRecord> _insert(
    LedgerDatabase db,
    CaptureItem item,
    int now,
  ) async {
    await db
        .into(db.captureItems)
        .insert(
          CaptureItemsCompanion.insert(
            id: item.id.value,
            source: item.source.name,
            state: item.state.name,
            attachmentId: Value(item.attachmentId?.value),
            fingerprint: Value(item.fingerprint),
            ocrStatus: item.ocrStatus.name,
            createdAtUtc: now,
            updatedAtUtc: now,
            rowVersion: 1,
          ),
        );
    await _writeFields(db, item);
    return CaptureRecord(
      item: item,
      rowVersion: 1,
      flags: const [],
      createdAtUtc: decodeInstant(now),
      updatedAtUtc: decodeInstant(now),
    );
  }

  Future<CaptureRecord> _update(
    LedgerDatabase db,
    CaptureRecord record,
    CaptureItem next,
    List<DuplicateFlag>? flags,
    int now,
  ) async {
    final id = record.item.id.value;
    if (next.id != record.item.id ||
        (flags != null && flags.any((f) => f.itemId != next.id))) {
      throw ArgumentError.value(id, 'next');
    }
    final version = record.rowVersion + 1;
    final updated =
        await (db.update(db.captureItems)..where(
              (c) => c.id.equals(id) & c.rowVersion.equals(record.rowVersion),
            ))
            .write(
              CaptureItemsCompanion(
                state: Value(next.state.name),
                ocrStatus: Value(next.ocrStatus.name),
                ocrEngineId: Value(next.ocrEngineId),
                ocrEngineVersion: Value(next.ocrEngineVersion),
                ocrText: Value(next.ocrText),
                templateId: Value(next.templateId),
                templateVersion: Value(next.templateVersion),
                pendingCommandId: Value(next.pendingCommandId?.value),
                pendingCommand: Value(next.pendingCommand),
                postedOperationId: Value(next.postedOperationId?.value),
                updatedAtUtc: Value(now),
                rowVersion: Value(version),
              ),
            );
    if (updated != 1) {
      final exists = await (db.select(
        db.captureItems,
      )..where((c) => c.id.equals(id))).getSingleOrNull();
      throw CaptureWriteRejected(
        exists == null
            ? CaptureWriteFailure.notFound
            : CaptureWriteFailure.stale,
      );
    }
    await (db.delete(db.captureFields)..where((f) => f.itemId.equals(id))).go();
    await _writeFields(db, next);
    if (flags != null) {
      await (db.delete(
        db.captureDuplicateFlags,
      )..where((f) => f.itemId.equals(id))).go();
      for (final (position, flag) in flags.indexed) {
        await db
            .into(db.captureDuplicateFlags)
            .insert(
              CaptureDuplicateFlagsCompanion.insert(
                itemId: id,
                position: position,
                kind: flag.kind.name,
                rule: flag.rule.name,
                otherItemId: Value(flag.otherItemId?.value),
                otherOperationId: Value(flag.otherOperationId?.value),
                resolved: flag.resolution.name,
              ),
            );
      }
    }
    return CaptureRecord(
      item: next,
      rowVersion: version,
      flags: flags ?? record.flags,
      createdAtUtc: record.createdAtUtc,
      updatedAtUtc: decodeInstant(now),
    );
  }

  static Future<void> _writeFields(LedgerDatabase db, CaptureItem item) async {
    for (final MapEntry(key: field, value: v) in item.fields.entries) {
      await db
          .into(db.captureFields)
          .insert(
            CaptureFieldsCompanion.insert(
              itemId: item.id.value,
              field: field.storageName,
              state: v.state.name,
              sourceText: Value(switch (v) {
                FieldRead(:final sourceText) ||
                FieldAmbiguous(:final sourceText) ||
                FieldUserEntered(:final sourceText) ||
                FieldUserCorrected(:final sourceText) => sourceText,
                FieldNotRead() => null,
              }),
              value: Value(v.value),
              candidates: Value(switch (v) {
                FieldAmbiguous(:final candidates) => jsonEncode(candidates),
                _ => null,
              }),
              originalReadValue: Value(switch (v) {
                FieldUserCorrected(:final originalReadValue) =>
                  originalReadValue,
                _ => null,
              }),
            ),
          );
    }
  }

  Future<CaptureRecord?> _load(LedgerDatabase db, String id) async {
    final row = await (db.select(
      db.captureItems,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final fields = await (db.select(
      db.captureFields,
    )..where((f) => f.itemId.equals(id))).get();
    final flags =
        await (db.select(db.captureDuplicateFlags)
              ..where((f) => f.itemId.equals(id))
              ..orderBy([(f) => OrderingTerm.asc(f.position)]))
            .get();
    return _decode(row, fields, flags);
  }

  Future<List<CaptureRecord>> _loadAll(LedgerDatabase db) async {
    final rows =
        await (db.select(db.captureItems)..orderBy([
              (c) => OrderingTerm.asc(c.createdAtUtc),
              (c) => OrderingTerm.asc(c.id),
            ]))
            .get();
    final fields = <String, List<CaptureFieldRow>>{};
    for (final f in await db.select(db.captureFields).get()) {
      (fields[f.itemId] ??= []).add(f);
    }
    final flags = <String, List<CaptureDuplicateFlagRow>>{};
    for (final f in await (db.select(
      db.captureDuplicateFlags,
    )..orderBy([(f) => OrderingTerm.asc(f.position)])).get()) {
      (flags[f.itemId] ??= []).add(f);
    }
    return [
      for (final row in rows)
        _decode(row, fields[row.id] ?? const [], flags[row.id] ?? const []),
    ];
  }

  static CaptureRecord _decode(
    CaptureItemRow row,
    List<CaptureFieldRow> fieldRows,
    List<CaptureDuplicateFlagRow> flagRows,
  ) {
    final fields = <SlipField, SlipFieldValue>{};
    for (final f in fieldRows) {
      final field = SlipField.fromStorageName(f.field);
      final candidates = f.candidates == null
          ? null
          : _stringList(jsonDecode(f.candidates!));
      final value = field == null
          ? null
          : SlipFieldValue.restore(
              state: decodeEnum(FieldState.values, f.state),
              value: f.value,
              candidates: candidates,
              originalReadValue: f.originalReadValue,
              sourceText: f.sourceText,
            );
      if (field == null || value == null || fields.containsKey(field)) {
        throw const LedgerDataCorrupt('capture');
      }
      fields[field] = value;
    }
    final itemId = CaptureItemId(row.id);
    final item = CaptureItem.restore(
      id: itemId,
      source: decodeEnum(CaptureSource.values, row.source),
      state: decodeEnum(CaptureState.values, row.state),
      ocrStatus: decodeEnum(OcrStatus.values, row.ocrStatus),
      fields: fields,
      attachmentId: row.attachmentId == null
          ? null
          : AttachmentId(row.attachmentId!),
      fingerprint: row.fingerprint,
      ocrEngineId: row.ocrEngineId,
      ocrEngineVersion: row.ocrEngineVersion,
      ocrText: row.ocrText,
      templateId: row.templateId,
      templateVersion: row.templateVersion,
      pendingCommandId: row.pendingCommandId == null
          ? null
          : CommandId(row.pendingCommandId!),
      pendingCommand: row.pendingCommand,
      postedOperationId: row.postedOperationId == null
          ? null
          : OperationId(row.postedOperationId!),
    );
    if (item == null) throw const LedgerDataCorrupt('capture');
    return CaptureRecord(
      item: item,
      rowVersion: row.rowVersion,
      flags: [
        for (final f in flagRows)
          DuplicateFlag.restore(
                itemId: itemId,
                kind: decodeEnum(DuplicateKind.values, f.kind),
                rule: decodeEnum(DuplicateRule.values, f.rule),
                resolution: decodeEnum(DuplicateResolution.values, f.resolved),
                otherItemId: f.otherItemId == null
                    ? null
                    : CaptureItemId(f.otherItemId!),
                otherOperationId: f.otherOperationId == null
                    ? null
                    : OperationId(f.otherOperationId!),
              ) ??
              (throw const LedgerDataCorrupt('capture')),
      ],
      createdAtUtc: decodeInstant(row.createdAtUtc),
      updatedAtUtc: decodeInstant(row.updatedAtUtc),
    );
  }

  static List<String> _stringList(Object? json) => json is List
      ? [
          for (final v in json)
            v is String ? v : throw const LedgerDataCorrupt('capture'),
        ]
      : throw const LedgerDataCorrupt('capture');

  static Future<bool> _isVoided(LedgerDatabase db, OperationId id) async {
    final row = await db
        .customSelect(
          'SELECT r.state AS state FROM operations o JOIN operation_revisions '
          'r ON r.operation_id = o.id AND r.revision = o.current_revision '
          'WHERE o.id = ?',
          variables: [Variable<String>(id.value)],
        )
        .getSingleOrNull();
    return row?.read<String>('state') == RecordState.voided.name;
  }

  static Future<bool> _isLinked(LedgerDatabase db, String attachment) async {
    final row = await db
        .customSelect(
          'SELECT EXISTS (SELECT 1 FROM capture_items WHERE attachment_id = ?1) '
          'OR EXISTS (SELECT 1 FROM capture_links WHERE attachment_id = ?1) '
          'OR EXISTS (SELECT 1 FROM operation_attachments WHERE '
          'attachment_id = ?1) OR EXISTS (SELECT 1 FROM payment_attachments '
          'WHERE attachment_id = ?1) AS linked',
          variables: [Variable<String>(attachment)],
        )
        .getSingle();
    return row.read<bool>('linked');
  }

  static Future<List<PostedOperationFacts>> _activeFacts(
    LedgerDatabase db,
  ) async {
    // The principal amount: the single income/expense movement, or a
    // transfer's source amount. Fees are separate movements and ignored.
    final rows = await db
        .customSelect(
          'SELECT o.id AS id, r.effective_date AS date, '
          'COALESCE(t.source_amount_minor, abs(m.amount_minor)) AS minor, '
          'COALESCE(t.source_amount_currency, m.amount_currency) AS currency, '
          '(SELECT f.value FROM capture_links l JOIN capture_fields f ON '
          "f.item_id = l.capture_item_id AND f.field = 'reference' WHERE "
          'l.operation_id = o.id) AS reference '
          'FROM operations o JOIN operation_revisions r ON r.operation_id = '
          'o.id AND r.revision = o.current_revision '
          'LEFT JOIN movements m ON m.operation_id = r.operation_id AND '
          "m.revision = r.revision AND m.role IN ('income', 'expense') "
          "AND r.type IN ('income', 'expense') "
          'LEFT JOIN transfer_details t ON t.operation_id = r.operation_id '
          "AND t.revision = r.revision AND r.type = 'transfer' "
          "WHERE r.state = 'confirmed' AND r.type IN ('income', 'expense', "
          "'transfer') ORDER BY o.id",
        )
        .get();
    return [
      for (final row in rows)
        if (row.readNullable<int>('minor') case final minor?)
          PostedOperationFacts(
            id: OperationId(row.read<String>('id')),
            amount: Money(
              decodeCurrency(row.read<String>('currency')),
              minorUnits: minor,
            ),
            effectiveDate:
                CalendarDate.tryParseIso(row.read<String>('date')) ??
                (throw const LedgerDataCorrupt('capture')),
            reference: row.readNullable<String>('reference'),
          ),
    ];
  }

  /// Replaces SQL errors, whose text may quote statements or values, by a
  /// code-only [CaptureWriteRejected]. Storage failures, a closed store and
  /// injected test faults pass through unchanged.
  static Future<T> _sanitized<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Object catch (error) {
      if (_isSqlError(error)) {
        throw const CaptureWriteRejected(CaptureWriteFailure.refused);
      }
      rethrow;
    }
  }

  static bool _isSqlError(Object error) {
    var e = error;
    for (var i = 0; i < 4; i++) {
      if (e is DriftRemoteException) {
        e = e.remoteCause;
      } else if (e is DriftWrappedException && e.cause != null) {
        e = e.cause!;
      } else if (e is CouldNotRollBackException) {
        e = e.cause;
      } else {
        break;
      }
    }
    return e is SqliteException || e is InvalidDataException;
  }
}
