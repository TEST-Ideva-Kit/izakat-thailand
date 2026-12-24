/// The approved `share_plus` adapter (005 T029; user decision 2026-10-22):
/// hands a verified backup container or an in-memory CSV report to the
/// system share sheet after an explicit user action.
///
/// The share sheet needs a file. The bytes are written to
/// `izakat_dataset/outbox/tmp/<name>` for the hand-off only, and that file
/// is deleted as soon as the sheet returns, whatever the result. On
/// Android the plugin copies the file into `<cache>/share_plus/` for its
/// `FileProvider` and clears that folder only at the next share, so the
/// copy of this file there ([pluginCopyDirectory]) is deleted too. Any
/// file left by a termination during the hand-off is removed by the
/// outbox sweep at the next launch.
///
/// The user-chosen target may send the file anywhere, which the PRD allows
/// for user-selected exports. JaiZakat itself opens no socket.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../application/ports.dart';

final class ShareSheetDelivery implements ExportDeliveryPort {
  ShareSheetDelivery({
    required String outboxTmpDirectory,
    String? pluginCopyDirectory,
  }) : _tmp = outboxTmpDirectory,
       _pluginCopies = pluginCopyDirectory;

  /// The production adapter. On Android the plugin's copy directory is
  /// `<cache>/share_plus`, the cache being path_provider's temporary
  /// directory.
  static Future<ShareSheetDelivery> forPlatform({
    required String outboxTmpDirectory,
  }) async => ShareSheetDelivery(
    outboxTmpDirectory: outboxTmpDirectory,
    pluginCopyDirectory: Platform.isAndroid
        ? p.join((await getTemporaryDirectory()).path, 'share_plus')
        : null,
  );

  /// `izakat_dataset/outbox/tmp`.
  final String _tmp;

  /// Where the share plugin copies files before sharing (Android only).
  final String? _pluginCopies;

  @override
  Future<DeliveryOutcome> deliver({
    required String name,
    required ExportMediaType mediaType,
    required Uint8List bytes,
  }) async {
    if (!isDeliverableName(name)) return DeliveryOutcome.failed;
    final file = File(p.join(_tmp, name));
    try {
      await Directory(_tmp).create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: mediaType.mimeType)],
          // Required on iPad, ignored elsewhere.
          sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1),
        ),
      );
      return switch (result.status) {
        ShareResultStatus.success => DeliveryOutcome.delivered,
        ShareResultStatus.dismissed => DeliveryOutcome.cancelled,
        // The sheet was shown with the file, but the platform could not
        // report the user's choice.
        ShareResultStatus.unavailable => DeliveryOutcome.delivered,
      };
    } on MissingPluginException {
      return DeliveryOutcome.notAvailableInThisBuild;
    } on Object {
      return DeliveryOutcome.failed;
    } finally {
      await _deleteQuietly(file.path);
      if (_pluginCopies case final copies?) {
        await _deleteQuietly(p.join(copies, name));
      }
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
