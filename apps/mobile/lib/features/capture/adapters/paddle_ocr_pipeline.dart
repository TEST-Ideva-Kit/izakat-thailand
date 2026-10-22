/// Pre- and post-processing for the PaddleOCR PP-OCRv5 spike (005 T027
/// spike, `specs/005-capture-recovery/validation/ocr-spike.md`).
///
/// Mirrors PaddleOCR's text-detection (DB) and text-recognition (CTC)
/// pipeline for the bundled models: resize and normalise, probability map
/// to rotated text boxes, crop and rotate each line, greedy CTC decoding
/// with the Thai dictionary, and reading-order line assembly. Every value
/// here is plain data, so the work runs in a background isolate.
/// Pure Dart: no Flutter, IO or network dependency. Nothing here prints
/// or logs; recognised text is financial content.
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// The detection input's longest side (`DetResizeForTest.resize_long`).
const int detectionMaxSide = 960;

/// Probability above which a map pixel is text (`DBPostProcess.thresh`).
const double detectionThreshold = 0.3;

/// Minimum mean probability of a kept region (`box_thresh`).
const double boxThreshold = 0.6;

/// Polygon expansion of each region (`unclip_ratio`).
const double unclipRatio = 1.5;

/// Regions with a shorter side are noise (`min_size`).
const double minBoxSide = 3;

/// At most this many regions are considered (`max_candidates`).
const int maxCandidates = 1000;

/// The recognition input height (`RecResizeImg.image_shape`).
const int recognitionHeight = 48;

/// Recognition inputs are padded to at least this width.
const int recognitionMinWidth = 320;

/// The widest recognition input (the model's dynamic-shape maximum).
const int recognitionMaxWidth = 3200;

/// Lines with a lower mean character confidence are dropped (`drop_score`).
const double minLineConfidence = 0.5;

const List<double> _mean = [0.485, 0.456, 0.406];
const List<double> _std = [0.229, 0.224, 0.225];

/// The decoded image: RGBA bytes, row-major, no padding.
final class OcrImage {
  /// Throws [ArgumentError] when [rgba] is not `width × height × 4` bytes.
  OcrImage({required this.width, required this.height, required this.rgba}) {
    if (width < 1 || height < 1 || rgba.length != width * height * 4) {
      throw ArgumentError.value(rgba.length, 'rgba', 'Does not fit the size');
    }
  }

  final int width;
  final int height;
  final Uint8List rgba;

  @override
  String toString() => 'OcrImage(${width}x$height)';
}

/// A float32 tensor and its NCHW shape.
final class OcrTensor {
  const OcrTensor(this.data, this.shape);

  final Float32List data;
  final List<int> shape;

  @override
  String toString() => 'OcrTensor($shape)';
}

typedef OcrPoint = ({double x, double y});

/// A detected text line as a rotated rectangle in image pixels. The top
/// edge runs from [topLeft] to [topRight] in reading direction.
final class TextBox {
  const TextBox({
    required this.topLeft,
    required this.topRight,
    required this.bottomRight,
    required this.bottomLeft,
    required this.score,
  });

  final OcrPoint topLeft;
  final OcrPoint topRight;
  final OcrPoint bottomRight;
  final OcrPoint bottomLeft;

  /// Mean text probability of the detected region.
  final double score;

  double get centerX =>
      (topLeft.x + topRight.x + bottomRight.x + bottomLeft.x) / 4;
  double get centerY =>
      (topLeft.y + topRight.y + bottomRight.y + bottomLeft.y) / 4;

  double get width => _distance(topLeft, topRight);
  double get height => _distance(topLeft, bottomLeft);

  /// The shorter side: the text height of a horizontal or vertical line.
  double get textHeight => math.min(width, height);

  @override
  String toString() => 'TextBox';
}

double _distance(OcrPoint a, OcrPoint b) =>
    math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

/// Parses the one-character-per-line recognition dictionary. Throws
/// [FormatException] for an empty file, an empty line or a line that is not
/// exactly one character.
List<String> parseDictionary(String text) {
  final lines = text.replaceAll('\r\n', '\n').split('\n');
  if (lines.isNotEmpty && lines.last.isEmpty) lines.removeLast();
  if (lines.isEmpty || lines.any((line) => line.runes.length != 1)) {
    throw const FormatException('Invalid recognition dictionary');
  }
  return List.unmodifiable(lines);
}

