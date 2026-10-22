// Pure-Dart pre- and post-processing of the PaddleOCR spike (005 T027
// spike, specs/005-capture-recovery/validation/ocr-spike.md). Every input
// here is synthetic: generated pixels, probability maps and logits.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/crypto/sha256.dart';
import 'package:mobile/features/capture/adapters/paddle_ocr_pipeline.dart';

/// A solid image of one RGB colour.
OcrImage _solid(int width, int height, int r, int g, int b) {
  final rgba = Uint8List(width * height * 4);
  for (var i = 0; i < width * height; i++) {
    rgba
      ..[i * 4] = r
      ..[i * 4 + 1] = g
      ..[i * 4 + 2] = b
      ..[i * 4 + 3] = 255;
  }
  return OcrImage(width: width, height: height, rgba: rgba);
}

/// Paints the half-open rectangle [x0, x1) × [y0, y1) in grey [value].
void _fill(OcrImage image, int x0, int y0, int x1, int y1, int value) {
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final i = (y * image.width + x) * 4;
      image.rgba
        ..[i] = value
        ..[i + 1] = value
        ..[i + 2] = value;
    }
  }
}

/// A probability map with [value] wherever [inside] holds.
Float32List _map(
  int width,
  int height,
  bool Function(int x, int y) inside, {
  double value = 0.9,
}) {
  final map = Float32List(width * height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (inside(x, y)) map[y * width + x] = value;
    }
  }
  return map;
}

/// The value of channel [c] at ([x], [y]) of an NCHW tensor of one image.
double _at(OcrTensor t, int c, int x, int y) {
  final h = t.shape[2];
  final w = t.shape[3];
  return t.data[(c * h + y) * w + x];
}

List<String> _dictionary() =>
    parseDictionary(File('assets/ocr/th_pp_ocrv5_dict.txt').readAsStringSync());

/// Softmax-like rows: [peak] at each step's class, the rest spread evenly.
Float32List _logits(
  List<int> classesPerStep,
  int classes, {
  double peak = 0.9,
}) {
  final data = Float32List(classesPerStep.length * classes);
  final rest = (1 - peak) / (classes - 1);
  for (var t = 0; t < classesPerStep.length; t++) {
    for (var c = 0; c < classes; c++) {
      data[t * classes + c] = c == classesPerStep[t] ? peak : rest;
    }
  }
  return data;
}

TextBox _axisBox(double x0, double y0, double x1, double y1) => TextBox(
  topLeft: (x: x0, y: y0),
  topRight: (x: x1, y: y0),
  bottomRight: (x: x1, y: y1),
  bottomLeft: (x: x0, y: y1),
  score: 0.9,
);

