import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/capture/adapters/manual_entry_ocr.dart';
import 'package:mobile/features/capture/adapters/unavailable_image_source.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/recovery/adapters/app_private_delivery.dart';
import 'package:mobile/features/recovery/adapters/unavailable_document_import.dart';
import 'package:mobile/features/recovery/application/ports.dart';

import '../support/fake_capture_ports.dart';
import '../support/fake_recovery_ports.dart';

/// A result renders as `Type(code)` or `Type`: no free text is carried.
final RegExp _codeOnly = RegExp(r'^[A-Za-z]+(\([A-Za-z]+\))?$');

final Uint8List _png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);

String _exhaustiveImage(ImageSourceResult result) => switch (result) {
  ImagePicked() => 'picked',
  ImageSourceRefused(:final outcome) => outcome.name,
};

String _exhaustiveOcr(OcrResult result) => switch (result) {
  OcrRecognized() => 'recognized',
  OcrNotRecognized(:final outcome) => outcome.name,
};

String _exhaustiveImport(DocumentImportResult result) => switch (result) {
  DocumentPicked() => 'picked',
  DocumentImportRefused(:final outcome) => outcome.name,
};

void main() {
  group('typed results without platform text', () {
    test('every image-source outcome is a code-only variant', () {
      expect(
        ImageSourceOutcome.values.map((o) => o.name),
        containsAll([
          'cancelled',
          'permissionDenied',
          'permissionLimited',
          'permissionRevoked',
          'unavailable',
          'tooLarge',
          'failed',
        ]),
      );
      for (final outcome in ImageSourceOutcome.values) {
        final result = ImageSourceRefused(outcome);
        expect(_exhaustiveImage(result), outcome.name);
        expect(result.toString(), matches(_codeOnly));
        expect(result.toString(), contains(outcome.name));
      }
      final picked = ImagePicked(_png, ImageMediaType.png);
      expect(_exhaustiveImage(picked), 'picked');
      expect(picked.toString(), matches(_codeOnly));
    });

    test('every OCR outcome is code-only and maps to an OcrStatus', () {
      expect(OcrFailure.values.map((o) => o.status), [
        OcrStatus.unavailable,
        OcrStatus.unsupportedImage,
        OcrStatus.failed,
      ]);
      for (final outcome in OcrFailure.values) {
        final result = OcrNotRecognized(outcome);
        expect(_exhaustiveOcr(result), outcome.name);
        expect(result.status, outcome.status);
        expect(result.toString(), matches(_codeOnly));
      }
      final recognized = OcrRecognized(
        OcrText(['SYNTHETIC-A', 'AMOUNT 1,250.00']),
        engineId: 'fake',
        engineVersion: '1',
      );
      expect(recognized.status, OcrStatus.recognized);
      // OCR text is financial content: it never appears in toString.
      expect(recognized.toString(), isNot(contains('1,250.00')));
      expect(recognized.toString(), matches(_codeOnly));
    });

    test('every delivery and import outcome is code-only', () {
      expect(DeliveryOutcome.values.map((o) => o.name), [
        'delivered',
        'cancelled',
        'notAvailableInThisBuild',
        'failed',
      ]);
      for (final outcome in DocumentImportOutcome.values) {
        final result = DocumentImportRefused(outcome);
        expect(_exhaustiveImport(result), outcome.name);
        expect(result.toString(), matches(_codeOnly));
      }
      final picked = DocumentPicked(Stream.value([1, 2, 3]));
      expect(_exhaustiveImport(picked), 'picked');
      expect(picked.toString(), matches(_codeOnly));
    });

    test('port files declare no message, error or stack-trace fields', () {
      final forbidden = RegExp(
        r'\b(String|Object|dynamic|StackTrace|Exception|Error)\??\s+'
        r'(message|error|errorText|details|description|reason|cause|'
        r'stackTrace|exception)\b',
      );
      for (final path in _portFiles) {
        final code = _code(path);
        expect(forbidden.hasMatch(code), isFalse, reason: path);
      }
    });
  });

  group('picked images', () {
    test('the media-type allowlist matches the attachment table', () {
      expect(ImageMediaType.values.map((t) => t.mimeType), [
        'image/jpeg',
        'image/png',
        'image/heic',
        'image/webp',
      ]);
      expect(ImageMediaType.fromMimeType('image/png'), ImageMediaType.png);
      expect(ImageMediaType.fromMimeType('image/gif'), isNull);
      expect(ImageMediaType.fromMimeType('IMAGE/PNG'), isNull);
    });

    test('a picked image is non-empty and at most 15 MiB', () {
      expect(maxImageBytes, 15 * 1024 * 1024);
      expect(
        () => ImagePicked(Uint8List(0), ImageMediaType.jpeg),
        throwsArgumentError,
      );
      expect(
        () => ImagePicked(Uint8List(maxImageBytes + 1), ImageMediaType.jpeg),
        throwsArgumentError,
      );
      expect(
        ImagePicked(Uint8List(maxImageBytes), ImageMediaType.jpeg).bytes,
        hasLength(maxImageBytes),
      );
    });
  });

  group('production placeholder adapters', () {
    test('ManualEntryOcr is on-device and returns unavailable', () async {
      const ocr = ManualEntryOcr();
      expect(ocr.info.onDevice, isTrue);
      final result = await ocr.recognize(_png);
      expect(result, isA<OcrNotRecognized>());
      expect((result as OcrNotRecognized).outcome, OcrFailure.unavailable);
      expect(result.status, OcrStatus.unavailable);
    });

    test('UnavailableImageSource returns unavailable on every port', () async {
      const source = UnavailableImageSource();
      for (final result in [
        await source.pick(),
        await source.receiveShared(),
        await source.discover(),
      ]) {
        expect(result, isA<ImageSourceRefused>());
        expect(
          (result as ImageSourceRefused).outcome,
          ImageSourceOutcome.unavailable,
        );
      }
    });

    test('AppPrivateDelivery returns notAvailableInThisBuild', () async {
      const delivery = AppPrivateDelivery();
      for (final type in ExportMediaType.values) {
        final bytes = Uint8List.fromList([1, 2, 3]);
        final outcome = await delivery.deliver(
          name: 'izakat-export.csv',
          mediaType: type,
          bytes: bytes,
        );
        expect(outcome, DeliveryOutcome.notAvailableInThisBuild);
        expect(bytes, [1, 2, 3]);
      }
    });

    test('UnavailableDocumentImport returns unavailable', () async {
      const import = UnavailableDocumentImport();
      final result = await import.pickBackup();
      expect(result, isA<DocumentImportRefused>());
      expect(
        (result as DocumentImportRefused).outcome,
        DocumentImportOutcome.unavailable,
      );
    });

    test('delivery names are plain file names', () {
      expect(isDeliverableName('izakat-backup-20261017-0930.izkbak'), isTrue);
      expect(isDeliverableName('izakat-history.csv'), isTrue);
      for (final bad in ['', '.', '..', 'a/b.csv', r'a\b.csv', '.hidden']) {
        expect(isDeliverableName(bad), isFalse, reason: bad);
      }
      expect(isDeliverableName('x' * 129), isFalse);
    });
  });

  group('release-active on-device OCR guard', () {
    test('rejects an OcrPort that is not on-device', () {
      final cloud = FakeOcr(onDevice: false);
      expect(() => requireOnDeviceOcr(cloud), throwsStateError);
    });

    test('accepts on-device ports unchanged', () {
      const manual = ManualEntryOcr();
      expect(requireOnDeviceOcr(manual), same(manual));
      final fake = FakeOcr();
      expect(requireOnDeviceOcr(fake), same(fake));
    });

    test('does not rely on assert, so it holds in release builds', () {
      final code = _code('lib/features/capture/application/ports.dart');
      final guard = RegExp(r'requireOnDeviceOcr\([^)]*\)\s*\{[^}]*\}')
          .firstMatch(code)!
          .group(0)!;
      expect(guard, isNot(contains('assert')));
      expect(guard, contains('throw'));
    });
  });

  group('fakes script every outcome', () {
    test('FakeImageSource returns each scripted outcome in order', () async {
      final outcomes = [
        ImageSourceOutcome.permissionLimited,
        ImageSourceOutcome.permissionDenied,
        ImageSourceOutcome.permissionRevoked,
        ImageSourceOutcome.cancelled,
        ImageSourceOutcome.unavailable,
        ImageSourceOutcome.tooLarge,
        ImageSourceOutcome.failed,
      ];
      final source = FakeImageSource([
        for (final o in outcomes) ImageSourceRefused(o),
        ImagePicked(_png, ImageMediaType.png),
      ]);
      for (final outcome in outcomes) {
        final result = await source.pick();
        expect((result as ImageSourceRefused).outcome, outcome);
      }
      final picked = await source.pick() as ImagePicked;
      expect(picked.bytes, _png);
      expect(picked.mediaType, ImageMediaType.png);
      // An exhausted script reports unavailable rather than inventing data.
      expect(
        ((await source.pick()) as ImageSourceRefused).outcome,
        ImageSourceOutcome.unavailable,
      );
      expect(source.calls, List.filled(outcomes.length + 2, 'pick'));
    });

    test('FakeImageSource also serves share intake and discovery', () async {
      final source = FakeImageSource([
        const ImageSourceRefused(ImageSourceOutcome.cancelled),
        ImagePicked(_png, ImageMediaType.png),
      ]);
      expect(await source.receiveShared(), isA<ImageSourceRefused>());
      expect(await source.discover(), isA<ImagePicked>());
      expect(source.calls, ['receiveShared', 'discover']);
    });

    test('FakeOcr scripts recognized text and each failure', () async {
      final ocr = FakeOcr(
        results: [
          OcrRecognized(
            OcrText(['SYNTHETIC-A']),
            engineId: 'fake',
            engineVersion: '1',
          ),
          for (final f in OcrFailure.values) OcrNotRecognized(f),
        ],
      );
      final first = await ocr.recognize(_png) as OcrRecognized;
      expect(first.text.lines, ['SYNTHETIC-A']);
      for (final failure in OcrFailure.values) {
        final result = await ocr.recognize(_png) as OcrNotRecognized;
        expect(result.outcome, failure);
      }
      expect(ocr.recognizedBytes, hasLength(1 + OcrFailure.values.length));
    });

    test('FakeDelivery records bytes and scripts every outcome', () async {
      final delivery = FakeDelivery(outcomes: DeliveryOutcome.values);
      for (final outcome in DeliveryOutcome.values) {
        final bytes = Uint8List.fromList([7, 8]);
        final result = await delivery.deliver(
          name: 'izakat-history.csv',
          mediaType: ExportMediaType.csv,
          bytes: bytes,
        );
        expect(result, outcome);
        bytes[0] = 0; // The fake keeps its own copy.
      }
      expect(delivery.deliveries, hasLength(DeliveryOutcome.values.length));
      expect(delivery.deliveries.first.bytes, [7, 8]);
      expect(delivery.deliveries.first.name, 'izakat-history.csv');
      expect(delivery.deliveries.first.mediaType, ExportMediaType.csv);
    });

    test('FakeDocumentImport scripts a picked stream and refusals', () async {
      final import = FakeDocumentImport([
        DocumentPicked(
          Stream.fromIterable([
            [1, 2],
            [3],
          ]),
        ),
        for (final o in DocumentImportOutcome.values) DocumentImportRefused(o),
      ]);
      final picked = await import.pickBackup() as DocumentPicked;
      expect(await picked.bytes.expand((c) => c).toList(), [1, 2, 3]);
      for (final outcome in DocumentImportOutcome.values) {
        final result = await import.pickBackup() as DocumentImportRefused;
        expect(result.outcome, outcome);
      }
    });
  });

  test('ports and adapters import nothing that can open a socket', () {
    final allowed = RegExp(
      r"^import '(dart:async|dart:typed_data|\.\.?/[^']+)';$",
    );
    for (final path in _portFiles) {
      final imports = File(path)
          .readAsLinesSync()
          .where((line) => line.startsWith('import '));
      for (final line in imports) {
        expect(allowed.hasMatch(line), isTrue, reason: '$path: $line');
      }
      expect(
        RegExp(r'Socket|HttpClient|MethodChannel').hasMatch(_code(path)),
        isFalse,
        reason: path,
      );
    }
  });
}

const List<String> _portFiles = [
  'lib/features/capture/application/ports.dart',
  'lib/features/capture/adapters/manual_entry_ocr.dart',
  'lib/features/capture/adapters/unavailable_image_source.dart',
  'lib/features/recovery/application/ports.dart',
  'lib/features/recovery/adapters/app_private_delivery.dart',
  'lib/features/recovery/adapters/unavailable_document_import.dart',
  'lib/features/reports/application/ports.dart',
];

/// Source without comment lines.
String _code(String path) =>
    File(path)
        .readAsLinesSync()
        .where((line) => !line.trimLeft().startsWith('//'))
        .join('\n');
