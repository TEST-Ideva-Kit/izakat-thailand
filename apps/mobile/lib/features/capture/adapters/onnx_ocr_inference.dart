/// [OcrInference] over `flutter_onnxruntime` (ONNX Runtime 1.28.0) with the
/// bundled PaddleOCR models (spike approved 2026-10-22; provenance, licences
/// and SHA-256 digests in
/// `specs/005-capture-recovery/validation/ocr-spike.md`).
///
/// The models are Flutter assets; the plugin copies each one to the app's
/// temporary directory once and opens it from there. Sessions use the CPU
/// execution provider only: no remote (Azure) provider, no model download.
library;

import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'paddle_ocr.dart';
import 'paddle_ocr_pipeline.dart';

const String detectionModelAsset = 'assets/ocr/pp_ocrv5_mobile_det.onnx';
const String recognitionModelAsset = 'assets/ocr/th_pp_ocrv5_mobile_rec.onnx';
const String recognitionDictionaryAsset = 'assets/ocr/th_pp_ocrv5_dict.txt';

/// Session options for both models: CPU only.
OrtSessionOptions ocrSessionOptions() =>
    OrtSessionOptions(providers: [OrtProvider.CPU]);

/// Opens both bundled models and reads the dictionary. Throws when an
/// asset is missing or a session cannot be created.
Future<PaddleOcrModels> loadBundledPaddleModels() async {
  final runtime = OnnxRuntime();
  final dictionary = parseDictionary(
    await rootBundle.loadString(recognitionDictionaryAsset, cache: false),
  );
  final detection = await runtime.createSessionFromAsset(
    detectionModelAsset,
    options: ocrSessionOptions(),
  );
  final OrtSession recognition;
  try {
    recognition = await runtime.createSessionFromAsset(
      recognitionModelAsset,
      options: ocrSessionOptions(),
    );
  } on Object {
    await detection.close();
    rethrow;
  }
  return PaddleOcrModels(_OnnxOcrInference(detection, recognition), dictionary);
}

final class _OnnxOcrInference implements OcrInference {
  _OnnxOcrInference(this._detection, this._recognition);

  final OrtSession _detection;
  final OrtSession _recognition;

  @override
  Future<Float32List> detect(OcrTensor input) async =>
      (await _run(_detection, input)).data;

  @override
  Future<({Float32List data, int steps, int classes})> recognize(
    OcrTensor input,
  ) async {
    final (:data, :shape) = await _run(_recognition, input);
    if (shape.length != 3 || shape[0] != 1) {
      throw StateError('Unexpected recognition output');
    }
    return (data: data, steps: shape[1], classes: shape[2]);
  }

  /// Runs one single-input, single-output session and releases every
  /// native value, whatever the outcome.
  static Future<({Float32List data, List<int> shape})> _run(
    OrtSession session,
    OcrTensor input,
  ) async {
    final value = await OrtValue.fromList(input.data, input.shape);
    Map<String, OrtValue> outputs = const {};
    try {
      outputs = await session.run({session.inputNames.single: value});
      final output = outputs.values.single;
      final data = await output.asFlattenedList();
      return (
        data: data is Float32List
            ? data
            : Float32List.fromList([
                for (final v in data) (v as num).toDouble(),
              ]),
        shape: output.shape,
      );
    } finally {
      await value.dispose();
      for (final output in outputs.values) {
        await output.dispose();
      }
    }
  }
}