void main() {
  group('bundled model assets', () {
    test('match the recorded SHA-256 digests (ocr-spike.md)', () {
      const expected = {
        'pp_ocrv5_mobile_det.onnx':
            'a431985659dc921974177a95adcfbb90fd9e51989a5e04d70d0b75f597b6e61d',
        'th_pp_ocrv5_mobile_rec.onnx':
            '27618be66018f8598ac0a526a593f9f1cebf794e7eded93428e8fb016e537f5f',
        'th_pp_ocrv5_dict.txt':
            '57f5406f94bb6688fb7077f7be65f08bbd71cecf48c01ea26c522cb5c4836b7a',
      };
      final files = Directory('assets/ocr').listSync().whereType<File>();
      expect(
        files.map((f) => f.uri.pathSegments.last).toSet(),
        expected.keys.toSet(),
      );
      for (final MapEntry(key: name, value: digest) in expected.entries) {
        final bytes = File('assets/ocr/$name').readAsBytesSync();
        expect(sha256Hex(bytes), digest, reason: name);
      }
    });

    test('the Thai dictionary has 524 single characters incl. Thai digits', () {
      final dictionary = _dictionary();
      expect(dictionary, hasLength(524));
      expect(dictionary.every((c) => c.runes.length == 1), isTrue);
      for (final c in ['ก', 'ำ', '่', '฿', '0', 'A', '๐', '๙', ',', '.']) {
        expect(dictionary, contains(c), reason: c);
      }
      expect(dictionary, isNot(contains(' ')));
    });

    test('parseDictionary ignores one trailing newline only', () {
      expect(parseDictionary('a\nb\n'), ['a', 'b']);
      expect(parseDictionary('a\r\nb'), ['a', 'b']);
      expect(() => parseDictionary(''), throwsFormatException);
      expect(() => parseDictionary('a\n\nb'), throwsFormatException);
      expect(() => parseDictionary('ab\nc'), throwsFormatException);
    });
  });

  group('detection resize and normalisation', () {
    test('long side at most 960, each side a multiple of 32, no upscale', () {
      expect(detectionSize(1080, 2400), (width: 448, height: 960));
      expect(detectionSize(2400, 1080), (width: 960, height: 448));
      expect(detectionSize(1080, 1920), (width: 544, height: 960));
      expect(detectionSize(100, 50), (width: 96, height: 64));
      expect(detectionSize(10, 5), (width: 32, height: 32));
      // Rounding to 32 may enlarge a side slightly (48 → 64).
      expect(detectionSize(48, 32), (width: 64, height: 32));
    });

    test('BGR channel order with the ImageNet mean and std', () {
      final tensor = detectionInput(_solid(64, 32, 255, 128, 0));
      expect(tensor.shape, [1, 3, 32, 64]);
      expect(tensor.data, hasLength(3 * 32 * 64));
      // Channel 0 is blue, 1 green, 2 red (PaddleOCR decodes BGR).
      expect(_at(tensor, 0, 5, 5), closeTo((0 - 0.485) / 0.229, 1e-5));
      expect(_at(tensor, 1, 5, 5), closeTo((128 / 255 - 0.456) / 0.224, 1e-5));
      expect(_at(tensor, 2, 5, 5), closeTo((1 - 0.406) / 0.225, 1e-5));
    });

    test('bilinear resize samples pixel centres', () {
      // 48 wide, black then white from x = 24, resized to 64 wide: output
      // x samples source 0.75x − 0.125.
      final image = _solid(48, 32, 0, 0, 0);
      _fill(image, 24, 0, 48, 32, 255);
      final tensor = detectionInput(image);
      expect(tensor.shape, [1, 3, 32, 64]);
      double grey(int x) => _at(tensor, 1, x, 16) * 0.224 + 0.456;
      expect(grey(0), closeTo(0, 1e-5));
      expect(grey(31), closeTo(0.125, 1e-5)); // source 23.125
      expect(grey(32), closeTo(0.875, 1e-5)); // source 23.875
      expect(grey(63), closeTo(1, 1e-5));
    });

    test('large images are box-halved before the bilinear step', () {
      // 1-pixel stripes would alias under plain bilinear sampling; a
      // 2×2 box average (rounded) yields uniform grey 128.
      final image = _solid(2048, 1024, 0, 0, 0);
      for (var x = 0; x < 2048; x += 2) {
        _fill(image, x, 0, x + 1, 1024, 255);
      }
      final tensor = detectionInput(image);
      expect(tensor.shape, [1, 3, 480, 960]);
      for (final x in [0, 1, 2, 3, 500, 959]) {
        expect(
          _at(tensor, 1, x, 100) * 0.224 + 0.456,
          closeTo(128 / 255, 1e-5),
        );
      }
    });

    test('rejects pixel buffers of the wrong length', () {
      expect(
        () => OcrImage(width: 2, height: 2, rgba: Uint8List(15)),
        throwsArgumentError,
      );
      expect(
        () => OcrImage(width: 0, height: 2, rgba: Uint8List(0)),
        throwsArgumentError,
      );
    });
  });

  group('DB post-processing on synthetic probability maps', () {
    test('an upright region becomes one unclipped box in image pixels', () {
      final map = _map(
        100,
        60,
        (x, y) => x >= 10 && x < 50 && y >= 20 && y < 30,
      );
      final boxes = detectTextBoxes(
        map,
        mapWidth: 100,
        mapHeight: 60,
        imageWidth: 200,
        imageHeight: 120,
      );
      expect(boxes, hasLength(1));
      final box = boxes.single;
      // 40×10 region, unclip distance 40·10·1.5 / (2·50) = 6 → 52×22,
      // centred at (30, 25), scaled ×2.
      expect(box.score, closeTo(0.9, 1e-6));
      expect(box.topLeft.x, closeTo(8, 1e-6));
      expect(box.topLeft.y, closeTo(28, 1e-6));
      expect(box.topRight.x, closeTo(112, 1e-6));
      expect(box.topRight.y, closeTo(28, 1e-6));
      expect(box.bottomRight.x, closeTo(112, 1e-6));
      expect(box.bottomRight.y, closeTo(72, 1e-6));
      expect(box.bottomLeft.x, closeTo(8, 1e-6));
      expect(box.bottomLeft.y, closeTo(72, 1e-6));
      expect(box.centerY, closeTo(50, 1e-6));
      expect(box.textHeight, closeTo(44, 1e-6));
    });

    test('a tall region keeps width and height (no quarter-turn swap)', () {
      final map = _map(
        60,
        100,
        (x, y) => x >= 20 && x < 30 && y >= 10 && y < 50,
      );
      final box = detectTextBoxes(
        map,
        mapWidth: 60,
        mapHeight: 100,
        imageWidth: 60,
        imageHeight: 100,
      ).single;
      expect(box.topLeft.x, closeTo(14, 1e-6));
      expect(box.topLeft.y, closeTo(4, 1e-6));
      expect(box.bottomRight.x, closeTo(36, 1e-6));
      expect(box.bottomRight.y, closeTo(56, 1e-6));
    });

    test('a rotated region yields its angle and size', () {
      const angle = 20 * math.pi / 180;
      final c = math.cos(angle);
      final s = math.sin(angle);
      final map = _map(120, 100, (x, y) {
        final dx = x + 0.5 - 60;
        final dy = y + 0.5 - 50;
        final u = dx * c + dy * s;
        final v = -dx * s + dy * c;
        return u.abs() < 30 && v.abs() < 6;
      });
      final box = detectTextBoxes(
        map,
        mapWidth: 120,
        mapHeight: 100,
        imageWidth: 120,
        imageHeight: 100,
      ).single;
      final measured = math.atan2(
        box.topRight.y - box.topLeft.y,
        box.topRight.x - box.topLeft.x,
      );
      expect(measured * 180 / math.pi, closeTo(20, 2));
      final width = math.sqrt(
        math.pow(box.topRight.x - box.topLeft.x, 2) +
            math.pow(box.topRight.y - box.topLeft.y, 2),
      );
      // About 61×13 after pixel squares, unclipped by about 8 on each side.
      expect(width, closeTo(76, 4));
      expect(box.textHeight, closeTo(28, 4));
      expect(box.centerX, closeTo(60, 1));
      expect(box.centerY, closeTo(50, 1));
    });

    test('low-scoring, tiny and below-threshold regions are dropped', () {
      final map = Float32List(100 * 60);
      void paint(int x0, int y0, int x1, int y1, double p) {
        for (var y = y0; y < y1; y++) {
          for (var x = x0; x < x1; x++) {
            map[y * 100 + x] = p;
          }
        }
      }

      paint(5, 5, 45, 15, 0.5); // above 0.3 but mean score below 0.6
      paint(60, 5, 62, 7, 0.95); // 2×2: side below 3
      paint(5, 30, 45, 40, 0.29); // below the 0.3 threshold
      paint(50, 40, 90, 50, 0.8); // kept
      final boxes = detectTextBoxes(
        map,
        mapWidth: 100,
        mapHeight: 60,
        imageWidth: 100,
        imageHeight: 60,
      );
      expect(boxes, hasLength(1));
      expect(boxes.single.centerX, closeTo(70, 1e-6));
      expect(boxes.single.score, closeTo(0.8, 1e-6));
    });

    test('diagonal neighbours belong to the same region (8-connected)', () {
      final map = _map(
        40,
        40,
        (x, y) =>
            (x >= 5 && x < 15 && y >= 5 && y < 15) ||
            (x >= 15 && x < 25 && y >= 15 && y < 25),
      );
      expect(
        detectTextBoxes(
          map,
          mapWidth: 40,
          mapHeight: 40,
          imageWidth: 40,
          imageHeight: 40,
        ),
        hasLength(1),
      );
    });

    test('rejects a map whose length does not match its size', () {
      expect(
        () => detectTextBoxes(
          Float32List(10),
          mapWidth: 4,
          mapHeight: 4,
          imageWidth: 4,
          imageHeight: 4,
        ),
        throwsArgumentError,
      );
    });
  });

  group('recognition crop', () {
    test('height 48, width from the aspect ratio, padded to 320', () {
      final image = _solid(200, 100, 255, 255, 255);
      _fill(image, 20, 40, 70, 60, 0); // left half of the box is black
      final tensor = recognitionInput(image, _axisBox(20, 40, 120, 60));
      // 100×20 box → 240 wide at height 48, zero-padded to 320.
      expect(tensor.shape, [1, 3, 48, 320]);
      for (final c in [0, 1, 2]) {
        expect(_at(tensor, c, 10, 24), closeTo(-1, 1e-5));
        expect(_at(tensor, c, 230, 24), closeTo(1, 1e-5));
        expect(_at(tensor, c, 250, 24), 0);
        expect(_at(tensor, c, 319, 47), 0);
      }
    });

    test('channels are BGR', () {
      final image = _solid(100, 20, 255, 0, 0); // red
      final tensor = recognitionInput(image, _axisBox(0, 0, 100, 20));
      expect(_at(tensor, 0, 50, 24), closeTo(-1, 1e-5)); // blue
      expect(_at(tensor, 2, 50, 24), closeTo(1, 1e-5)); // red
    });

    test('a tall crop is turned a quarter counter-clockwise', () {
      final image = _solid(100, 200, 255, 255, 255);
      _fill(image, 40, 20, 60, 70, 0); // top half of the box is black
      final tensor = recognitionInput(image, _axisBox(40, 20, 60, 120));
      expect(tensor.shape, [1, 3, 48, 320]);
      // The box top reads first (left), as PaddleOCR's rot90.
      expect(_at(tensor, 1, 10, 24), closeTo(-1, 1e-5));
      expect(_at(tensor, 1, 230, 24), closeTo(1, 1e-5));
    });

    test('very wide crops are capped at 3200', () {
      final image = _solid(4100, 20, 255, 255, 255);
      final tensor = recognitionInput(image, _axisBox(0, 0, 4000, 10));
      expect(tensor.shape, [1, 3, 48, 3200]);
    });
  });

  group('CTC greedy decoding with the Thai dictionary', () {
    final dictionary = _dictionary();
    final classes = dictionary.length + 2;
    int id(String c) {
      if (c == ' ') return classes - 1;
      final i = dictionary.indexOf(c);
      if (i < 0) throw StateError('not in dictionary: $c');
      return i + 1;
    }

    test('collapses repeats, drops blanks and maps the space class', () {
      const text = 'จำนวนเงิน ๑,๒๕๐.๐๐ บาท';
      final steps = <int>[0];
      final chars = text.split('');
      for (var i = 0; i < chars.length; i++) {
        final c = id(chars[i]);
        steps.addAll([c, c]); // each character spans two frames
        // A blank separates equal neighbours (นน, ๐๐) so both survive.
        if (i + 1 < chars.length && chars[i + 1] == chars[i]) steps.add(0);
      }
      steps.add(0);
      final decoded = ctcGreedyDecode(
        _logits(steps, classes),
        steps: steps.length,
        classes: classes,
        dictionary: dictionary,
      );
      expect(decoded.text, text);
      expect(decoded.confidence, closeTo(0.9, 1e-6));
    });

    test('repeats without a blank collapse to one character', () {
      final steps = [id('1'), id('1'), id('1'), 0, id('1')];
      final decoded = ctcGreedyDecode(
        _logits(steps, classes),
        steps: steps.length,
        classes: classes,
        dictionary: dictionary,
      );
      expect(decoded.text, '11');
    });

    test('confidence is the mean peak of the emitted characters', () {
      final data = Float32List(3 * classes)
        ..[0 * classes + id('A')] = 0.8
        ..[1 * classes + 0] = 0.99
        ..[2 * classes + id('B')] = 0.6;
      final decoded = ctcGreedyDecode(
        data,
        steps: 3,
        classes: classes,
        dictionary: dictionary,
      );
      expect(decoded.text, 'AB');
      expect(decoded.confidence, closeTo(0.7, 1e-6));
    });

    test('only blanks decode to empty text with zero confidence', () {
      final decoded = ctcGreedyDecode(
        _logits([0, 0, 0], classes),
        steps: 3,
        classes: classes,
        dictionary: dictionary,
      );
      expect(decoded.text, isEmpty);
      expect(decoded.confidence, 0);
    });

    test('rejects a class count that does not fit the dictionary', () {
      expect(
        () => ctcGreedyDecode(
          Float32List(10 * 5),
          steps: 10,
          classes: 5,
          dictionary: dictionary,
        ),
        throwsArgumentError,
      );
      expect(
        () => ctcGreedyDecode(
          Float32List(7),
          steps: 2,
          classes: classes,
          dictionary: dictionary,
        ),
        throwsArgumentError,
      );
    });
  });

  group('line ordering', () {
    RecognizedLine line(
      String text,
      double x0,
      double y0,
      double x1,
      double y1, {
      double confidence = 0.9,
    }) => RecognizedLine(_axisBox(x0, y0, x1, y1), text, confidence);

    test('rows top to bottom; boxes in a row left to right, space-joined', () {
      final lines = orderLines([
        line('1,250.00 บาท', 700, 402, 1000, 442),
        line('SYNTHETIC-A TEST SLIP', 70, 100, 600, 140),
        line('จำนวนเงิน', 70, 400, 300, 440),
        line('เลขที่รายการ:', 70, 500, 330, 540),
        line('SYN000000001', 720, 505, 1000, 545),
      ]);
      expect(lines, [
        'SYNTHETIC-A TEST SLIP',
        'จำนวนเงิน 1,250.00 บาท',
        'เลขที่รายการ: SYN000000001',
      ]);
    });

    test('boxes more than half a text height apart are separate rows', () {
      final lines = orderLines([
        line('b', 0, 121, 50, 161),
        line('a', 100, 100, 150, 140),
      ]);
      expect(lines, ['a', 'b']);
    });

    test('a skewed photo keeps each label with its value', () {
      // The whole slip is rotated 3°: a value 700 px right of its label
      // sits about 37 px lower, more than half the 40 px text height.
      const skew = 3 * math.pi / 180;
      RecognizedLine rotated(
        String text,
        double x0,
        double y0,
        double x1,
        double y1,
      ) {
        OcrPoint r(double x, double y) => (
          x: x * math.cos(skew) - y * math.sin(skew),
          y: x * math.sin(skew) + y * math.cos(skew),
        );
        return RecognizedLine(
          TextBox(
            topLeft: r(x0, y0),
            topRight: r(x1, y0),
            bottomRight: r(x1, y1),
            bottomLeft: r(x0, y1),
            score: 0.9,
          ),
          text,
          0.9,
        );
      }

      final lines = orderLines([
        rotated('1,250.00 บาท', 760, 400, 1000, 440),
        rotated('จำนวนเงิน', 70, 400, 300, 440),
        rotated('0.00 บาท', 860, 460, 1000, 500),
        rotated('ค่าธรรมเนียม', 70, 460, 330, 500),
      ]);
      expect(lines, ['จำนวนเงิน 1,250.00 บาท', 'ค่าธรรมเนียม 0.00 บาท']);
    });

    test('low-confidence and empty lines are dropped', () {
      final lines = orderLines([
        line('kept', 0, 0, 100, 40),
        line('noise', 0, 100, 100, 140, confidence: 0.49),
        line('', 0, 200, 100, 240),
      ]);
      expect(lines, ['kept']);
    });

    test('RecognizedLine and TextBox never print recognised text', () {
      final l = line('จำนวนเงิน 1,250.00 บาท', 0, 0, 10, 10);
      expect(l.toString(), isNot(contains('1,250')));
      expect(l.toString(), isNot(contains('จำนวน')));
    });
  });
}
