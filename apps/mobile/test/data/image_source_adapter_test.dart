// 005 T028: the approved image_picker adapter (ImagePickerSource) behind
// ImageSourcePort, over a fake `plugins.flutter.io/image_picker` method
// channel (host only; the Android and iOS plugin sides run on emulators,
// T011). Every platform state maps to a port result, the media type comes
// from the bytes (allowlist), the 15 MiB cap is checked before reading,
// and the picker's temporary copy is deleted whatever the result,
// including a copy left by a pick the OS interrupted. Synthetic bytes only.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/capture/adapters/image_picker_source.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:path/path.dart' as p;

const _channel = MethodChannel('plugins.flutter.io/image_picker');

final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 9, 9, //
]);
final _webp = Uint8List.fromList([
  ...'RIFF'.codeUnits,
  1,
  0,
  0,
  0,
  ...'WEBP'.codeUnits,
  ...'VP8 '.codeUnits,
]);
Uint8List _heif(String brand) => Uint8List.fromList([
  0, 0, 0, 24, ...'ftyp'.codeUnits, ...brand.codeUnits, 0, 0, 0, 0, //
]);
final _gif = Uint8List.fromList([...'GIF89a'.codeUnits, 1, 0, 1, 0]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late List<MethodCall> calls;
  late Object? Function(MethodCall call) onPick;
  late Object? Function() onRetrieve;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('izakat_picker_');
    calls = [];
    onRetrieve = () => null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'retrieve' => onRetrieve(),
            'pickImage' => onPick(call),
            _ => throw MissingPluginException(call.method),
          };
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    await dir.delete(recursive: true);
  });

  /// Writes [bytes] where the plugin would put its temporary copy.
  String copy(List<int> bytes, [String name = 'image_picker_copy.jpg']) {
    final file = File(p.join(dir.path, name))..writeAsBytesSync(bytes);
    return file.path;
  }

  MethodCall pickCall() => calls.singleWhere((c) => c.method == 'pickImage');

  group('picked images', () {
    test('a gallery JPEG is handed over as bytes with its type; the '
        'temporary copy is deleted; nothing is resized, re-encoded or read '
        'for metadata', () async {
      final path = copy(_jpeg);
      onPick = (_) => path;
      final result = await const ImagePickerSource.gallery().pick();
      expect(result, isA<ImagePicked>());
      final picked = result as ImagePicked;
      expect(picked.bytes, _jpeg);
      expect(picked.mediaType, ImageMediaType.jpeg);
      expect(File(path).existsSync(), isFalse);
      final args = pickCall().arguments as Map<Object?, Object?>;
      expect(args['source'], 1, reason: 'ImageSource.gallery');
      expect(args['maxWidth'], isNull);
      expect(args['maxHeight'], isNull);
      expect(args['imageQuality'], isNull);
      expect(args['requestFullMetadata'], isFalse);
      // The result's text holds no path or content.
      expect('$result', 'ImagePicked(jpeg)');
    });

    test('the camera source asks for the camera', () async {
      final path = copy(_jpeg);
      onPick = (_) => path;
      final result = await const ImagePickerSource.camera().pick();
      expect((result as ImagePicked).mediaType, ImageMediaType.jpeg);
      expect((pickCall().arguments as Map<Object?, Object?>)['source'], 0);
      expect(File(path).existsSync(), isFalse);
    });

    test('the media type comes from the bytes, not the file name', () async {
      for (final (bytes, type) in [
        (_png, ImageMediaType.png),
        (_webp, ImageMediaType.webp),
        (_heif('heic'), ImageMediaType.heic),
        (_heif('heix'), ImageMediaType.heic),
        (_heif('mif1'), ImageMediaType.heic),
        (_jpeg, ImageMediaType.jpeg),
      ]) {
        final path = copy(bytes, 'named_wrongly.gif');
        onPick = (_) => path;
        final result = await const ImagePickerSource.gallery().pick();
        expect((result as ImagePicked).mediaType, type, reason: '$type');
        expect(File(path).existsSync(), isFalse);
      }
    });

    test('a type outside the allowlist, an empty file and a missing file '
        'are "failed"; every copy is deleted', () async {
      for (final bytes in [
        _gif,
        Uint8List(0),
        _heif('avif'),
        _jpeg.sublist(0, 2),
      ]) {
        final path = copy(bytes, 'image.jpg');
        onPick = (_) => path;
        expect(
          '${await const ImagePickerSource.gallery().pick()}',
          'ImageSourceRefused(failed)',
          reason: '$bytes',
        );
        expect(File(path).existsSync(), isFalse);
      }
      onPick = (_) => p.join(dir.path, 'gone.jpg');
      expect(
        '${await const ImagePickerSource.gallery().pick()}',
        'ImageSourceRefused(failed)',
      );
    });

    test('exactly 15 MiB is accepted; one byte more is "tooLarge" and its '
        'copy is deleted', () async {
      final exact = Uint8List(maxImageBytes)..setAll(0, _jpeg);
      var path = copy(exact);
      onPick = (_) => path;
      final ok = await const ImagePickerSource.gallery().pick();
      expect((ok as ImagePicked).bytes.length, maxImageBytes);
      expect(File(path).existsSync(), isFalse);

      path = copy(Uint8List(maxImageBytes + 1)..setAll(0, _jpeg));
      expect(
        '${await const ImagePickerSource.gallery().pick()}',
        'ImageSourceRefused(tooLarge)',
      );
      expect(File(path).existsSync(), isFalse);
    });
  });

  group('platform states', () {
    test('closing the picker is "cancelled"', () async {
      onPick = (_) => null;
      expect(
        '${await const ImagePickerSource.gallery().pick()}',
        'ImageSourceRefused(cancelled)',
      );
    });

    // image_picker reports no "limited" or "revoked" state: the system
    // photo pickers need no library permission, so those outcomes are not
    // produced by this adapter.
    test('each plugin error code maps to its outcome', () async {
      for (final (code, outcome) in [
        ('photo_access_denied', ImageSourceOutcome.permissionDenied),
        ('camera_access_denied', ImageSourceOutcome.permissionDenied),
        ('photo_access_restricted', ImageSourceOutcome.permissionDenied),
        ('camera_access_restricted', ImageSourceOutcome.permissionDenied),
        ('no_available_camera', ImageSourceOutcome.unavailable),
        ('already_active', ImageSourceOutcome.failed),
        ('create_error', ImageSourceOutcome.failed),
        ('anything_else', ImageSourceOutcome.failed),
      ]) {
        onPick = (_) => throw PlatformException(code: code, message: 'x');
        final result = await const ImagePickerSource.camera().pick();
        expect(result, isA<ImageSourceRefused>(), reason: code);
        expect((result as ImageSourceRefused).outcome, outcome, reason: code);
      }
    });

    test('no plugin on this platform is "unavailable"', () async {
      onPick = (call) => throw MissingPluginException(call.method);
      expect(
        '${await const ImagePickerSource.gallery().pick()}',
        'ImageSourceRefused(unavailable)',
      );
    });
  });

  group('interrupted picks', () {
    test('a copy left by a pick the OS interrupted is deleted before the '
        'next pick and is never imported', () async {
      final lost = copy(_png, 'lost.png');
      final lostList = copy(_png, 'lost_list.png');
      onRetrieve = () => {
        'type': 'image',
        'path': lost,
        'pathList': [lost, lostList],
      };
      onPick = (_) => null;
      final result = await const ImagePickerSource.gallery().pick();
      expect('$result', 'ImageSourceRefused(cancelled)');
      expect(File(lost).existsSync(), isFalse);
      expect(File(lostList).existsSync(), isFalse);
      expect(calls.map((c) => c.method), ['retrieve', 'pickImage']);
    });

    test('a platform without lost-data support still picks', () async {
      onRetrieve = () => throw PlatformException(code: 'unsupported');
      final path = copy(_jpeg);
      onPick = (_) => path;
      expect(
        await const ImagePickerSource.gallery().pick(),
        isA<ImagePicked>(),
      );
      onRetrieve = () => throw MissingPluginException('retrieve');
      final again = copy(_jpeg);
      onPick = (_) => again;
      expect(
        await const ImagePickerSource.gallery().pick(),
        isA<ImagePicked>(),
      );
    });
  });
}
