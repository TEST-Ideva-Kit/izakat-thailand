import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import '../application/automatic_slip_import.dart';
import '../application/ports.dart';
import 'image_picker_source.dart' show imageMediaTypeOf;

final class AndroidSlipFolder implements SlipFolder {
  const AndroidSlipFolder();

  /// Android is the only platform with the native folder observer.
  static SlipFolder? get ifSupported =>
      Platform.isAndroid ? const AndroidSlipFolder() : null;

  static const _channel = MethodChannel('com.izakat.mobile/slip_folder');

  @override
  Future<bool> choose() async =>
      await _channel.invokeMethod<bool>('chooseFolder') ?? false;

  @override
  Future<bool> readAutomatic() async =>
      await _channel.invokeMethod<bool>('readAutomatic') ?? false;

  @override
  Future<void> writeAutomatic(bool enabled) =>
      _channel.invokeMethod<void>('writeAutomatic', {'enabled': enabled});

  @override
  Future<List<FolderSlip>> candidates() async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'candidates',
    );
    return [
      for (final row in rows ?? const <Map<Object?, Object?>>[])
        if (row case {
          'id': final String id,
          'modified': final int modified,
          'size': final int size,
        })
          (id: id, modified: modified, size: size),
    ];
  }

  @override
  Future<ImagePicked?> read(FolderSlip slip) async {
    final data = await _channel.invokeMethod<Uint8List>('read', {
      'id': slip.id,
    });
    if (data == null || data.isEmpty || data.length > maxImageBytes) {
      return null;
    }
    final type = imageMediaTypeOf(data);
    return type == null ? null : ImagePicked(data, type);
  }
}

