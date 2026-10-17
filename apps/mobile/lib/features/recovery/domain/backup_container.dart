/// The `.izkbak` backup container: an 80-byte plaintext header followed by
/// the SQLite3MultipleCiphers payload (data-model "Backup container").
///
/// All integers are unsigned big-endian. The header holds no dataset ID,
/// timestamp, app version, count or file name. Its SHA-256 digest covers
/// bytes 0–47 and the whole payload, so damage and truncation are told
/// apart from a wrong password (V3). The digest is not an authenticity
/// claim; authenticity comes from the payload's per-page Poly1305 tags.
///
/// Decode order, first failure wins: size and magic (`notABackup`), header
/// truncation, version, header length, cipher and KDF IDs, reserved bytes,
/// flags, `kdf_iter` range, page size, payload length, then the digest.
/// Pure Dart: no Flutter, IO or network dependency.
library;

import 'dart:typed_data';

import '../../../core/crypto/sha256.dart';
import 'recovery_outcomes.dart';

/// `\x89IZKB\r\n\x1A`: detects text-mode conversion and truncation damage.
const List<int> backupMagic = [0x89, 0x49, 0x5A, 0x4B, 0x42, 0x0D, 0x0A, 0x1A];

/// The only container version this build writes and reads.
const int backupContainerVersion = 1;

/// Header length of container version 1.
const int backupHeaderLength = 80;

/// `cipher_scheme` 1: SQLite3MultipleCiphers `chacha20` (ChaCha20-Poly1305).
/// 2 is reserved for AEGIS if D-05 changes.
const int cipherSchemeChaCha20 = 1;

/// `kdf` 1: the scheme's PBKDF2-HMAC-SHA256.
const int kdfPbkdf2Sha256 = 1;

/// `kdf_iter` written by this build (D-05).
const int defaultKdfIter = 600000;

/// Accepted `kdf_iter` range, so a damaged header cannot cause an unbounded
/// key derivation.
const int minKdfIter = 100000;
const int maxKdfIter = 10000000;

/// The live and backup page size (T001).
const int backupPageSize = 4096;

/// `flags` bit 0: attachments present. Every other bit must be 0.
const int flagAttachmentsPresent = 0x1;

const int _digestOffset = 48;
const int _digestLength = 32;

/// Why a container was refused, with its V1–V3 outcome.
enum ContainerError implements RecoveryFailure {
  tooShort(RecoveryOutcome.notABackup),
  badMagic(RecoveryOutcome.notABackup),
  truncatedHeader(RecoveryOutcome.damaged),
  newerVersion(RecoveryOutcome.incompatibleNewer),
  unsupportedVersion(RecoveryOutcome.incompatibleFormat),
  badHeaderLength(RecoveryOutcome.damaged),
  unknownCipher(RecoveryOutcome.incompatibleFormat),
  unknownKdf(RecoveryOutcome.incompatibleFormat),
  nonzeroReserved(RecoveryOutcome.damaged),
  unknownFlags(RecoveryOutcome.incompatibleFormat),
  kdfIterOutOfRange(RecoveryOutcome.damaged),
  unsupportedPageSize(RecoveryOutcome.incompatibleFormat),
  lengthMismatch(RecoveryOutcome.damaged),
  digestMismatch(RecoveryOutcome.damaged);

  const ContainerError(this.outcome);

  @override
  final RecoveryOutcome outcome;
}

/// A version-1 container header.
final class BackupContainerHeader {
  const BackupContainerHeader._({
    required this.kdfIter,
    required this.payloadLength,
    required this.attachmentsPresent,
    required this.digest,
  });

  /// A header to write. [digest] defaults to the all-zero placeholder used
  /// while the payload streams.
  factory BackupContainerHeader({
    required int payloadLength,
    int kdfIter = defaultKdfIter,
    bool attachmentsPresent = false,
    List<int>? digest,
  }) {
    if (payloadLength < 0) {
      throw ArgumentError.value(payloadLength, 'payloadLength');
    }
    if (kdfIter < minKdfIter || kdfIter > maxKdfIter) {
      throw ArgumentError.value(kdfIter, 'kdfIter', 'out of range');
    }
    if (digest != null && digest.length != _digestLength) {
      throw ArgumentError.value(digest.length, 'digest', 'not 32 bytes');
    }
    return BackupContainerHeader._(
      kdfIter: kdfIter,
      payloadLength: payloadLength,
      attachmentsPresent: attachmentsPresent,
      digest: List.unmodifiable(digest ?? List<int>.filled(_digestLength, 0)),
    );
  }