/// The detection input size: the longest side scaled down to at most
/// [detectionMaxSide] (never up), then each side rounded half up to a
/// multiple of 32, at least 32.
({int width, int height}) detectionSize(int width, int height) {
  final ratio = math.min(1.0, detectionMaxSide / math.max(width, height));
  int side(int value) => math.max(32, (value * ratio / 32 + 0.5).floor() * 32);
  return (width: side(width), height: side(height));
}

/// The detection input `[1, 3, h, w]`: BGR channels, `(v/255 − mean)/std`.
/// Images at least twice the target size are first halved with a 2×2 box
/// average (rounded) so bilinear sampling does not alias.
OcrTensor detectionInput(OcrImage image) {
  final size = detectionSize(image.width, image.height);
  var source = image;
  while (source.width ~/ 2 >= size.width && source.height ~/ 2 >= size.height) {
    source = _halve(source);
  }
  final data = Float32List(3 * size.width * size.height);
  _sample(
    source,
    data,
    outWidth: size.width,
    outHeight: size.height,
    stride: size.width,
    origin: (x: 0, y: 0),
    rowEnd: (x: source.width.toDouble(), y: 0),
    columnEnd: (x: 0, y: source.height.toDouble()),
    normalise: (channel, value) =>
        (value / 255 - _mean[channel]) / _std[channel],
  );
  return OcrTensor(data, [1, 3, size.height, size.width]);
}

OcrImage _halve(OcrImage image) {
  final width = image.width ~/ 2;
  final height = image.height ~/ 2;
  final src = image.rgba;
  final out = Uint8List(width * height * 4);
  final row = image.width * 4;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final a = (2 * y * image.width + 2 * x) * 4;
      final o = (y * width + x) * 4;
      for (var c = 0; c < 4; c++) {
        out[o + c] =
            (src[a + c] +
                src[a + 4 + c] +
                src[a + row + c] +
                src[a + row + 4 + c] +
                2) >>
            2;
      }
    }
  }
  return OcrImage(width: width, height: height, rgba: out);
}

/// Samples [image] bilinearly (edge-clamped) over the parallelogram from
/// [origin] along [rowEnd] (x) and [columnEnd] (y), writing BGR planes of
/// `outWidth × outHeight` into [out] with row length [stride]. Pixel
/// centres map to pixel centres, as OpenCV's resize and warp.
void _sample(
  OcrImage image,
  Float32List out, {
  required int outWidth,
  required int outHeight,
  required int stride,
  required OcrPoint origin,
  required OcrPoint rowEnd,
  required OcrPoint columnEnd,
  required double Function(int channel, double value) normalise,
}) {
  final w = image.width;
  final h = image.height;
  final px = image.rgba;
  final plane = stride * outHeight;
  final ux = (rowEnd.x - origin.x) / outWidth;
  final uy = (rowEnd.y - origin.y) / outWidth;
  final vx = (columnEnd.x - origin.x) / outHeight;
  final vy = (columnEnd.y - origin.y) / outHeight;
  for (var y = 0; y < outHeight; y++) {
    for (var x = 0; x < outWidth; x++) {
      final sx = (origin.x + (x + 0.5) * ux + (y + 0.5) * vx - 0.5).clamp(
        0.0,
        w - 1.0,
      );
      final sy = (origin.y + (x + 0.5) * uy + (y + 0.5) * vy - 0.5).clamp(
        0.0,
        h - 1.0,
      );
      final x0 = sx.floor();
      final y0 = sy.floor();
      final x1 = math.min(x0 + 1, w - 1);
      final y1 = math.min(y0 + 1, h - 1);
      final fx = sx - x0;
      final fy = sy - y0;
      final i00 = (y0 * w + x0) * 4;
      final i01 = (y0 * w + x1) * 4;
      final i10 = (y1 * w + x0) * 4;
      final i11 = (y1 * w + x1) * 4;
      final o = y * stride + x;
      // BGR: output channel c reads RGBA channel 2 − c.
      for (var c = 0; c < 3; c++) {
        final s = 2 - c;
        final top = px[i00 + s] * (1 - fx) + px[i01 + s] * fx;
        final bottom = px[i10 + s] * (1 - fx) + px[i11 + s] * fx;
        out[c * plane + o] = normalise(c, top * (1 - fy) + bottom * fy);
      }
    }
  }
}

