// The PaddleOCR spike adapter behind OcrPort (005 T027 spike,
// specs/005-capture-recovery/validation/ocr-spike.md). ONNX Runtime cannot
// run on the host test VM, so the pipeline runs over a fake inference
// (scripted probability maps and logits) and the flutter_onnxruntime
// binding over a fake `flutter_onnxruntime` method channel. The real
// models were checked end to end in a throwaway Python venv on synthetic
// slips (ocr-spike.md). Synthetic pixels, maps and text only.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/capture/adapters/manual_entry_ocr.dart';
import 'package:mobile/features/capture/adapters/onnx_ocr_inference.dart';
import 'package:mobile/features/capture/adapters/paddle_ocr.dart';
import 'package:mobile/features/capture/adapters/paddle_ocr_pipeline.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/generic_slip_template.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';

import '../fixtures/capture_cases.dart';

const _ortChannel = MethodChannel('flutter_onnxruntime');
const _pathChannel = MethodChannel('plugins.flutter.io/path_provider');

final List<String> _dictionary = parseDictionary(
  File('assets/ocr/th_pp_ocrv5_dict.txt').readAsStringSync(),
);
final int _classes = _dictionary.length + 2;

OcrImage _white(int width, int height) => OcrImage(
  width: width,
  height: height,
  rgba: Uint8List(width * height * 4)..fillRange(0, width * height * 4, 255),
);

/// Logits whose greedy decoding is [text], each character at [peak].
({Float32List data, int steps, int classes}) _encode(
  String text, {
  double peak = 0.95,
}) {
  final steps = <int>[0];
  for (final c in text.split('')) {
    final id = c == ' ' ? _classes - 1 : _dictionary.indexOf(c) + 1;
    if (id == 0) throw StateError('not in dictionary');
    if (steps.last == id) steps.add(0);
    steps.add(id);
  }
  steps.add(0);
  final data = Float32List(steps.length * _classes);
  for (var t = 0; t < steps.length; t++) {
    data[t * _classes + steps[t]] = peak;
  }
  return (data: data, steps: steps.length, classes: _classes);
}

/// Scripted inference: one probability map, then one logits result per
/// recognition call in order. Records every input shape.
final class _FakeInference implements OcrInference {
  _FakeInference(this.map, this.texts);

  final Float32List Function(int width, int height) map;
  final List<String> texts;
  final List<List<int>> detectShapes = [];
  final List<List<int>> recognizeShapes = [];
  Object? throwOnDetect;

  @override
  Future<Float32List> detect(OcrTensor input) async {
    detectShapes.add(input.shape);
    if (throwOnDetect case final error?) throw error;
    return map(input.shape[3], input.shape[2]);
  }

  @override
  Future<({Float32List data, int steps, int classes})> recognize(
    OcrTensor input,
  ) async {
    recognizeShapes.add(input.shape);
    return _encode(texts[recognizeShapes.length - 1]);
  }
}

