/// On-device Thai and English slip OCR with the bundled PaddleOCR
/// PP-OCRv5 mobile models (spike approved 2026-10-22, 005 T027; see
/// `specs/005-capture-recovery/validation/ocr-spike.md`).
///
/// The image is decoded with `dart:ui` and every pre- and post-processing
/// step ([paddle_ocr_pipeline.dart]) runs in a background isolate; the UI
/// isolate only awaits messages. Inference runs natively through
/// [OcrInference] on the bundled models, which are never downloaded.
/// Until the models load this port behaves exactly like [ManualEntryOcr]
/// (every field "not read"). Recognised text is returned to the caller
/// only: nothing here prints, logs or keeps it.
library;

import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../application/ports.dart';
import '../domain/slip_templates.dart';
import 'manual_entry_ocr.dart';
import 'onnx_ocr_inference.dart';
import 'paddle_ocr_pipeline.dart';

/// Native inference on the two bundled models.
abstract interface class OcrInference {
  /// The text-probability map (`height × width` of [input]'s `[1, 3, h, w]`).
  Future<Float32List> detect(OcrTensor input);

  /// Per-step class probabilities for one `[1, 3, 48, w]` line.
  Future<({Float32List data, int steps, int classes})> recognize(
    OcrTensor input,
  );
}

/// Loaded models: the inference and the recognition dictionary.
final class PaddleOcrModels {
  const PaddleOcrModels(this.inference, this.dictionary);

  final OcrInference inference;
  final List<String> dictionary;
}

/// Decodes image bytes, or returns null when they are not an image.
typedef OcrImageDecoder = Future<OcrImage?> Function(Uint8List bytes);

/// Decoded images are scaled so the longest side is at most this.
const int maxDecodeSide = 2048;

final class PaddleOcr implements OcrPort {
  PaddleOcr({required this._load, this._decode = decodeOcrImage});

  /// The production port over the bundled assets and flutter_onnxruntime.
  /// The models load on first use, not at app start.
  factory PaddleOcr.bundled() => PaddleOcr(load: loadBundledPaddleModels);

  static const String engineId = 'paddleocr-ppocrv5-mobile-th';

  /// Model revisions (Hugging Face commits), runtime and pipeline version.
  /// Change it whenever a model, the runtime or the pipeline changes.
  static const String engineVersion =
      'det-e6f4fa8+rec-1d4adbb+ort-1.28.0+pipeline-1';

  final Future<PaddleOcrModels> Function() _load;
  final OcrImageDecoder _decode;
  Future<PaddleOcrModels?>? _models;

  @override
  OcrEngineInfo get info => const OcrEngineInfo(
    engineId: engineId,
    engineVersion: engineVersion,
    onDevice: true,
  );

  @override
  Future<OcrResult> recognize(Uint8List imageBytes) async {
    // A failed load is not retried: missing or unusable models do not
    // recover within one run.
    final models = await (_models ??= _tryLoad(_load));
    if (models == null) return const ManualEntryOcr().recognize(imageBytes);
    OcrImage? image;
    try {
      image = await _decode(imageBytes);
    } on Object {
      image = null;
    }
    if (image == null) {
      return const OcrNotRecognized(OcrFailure.unsupportedImage);
    }
    try {
      return OcrRecognized(
        OcrText(await _readLines(models, image)),
        engineId: engineId,
        engineVersion: engineVersion,
      );
    } on Object {
      return const OcrNotRecognized(OcrFailure.failed);
    }
  }
}

Future<PaddleOcrModels?> _tryLoad(
  Future<PaddleOcrModels> Function() load,
) async {
  try {
    return await load();
  } on Object {
    return null;
  }
}

Future<List<String>> _readLines(PaddleOcrModels models, OcrImage image) async {
  final detection = await _detectionInput(image);
  final map = await models.inference.detect(detection);
  final crops = await _crops(image, map, detection.shape);
  final outputs = [
    for (final (_, input) in crops) await models.inference.recognize(input),
  ];
  return _lines(
    [for (final (box, _) in crops) box],
    outputs,
    models.dictionary,
  );
}

// Each Isolate.run closure is built in its own synchronous top-level
// function, so it captures only plain data, never an adapter or channel.

Future<OcrTensor> _detectionInput(OcrImage image) =>
    Isolate.run(() => detectionInput(image));

Future<List<(TextBox, OcrTensor)>> _crops(
  OcrImage image,
  Float32List map,
  List<int> shape,
) => Isolate.run(() {
  final boxes = detectTextBoxes(
    map,
    mapWidth: shape[3],
    mapHeight: shape[2],
    imageWidth: image.width,
    imageHeight: image.height,
  );
  return [for (final box in boxes) (box, recognitionInput(image, box))];
});

Future<List<String>> _lines(
  List<TextBox> boxes,
  List<({Float32List data, int steps, int classes})> outputs,
  List<String> dictionary,
) => Isolate.run(() {
  final lines = <RecognizedLine>[];
  for (var i = 0; i < boxes.length; i++) {
    final (:data, :steps, :classes) = outputs[i];
    final decoded = ctcGreedyDecode(
      data,
      steps: steps,
      classes: classes,
      dictionary: dictionary,
    );
    lines.add(RecognizedLine(boxes[i], decoded.text, decoded.confidence));
  }
  return orderLines(lines);
});

/// Decodes [bytes] with the platform codecs (JPEG, PNG, WebP; HEIC where
/// the platform supports it) to straight RGBA, scaled so the longest side
/// is at most [maxDecodeSide]. Returns null when the bytes are not an
/// image the platform can decode.
Future<OcrImage?> decodeOcrImage(Uint8List bytes) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? image;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final scale = math.min(
      1.0,
      maxDecodeSide / math.max(descriptor.width, descriptor.height),
    );
    codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (descriptor.width * scale).round()),
      targetHeight: math.max(1, (descriptor.height * scale).round()),
    );
    image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (data == null) return null;
    return OcrImage(
      width: image.width,
      height: image.height,
      rgba: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } on Object {
    return null;
  } finally {
    image?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}
