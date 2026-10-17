/// Backup passphrase policy (plan "Passphrase policy", D-06 proposal, still
/// OPEN) and passphrase key bytes.
///
/// - Canonical form: U+0E4D U+0E32 becomes U+0E33 (SARA AM). Every rule
///   below applies to the canonical form.
/// - 12–128 Unicode scalar values.
/// - Allowed characters: printable ASCII U+0020–U+007E and the assigned Thai
///   code points U+0E01–U+0E3A and U+0E3F–U+0E5B. Other scripts, emoji,
///   controls and combining Latin marks are refused.
/// - Raw-key syntax is refused: a canonical passphrase beginning `raw:`,
///   `x'` or `X'`. SQLite3MultipleCiphers 2.5.0 skips PBKDF2 for such keys
///   (T001 finding), so they would get no key stretching.
///
/// Key bytes are the UTF-8 encoding of the canonical form, supplied with
/// `PRAGMA hexkey`. The byte buffer is zero-filled by [PassphraseKey.dispose].
/// Dart strings cannot be zeroised (as documented in 002). Nothing here
/// stores, logs or prints a passphrase.
/// Pure Dart: no Flutter, IO or network dependency.
library;

import 'dart:convert';
import 'dart:typed_data';

const int minPassphraseLength = 12;
const int maxPassphraseLength = 128;

/// Stable, non-secret reasons a passphrase is refused.
enum PassphraseIssue {
  tooShort,
  tooLong,
  disallowedCharacter,
  rawKeySyntax,
  confirmationMismatch,
}

/// Accepted key bytes, or every issue found.
sealed class PassphraseCheck {
  const PassphraseCheck();
}

final class PassphraseAccepted extends PassphraseCheck {
  const PassphraseAccepted(this.key);

  final PassphraseKey key;

  @override
  String toString() => 'PassphraseAccepted';
}

final class PassphraseRejected extends PassphraseCheck {
  const PassphraseRejected(this.issues);

  final List<PassphraseIssue> issues;

  @override
  String toString() =>
      'PassphraseRejected(${issues.map((i) => i.name).join(', ')})';
}

/// UTF-8 bytes of a canonical passphrase, zero-filled on [dispose].
final class PassphraseKey {
  PassphraseKey._(this._bytes);

  final Uint8List _bytes;
  bool _disposed = false;

  bool get isDisposed => _disposed;

  /// Runs [action] with the key bytes, for keying a connection. The buffer
  /// stays owned by this key; do not keep it.
  T use<T>(T Function(Uint8List bytes) action) {
    if (_disposed) throw StateError('passphrase key already disposed');
    return action(_bytes);
  }

  /// Zero-fills the buffer. Safe to call more than once.
  void dispose() {
    _bytes.fillRange(0, _bytes.length, 0);
    _disposed = true;
  }

  @override
  String toString() => 'PassphraseKey(<redacted>)';
}

/// The canonical form: U+0E4D U+0E32 is replaced by U+0E33.
String canonicalPassphrase(String passphrase) =>
    passphrase.replaceAll('\u0e4d\u0e32', '\u0e33');

/// Validates a new backup passphrase and its confirmation entry.
PassphraseCheck validateNewPassphrase(
  String passphrase, {
  required String confirmation,
}) {
  final canonical = canonicalPassphrase(passphrase);
  final issues = <PassphraseIssue>[
    if (canonical != canonicalPassphrase(confirmation))
      PassphraseIssue.confirmationMismatch,
    if (!canonical.runes.every(_allowed)) PassphraseIssue.disallowedCharacter,
  ];
  final length = canonical.runes.length;
  if (length < minPassphraseLength) issues.add(PassphraseIssue.tooShort);
  if (length > maxPassphraseLength) issues.add(PassphraseIssue.tooLong);
  if (_rawKeySyntax(canonical)) issues.add(PassphraseIssue.rawKeySyntax);
  if (issues.isNotEmpty) return PassphraseRejected(List.unmodifiable(issues));
  return PassphraseAccepted(PassphraseKey._(utf8.encode(canonical)));
}

/// Key bytes for opening an existing backup. Only the safety rules apply
/// (non-empty, no raw-key syntax), so a later policy change never strands an
/// existing backup; a wrong passphrase fails at V4.
PassphraseCheck restorePassphraseKey(String passphrase) {
  final canonical = canonicalPassphrase(passphrase);
  final issues = <PassphraseIssue>[
    if (canonical.isEmpty) PassphraseIssue.tooShort,
    if (_rawKeySyntax(canonical)) PassphraseIssue.rawKeySyntax,
  ];
  if (issues.isNotEmpty) return PassphraseRejected(List.unmodifiable(issues));
  return PassphraseAccepted(PassphraseKey._(utf8.encode(canonical)));
}

/// Lowercase hex of [bytes], for `PRAGMA hexkey`: hex digits only, so no SQL
/// quoting is involved.
String hexKey(Uint8List bytes) {
  const digits = '0123456789abcdef';
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer
      ..write(digits[byte >> 4])
      ..write(digits[byte & 0x0f]);
  }
  return buffer.toString();
}

bool _allowed(int rune) =>
    (rune >= 0x20 && rune <= 0x7e) ||
    (rune >= 0x0e01 && rune <= 0x0e3a) ||
    (rune >= 0x0e3f && rune <= 0x0e5b);

bool _rawKeySyntax(String canonical) =>
    canonical.startsWith('raw:') ||
    canonical.startsWith("x'") ||
    canonical.startsWith("X'");
