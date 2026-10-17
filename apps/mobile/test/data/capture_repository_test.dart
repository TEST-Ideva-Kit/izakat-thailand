// 005 T008: the capture repository on real SQLite3MultipleCiphers files
// (schema v3), on the 002 DB owner's serial queue. Synthetic data only; the
// marker strings below must never appear in the database file bytes, an
// error or a result.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/data/capture_repository.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/duplicates.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';

import '../fixtures/ledger_cases.dart';
import '../support/ledger_harness.dart';
import '../support/service_harness.dart';

const String _ocrMarker = 'SYNTHETIC-T008-OCR-5c1e';
const String _referenceMarker = 'SYNTHETIC-T008-REF-93ad';

Uint8List _image(int seed, [int length = 64]) => Uint8List.fromList(
  List<int>.generate(length, (i) => (i * 7 + seed) & 0xff),
);

/// Settled slip fields for the duplicate rules.
Map<SlipField, SlipFieldValue> _fields({
  String amount = '1250.00',
  String date = '2026-03-06',
  String? reference,
}) => {
  SlipField.amount: FieldUserEntered(amount),
  SlipField.currency: const FieldUserEntered('THB'),
  SlipField.date: FieldUserEntered(date),
  if (reference != null) SlipField.reference: FieldUserEntered(reference),
};

CaptureItem _edited(CaptureItem item, Map<SlipField, SlipFieldValue> fields) {
  var next = item;
  for (final MapEntry(:key, :value) in fields.entries) {
    next = (next.editField(key, value.value!) as CaptureOk<CaptureItem>).value;
  }
  return next;
}

