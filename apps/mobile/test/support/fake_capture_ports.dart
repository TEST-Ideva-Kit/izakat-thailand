import 'dart:typed_data';

import 'package:mobile/features/capture/application/ports.dart';

/// Scripted image source for tests. Serves the picker, share-intake and
/// discovery ports from one queue; an exhausted script reports
/// `unavailable` instead of inventing an image.
final class FakeImageSource
    implements ImageSourcePort, ShareIntakePort, SlipDiscoveryPort {
  FakeImageSource([Iterable<ImageSourceResult> results = const []])
    : _results = List.of(results);

  final List<ImageSourceResult> _results;

  /// Port methods called, in order.
  final List<String> calls = [];

  /// Appends results to the script.
  void script(Iterable<ImageSourceResult> results) => _results.addAll(results);

  Future<ImageSourceResult> _next(String call) async {
    calls.add(call);
    if (_results.isEmpty) {
      return const ImageSourceRefused(ImageSourceOutcome.unavailable);
    }
    return _results.removeAt(0);
  }

  @override
  Future<ImageSourceResult> pick() => _next('pick');

  @override
  Future<ImageSourceResult> receiveShared() => _next('receiveShared');

  @override
  Future<ImageSourceResult> discover() => _next('discover');
}

/// Scripted OCR engine for tests. On-device by default; an exhausted script
/// reports `unavailable`.
final class FakeOcr implements OcrPort {
  FakeOcr({
    Iterable<OcrResult> results = const [],
    bool onDevice = true,
    String engineId = 'fake-ocr',
    String engineVersion = '1',
  }) : _results = List.of(results),
       info = OcrEngineInfo(
         engineId: engineId,
         engineVersion: engineVersion,
         onDevice: onDevice,
       );

  final List<OcrResult> _results;

  @override
  final OcrEngineInfo info;

  /// Copies of the image bytes passed to [recognize], in order.
  final List<Uint8List> recognizedBytes = [];

  /// Appends results to the script.
  void script(Iterable<OcrResult> results) => _results.addAll(results);

  @override
  Future<OcrResult> recognize(Uint8List imageBytes) async {
    recognizedBytes.add(Uint8List.fromList(imageBytes));
    if (_results.isEmpty) return const OcrNotRecognized(OcrFailure.unavailable);
    return _results.removeAt(0);
  }
}
