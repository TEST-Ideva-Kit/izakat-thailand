// 005 T009: the capture service against the real LedgerService, the real
// capture repository and the real storage lifecycle (bootstrap, launch
// sweep, relaunch) on SQLite3MultipleCiphers files, with FakeOcr and
// FakeImageSource. A "relaunch" closes the session and builds new objects
// over the same files and keys. Synthetic data only; no slip text, amount
// or reference may appear in a print, a result or an error.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/adapters/manual_entry_ocr.dart';
import 'package:mobile/features/capture/application/capture_service.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/data/capture_repository.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/duplicates.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/capture/domain/slip_parsing.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:path/path.dart' as p;

import '../fixtures/capture_cases.dart';
import '../fixtures/ledger_cases.dart';
import '../support/fake_capture_ports.dart';
import '../support/recovery_harness.dart';

const String _reference = 'SYN-T009-REF-77e1';

/// A SYNTHETIC-A slip dated 15 March (BE 2569 = 2026, or CE 2069).
final OcrText _marchSlip = ocr('''
SYNTHETIC-A TEST SLIP
15 มี.ค. 69 09:10 น.
จำนวนเงิน 1,250.00 บาท
เลขที่รายการ: $_reference
ยอดคงเหลือ 99,999.00 บาท
''');

Uint8List _image(int seed) =>
    Uint8List.fromList(List<int>.generate(96, (i) => (i * 13 + seed) & 0xff));

/// The reading of the slip date the user confirms.
DateCandidate _reading(int year) =>
    (parseSlipDate('15 มี.ค. 69') as DateRequiresConfirmation).candidates
        .singleWhere((c) => c.date.year == year);

ConfirmationChoices _spending({String account = 'cash', int year = 2026}) =>
    ConfirmationChoices(
      direction: CaptureDirection.spending,
      accountId: AccountId(account),
      confirmedDate: _reading(year),
    );

final class _Crash implements Exception {
  const _Crash();
}

