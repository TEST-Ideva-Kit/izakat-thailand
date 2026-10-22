/// The default [ExportDeliveryPort] when the approved `ShareSheetDelivery`
/// is not wired (host tests).
///
/// Nothing leaves the app: plaintext exports are refused and backups stay
/// in the app-private outbox. It keeps no reference to the bytes, writes no
/// file and opens no socket.
library;

import 'dart:typed_data';

import '../application/ports.dart';

final class AppPrivateDelivery implements ExportDeliveryPort {
  const AppPrivateDelivery();

  @override
  Future<DeliveryOutcome> deliver({
    required String name,
    required ExportMediaType mediaType,
    required Uint8List bytes,
  }) async => DeliveryOutcome.notAvailableInThisBuild;
}