/// Text boxes from a DB probability map of `mapWidth × mapHeight`, in the
/// pixels of the `imageWidth × imageHeight` image the map was made from.
///
/// Pixels above [detectionThreshold] form 8-connected regions. Each region
/// with a mean probability of at least [boxThreshold] becomes its
/// minimum-area rectangle, expanded on every side by
/// `area × unclipRatio / perimeter`. Regions with a side under
/// [minBoxSide] (before expansion) or [minBoxSide] + 2 (after) are noise.
/// Throws [ArgumentError] when the map length does not fit its size.
List<TextBox> detectTextBoxes(
  Float32List probability, {
  required int mapWidth,
  required int mapHeight,
  required int imageWidth,
  required int imageHeight,
}) {
  if (mapWidth < 1 ||
      mapHeight < 1 ||
      probability.length != mapWidth * mapHeight) {
    throw ArgumentError.value(probability.length, 'probability', 'Bad size');
  }
  final scaleX = imageWidth / mapWidth;
  final scaleY = imageHeight / mapHeight;
  final threshold = Float32List.fromList([detectionThreshold])[0];
  final visited = Uint8List(mapWidth * mapHeight);
  final stack = Int32List(mapWidth * mapHeight);
  final boxes = <TextBox>[];
  var candidates = 0;
  for (var start = 0; start < probability.length; start++) {
    if (visited[start] != 0 || !(probability[start] > threshold)) continue;
    if (++candidates > maxCandidates) break;
    // Flood fill, tracking each row's leftmost and rightmost pixel: only
    // those can lie on the region's convex hull.
    final rowMin = <int, int>{};
    final rowMax = <int, int>{};
    var sum = 0.0;
    var count = 0;
    var top = 0;
    stack[top++] = start;
    visited[start] = 1;
    while (top > 0) {
      final i = stack[--top];
      final x = i % mapWidth;
      final y = i ~/ mapWidth;
      sum += probability[i];
      count++;
      if (x < (rowMin[y] ?? mapWidth)) rowMin[y] = x;
      if (x > (rowMax[y] ?? -1)) rowMax[y] = x;
      for (var dy = -1; dy <= 1; dy++) {
        final ny = y + dy;
        if (ny < 0 || ny >= mapHeight) continue;
        for (var dx = -1; dx <= 1; dx++) {
          final nx = x + dx;
          if (nx < 0 || nx >= mapWidth) continue;
          final n = ny * mapWidth + nx;
          if (visited[n] == 0 && probability[n] > threshold) {
            visited[n] = 1;
            stack[top++] = n;
          }
        }
      }
    }
    final score = sum / count;
    if (count < 4 || score < boxThreshold) continue;
    final corners = <OcrPoint>[
      for (final MapEntry(key: y, value: x) in rowMin.entries) ...[
        (x: x.toDouble(), y: y.toDouble()),
        (x: x.toDouble(), y: y + 1.0),
      ],
      for (final MapEntry(key: y, value: x) in rowMax.entries) ...[
        (x: x + 1.0, y: y.toDouble()),
        (x: x + 1.0, y: y + 1.0),
      ],
    ];
    final rect = _minAreaRect(_convexHull(corners));
    if (math.min(rect.width, rect.height) < minBoxSide) continue;
    final d =
        rect.width *
        rect.height *
        unclipRatio /
        (2 * (rect.width + rect.height));
    final width = rect.width + 2 * d;
    final height = rect.height + 2 * d;
    if (math.min(width, height) < minBoxSide + 2) continue;
    final c = math.cos(rect.angle);
    final s = math.sin(rect.angle);
    OcrPoint corner(double u, double v) => (
      x: (rect.cx + u * c - v * s) * scaleX,
      y: (rect.cy + u * s + v * c) * scaleY,
    );
    boxes.add(
      TextBox(
        topLeft: corner(-width / 2, -height / 2),
        topRight: corner(width / 2, -height / 2),
        bottomRight: corner(width / 2, height / 2),
        bottomLeft: corner(-width / 2, height / 2),
        score: score,
      ),
    );
  }
  return boxes;
}

