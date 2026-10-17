// Sets POSIX permission bits through libc `chmod` (dart:ffi), for storage
// failure tests. iOS forbids starting processes, so `Process.run('chmod')`
// cannot be used on a device or simulator. Test-only; no package needed.
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

typedef _MallocC = Pointer<Uint8> Function(IntPtr size);
typedef _MallocDart = Pointer<Uint8> Function(int size);
typedef _FreeC = Void Function(Pointer<Uint8> pointer);
typedef _FreeDart = void Function(Pointer<Uint8> pointer);
typedef _ChmodDarwinC = Int32 Function(Pointer<Uint8> path, Uint16 mode);
typedef _ChmodOtherC = Int32 Function(Pointer<Uint8> path, Uint32 mode);
typedef _ChmodDart = int Function(Pointer<Uint8> path, int mode);

final DynamicLibrary _libc = DynamicLibrary.process();
final _MallocDart _malloc = _libc.lookupFunction<_MallocC, _MallocDart>(
  'malloc',
);
final _FreeDart _free = _libc.lookupFunction<_FreeC, _FreeDart>('free');
final _ChmodDart _chmod = Platform.isIOS || Platform.isMacOS
    ? _libc.lookupFunction<_ChmodDarwinC, _ChmodDart>('chmod')
    : _libc.lookupFunction<_ChmodOtherC, _ChmodDart>('chmod');

/// Sets [mode] (for example `0x1C0` for 0700) on [path]; returns 0 on
/// success, like the `chmod` exit code.
int setPosixMode(String path, int mode) {
  final bytes = utf8.encode(path);
  final native = _malloc(bytes.length + 1);
  try {
    final view = native.asTypedList(bytes.length + 1);
    view.setAll(0, bytes);
    view[bytes.length] = 0;
    return _chmod(native, mode) == 0 ? 0 : 1;
  } finally {
    _free(native);
  }
}

/// Octal permission helper: `octal('700')`.
int octal(String digits) => int.parse(digits, radix: 8);

/// Makes every directory under [root] 0700 and every file 0600 again, so
/// a test can delete what an earlier failure test locked.
Future<void> restoreTreeModes(Directory root) async {
  if (!await root.exists()) return;
  setPosixMode(root.path, octal('700'));
  await for (final entity in root.list(followLinks: false)) {
    if (entity is Directory) {
      await restoreTreeModes(entity);
    } else if (entity is File) {
      setPosixMode(entity.path, octal('600'));
    }
  }
}