  /// Validates the leading bytes of a file of [fileLength] bytes. [leading]
  /// must hold at least the first `min(fileLength, 80)` bytes. The digest is
  /// checked separately with [ContainerDigest].
  static RecoveryResult<BackupContainerHeader> decode(
    List<int> leading, {
    required int fileLength,
  }) {
    RecoveryResult<BackupContainerHeader> reject(ContainerError error) =>
        RecoveryRejected(error);

    if (fileLength < backupMagic.length) {
      return reject(ContainerError.tooShort);
    }
    final needed = fileLength < backupHeaderLength
        ? fileLength
        : backupHeaderLength;
    if (leading.length < needed) {
      throw ArgumentError.value(leading.length, 'leading', 'too few bytes');
    }
    for (var i = 0; i < backupMagic.length; i++) {
      if (leading[i] != backupMagic[i]) return reject(ContainerError.badMagic);
    }
    if (fileLength < backupHeaderLength) {
      return reject(ContainerError.truncatedHeader);
    }
    final version = _read(leading, 8, 2);
    if (version > backupContainerVersion) {
      return reject(ContainerError.newerVersion);
    }
    if (version != backupContainerVersion) {
      return reject(ContainerError.unsupportedVersion);
    }
    if (_read(leading, 10, 2) != backupHeaderLength) {
      return reject(ContainerError.badHeaderLength);
    }
    if (leading[12] != cipherSchemeChaCha20) {
      return reject(ContainerError.unknownCipher);
    }
    if (leading[13] != kdfPbkdf2Sha256) {
      return reject(ContainerError.unknownKdf);
    }
    if (_read(leading, 14, 2) != 0 ||
        leading.sublist(36, _digestOffset).any((b) => b != 0)) {
      return reject(ContainerError.nonzeroReserved);
    }
    final flags = _read(leading, 32, 4);
    if (flags & ~flagAttachmentsPresent != 0) {
      return reject(ContainerError.unknownFlags);
    }
    final kdfIter = _read(leading, 16, 4);
    if (kdfIter < minKdfIter || kdfIter > maxKdfIter) {
      return reject(ContainerError.kdfIterOutOfRange);
    }
    if (_read(leading, 20, 4) != backupPageSize) {
      return reject(ContainerError.unsupportedPageSize);
    }
    // A set top bit reads as a negative int and so never matches.
    final payloadLength = _read(leading, 24, 8);
    if (payloadLength != fileLength - backupHeaderLength) {
      return reject(ContainerError.lengthMismatch);
    }
    return RecoveryOk(
      BackupContainerHeader._(
        kdfIter: kdfIter,
        payloadLength: payloadLength,
        attachmentsPresent: flags & flagAttachmentsPresent != 0,
        digest: List.unmodifiable(
          leading.sublist(_digestOffset, backupHeaderLength),
        ),
      ),
    );
  }

  int get containerVersion => backupContainerVersion;
  int get headerLength => backupHeaderLength;
  int get cipherScheme => cipherSchemeChaCha20;
  int get kdf => kdfPbkdf2Sha256;
  int get pageSize => backupPageSize;

  final int kdfIter;
  final int payloadLength;
  final bool attachmentsPresent;

  /// SHA-256 over bytes 0–47 followed by the payload.
  final List<int> digest;

  /// This header with the final [digest].
  BackupContainerHeader withDigest(List<int> digest) => BackupContainerHeader(
    payloadLength: payloadLength,
    kdfIter: kdfIter,
    attachmentsPresent: attachmentsPresent,
    digest: digest,
  );

