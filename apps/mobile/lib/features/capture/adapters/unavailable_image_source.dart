/// The production picker, share-intake and discovery adapter until a
/// package or in-repo channel is approved (D-04, D-08).
///
/// Every request reports `unavailable`, so the UI says the capability is not
/// available in this build and keeps manual entry. It performs no IO and
/// opens no socket.
library;

import '../application/ports.dart';

final class UnavailableImageSource
    implements ImageSourcePort, ShareIntakePort, SlipDiscoveryPort {
  const UnavailableImageSource();

  static const ImageSourceResult _unavailable = ImageSourceRefused(
    ImageSourceOutcome.unavailable,
  );

  @override
  Future<ImageSourceResult> pick() async => _unavailable;

  @override
  Future<ImageSourceResult> receiveShared() async => _unavailable;

  @override
  Future<ImageSourceResult> discover() async => _unavailable;
}
