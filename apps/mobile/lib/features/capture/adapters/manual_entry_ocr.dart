/// The default [OcrPort], and the fallback of the PaddleOCR spike when its
/// models do not load (D-02, D-03).
///
/// It recognises nothing, so every field stays `notRead` and the user
/// enters values manually. It performs no IO and opens no socket.
library;

import 'dart:typed_data';

import '../application/ports.dart';

final class ManualEntryOcr implements OcrPort {
  const ManualEntryOcr();

  @override
  OcrEngineInfo get info => const OcrEngineInfo(
    engineId: 'manual-entry',
    engineVersion: '0',
    onDevice: true,
  );

  @override
  Future<OcrResult> recognize(Uint8List imageBytes) async =>
      const OcrNotRecognized(OcrFailure.unavailable);
}