double _cross(OcrPoint o, OcrPoint a, OcrPoint b) =>
    (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);

/// Andrew's monotone chain.
List<OcrPoint> _convexHull(List<OcrPoint> points) {
  final sorted = points.toSet().toList()
    ..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
  if (sorted.length <= 2) return sorted;
  final lower = <OcrPoint>[];
  for (final p in sorted) {
    while (lower.length >= 2 &&
        _cross(lower[lower.length - 2], lower.last, p) <= 0) {
      lower.removeLast();
    }
    lower.add(p);
  }
  final upper = <OcrPoint>[];
  for (final p in sorted.reversed) {
    while (upper.length >= 2 &&
        _cross(upper[upper.length - 2], upper.last, p) <= 0) {
      upper.removeLast();
    }
    upper.add(p);
  }
  return [
    ...lower.sublist(0, lower.length - 1),
    ...upper.sublist(0, upper.length - 1),
  ];
}

/// The minimum-area rectangle of a convex hull (one side lies on a hull
/// edge), with its angle normalised to (−45°, 45°] so the width runs in
/// reading direction.
({double cx, double cy, double width, double height, double angle})
_minAreaRect(List<OcrPoint> hull) {
  var bestArea = double.infinity;
  var angle = 0.0;
  var u0 = 0.0, u1 = 0.0, v0 = 0.0, v1 = 0.0;
  for (var i = 0; i < hull.length; i++) {
    final a = hull[i];
    final b = hull[(i + 1) % hull.length];
    final theta = math.atan2(b.y - a.y, b.x - a.x);
    final c = math.cos(theta);
    final s = math.sin(theta);
    var minU = double.infinity, maxU = -double.infinity;
    var minV = double.infinity, maxV = -double.infinity;
    for (final p in hull) {
      final u = p.x * c + p.y * s;
      final v = -p.x * s + p.y * c;
      minU = math.min(minU, u);
      maxU = math.max(maxU, u);
      minV = math.min(minV, v);
      maxV = math.max(maxV, v);
    }
    final area = (maxU - minU) * (maxV - minV);
    if (area < bestArea - 1e-9) {
      bestArea = area;
      angle = theta;
      (u0, u1, v0, v1) = (minU, maxU, minV, maxV);
    }
  }
  final c = math.cos(angle);
  final s = math.sin(angle);
  final cu = (u0 + u1) / 2;
  final cv = (v0 + v1) / 2;
  var width = u1 - u0;
  var height = v1 - v0;
  while (angle > math.pi / 4 + 1e-9) {
    angle -= math.pi / 2;
    (width, height) = (height, width);
  }
  while (angle <= -math.pi / 4 + 1e-9) {
    angle += math.pi / 2;
    (width, height) = (height, width);
  }
  return (
    cx: cu * c - cv * s,
    cy: cu * s + cv * c,
    width: width,
    height: height,
    angle: angle,
  );
}

/// The recognition input `[1, 3, 48, w]` for one line: the box cropped
/// and resized in one bilinear pass to height 48 and width
/// `ceil(48 × width / height)` (at most [recognitionMaxWidth]), BGR,
/// `(v/255 − 0.5)/0.5`, zero-padded on the right to at least
/// [recognitionMinWidth]. A box at least 1.5 times taller than wide is
/// turned a quarter counter-clockwise first, as PaddleOCR does.
OcrTensor recognitionInput(OcrImage image, TextBox box) {
  var width = box.width;
  var height = box.height;
  OcrPoint origin = box.topLeft;
  OcrPoint rowEnd = box.topRight;
  OcrPoint columnEnd = box.bottomLeft;
  if (height / math.max(width, 1e-9) >= 1.5) {
    (origin, rowEnd, columnEnd) = (box.topRight, box.bottomRight, box.topLeft);
    (width, height) = (height, width);
  }
  final resized = math.min(
    recognitionMaxWidth,
    math.max(1, (recognitionHeight * width / math.max(height, 1e-9)).ceil()),
  );
  final stride = math.max(recognitionMinWidth, resized);
  final data = Float32List(3 * recognitionHeight * stride);
  _sample(
    image,
    data,
    outWidth: resized,
    outHeight: recognitionHeight,
    stride: stride,
    origin: origin,
    rowEnd: rowEnd,
    columnEnd: columnEnd,
    normalise: (_, value) => (value / 255 - 0.5) / 0.5,
  );
  return OcrTensor(data, [1, 3, recognitionHeight, stride]);
}

