/// The approved `image_picker` adapter (005 T028; user decision
/// 2026-10-22): the system photo picker or the camera behind
/// [ImageSourcePort].
///
/// - The system pickers need no photo-library permission (Android photo
///   picker, iOS `PHPickerViewController`); no metadata is requested and
///   nothing is resized or re-encoded. The app declares no `CAMERA`
///   permission, so Android hands the capture to the camera app.
/// - The media type comes from the leading bytes and must be on the
///   attachment allowlist; the file name and the platform's type are not
///   trusted. The 15 MiB cap is checked before the file is read.
/// - The plugin returns its own temporary copy (Android cache directory,
///   iOS temporary directory). It is deleted whatever the result. A copy
///   left by a pick the OS interrupted (Android lost data) is deleted
///   before the next pick and never imported.
/// - Plugin errors map to typed outcomes without their messages. The
///   pickers report no "limited" or "revoked" state.
///
/// No network: the plugin reads local files only.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../application/ports.dart';

final class ImagePickerSource implements ImageSourcePort {
  /// The system photo picker.
  const ImagePickerSource.gallery() : _source = ImageSource.gallery;

  /// The camera app.
  const ImagePickerSource.camera() : _source = ImageSource.camera;

  final ImageSource _source;

  static ImageSourceResult _refused(ImageSourceOutcome outcome) =>
      ImageSourceRefused(outcome);

  @override
  Future<ImageSourceResult> pick() async {
    final picker = ImagePicker();
    await _discardLost(picker);
    final XFile? file;
    try {
      file = await picker.pickImage(
        source: _source,
        requestFullMetadata: false,
      );
    } on PlatformException catch (error) {
      return _refused(_outcomeOf(error.code));
    } on MissingPluginException {
      return _refused(ImageSourceOutcome.unavailable);
    }
    if (file == null) return _refused(ImageSourceOutcome.cancelled);
    try {
      return await _read(File(file.path));
    } finally {
      await _deleteQuietly(file.path);
    }
  }

  static Future<ImageSourceResult> _read(File file) async {
    try {
      if (await file.length() > maxImageBytes) {
        return _refused(ImageSourceOutcome.tooLarge);
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > maxImageBytes) {
        return _refused(ImageSourceOutcome.tooLarge);
      }
      final type = imageMediaTypeOf(bytes);
      if (bytes.isEmpty || type == null) {
        return _refused(ImageSourceOutcome.failed);
      }
      return ImagePicked(bytes, type);
    } on FileSystemException {
      return _refused(ImageSourceOutcome.failed);
    }
  }

  static ImageSourceOutcome _outcomeOf(String code) => switch (code) {
    'photo_access_denied' ||
    'camera_access_denied' ||
    'photo_access_restricted' ||
    'camera_access_restricted' => ImageSourceOutcome.permissionDenied,
    'no_available_camera' => ImageSourceOutcome.unavailable,
    _ => ImageSourceOutcome.failed,
  };

  /// Deletes copies of a pick the OS interrupted. Platforms without lost
  /// data (iOS) throw, which is ignored.
  static Future<void> _discardLost(ImagePicker picker) async {
    final LostDataResponse lost;
    try {
      lost = await picker.retrieveLostData();
    } on Object {
      return;
    }
    for (final file in {...?lost.files, ?lost.file}) {
      await _deleteQuietly(file.path);
    }
  }

  static Future<void> _deleteQuietly(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      return;
    }
  }
}

/// The allowlisted type of an image from its leading bytes, or null.
ImageMediaType? imageMediaTypeOf(Uint8List bytes) {
  bool at(int offset, List<int> expected) {
    if (bytes.length < offset + expected.length) return false;
    for (var i = 0; i < expected.length; i++) {
      if (bytes[offset + i] != expected[i]) return false;
    }
    return true;
  }

  if (at(0, const [0xFF, 0xD8, 0xFF])) return ImageMediaType.jpeg;
  if (at(0, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return ImageMediaType.png;
  }
  if (at(0, 'RIFF'.codeUnits) && at(8, 'WEBP'.codeUnits)) {
    return ImageMediaType.webp;
  }
  // ISO base media file: `ftyp` box with a HEIF/HEIC major brand.
  if (at(4, 'ftyp'.codeUnits)) {
    for (final brand in const [
      'heic',
      'heix',
      'hevc',
      'hevx',
      'heim',
      'heis',
      'mif1',
      'msf1',
    ]) {
      if (at(8, brand.codeUnits)) return ImageMediaType.heic;
    }
  }
  return null;
}