/// A map with probability 0.9 inside each `[x0, y0, x1, y1)` rectangle,
/// given in fractions of the map size.
Float32List Function(int, int) _regions(List<List<double>> rects) =>
    (width, height) {
      final map = Float32List(width * height);
      for (final [x0, y0, x1, y1] in rects) {
        for (var y = (y0 * height).round(); y < (y1 * height).round(); y++) {
          for (var x = (x0 * width).round(); x < (x1 * width).round(); x++) {
            map[y * width + x] = 0.9;
          }
        }
      }
      return map;
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PaddleOcr', () {
    test('declares an on-device engine with a pinned identity', () {
      final ocr = PaddleOcr(load: () async => throw StateError('unused'));
      expect(ocr.info.onDevice, isTrue);
      expect(requireOnDeviceOcr(ocr), same(ocr));
      expect(ocr.info.engineId, 'paddleocr-ppocrv5-mobile-th');
      expect(ocr.info.engineVersion, contains('ort-1.28.0'));
    });

    test('recognises lines in reading order and never prints them', () async {
      // Scan order finds the right-hand value before its label (its top is
      // higher), but reading order puts the label first on the same row.
      final inference = _FakeInference(
        _regions([
          [0.55, 0.19, 0.95, 0.31], // value, row 1
          [0.05, 0.20, 0.40, 0.30], // label, row 1
          [0.05, 0.60, 0.95, 0.70], // row 2
          [0.05, 0.02, 0.60, 0.12], // title, row 0
        ]),
        // Recognition runs in scan order: title, value, label, row 2.
        [
          'SYNTHETIC-A TEST SLIP',
          '1,250.00 บาท',
          'จำนวนเงิน',
          'เลขที่รายการ: SYN000000001',
        ],
      );
      final ocr = PaddleOcr(
        load: () async => PaddleOcrModels(inference, _dictionary),
        decode: (_) async => _white(400, 300),
      );
      final result = await ocr.recognize(Uint8List.fromList([1, 2, 3]));
      expect(result, isA<OcrRecognized>());
      final recognized = result as OcrRecognized;
      expect(recognized.text.lines, [
        'SYNTHETIC-A TEST SLIP',
        'จำนวนเงิน 1,250.00 บาท',
        'เลขที่รายการ: SYN000000001',
      ]);
      expect(recognized.engineId, ocr.info.engineId);
      expect(recognized.engineVersion, ocr.info.engineVersion);
      expect(recognized.toString(), isNot(contains('1,250')));
      expect(inference.detectShapes, [
        [1, 3, 288, 416],
      ]);
      expect(inference.recognizeShapes, hasLength(4));
      for (final shape in inference.recognizeShapes) {
        expect(shape.take(3), [1, 3, 48]);
        expect(shape[3], greaterThanOrEqualTo(320));
      }
      // Fields still come only from a registered template (D-02).
      final extraction = SlipTemplateRegistry([syntheticA])
          .extract(recognized.text);
      expect(extraction.fields[SlipField.amount], isA<FieldRead>());
      expect(
        (extraction.fields[SlipField.amount]! as FieldRead).value,
        '1250.00',
      );
      // Since 2026-10-24 the production registry's generic label template
      // reads the labelled values too (D-02 change).
      final production = SlipTemplateRegistry.production.extract(
        recognized.text,
      );
      expect(production.templateId, genericThaiSlipTemplateId);
      expect(production.fields[SlipField.amount]!.value, '1250.00');
      expect(production.fields[SlipField.reference]!.value, 'SYN000000001');
    });

    test('the production registry reads labels whose values are on the next '
        'row, with Thai digits and a fee row in between', () async {
      final inference = _FakeInference(
        _regions([
          [0.05, 0.02, 0.60, 0.10], // reference label
          [0.05, 0.14, 0.60, 0.22], // reference value
          [0.05, 0.30, 0.40, 0.38], // amount label
          [0.05, 0.42, 0.60, 0.50], // amount value
          [0.05, 0.58, 0.60, 0.66], // fee label
          [0.05, 0.70, 0.60, 0.78], // fee value
        ]),
        [
          'เลขที่รายการ:',
          'SYNREF0000000001',
          'จำนวน:',
          '๑,๒๕๐.๐๐ บาท',
          'ค่าธรรมเนียม:',
          '0.00 บาท',
        ],
      );
      final ocr = PaddleOcr(
        load: () async => PaddleOcrModels(inference, _dictionary),
        decode: (_) async => _white(400, 300),
      );
      final result = await ocr.recognize(Uint8List.fromList([4, 5, 6]));
      final text = (result as OcrRecognized).text;
      expect(text.lines, [
        'เลขที่รายการ:',
        'SYNREF0000000001',
        'จำนวน:',
        '๑,๒๕๐.๐๐ บาท',
        'ค่าธรรมเนียม:',
        '0.00 บาท',
      ]);
      final fields = SlipTemplateRegistry.production.extract(text).fields;
      expect(
        fields[SlipField.amount],
        const FieldRead('1250.00', sourceText: '๑,๒๕๐.๐๐ บาท'),
      );
      expect(fields[SlipField.fee]!.value, '0.00');
      expect(fields[SlipField.reference]!.value, 'SYNREF0000000001');
      // Every field still goes through the user's confirmation.
      expect(fields[SlipField.date], const FieldNotRead());
    });

    test('an image without text is recognised with no lines', () async {
      final ocr = PaddleOcr(
        load: () async =>
            PaddleOcrModels(_FakeInference(_regions([]), []), _dictionary),
        decode: (_) async => _white(64, 64),
      );
      final result = await ocr.recognize(Uint8List(1));
      expect((result as OcrRecognized).text.lines, isEmpty);
    });

    test('falls back to manual entry when the models do not load, and tries '
        'to load only once', () async {
      var loads = 0;
      var decodes = 0;
      final ocr = PaddleOcr(
        load: () async {
          loads++;
          throw PlatformException(code: 'SESSION_CREATION_FAILED');
        },
        decode: (_) async {
          decodes++;
          return _white(8, 8);
        },
      );
      final manual = await const ManualEntryOcr().recognize(Uint8List(1));
      for (var i = 0; i < 2; i++) {
        final result = await ocr.recognize(Uint8List(1));
        expect(result, isA<OcrNotRecognized>());
        expect(
          (result as OcrNotRecognized).outcome,
          (manual as OcrNotRecognized).outcome,
        );
        expect(result.status, OcrStatus.unavailable);
      }
      expect(loads, 1);
      expect(decodes, 0);
    });

    test('an undecodable image is unsupported', () async {
      for (final decode in <OcrImageDecoder>[
        (_) async => null,
        (_) async => throw const FormatException(),
      ]) {
        final ocr = PaddleOcr(
          load: () async =>
              PaddleOcrModels(_FakeInference(_regions([]), []), _dictionary),
          decode: decode,
        );
        final result = await ocr.recognize(Uint8List(1));
        expect(
          (result as OcrNotRecognized).outcome,
          OcrFailure.unsupportedImage,
        );
      }
    });

    test('an inference error or malformed output is a failure', () async {
      final throwing = _FakeInference(_regions([]), [])
        ..throwOnDetect = PlatformException(code: 'ORT_ERROR');
      final malformed = _FakeInference((_, _) => Float32List(3), []);
      for (final inference in [throwing, malformed]) {
        final ocr = PaddleOcr(
          load: () async => PaddleOcrModels(inference, _dictionary),
          decode: (_) async => _white(64, 64),
        );
        final result = await ocr.recognize(Uint8List(1));
        expect((result as OcrNotRecognized).outcome, OcrFailure.failed);
        expect(result.toString(), isNot(contains('ORT_ERROR')));
      }
    });
  });

  group('decodeOcrImage (dart:ui)', () {
    Future<Uint8List> png(int width, int height) async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF336699),
      );
      final image = await recorder.endRecording().toImage(width, height);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    }

    test('decodes to RGBA at the original size', () async {
      final image = await decodeOcrImage(await png(30, 20));
      expect(image, isNotNull);
      expect((image!.width, image.height), (30, 20));
      expect(image.rgba.sublist(0, 4), [0x33, 0x66, 0x99, 0xFF]);
    });

    test('scales the longest side down to at most 2048', () async {
      final image = await decodeOcrImage(await png(4096, 64));
      expect((image!.width, image.height), (2048, 32));
    });

    test('returns null for bytes that are not an image', () async {
      expect(await decodeOcrImage(Uint8List.fromList([1, 2, 3, 4])), isNull);
    });
  });

  group('flutter_onnxruntime binding (fake method channel)', () {
    late List<MethodCall> calls;
    late Directory temp;
    Object? Function(MethodCall call)? onCreateSession;

    setUp(() async {
      calls = [];
      onCreateSession = null;
      temp = await Directory.systemTemp.createTemp('izakat_ocr_');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        _pathChannel,
        (call) async => call.method == 'getTemporaryDirectory'
            ? temp.path
            : throw MissingPluginException(call.method),
      );
      var values = 0;
      messenger.setMockMethodCallHandler(_ortChannel, (call) async {
        calls.add(call);
        final args = (call.arguments as Map?)?.cast<String, Object?>();
        switch (call.method) {
          case 'createSession':
            if (onCreateSession case final handler?) return handler(call);
            final name = (args!['modelPath']! as String).contains('_det')
                ? 'det'
                : 'rec';
            return {
              'sessionId': name,
              'inputNames': ['x'],
              'outputNames': ['fetch_name_0'],
            };
          case 'createOrtValue':
            return {
              'valueId': 'in${values++}',
              'dataType': 'float32',
              'shape': args!['shape'],
            };
          case 'runInference':
            final det = args!['sessionId'] == 'det';
            return {
              'fetch_name_0': [
                'out${values++}',
                'float32',
                det ? [1, 1, 32, 64] : [1, 40, _classes],
              ],
            };
          case 'getOrtValueData':
            final id = args!['valueId']! as String;
            return {
              'data': Float32List(id == 'out1' ? 32 * 64 : 40 * _classes),
            };
          case 'releaseOrtValue':
            return null;
          default:
            throw MissingPluginException(call.method);
        }
      });
    });

    tearDown(() async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger
        ..setMockMethodCallHandler(_ortChannel, null)
        ..setMockMethodCallHandler(_pathChannel, null);
      await temp.delete(recursive: true);
    });

    test('loads both bundled models on the CPU provider only, with the '
        'bundled dictionary', () async {
      final models = await loadBundledPaddleModels();
      expect(models.dictionary, _dictionary);
      final creates = calls.where((c) => c.method == 'createSession').toList();
      expect(creates, hasLength(2));
      for (final call in creates) {
        final args = (call.arguments as Map).cast<String, Object?>();
        expect(args['sessionOptions'], {
          'providers': ['CPU'],
        });
        expect(args['modelPath'], startsWith(temp.path));
      }
      expect(creates.map((c) => (c.arguments as Map)['modelPath'] as String), [
        endsWith('pp_ocrv5_mobile_det.onnx'),
        endsWith('th_pp_ocrv5_mobile_rec.onnx'),
      ]);
      expect(ocrSessionOptions().toMap(), {
        'providers': ['CPU'],
      });
    });

    test('runs detection and recognition and releases every value', () async {
      final models = await loadBundledPaddleModels();
      final map = await models.inference.detect(
        OcrTensor(Float32List(3 * 32 * 64), const [1, 3, 32, 64]),
      );
      expect(map, hasLength(32 * 64));
      final rec = await models.inference.recognize(
        OcrTensor(Float32List(3 * 48 * 320), const [1, 3, 48, 320]),
      );
      expect((rec.steps, rec.classes), (40, _classes));
      expect(rec.data, hasLength(40 * _classes));

      final created = calls.where((c) => c.method == 'createOrtValue');
      expect(created.map((c) => (c.arguments as Map)['shape']), [
        [1, 3, 32, 64],
        [1, 3, 48, 320],
      ]);
      expect(
        created.every((c) => (c.arguments as Map)['data'] is Float32List),
        isTrue,
      );
      final runs = calls.where((c) => c.method == 'runInference').toList();
      expect(runs.map((c) => (c.arguments as Map)['inputs']), [
        {
          'x': {'valueId': 'in0'},
        },
        {
          'x': {'valueId': 'in2'},
        },
      ]);
      expect(
        calls
            .where((c) => c.method == 'releaseOrtValue')
            .map((c) => (c.arguments as Map)['valueId'])
            .toSet(),
        {'in0', 'out1', 'in2', 'out3'},
      );
    });

    test(
      'a session that fails to load leaves PaddleOcr on manual entry',
      () async {
        onCreateSession = (_) =>
            throw PlatformException(code: 'SESSION_CREATION_FAILED');
        final ocr = PaddleOcr(
          load: loadBundledPaddleModels,
          decode: (_) async => _white(8, 8),
        );
        final result = await ocr.recognize(Uint8List(1));
        expect((result as OcrNotRecognized).outcome, OcrFailure.unavailable);
      },
    );
  });
}