  /// Bytes 0–47: everything the digest covers before the payload.
  Uint8List digestPrefix() {
    final bytes = Uint8List(_digestOffset);
    bytes.setRange(0, backupMagic.length, backupMagic);
    _write(bytes, 8, 2, backupContainerVersion);
    _write(bytes, 10, 2, backupHeaderLength);
    bytes[12] = cipherSchemeChaCha20;
    bytes[13] = kdfPbkdf2Sha256;
    _write(bytes, 16, 4, kdfIter);
    _write(bytes, 20, 4, backupPageSize);
    _write(bytes, 24, 8, payloadLength);
    _write(bytes, 32, 4, attachmentsPresent ? flagAttachmentsPresent : 0);
    return bytes;
  }

  /// The full 80-byte header.
  Uint8List encode() => Uint8List(backupHeaderLength)
    ..setRange(0, _digestOffset, digestPrefix())
    ..setRange(_digestOffset, backupHeaderLength, digest);

  @override
  String toString() => 'BackupContainerHeader(v$containerVersion)';
}

/// Streaming container digest: header bytes 0–47, then payload chunks.
final class ContainerDigest {
  ContainerDigest(this._header) {
    _sha.add(_header.digestPrefix());
  }

  final BackupContainerHeader _header;
  final Sha256 _sha = Sha256();
  int _added = 0;

  void add(List<int> chunk) {
    _sha.add(chunk);
    _added += chunk.length;
  }

  /// The digest. Throws if the payload length differs from the header.
  List<int> close() {
    if (_added != _header.payloadLength) {
      throw StateError('payload length differs from the header');
    }
    return _sha.close();
  }

  /// Whether the computed digest equals the header's digest.
  bool matches() {
    final computed = close();
    var difference = 0;
    for (var i = 0; i < _digestLength; i++) {
      difference |= computed[i] ^ _header.digest[i];
    }
    return difference == 0;
  }
}

/// A decoded container whose header and digest are valid. The payload is
/// still encrypted; V4 onwards happen in the restore stager.
final class DecodedContainer {
  const DecodedContainer({required this.header, required this.payload});

  final BackupContainerHeader header;
  final Uint8List payload;
}

/// Builds a whole container in memory. The backup writer (T013) streams the
/// same layout with [BackupContainerHeader] and [ContainerDigest].
Uint8List encodeContainer(
  List<int> payload, {
  int kdfIter = defaultKdfIter,
  bool attachmentsPresent = false,
}) {
  final draft = BackupContainerHeader(
    payloadLength: payload.length,
    kdfIter: kdfIter,
    attachmentsPresent: attachmentsPresent,
  );
  final digest = ContainerDigest(draft)..add(payload);
  final header = draft.withDigest(digest.close());
  return Uint8List(backupHeaderLength + payload.length)
    ..setRange(0, backupHeaderLength, header.encode())
    ..setRange(
      backupHeaderLength,
      backupHeaderLength + payload.length,
      payload,
    );
}

/// Validates a whole container in memory (V1–V3).
RecoveryResult<DecodedContainer> decodeContainer(List<int> bytes) {
  final decoded = BackupContainerHeader.decode(bytes, fileLength: bytes.length);
  switch (decoded) {
    case RecoveryRejected(:final failure):
      return RecoveryRejected(failure);
    case RecoveryOk(value: final header):
      final payload = bytes is Uint8List
          ? Uint8List.sublistView(bytes, backupHeaderLength)
          : Uint8List.fromList(bytes.sublist(backupHeaderLength));
      if (!(ContainerDigest(header)..add(payload)).matches()) {
        return const RecoveryRejected(ContainerError.digestMismatch);
      }
      return RecoveryOk(DecodedContainer(header: header, payload: payload));
  }
}

/// Parses `PRAGMA kdf_iter`, which SQLite3MultipleCiphers returns as text
/// (`'600000'`). Returns null for anything but a plain non-negative integer.
int? parseKdfIterPragma(Object? value) {
  if (value is int) return value < 0 ? null : value;
  if (value is String && RegExp(r'^[0-9]{1,10}$').hasMatch(value)) {
    return int.parse(value);
  }
  return null;
}

int _read(List<int> bytes, int offset, int length) {
  var value = 0;
  for (var i = 0; i < length; i++) {
    value = (value << 8) | bytes[offset + i];
  }
  return value;
}

void _write(Uint8List bytes, int offset, int length, int value) {
  for (var i = 0; i < length; i++) {
    bytes[offset + i] = (value >> (8 * (length - 1 - i))) & 0xff;
  }
}