/// A decoded line and its mean character confidence.
final class CtcText {
  const CtcText(this.text, this.confidence);

  final String text;
  final double confidence;

  @override
  String toString() => 'CtcText';
}

/// Greedy CTC decoding of `steps × classes` probabilities: class 0 is the
/// blank, classes 1…n are [dictionary], and the last class is a space
/// (PaddleOCR `use_space_char`). Repeats collapse unless a blank separates
/// them. Throws [ArgumentError] when the sizes do not fit the dictionary.
CtcText ctcGreedyDecode(
  Float32List probabilities, {
  required int steps,
  required int classes,
  required List<String> dictionary,
}) {
  if (classes != dictionary.length + 2 ||
      probabilities.length != steps * classes) {
    throw ArgumentError.value(classes, 'classes', 'Does not fit');
  }
  final text = StringBuffer();
  var confidence = 0.0;
  var emitted = 0;
  var previous = -1;
  for (var t = 0; t < steps; t++) {
    final row = t * classes;
    var best = 0;
    for (var c = 1; c < classes; c++) {
      if (probabilities[row + c] > probabilities[row + best]) best = c;
    }
    if (best != 0 && best != previous) {
      text.write(best == classes - 1 ? ' ' : dictionary[best - 1]);
      confidence += probabilities[row + best];
      emitted++;
    }
    previous = best;
  }
  return CtcText(
    text.toString().trim(),
    emitted == 0 ? 0 : confidence / emitted,
  );
}

/// One recognised line before ordering.
final class RecognizedLine {
  const RecognizedLine(this.box, this.text, this.confidence);

  final TextBox box;
  final String text;
  final double confidence;

  /// Never includes [text], which is financial content.
  @override
  String toString() => 'RecognizedLine';
}

/// Reading order: lines below [minLineConfidence] or empty are dropped.
/// Box centres are de-skewed by the median angle of the long boxes (at
/// least twice as wide as tall), so a slightly rotated photo keeps its rows.
/// The rest are sorted top to bottom; a box whose centre is within half a
/// text height of a row's first box joins that row, and each row's boxes
/// are joined left to right with a space (a slip's label and value become
/// one line).
List<String> orderLines(Iterable<RecognizedLine> lines) {
  final kept = [
    for (final line in lines)
      if (line.text.isNotEmpty && line.confidence >= minLineConfidence) line,
  ];
  final angles = [
    for (final line in kept)
      if (line.box.width >= 2 * line.box.height)
        math.atan2(
          line.box.topRight.y - line.box.topLeft.y,
          line.box.topRight.x - line.box.topLeft.x,
        ),
  ]..sort();
  final skew = angles.isEmpty ? 0.0 : angles[angles.length ~/ 2];
  final c = math.cos(skew);
  final s = math.sin(skew);
  double across(RecognizedLine l) => l.box.centerX * c + l.box.centerY * s;
  double down(RecognizedLine l) => -l.box.centerX * s + l.box.centerY * c;
  kept.sort((a, b) => down(a).compareTo(down(b)));
  final rows = <List<RecognizedLine>>[];
  for (final line in kept) {
    if (rows.isNotEmpty) {
      final first = rows.last.first;
      final limit = 0.5 * math.min(line.box.textHeight, first.box.textHeight);
      if ((down(line) - down(first)).abs() <= limit) {
        rows.last.add(line);
        continue;
      }
    }
    rows.add([line]);
  }
  return [
    for (final row in rows)
      (row..sort((a, b) => across(a).compareTo(across(b))))
          .map((line) => line.text)
          .join(' '),
  ];
}