void main() {
  late RecoveryHarness h;
  late FakeOcr ocr;

  CaptureService capture({Future<void> Function(CaptureStep step)? onStep}) =>
      CaptureService(
        store: h.lifecycle,
        ledger: h.service,
        ocr: ocr,
        templates: SlipTemplateRegistry([syntheticA]),
        clock: h.clock,
        ids: SecureIdGenerator(),
        onStep: onStep,
      );

  OcrRecognized recognized(OcrText text) =>
      OcrRecognized(text, engineId: 'fake-ocr', engineVersion: '1');

  Future<CaptureRecord> importSlip(
    CaptureService service, {
    int seed = 1,
    OcrText? text,
  }) async {
    ocr.script([recognized(text ?? _marchSlip)]);
    final outcome = await service.pickAndImport(
      FakeImageSource([ImagePicked(_image(seed), ImageMediaType.jpeg)]),
    );
    expect(outcome, isA<CaptureImportCreated>(), reason: '$outcome');
    return (outcome as CaptureImportCreated).record;
  }

  /// Slip rows per table of the live file.
  Future<Map<String, List<String>>> slipRows() async {
    final dump = await h.dumpLive();
    return {
      'revisions': [
        for (final row in dump['operation_revisions']!)
          if (row.contains('entry_source: slip')) row,
      ],
      'links': dump['capture_links']!,
      'items': dump['capture_items']!,
    };
  }

  /// Cash balance as of the end of March, in minor units.
  Future<int> cashBalance() async {
    final view = await h.service.readLedgerView(asOf: day(3, 31));
    final balance = view.accounts
        .singleWhere((a) => a.account.id == const AccountId('cash'))
        .balance;
    return (balance as KnownBalance).amount.minorUnits;
  }

  Future<void> relaunch() async {
    await h.lifecycle.background();
    h.launch();
    expect((await h.lifecycle.start()).phase, StoragePhase.open);
  }

  setUp(() async {
    h = await RecoveryHarness.create();
    await h.seed(entries: 2);
    ocr = FakeOcr();
  });
  tearDown(() async => h.dispose());

  test('import, recognition, review and confirmation post exactly one slip '
      'operation with a capture link; nothing changes the ledger before '
      'confirmation', () async {
    final service = capture();
    final revision = await h.service.currentRevision();
    final balance = await cashBalance();

    final record = await importSlip(service);
    expect(record.item.ocrStatus, OcrStatus.recognized);
    expect(record.item.templateId, 'SYNTHETIC-A');
    expect(record.item.fields[SlipField.amount], isA<FieldRead>());
    expect(record.item.fields[SlipField.amount]!.value, '1250.00');
    expect(record.item.fields[SlipField.currency]!.value, 'THB');
    expect(record.item.fields[SlipField.date], isA<FieldAmbiguous>());
    expect(record.item.fields[SlipField.reference]!.value, _reference);
    expect(ocr.recognizedBytes.single, _image(1));
    // Balance text is never a field.
    expect(
      record.item.fields.values.map((f) => f.value),
      isNot(contains('99999.00')),
    );
    final edited = await service.editField(
      record.item.id,
      SlipField.amount,
      '1250.00',
    );
    expect(edited, isA<CaptureUpdated>());
    expect(await h.service.currentRevision(), revision);
    expect(await cashBalance(), balance);

    // No account, direction or date: nothing is persisted or posted.
    final notReady = await service.confirm(
      record.item.id,
      const ConfirmationChoices(),
    );
    expect(notReady, isA<CaptureNotReady>());
    expect(await h.service.currentRevision(), revision);

    final outcome = await service.confirm(record.item.id, _spending());
    expect(outcome, isA<CapturePosted>(), reason: '$outcome');
    final posted = outcome as CapturePosted;
    expect(posted.record.item.state, CaptureState.posted);
    expect(posted.record.item.postedOperationId, posted.operationId);
    expect(posted.record.item.pendingCommandId, isNull);
    expect((await h.service.currentRevision()).value, revision.value + 1);
    expect(await cashBalance(), balance - 125000);

    final rows = await slipRows();
    expect(rows['revisions'], hasLength(1));
    expect(rows['revisions']!.single, contains('15 มี.ค. 69'));
    expect(rows['revisions']!.single, contains('buddhistEra'));
    expect(rows['links'], hasLength(1));
    expect(rows['links']!.single, contains(posted.operationId.value));
    expect(rows['links']!.single, contains(record.item.attachmentId!.value));

    // A second confirmation of the same item posts nothing more.
    expect(
      await service.confirm(record.item.id, _spending()),
      isA<CaptureNotReady>(),
    );
    expect((await slipRows())['revisions'], hasLength(1));
  });

  group('crash and launch recovery', () {
    for (final step in [
      CaptureStep.confirmingPersisted,
      CaptureStep.ledgerCommitted,
      CaptureStep.settled,
    ]) {
      test('a crash at ${step.name} recovers to exactly one operation and a '
          'posted item', () async {
        final crashing = capture(
          onStep: (s) async {
            if (s == step) throw const _Crash();
          },
        );
        final record = await importSlip(crashing);
        await expectLater(
          crashing.confirm(record.item.id, _spending()),
          throwsA(isA<_Crash>()),
        );
        await relaunch();
        final summary = await capture().recoverOnLaunch();
        expect(summary.unavailable, isFalse);
        expect(
          summary.posted,
          step == CaptureStep.settled ? 0 : 1,
          reason: '$summary',
        );
        // A second recovery finds nothing to do.
        expect((await capture().recoverOnLaunch()).posted, 0);
        final rows = await slipRows();
        expect(rows['revisions'], hasLength(1));
        expect(rows['links'], hasLength(1));
        final item = (await capture().inbox()).single.item;
        expect(item.state, CaptureState.posted);
        expect(rows['links']!.single, contains(item.postedOperationId!.value));
      });
    }

    test('storage closing during submission leaves the item confirming; the '
        'next launch posts it once', () async {
      late CaptureService service;
      service = capture(
        onStep: (s) async {
          if (s == CaptureStep.confirmingPersisted) {
            await h.lifecycle.background();
          }
        },
      );
      final record = await importSlip(service);
      final outcome = await service.confirm(record.item.id, _spending());
      expect(outcome, isA<CapturePending>(), reason: '$outcome');
      h.launch();
      expect((await h.lifecycle.start()).phase, StoragePhase.open);
      expect(
        (await capture().inbox()).single.item.state,
        CaptureState.confirming,
      );
      expect((await capture().recoverOnLaunch()).posted, 1);
      expect((await slipRows())['revisions'], hasLength(1));
    });
  });

  group('definitive non-commits return the item to review with the command '
      'cleared', () {
    Future<void> expectReturned(
      CaptureConfirmOutcome outcome,
      CaptureReturnReason reason,
      CaptureService service,
    ) async {
      expect(outcome, isA<CaptureReturnedToReview>(), reason: '$outcome');
      expect((outcome as CaptureReturnedToReview).reason, reason);
      final item = (await service.inbox()).single.item;
      expect(item.state, CaptureState.awaitingReview);
      expect(item.pendingCommandId, isNull);
      expect(item.pendingCommand, isNull);
      expect((await slipRows())['revisions'], isEmpty);
      expect((await slipRows())['links'], isEmpty);
    }

    test('validation error (unknown account)', () async {
      final service = capture();
      final record = await importSlip(service);
      await expectReturned(
        await service.confirm(record.item.id, _spending(account: 'nope')),
        CaptureReturnReason.validationFailed,
        service,
      );
      // The user can correct the choice and post.
      expect(
        await service.confirm(record.item.id, _spending()),
        isA<CapturePosted>(),
      );
    });

    test('needs review (a future date reading)', () async {
      final service = capture();
      final record = await importSlip(service);
      await expectReturned(
        await service.confirm(record.item.id, _spending(year: 2069)),
        CaptureReturnReason.needsReview,
        service,
      );
    });

    test(
      'conflict (another commit before the recovered resubmission)',
      () async {
        final crashing = capture(
          onStep: (s) async {
            if (s == CaptureStep.confirmingPersisted) throw const _Crash();
          },
        );
        final record = await importSlip(crashing);
        await expectLater(
          crashing.confirm(record.item.id, _spending()),
          throwsA(isA<_Crash>()),
        );
        await h.ok(
          EntryPayload(
            type: RoutineEntryType.income,
            accountId: const AccountId('bank'),
            amount: baht(5),
            effectiveDate: on(3, 20),
          ),
        );
        await relaunch();
        final service = capture();
        final summary = await service.recoverOnLaunch();
        expect(summary.returnedToReview, 1, reason: '$summary');
        final item = (await service.inbox()).single.item;
        expect(item.state, CaptureState.awaitingReview);
        expect(item.pendingCommandId, isNull);
        expect((await slipRows())['revisions'], isEmpty);
        expect(
          await service.confirm(record.item.id, _spending()),
          isA<CapturePosted>(),
        );
      },
    );
  });

  test('termination between import and recognition leaves notRun; "Read '
      'again" recognizes the stored bytes', () async {
    final crashing = capture(
      onStep: (s) async {
        if (s == CaptureStep.imported) throw const _Crash();
      },
    );
    ocr.script([recognized(_marchSlip)]);
    await expectLater(
      crashing.pickAndImport(
        FakeImageSource([ImagePicked(_image(2), ImageMediaType.png)]),
      ),
      throwsA(isA<_Crash>()),
    );
    expect(ocr.recognizedBytes, isEmpty);
    await relaunch();
    final service = capture();
    final stored = (await service.inbox()).single;
    expect(stored.item.ocrStatus, OcrStatus.notRun);
    expect(stored.item.fields.values, everyElement(isA<FieldNotRead>()));

    final again = await service.readAgain(stored.item.id);
    expect(again, isA<CaptureUpdated>(), reason: '$again');
    final item = (again as CaptureUpdated).record.item;
    expect(item.ocrStatus, OcrStatus.recognized);
    expect(item.fields[SlipField.amount]!.value, '1250.00');
    expect(ocr.recognizedBytes.single, _image(2));

    // Read again on recognized text re-parses it without the engine.
    final reparsed = await service.readAgain(item.id);
    expect(reparsed, isA<CaptureUpdated>());
    expect(ocr.recognizedBytes, hasLength(1));
    expect(
      (reparsed as CaptureUpdated)
          .record
          .item
          .fields[SlipField.reference]!
          .value,
      _reference,
    );
  });

  group('every port outcome leaves manual entry available', () {
    for (final outcome in ImageSourceOutcome.values) {
      test('image source $outcome', () async {
        final service = capture();
        final result = await service.pickAndImport(
          FakeImageSource([ImageSourceRefused(outcome)]),
        );
        expect(result, isA<CaptureImportNoImage>());
        expect((result as CaptureImportNoImage).outcome, outcome);
        expect(result.manualEntryAvailable, isTrue);
        final manual = await service.createManual();
        expect(manual, isA<CaptureUpdated>());
        expect(
          (manual as CaptureUpdated).record.item.source,
          CaptureSource.manual,
        );
      });
    }

    for (final failure in OcrFailure.values) {
      test(
        'recognition $failure keeps every field notRead and editable',
        () async {
          final service = capture();
          ocr.script([OcrNotRecognized(failure)]);
          final result = await service.pickAndImport(
            FakeImageSource([ImagePicked(_image(3), ImageMediaType.heic)]),
          );
          expect(result.manualEntryAvailable, isTrue);
          final record = (result as CaptureImportCreated).record;
          expect(record.item.ocrStatus, failure.status);
          expect(record.item.fields.values, everyElement(isA<FieldNotRead>()));
          final edited = await service.editField(
            record.item.id,
            SlipField.amount,
            '12.50',
          );
          expect(
            (edited as CaptureUpdated).record.item.fields[SlipField.amount],
            const FieldUserEntered('12.50'),
          );
        },
      );
    }

    test('the production OCR adapter gives unavailable', () async {
      final service = CaptureService(
        store: h.lifecycle,
        ledger: h.service,
        ocr: const ManualEntryOcr(),
        templates: SlipTemplateRegistry.production,
        clock: h.clock,
        ids: SecureIdGenerator(),
      );
      final result = await service.importImage(
        ImagePicked(_image(4), ImageMediaType.webp),
        source: CaptureSource.share,
      );
      expect(
        (result as CaptureImportCreated).record.item.ocrStatus,
        OcrStatus.unavailable,
      );
    });

    test('an off-device OCR adapter is refused at construction', () {
      expect(
        () => CaptureService(
          store: h.lifecycle,
          ledger: h.service,
          ocr: FakeOcr(onDevice: false),
          templates: SlipTemplateRegistry.production,
          clock: h.clock,
          ids: SecureIdGenerator(),
        ),
        throwsStateError,
      );
    });

    test('a locked dataset reports unavailable and keeps nothing', () async {
      await h.lifecycle.background();
      final service = capture();
      ocr.script([recognized(_marchSlip)]);
      final result = await service.pickAndImport(
        FakeImageSource([ImagePicked(_image(5), ImageMediaType.jpeg)]),
      );
      expect(result, isA<CaptureImportUnavailable>());
      expect(result.manualEntryAvailable, isTrue);
      expect(await service.createManual(), isA<CaptureUnavailable>());
      expect((await service.recoverOnLaunch()).unavailable, isTrue);
    });
  });

  test('an exact reimport reopens the existing item', () async {
    final service = capture();
    final record = await importSlip(service);
    final again = await service.pickAndImport(
      FakeImageSource([ImagePicked(_image(1), ImageMediaType.jpeg)]),
    );
    expect(again, isA<CaptureImportExisting>());
    expect((again as CaptureImportExisting).existingId, record.item.id);
    expect(ocr.recognizedBytes, hasLength(1));
  });

  test('an open probable duplicate needs an explicit decision before '
      'posting; then the intentional duplicate posts', () async {
    await h.ok(
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: baht(1250),
        effectiveDate: on(3, 16),
      ),
    );
    final service = capture();
    final record = await importSlip(service);
    expect(record.flags.single.kind, DuplicateKind.probableOperation);
    expect(
      await service.confirm(record.item.id, _spending()),
      isA<CaptureDuplicateDecisionRequired>(),
    );
    expect((await slipRows())['revisions'], isEmpty);
    final resolved = await service.resolveDuplicate(
      record.item.id,
      0,
      DuplicateResolution.confirmedDistinct,
    );
    expect(resolved, isA<CaptureUpdated>());
    expect(
      await service.confirm(record.item.id, _spending()),
      isA<CapturePosted>(),
    );
  });

  test(
    'dismissal keeps the item; deletion follows the posting rules',
    () async {
      final service = capture();
      final first = await importSlip(service);
      expect(await service.dismiss(first.item.id), isA<CaptureUpdated>());
      expect(
        await service.pickAndImport(
          FakeImageSource([ImagePicked(_image(1), ImageMediaType.jpeg)]),
        ),
        isA<CaptureImportExisting>(),
      );
      expect(await service.delete(first.item.id), isA<CaptureDeleted>());
      final second = await importSlip(service, seed: 9);
      expect(
        await service.confirm(second.item.id, _spending()),
        isA<CapturePosted>(),
      );
      expect(await service.delete(second.item.id), isA<CaptureDeleteRefused>());
    },
  );

  test('the launch sweep empties capture_tmp', () async {
    final tmp = Directory(
      p.join(h.datasetDir, IoDatasetFileSystem.captureTmpDirectoryName),
    )..createSync(recursive: true);
    File(p.join(tmp.path, 'synthetic.jpg')).writeAsBytesSync(_image(6));
    await relaunch();
    expect(h.listUnder(IoDatasetFileSystem.captureTmpDirectoryName), isEmpty);
    expect((await capture().recoverOnLaunch()).unavailable, isFalse);
  });

  test('nothing is printed, and results and errors carry no slip text or '
      'amount', () async {
    final printed = <String>[];
    final outcomes = <Object>[];
    await runZoned(
      () async {
        final service = capture();
        final record = await importSlip(service);
        outcomes
          ..add(record)
          ..add(record.item)
          ..add(record.flags)
          ..add(
            await service.editField(
              record.item.id,
              SlipField.counterpartyText,
              'x',
            ),
          )
          ..add(await service.confirm(record.item.id, _spending(account: 'x')))
          ..add(await service.confirm(record.item.id, _spending()))
          ..add(await service.recoverOnLaunch())
          ..add(await service.delete(record.item.id));
      },
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => printed.add(line),
      ),
    );
    expect(printed, isEmpty);
    for (final outcome in outcomes) {
      final text = '$outcome';
      for (final secret in [_reference, '1250', '1,250', 'มี.ค.', '99999']) {
        expect(text, isNot(contains(secret)), reason: text);
      }
    }
    expect(
      '${const CaptureWriteRejected(CaptureWriteFailure.refused)}',
      'CaptureWriteRejected(refused)',
    );
  });
}
