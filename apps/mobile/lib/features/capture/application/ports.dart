/// Platform ports of the capture inbox (plan "Capture inbox design").
///
/// Every platform-dependent capability sits behind one of these ports
/// (FR-027). Results are typed, cross the boundary without exceptions and
/// carry no platform message text: the UI maps each outcome code to a
/// localized explanation, and manual entry stays available for every
/// outcome (FR-008). The image source has a package adapter
/// (`image_picker`, T028) and OCR an on-device spike adapter
/// (`flutter_onnxruntime` with bundled PaddleOCR models, T027 spike);
/// share intake and discovery do not. See
/// `specs/005-capture-recovery/package-proposals.md`.
/// Pure Dart: no Flutter, IO or network dependency.
library;

import 'dart:typed_data';

import '../domain/capture_item.dart';
import '../domain/slip_templates.dart';

/// Largest image accepted as an attachment (15 MiB, D-07).
const int maxImageBytes = 15 * 1024 * 1024;

/// The attachment media-type allowlist (data-model `attachments`).
enum ImageMediaType {
  jpeg('image/jpeg'),
  png('image/png'),
  heic('image/heic'),
  webp('image/webp');

  const ImageMediaType(this.mimeType);

  final String mimeType;

  /// The allowlisted type for an exact lowercase [mimeType], or null.
  static ImageMediaType? fromMimeType(String mimeType) {
    for (final type in values) {
      if (type.mimeType == mimeType) return type;
    }
    return null;
  }
}

/// Why an image source returned no image.
enum ImageSourceOutcome {
  /// The user closed the picker or share sheet without choosing.
  cancelled,

  /// Access was refused.
  permissionDenied,

  /// Only part of the library is accessible and nothing usable was chosen.
  permissionLimited,

  /// Access was withdrawn while the source was in use.
  permissionRevoked,

  /// No adapter is available in this build.
  unavailable,

  /// The image exceeds [maxImageBytes]; nothing was read into the inbox.
  tooLarge,

  /// Any other failure.
  failed,
}

/// Result of a picker, share-intake or discovery request.
sealed class ImageSourceResult {
  const ImageSourceResult();
}

/// Image bytes handed over by an adapter, which has already deleted any
/// temporary copy it created.
final class ImagePicked extends ImageSourceResult {
  /// Throws [ArgumentError] for empty or oversized bytes: adapters report
  /// those as [ImageSourceOutcome.failed] or [ImageSourceOutcome.tooLarge].
  ImagePicked(this.bytes, this.mediaType) {
    if (bytes.isEmpty || bytes.length > maxImageBytes) {
      throw ArgumentError.value(bytes.length, 'bytes', 'Out of range');
    }
  }

  final Uint8List bytes;
  final ImageMediaType mediaType;

  @override
  String toString() => 'ImagePicked(${mediaType.name})';
}

/// No image, for a typed reason.
final class ImageSourceRefused extends ImageSourceResult {
  const ImageSourceRefused(this.outcome);

  final ImageSourceOutcome outcome;

  @override
  String toString() => 'ImageSourceRefused(${outcome.name})';
}

/// The system photo picker or camera (proposal `image_picker`, D-04).
abstract interface class ImageSourcePort {
  Future<ImageSourceResult> pick();
}

/// Images shared into JaiZakat from another app (proposal
/// `receive_sharing_intent`, D-04).
abstract interface class ShareIntakePort {
  Future<ImageSourceResult> receiveShared();
}

/// Optional discovery of a new slip image (proposal `photo_manager`, D-08).
/// Off by default and run only at app open (FR-008).
abstract interface class SlipDiscoveryPort {
  Future<ImageSourceResult> discover();
}

/// Identity of a text-recognition engine.
final class OcrEngineInfo {
  const OcrEngineInfo({
    required this.engineId,
    required this.engineVersion,
    required this.onDevice,
  });

  final String engineId;
  final String engineVersion;

  /// True only when recognition never leaves the device: no cloud fallback,
  /// remote inference or model download.
  final bool onDevice;

  @override
  String toString() => 'OcrEngineInfo($engineId)';
}

/// Why recognition produced no text.
enum OcrFailure {
  unavailable(OcrStatus.unavailable),
  unsupportedImage(OcrStatus.unsupportedImage),
  failed(OcrStatus.failed);

  const OcrFailure(this.status);

  /// The capture item's stored OCR status for this outcome.
  final OcrStatus status;
}

/// Result of [OcrPort.recognize].
sealed class OcrResult {
  const OcrResult();

  OcrStatus get status;
}

/// Recognised lines. Fields come only from a matched template.
final class OcrRecognized extends OcrResult {
  const OcrRecognized(
    this.text, {
    required this.engineId,
    required this.engineVersion,
  });

  final OcrText text;
  final String engineId;
  final String engineVersion;

  @override
  OcrStatus get status => OcrStatus.recognized;

  /// Never includes the recognised text, which is financial content.
  @override
  String toString() => 'OcrRecognized';
}

/// No text, for a typed reason. Every field stays `notRead`.
final class OcrNotRecognized extends OcrResult {
  const OcrNotRecognized(this.outcome);

  final OcrFailure outcome;

  @override
  OcrStatus get status => outcome.status;

  @override
  String toString() => 'OcrNotRecognized(${outcome.name})';
}

/// On-device text recognition (D-02/D-03; spike adapter `PaddleOcr`).
abstract interface class OcrPort {
  OcrEngineInfo get info;

  Future<OcrResult> recognize(Uint8List imageBytes);
}

/// Returns [port] only if it declares on-device recognition; otherwise
/// throws [StateError]. Checked with `if`, not `assert`, so the guard also
/// holds in release builds. Wire every [OcrPort] through it.
OcrPort requireOnDeviceOcr(OcrPort port) {
  if (!port.info.onDevice) {
    throw StateError('OcrPort is not on-device');
  }
  return port;
}
