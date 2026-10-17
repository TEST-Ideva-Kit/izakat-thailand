/// SHA-256 (FIPS 180-4), streaming, without a package (004 D-10, 005 D-11).
///
/// For integrity and fingerprints only: snapshot input digests and backup
/// integrity checks. It is not a password hash, a MAC or a key derivation
/// function. Pure Dart with 32-bit word arithmetic; no Flutter, IO or
/// network code.
library;

const List<int> _k = [
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, //
  0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
  0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
  0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
  0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
  0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
  0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
  0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
  0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

const int _mask = 0xffffffff;

int _rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & _mask;

/// The padding appended to a message of [messageBytes] bytes: `0x80`, zero
/// bytes, then the 64-bit big-endian message length in bits.
List<int> sha256Padding(int messageBytes) {
  if (messageBytes < 0) {
    throw ArgumentError.value(messageBytes, 'messageBytes');
  }
  final zeros = (55 - messageBytes) % 64;
  final bits = messageBytes * 8;
  return [
    0x80,
    for (var i = 0; i < zeros; i++) 0,
    for (var shift = 56; shift >= 0; shift -= 8) (bits >> shift) & 0xff,
  ];
}

/// A streaming SHA-256 computation. Add bytes in any chunks, then [close]
/// once to obtain the 32-byte digest.
final class Sha256 {
  final List<int> _state = [
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, //
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
  ];
  final List<int> _block = List<int>.filled(64, 0);
  final List<int> _w = List<int>.filled(64, 0);
  int _filled = 0;
  int _length = 0;
  bool _closed = false;

  /// Adds [bytes] (each 0–255) to the message.
  void add(List<int> bytes) {
    if (_closed) throw StateError('SHA-256 already closed');
    for (final byte in bytes) {
      if (byte < 0 || byte > 0xff) {
        throw ArgumentError.value(byte, 'bytes', 'not a byte');
      }
    }
    _absorb(bytes);
    _length += bytes.length;
  }

  void _absorb(List<int> bytes) {
    for (final byte in bytes) {
      _block[_filled++] = byte;
      if (_filled == 64) {
        _compress();
        _filled = 0;
      }
    }
  }

  /// Finishes the message and returns the digest. A sink closes only once.
  List<int> close() {
    if (_closed) throw StateError('SHA-256 already closed');
    _closed = true;
    _absorb(sha256Padding(_length));
    return [
      for (final word in _state)
        for (var shift = 24; shift >= 0; shift -= 8) (word >> shift) & 0xff,
    ];
  }

  void _compress() {
    final w = _w;
    for (var t = 0; t < 16; t++) {
      w[t] =
          (_block[4 * t] << 24) |
          (_block[4 * t + 1] << 16) |
          (_block[4 * t + 2] << 8) |
          _block[4 * t + 3];
    }
    for (var t = 16; t < 64; t++) {
      final x = w[t - 15];
      final y = w[t - 2];
      final s0 = _rotr(x, 7) ^ _rotr(x, 18) ^ (x >> 3);
      final s1 = _rotr(y, 17) ^ _rotr(y, 19) ^ (y >> 10);
      w[t] = (w[t - 16] + s0 + w[t - 7] + s1) & _mask;
    }
    var a = _state[0];
    var b = _state[1];
    var c = _state[2];
    var d = _state[3];
    var e = _state[4];
    var f = _state[5];
    var g = _state[6];
    var h = _state[7];
    for (var t = 0; t < 64; t++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ (~e & _mask & g);
      final t1 = (h + s1 + ch + _k[t] + w[t]) & _mask;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final t2 = (s0 + maj) & _mask;
      h = g;
      g = f;
      f = e;
      e = (d + t1) & _mask;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & _mask;
    }
    _state[0] = (_state[0] + a) & _mask;
    _state[1] = (_state[1] + b) & _mask;
    _state[2] = (_state[2] + c) & _mask;
    _state[3] = (_state[3] + d) & _mask;
    _state[4] = (_state[4] + e) & _mask;
    _state[5] = (_state[5] + f) & _mask;
    _state[6] = (_state[6] + g) & _mask;
    _state[7] = (_state[7] + h) & _mask;
  }
}

/// The 32-byte SHA-256 digest of [bytes].
List<int> sha256(List<int> bytes) => (Sha256()..add(bytes)).close();

/// The digest of [bytes] as 64 lowercase hexadecimal digits.
String sha256Hex(List<int> bytes) =>
    sha256(bytes).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