void main() {
  late TempDataset ds;
  late TestStore store;
  late LedgerService ledger;
  late CaptureRepository repo;
  var nextId = 0;
  CaptureItemId itemId() => CaptureItemId('item${nextId++}');
  AttachmentId attachmentId() => AttachmentId('att${nextId++}');
  final now = fixedClock();

  Future<CaptureImportResult> import(
    Uint8List bytes, {
    String mediaType = 'image/jpeg',
    CaptureItemId? id,
  }) => repo.importImage(
    itemId: id ?? itemId(),
    attachmentId: attachmentId(),
    bytes: bytes,
    mediaType: mediaType,
    source: CaptureSource.imagePick,
    nowUtc: now,
  );

  Future<CaptureRecord> imported(Uint8List bytes) async =>
      (await import(bytes) as CaptureImported).record;

  Future<Map<String, int>> counts() async {
    final db = store.ledger.db;
    return {
      for (final table in [
        'attachments',
        'capture_items',
        'capture_fields',
        'capture_duplicate_flags',
        'capture_links',
      ])
        table:
            (await db
                    .customSelect('SELECT count(*) AS c FROM $table')
                    .getSingle())
                .read<int>('c'),
    };
  }

  Future<OperationId> post(EntryPayload payload, String id) async {
    final result = await ledger.submit(
      LedgerCommand(
        id: CommandId(id),
        expectedRevision: await ledger.currentRevision(),
        payload: payload,
      ),
    );
    expect(result, isA<Committed>(), reason: describeResult(result));
    return (result as Committed).receipt.operationIds.single;
  }

  setUp(() async {
    ds = await TempDataset.create('izakat_t008_');
    store = TestStore(ds);
    await store.open();
    ledger = LedgerService(
      store: store,
      clock: FixedClock(),
      ids: CounterIds(),
    );
    repo = CaptureRepository(store.session!.repository);
    for (final (id, type) in [('cash', 'cash'), ('bank', 'bank')]) {
      final r = await ledger.submit(
        LedgerCommand(
          id: CommandId('acc_$id'),
          expectedRevision: await ledger.currentRevision(),
          payload: CreateAccountPayload(
            accountId: AccountId(id),
            name: 'Synthetic $id',
            typeCode: type,
            currencyCode: 'THB',
          ),
        ),
      );
      expect(r, isA<Committed>());
    }
  });

  tearDown(() async {
    await store.close();
    await ds.delete();
  });

  group('import', () {
    test('stores the attachment and a notRun item with every field notRead '
        'in one transaction', () async {
      final bytes = _image(1);
      final record = await imported(bytes);
      expect(record.item.state, CaptureState.awaitingReview);
      expect(record.item.ocrStatus, OcrStatus.notRun);
      expect(record.item.fingerprint, captureFingerprint(bytes));
      expect(record.item.fields.values, everyElement(isA<FieldNotRead>()));
      expect(record.rowVersion, 1);
      final loaded = (await repo.load(record.item.id))!;
      expect(loaded.item.fingerprint, record.item.fingerprint);
      expect(loaded.item.attachmentId, record.item.attachmentId);
      expect(await repo.attachmentBytes(record.item.attachmentId!), bytes);
      expect(await counts(), {
        'attachments': 1,
        'capture_items': 1,
        'capture_fields': SlipField.values.length,
        'capture_duplicate_flags': 0,
        'capture_links': 0,
      });
    });

    test('a failure between the attachment and the item writes '
        'nothing', () async {
      final failing = CaptureRepository(
        store.session!.repository,
        faultInjector: (point) {
          if (point == CaptureFaultPoint.afterAttachment) {
            throw StateError('simulated failure');
          }
        },
      );
      await expectLater(
        failing.importImage(
          itemId: itemId(),
          attachmentId: attachmentId(),
          bytes: _image(2),
          mediaType: 'image/png',
          source: CaptureSource.share,
          nowUtc: now,
        ),
        throwsA(isA<StateError>()),
      );
      expect((await counts()).values, everyElement(0));
      // The queue and the session stay usable.
      await imported(_image(2));
    });

    test('an exact reimport returns the existing item and writes '
        'nothing, also when that item was dismissed', () async {
      final bytes = _image(3);
      final first = await imported(bytes);
      final before = await counts();
      final again = await import(Uint8List.fromList(bytes));
      expect(again, isA<CaptureImportDuplicate>());
      expect((again as CaptureImportDuplicate).existingId, first.item.id);
      expect(await counts(), before);

      final dismissed = await repo.save(
        first,
        (first.item.dismiss() as CaptureOk<CaptureItem>).value,
        nowUtc: now,
      );
      expect(dismissed.item.state, CaptureState.dismissed);
      expect(dismissed.item.fingerprint, first.item.fingerprint);
      final third = await import(bytes);
      expect((third as CaptureImportDuplicate).existingId, first.item.id);
      expect(await counts(), before);
      // One changed byte is a new image.
      final changed = Uint8List.fromList(bytes)..[10] ^= 1;
      expect(await import(changed), isA<CaptureImported>());
    });

    test('the size cap and the media-type allowlist refuse before any '
        'write', () async {
      Future<void> refused(
        Uint8List bytes,
        String type,
        CaptureImportRefusal reason,
      ) async {
        final result = await import(bytes, mediaType: type);
        expect(result, isA<CaptureImportRefused>());
        expect((result as CaptureImportRefused).reason, reason);
      }

      await refused(
        Uint8List(maxImageBytes + 1),
        'image/jpeg',
        CaptureImportRefusal.tooLarge,
      );
      await refused(Uint8List(0), 'image/jpeg', CaptureImportRefusal.empty);
      for (final type in ['image/gif', 'IMAGE/JPEG', 'application/pdf', '']) {
        await refused(
          _image(4),
          type,
          CaptureImportRefusal.unsupportedMediaType,
        );
      }
      expect((await counts()).values, everyElement(0));
      // Exactly 15 MiB is accepted.
      final max = Uint8List(maxImageBytes)..[0] = 1;
      final record = await imported(max);
      expect(
        (await repo.attachmentBytes(record.item.attachmentId!))!.length,
        maxImageBytes,
      );
    });

    test('a manual item has no attachment or fingerprint', () async {
      final record = await repo.createManual(itemId: itemId(), nowUtc: now);
      expect(record.item.source, CaptureSource.manual);
      expect(record.item.attachmentId, isNull);
      expect(record.item.fingerprint, isNull);
      expect((await repo.listItems()).map((r) => r.item.id), [record.item.id]);
    });
  });

  group('persistence', () {
    test('recognition, every field state and the flags round-trip', () async {
      final record = await imported(_image(5));
      final recognized = (record.item.applyRecognition(
        ocrStatus: OcrStatus.recognized,
        engineId: 'fake-ocr',
        engineVersion: '1',
        ocrText: _ocrMarker,
        templateId: 'SYNTHETIC-A',
        templateVersion: 1,
        fields: {
          SlipField.amount: const FieldRead('1520.00', sourceText: '1,520.00'),
          SlipField.currency: const FieldRead('THB', sourceText: 'บาท'),
          SlipField.date: const FieldAmbiguous([
            '2026-03-15',
            '2069-03-15',
          ], sourceText: '15 มี.ค. 69'),
          SlipField.reference: const FieldRead(
            _referenceMarker,
            sourceText: _referenceMarker,
          ),
        },
      ) as CaptureOk<CaptureItem>).value;
      final corrected = (recognized.editField(
        SlipField.amount,
        '1250.00',
      ) as CaptureOk<CaptureItem>).value;
      final withTime = (corrected.editField(
        SlipField.time,
        '14:35',
      ) as CaptureOk<CaptureItem>).value;
      final operation = await post(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(1250),
          effectiveDate: on(3, 15),
        ),
        'op_lunch',
      );
      final flags = await repo.probableDuplicatesOf(
        withTime,
        CurrencyRegistry.bundled,
      );
      expect(flags, hasLength(1));
      final saved = await repo.save(
        record,
        withTime,
        flags: flags,
        nowUtc: now,
      );
      expect(saved.rowVersion, 2);

      final loaded = (await repo.load(record.item.id))!;
      expect(loaded.rowVersion, 2);
      expect(loaded.item.ocrStatus, OcrStatus.recognized);
      expect(loaded.item.ocrText, _ocrMarker);
      expect(loaded.item.ocrEngineId, 'fake-ocr');
      expect(loaded.item.templateId, 'SYNTHETIC-A');
      expect(loaded.item.templateVersion, 1);
      for (final field in SlipField.values) {
        expect(
          loaded.item.fields[field],
          withTime.fields[field],
          reason: '$field',
        );
      }
      final amount =
          loaded.item.fields[SlipField.amount]! as FieldUserCorrected;
      expect(amount.originalReadValue, '1520.00');
      expect(loaded.flags.single.otherOperationId, operation);
      expect(loaded.flags.single.kind, DuplicateKind.probableOperation);
      expect(loaded.flags.single.resolution, DuplicateResolution.open);

      final decided = await repo.save(
        loaded,
        loaded.item,
        flags: [
          (loaded.flags.single.resolve(
            DuplicateResolution.confirmedDistinct,
          ) as CaptureOk<DuplicateFlag>).value,
        ],
        nowUtc: now,
      );
      expect(
        decided.flags.single.resolution,
        DuplicateResolution.confirmedDistinct,
      );
      expect(needsDuplicateDecision(decided.flags), isFalse);
    });

    test('a stale row version is refused and writes nothing', () async {
      final record = await imported(_image(6));
      await repo.save(
        record,
        (record.item.dismiss() as CaptureOk<CaptureItem>).value,
        nowUtc: now,
      );
      await expectLater(
        repo.save(
          record,
          (record.item.editField(
            SlipField.amount,
            '1.00',
          ) as CaptureOk<CaptureItem>).value,
          nowUtc: now,
        ),
        throwsA(
          isA<CaptureWriteRejected>().having(
            (e) => e.reason,
            'reason',
            CaptureWriteFailure.stale,
          ),
        ),
      );
      final loaded = (await repo.load(record.item.id))!;
      expect(loaded.item.state, CaptureState.dismissed);
      expect(loaded.item.fields[SlipField.amount], isA<FieldNotRead>());
    });

    test('the pending command round-trips with the same digest', () {
      final command = LedgerCommand(
        id: const CommandId('cmd_slip'),
        expectedRevision: LedgerRevision(7),
        payload: EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(1250),
          effectiveDate: on(3, 15),
          source: EntrySource.slip,
        ),
      );
      final text = encodePendingCommand(command);
      expect(jsonDecode(text), isA<Map<String, Object?>>());
      final decoded = decodePendingCommand(command.id, text)!;
      expect(decoded.id, command.id);
      expect(decoded.expectedRevision, command.expectedRevision);
      expect(decoded.payloadDigest, command.payloadDigest);
      expect(decodePendingCommand(command.id, '{"format":2}'), isNull);
      expect(decodePendingCommand(command.id, 'not json'), isNull);
    });
  });

  group('dismissal and deletion', () {
    test('deletion removes the item, its fields, flags in both directions, '
        'its fingerprint and its unlinked attachment', () async {
      final a = await imported(_image(7));
      final b = await imported(_image(8));
      final fa = _edited(a.item, _fields());
      final fb = _edited(b.item, _fields());
      final savedA = await repo.save(a, fa, nowUtc: now);
      final flagsB = await repo.probableDuplicatesOf(
        fb,
        CurrencyRegistry.bundled,
      );
      expect(flagsB.single.otherItemId, a.item.id);
      await repo.save(b, fb, flags: flagsB, nowUtc: now);
      await repo.save(
        savedA,
        fa,
        flags: await repo.probableDuplicatesOf(fa, CurrencyRegistry.bundled),
        nowUtc: now,
      );
      expect((await counts())['capture_duplicate_flags'], 2);

      expect(await repo.delete(a.item.id), isA<CaptureDeleted>());
      expect(await repo.load(a.item.id), isNull);
      expect(await counts(), {
        'attachments': 1,
        'capture_items': 1,
        'capture_fields': SlipField.values.length,
        'capture_duplicate_flags': 0,
        'capture_links': 0,
      });
      expect((await repo.load(b.item.id))!.flags, isEmpty);
      // The fingerprint is gone: the same bytes import as a new item.
      expect(await import(_image(7)), isA<CaptureImported>());
      expect(
        await repo.delete(const CaptureItemId('missing')),
        isA<CaptureDeleteNotFound>(),
      );
    });

    test('a confirming item, and a posted item whose operation is active, '
        'cannot be deleted; once voided the item goes and the linked '
        'attachment stays', () async {
      final record = await imported(_image(9));
      final fields = _edited(record.item, _fields(date: '2026-03-15'));
      final ready = validateConfirmation(
        fields,
        ConfirmationChoices(
          direction: CaptureDirection.spending,
          accountId: const AccountId('cash'),
          confirmedDate: _iso('2026-03-15'),
        ),
        CurrencyRegistry.bundled,
      );
      final confirmed = (ready as ConfirmationReady).confirmed;
      final saved = await repo.save(record, fields, nowUtc: now);
      final confirming = await repo.save(
        saved,
        (fields.beginConfirming(
          confirmed,
          commandId: const CommandId('cmd_del'),
          commandSnapshot: '{"format":1}',
        ) as CaptureOk<CaptureItem>).value,
        nowUtc: now,
      );
      expect(
        await repo.delete(record.item.id),
        isA<CaptureDeleteRefused>().having(
          (r) => r.error,
          'error',
          CaptureError.invalidTransition,
        ),
      );

      final operation = await post(
        EntryPayload(
          type: RoutineEntryType.expense,
          accountId: const AccountId('cash'),
          amount: baht(1250),
          effectiveDate: on(3, 15),
          source: EntrySource.slip,
        ),
        'cmd_del',
      );
      final posted = await repo.settlePosted(
        confirming,
        (confirming.item.settlePosted(
          operation,
        ) as CaptureOk<CaptureItem>).value,
        nowUtc: now,
      );
      expect(posted.item.state, CaptureState.posted);
      expect(posted.item.pendingCommandId, isNull);
      expect((await counts())['capture_links'], 1);
      expect(
        await repo.delete(record.item.id),
        isA<CaptureDeleteRefused>().having(
          (r) => r.error,
          'error',
          CaptureError.postedOperationActive,
        ),
      );

      final voided = await ledger.submit(
        LedgerCommand(
          id: const CommandId('void_del'),
          expectedRevision: await ledger.currentRevision(),
          payload: VoidOperationPayload(
            operationId: operation,
            baseRevision: 1,
            reason: 'Synthetic',
          ),
        ),
      );
      expect(voided, isA<Committed>(), reason: describeResult(voided));
      expect(await repo.delete(record.item.id), isA<CaptureDeleted>());
      final after = await counts();
      expect(after['capture_items'], 0);
      expect(after['capture_links'], 1);
      expect(after['attachments'], 1);
      // The link keeps the attachment; a reimport reuses it.
      final again = await import(_image(9));
      expect(again, isA<CaptureImported>());
      expect(
        (again as CaptureImported).record.item.attachmentId,
        record.item.attachmentId,
      );
      expect((await counts())['attachments'], 1);
    });
  });

  test('the probable-duplicate query covers candidates and active '
      'operations, never voided ones or posted items', () async {
    final active = await post(
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: baht(1250),
        effectiveDate: on(3, 5),
      ),
      'op_active',
    );
    final voided = await post(
      EntryPayload(
        type: RoutineEntryType.income,
        accountId: const AccountId('bank'),
        amount: baht(1250),
        effectiveDate: on(3, 6),
      ),
      'op_voided',
    );
    final v = await ledger.submit(
      LedgerCommand(
        id: const CommandId('void_op'),
        expectedRevision: await ledger.currentRevision(),
        payload: VoidOperationPayload(
          operationId: voided,
          baseRevision: 1,
          reason: 'Synthetic',
        ),
      ),
    );
    expect(v, isA<Committed>());
    final other = await imported(_image(10));
    await repo.save(
      other,
      _edited(other.item, _fields(date: '2026-03-07', reference: 'R-1')),
      nowUtc: now,
    );
    final subject = await imported(_image(11));
    final edited = _edited(subject.item, _fields(reference: 'R-1'));
    final flags = await repo.probableDuplicatesOf(
      edited,
      CurrencyRegistry.bundled,
    );
    expect(
      flags.map((f) => (f.kind, f.rule, f.otherItemId, f.otherOperationId)),
      unorderedEquals([
        (
          DuplicateKind.probableOperation,
          DuplicateRule.amountDate,
          null,
          active,
        ),
        (
          DuplicateKind.probableCandidate,
          DuplicateRule.amountDate,
          other.item.id,
          null,
        ),
        (
          DuplicateKind.probableCandidate,
          DuplicateRule.reference,
          other.item.id,
          null,
        ),
      ]),
    );
    final facts = await repo.activeOperationFacts();
    expect(facts.map((f) => f.id), contains(active));
    expect(facts.map((f) => f.id), isNot(contains(voided)));
    expect(facts.singleWhere((f) => f.id == active).amount, baht(1250));
  });

  test('the database file holds no OCR or reference text in '
      'plaintext', () async {
    final record = await imported(_image(12));
    final recognized = (record.item.applyRecognition(
      ocrStatus: OcrStatus.recognized,
      engineId: 'fake-ocr',
      engineVersion: '1',
      ocrText: '$_ocrMarker\n$_referenceMarker',
      templateId: 'SYNTHETIC-A',
      templateVersion: 1,
      fields: {
        SlipField.reference: const FieldRead(
          _referenceMarker,
          sourceText: _referenceMarker,
        ),
      },
    ) as CaptureOk<CaptureItem>).value;
    await repo.save(record, recognized, nowUtc: now);
    await store.close();
    final bytes = await File(ds.path).readAsBytes();
    for (final marker in [_ocrMarker, _referenceMarker]) {
      expect(_contains(bytes, utf8.encode(marker)), isFalse, reason: marker);
    }
    // Positive control: the marker is findable when present.
    expect(
      _contains(utf8.encode('xx$_ocrMarker'), utf8.encode(_ocrMarker)),
      isTrue,
    );
    await store.open();
  });

  test('results and errors carry codes only', () async {
    final refused = await import(Uint8List(0));
    expect('$refused', 'CaptureImportRefused(empty)');
    final record = await imported(_image(13));
    expect('$record', isNot(contains('1250')));
    const error = CaptureWriteRejected(CaptureWriteFailure.stale);
    expect('$error', 'CaptureWriteRejected(stale)');
    expect(LedgerDatabase, isNotNull);
  });
}

/// The reading of a user-entered ISO date.
DateCandidate _iso(String iso) => DateCandidate(
  date: CalendarDate.tryParseIso(iso)!,
  interpretation: DateInterpretation(
    calendar: DateCalendar.gregorian,
    order: DateFieldOrder.yearMonthDay,
    originalText: iso,
  ),
);

bool _contains(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}
