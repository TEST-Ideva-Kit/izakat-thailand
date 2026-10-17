// Backup container codec and manifest model (005 T012). The payload bytes are
// synthetic stand-ins; the real payload is an encrypted database (T013).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/crypto/sha256.dart';
import 'package:mobile/features/recovery/domain/backup_container.dart';
import 'package:mobile/features/recovery/domain/backup_manifest.dart';
import 'package:mobile/features/recovery/domain/recovery_outcomes.dart';

final Uint8List payload = Uint8List.fromList([
  for (var i = 0; i < 3 * 4096 + 17; i++) (i * 131 + 7) % 256,
]);

Uint8List container({bool attachments = false, int kdfIter = 600000}) =>
    encodeContainer(payload, kdfIter: kdfIter, attachmentsPresent: attachments);

RecoveryResult<DecodedContainer> decode(List<int> bytes) =>
    decodeContainer(bytes);

RecoveryFailure failure(RecoveryResult<Object?> result) =>
    (result as RecoveryRejected<Object?>).failure;

void setU16(List<int> bytes, int offset, int value) {
  bytes[offset] = value >> 8 & 0xff;
  bytes[offset + 1] = value & 0xff;
}

void setU32(List<int> bytes, int offset, int value) {
  for (var i = 0; i < 4; i++) {
    bytes[offset + i] = value >> (24 - 8 * i) & 0xff;
  }
}

/// Rewrites the digest so only the edited field can cause the rejection.
Uint8List redigest(Uint8List bytes) {
  final digest =
      (Sha256()
            ..add(bytes.sublist(0, 48))
            ..add(bytes.sublist(80)))
          .close();
  bytes.setRange(48, 80, digest);
  return bytes;
}

Uint8List edited(void Function(Uint8List bytes) edit) {
  final bytes = Uint8List.fromList(container());
  edit(bytes);
  return redigest(bytes);
}

BackupManifest manifest({List<String> policyIds = const []}) => BackupManifest(
  appVersion: '1.0.0+1',
  schemaVersion: 1,
  ledgerRevision: 42,
  createdAtUtc: DateTime.utc(2026, 10, 17, 3, 4, 5),
  originDatasetId: '0123456789abcdef0123456789abcdef',
  policyIds: policyIds,
  recordCounts: const {'accounts': 2, 'operations': 120, 'attachments': 0},
  prototype: true,
);

void main() {
  group('header layout (data-model "Backup container")', () {
    test('encode writes every field at its offset, big-endian', () {
      final bytes = container(attachments: true);
      expect(bytes.length, 80 + payload.length);
      expect(bytes.sublist(0, 8), [
        0x89, 0x49, 0x5A, 0x4B, 0x42, 0x0D, 0x0A, 0x1A, //
      ]);
      expect(bytes.sublist(8, 10), [0, 1]); // container_version
      expect(bytes.sublist(10, 12), [0, 80]); // header_length
      expect(bytes[12], 1); // cipher_scheme chacha20
      expect(bytes[13], 1); // kdf PBKDF2-HMAC-SHA256
      expect(bytes.sublist(14, 16), [0, 0]);
      expect(bytes.sublist(16, 20), [0x00, 0x09, 0x27, 0xC0]); // 600000
      expect(bytes.sublist(20, 24), [0x00, 0x00, 0x10, 0x00]); // 4096
      final length = payload.length;
      expect(bytes.sublist(24, 32), [
        0, 0, 0, 0, //
        length >> 24 & 0xff, length >> 16 & 0xff, length >> 8 & 0xff,
        length & 0xff,
      ]);
      expect(bytes.sublist(32, 36), [0, 0, 0, 1]); // flags: attachments
      expect(bytes.sublist(36, 48), everyElement(0));
      expect(bytes.sublist(80), payload);
    });

    test('the header holds no dataset ID, time, version string or count', () {
      final header = container().sublist(0, 80);
      expect(header.sublist(14, 16), everyElement(0));
      expect(header.sublist(36, 48), everyElement(0));
      expect(
        latin1.decode(header.sublist(8)),
        isNot(matches(RegExp(r'[0-9a-f]{8}|20\d\d|1\.0\.0'))),
      );
    });

    test('decode round-trips the fields and the payload', () {
      final decoded = decode(container(attachments: true, kdfIter: 100000));
      expect(decoded, isA<RecoveryOk<DecodedContainer>>());
      final value = (decoded as RecoveryOk<DecodedContainer>).value;
      expect(value.header.containerVersion, 1);
      expect(value.header.kdfIter, 100000);
      expect(value.header.pageSize, 4096);
      expect(value.header.payloadLength, payload.length);
      expect(value.header.attachmentsPresent, isTrue);
      expect(value.payload, payload);
    });

    test('decodeHeader reads only the leading bytes plus the file length', () {
      final bytes = container();
      final result = BackupContainerHeader.decode(
        bytes.sublist(0, 80),
        fileLength: bytes.length,
      );
      expect(result, isA<RecoveryOk<BackupContainerHeader>>());
      final header = (result as RecoveryOk<BackupContainerHeader>).value;
      expect(header.encode(), bytes.sublist(0, 80));
    });

    test('writing refuses parameters a reader would reject', () {
      expect(
        () => encodeContainer(payload, kdfIter: 99999),
        throwsArgumentError,
      );
      expect(
        () => encodeContainer(payload, kdfIter: 10000001),
        throwsArgumentError,
      );
      expect(
        () => BackupContainerHeader(payloadLength: -1),
        throwsArgumentError,
      );
      expect(
        () => BackupContainerHeader(payloadLength: 1, digest: [1, 2]),
        throwsArgumentError,
      );
    });
  });

  group('decode rejects each malformed container with a typed outcome', () {
    final cases = <String, (List<int> Function(), ContainerError)>{
      'empty file': (() => <int>[], ContainerError.tooShort),
      'seven bytes': (() => container().sublist(0, 7), ContainerError.tooShort),
      'text file': (
        () => utf8.encode('SQLite format 3\u0000 synthetic text file content '),
        ContainerError.badMagic,
      ),
      'bad magic byte': (
        () => edited((b) => b[1] = 0x48),
        ContainerError.badMagic,
      ),
      'CRLF-converted magic': (
        () => [...container().sublist(0, 5), 0x0A, ...container().sublist(7)],
        ContainerError.badMagic,
      ),
      'truncated header': (
        () => container().sublist(0, 79),
        ContainerError.truncatedHeader,
      ),
      'newer container_version': (
        () => edited((b) => setU16(b, 8, 2)),
        ContainerError.newerVersion,
      ),
      'container_version 0': (
        () => edited((b) => setU16(b, 8, 0)),
        ContainerError.unsupportedVersion,
      ),
      'header_length not 80': (
        () => edited((b) => setU16(b, 10, 96)),
        ContainerError.badHeaderLength,
      ),
      'unknown cipher scheme (AEGIS reserved)': (
        () => edited((b) => b[12] = 2),
        ContainerError.unknownCipher,
      ),
      'unknown KDF': (
        () => edited((b) => b[13] = 2),
        ContainerError.unknownKdf,
      ),
      'nonzero reserved bytes 14-15': (
        () => edited((b) => b[15] = 1),
        ContainerError.nonzeroReserved,
      ),
      'nonzero reserved bytes 36-47': (
        () => edited((b) => b[47] = 0x80),
        ContainerError.nonzeroReserved,
      ),
      'unknown flag bit': (
        () => edited((b) => b[35] = 0x02),
        ContainerError.unknownFlags,
      ),
      'high flag bit': (
        () => edited((b) => b[32] = 0x80),
        ContainerError.unknownFlags,
      ),
      'kdf_iter below 100,000': (
        () => edited((b) => setU32(b, 16, 99999)),
        ContainerError.kdfIterOutOfRange,
      ),
      'kdf_iter above 10,000,000': (
        () => edited((b) => setU32(b, 16, 10000001)),
        ContainerError.kdfIterOutOfRange,
      ),
      'kdf_iter 0xFFFFFFFF': (
        () => edited((b) => setU32(b, 16, 0xFFFFFFFF)),
        ContainerError.kdfIterOutOfRange,
      ),
      'page size not 4096': (
        () => edited((b) => setU32(b, 20, 8192)),
        ContainerError.unsupportedPageSize,
      ),
      'truncated payload': (
        () => container().sublist(0, container().length - 1),
        ContainerError.lengthMismatch,
      ),
      'appended byte': (
        () => [...container(), 0],
        ContainerError.lengthMismatch,
      ),
      'header only': (
        () => container().sublist(0, 80),
        ContainerError.lengthMismatch,
      ),
      'payload_length with the top bit set': (
        () => edited((b) => b[24] = 0x80),
        ContainerError.lengthMismatch,
      ),
      'flipped payload byte': (
        () => Uint8List.fromList(container())..[80 + 5000] ^= 0x01,
        ContainerError.digestMismatch,
      ),
      'flipped last payload byte': (
        () =>
            Uint8List.fromList(container())..[80 + payload.length - 1] ^= 0x40,
        ContainerError.digestMismatch,
      ),
      'flipped digest byte': (
        () => Uint8List.fromList(container())..[48] ^= 0x01,
        ContainerError.digestMismatch,
      ),
      'flipped kdf_iter byte, digest not rewritten': (
        () => Uint8List.fromList(container())..[19] ^= 0x01,
        ContainerError.digestMismatch,
      ),
    };

    for (final MapEntry(key: name, value: (bytes, error)) in cases.entries) {
      test(name, () => expect(failure(decode(bytes())), error));
    }

    test('errors map to the plan V1-V3 outcomes', () {
      expect(ContainerError.tooShort.outcome, RecoveryOutcome.notABackup);
      expect(ContainerError.badMagic.outcome, RecoveryOutcome.notABackup);
      expect(ContainerError.truncatedHeader.outcome, RecoveryOutcome.damaged);
      expect(
        ContainerError.newerVersion.outcome,
        RecoveryOutcome.incompatibleNewer,
      );
      for (final error in [
        ContainerError.unsupportedVersion,
        ContainerError.unknownCipher,
        ContainerError.unknownKdf,
        ContainerError.unknownFlags,
        ContainerError.unsupportedPageSize,
      ]) {
        expect(
          error.outcome,
          RecoveryOutcome.incompatibleFormat,
          reason: '$error',
        );
      }
      for (final error in [
        ContainerError.badHeaderLength,
        ContainerError.nonzeroReserved,
        ContainerError.kdfIterOutOfRange,
        ContainerError.lengthMismatch,
        ContainerError.digestMismatch,
      ]) {
        expect(error.outcome, RecoveryOutcome.damaged, reason: '$error');
      }
    });

    test('every container error is covered by a case above', () {
      final covered = {for (final (_, error) in cases.values) error};
      expect(covered, ContainerError.values.toSet());
    });

    test('kdf_iter at both range limits is accepted', () {
      expect(
        decode(container(kdfIter: 100000)),
        isA<RecoveryOk<DecodedContainer>>(),
      );
      expect(
        decode(container(kdfIter: 10000000)),
        isA<RecoveryOk<DecodedContainer>>(),
      );
    });
  });

  group('digest', () {
    test('covers header bytes 0-47 followed by the whole payload', () {
      final bytes = container(attachments: true);
      final expected =
          (Sha256()
                ..add(bytes.sublist(0, 48))
                ..add(payload))
              .close();
      expect(bytes.sublist(48, 80), expected);
    });

    test('a single flipped bit anywhere in bytes 0-47 or the payload is '
        'detected', () {
      final bytes = container();
      for (final position in [
        8, 12, 13, 16, 20, 24, 31, 32, 47, //
        80, 80 + 4095, 80 + 4096, bytes.length - 1,
      ]) {
        final damaged = Uint8List.fromList(bytes)..[position] ^= 0x01;
        expect(decode(damaged), isA<RecoveryRejected<DecodedContainer>>());
      }
    });

    test('streaming the payload in chunks equals the one-shot digest', () {
      final header = BackupContainerHeader(payloadLength: payload.length);
      final sink = ContainerDigest(header);
      for (var offset = 0; offset < payload.length; offset += 1000) {
        sink.add(
          payload.sublist(offset, (offset + 1000).clamp(0, payload.length)),
        );
      }
      final finished = header.withDigest(sink.close());
      expect(finished.encode(), container().sublist(0, 80));
      final verify = ContainerDigest(finished)..add(payload);
      expect(verify.matches(), isTrue);
    });

    test('the digest sink rejects a payload of the wrong length', () {
      final header = BackupContainerHeader(payloadLength: 10);
      final sink = ContainerDigest(header)..add(List<int>.filled(9, 0));
      expect(sink.close, throwsStateError);
    });
  });

  group('PRAGMA kdf_iter is returned as text', () {
    test('decimal text and ints parse; anything else is null', () {
      expect(parseKdfIterPragma('600000'), 600000);
      expect(parseKdfIterPragma(600000), 600000);
      expect(parseKdfIterPragma('64007'), 64007);
      expect(parseKdfIterPragma(null), isNull);
      expect(parseKdfIterPragma(''), isNull);
      expect(parseKdfIterPragma(' 600000'), isNull);
      expect(parseKdfIterPragma('600000.0'), isNull);
      expect(parseKdfIterPragma('-1'), isNull);
      expect(parseKdfIterPragma('0x927c0'), isNull);
      expect(parseKdfIterPragma(600000.0), isNull);
      expect(parseKdfIterPragma('99999999999999999999'), isNull);
    });
  });

  group('manifest model', () {
    test('round-trips through key/value rows', () {
      final rows = manifest(policyIds: ['provisional-2026.1']).toRows();
      expect(rows.keys.toSet(), BackupManifest.allowedKeys.toSet());
      expect(rows['backup_format_version'], '1');
      expect(rows['created_at_utc'], '2026-10-17T03:04:05.000Z');
      expect(rows['policy_ids'], '["provisional-2026.1"]');
      expect(rows['prototype'], 'true');
      final parsed = BackupManifest.fromRows(rows);
      final value = (parsed as RecoveryOk<BackupManifest>).value;
      expect(value.toRows(), rows);
      expect(value.policyIds, ['provisional-2026.1']);
      expect(value.recordCounts['operations'], 120);
    });

    test('policy_ids is a plain list and is [] until 004 exists', () {
      expect(manifest().toRows()['policy_ids'], '[]');
    });

    test('rejects any key outside the allowlist', () {
      for (final key in [
        'account_name',
        'note',
        'amount',
        'balance',
        'device_id',
        'passphrase',
        'Backup_Format_Version',
      ]) {
        final rows = {...manifest().toRows(), key: 'x'};
        expect(
          failure(BackupManifest.fromRows(rows)),
          ManifestError.unknownKey,
          reason: key,
        );
      }
    });

    test('rejects a missing key', () {
      for (final key in BackupManifest.allowedKeys) {
        final rows = manifest().toRows()..remove(key);
        expect(
          failure(BackupManifest.fromRows(rows)),
          ManifestError.missingKey,
          reason: key,
        );
      }
    });

    test('rejects any value that is an amount, name or note', () {
      const unsafe = [
        '1250.00',
        '1,250.00 บาท',
        '-200.50',
        'SYNTHETIC-T012-ACCOUNT',
        'Somchai Savings',
        'lunch with friends',
        'กาแฟ',
        '',
      ];
      for (final key in BackupManifest.allowedKeys) {
        for (final value in unsafe) {
          final rows = {...manifest().toRows(), key: value};
          expect(
            BackupManifest.fromRows(rows),
            isA<RecoveryRejected<BackupManifest>>(),
            reason: '$key=$value',
          );
        }
      }
    });

    test('rejects amounts, names or notes inside the JSON values', () {
      for (final (key, value) in [
        ('policy_ids', '["1250.00"]'),
        ('policy_ids', '["Somchai Savings"]'),
        ('policy_ids', '[1250]'),
        ('policy_ids', '{"a":1}'),
        ('policy_ids', '["provisional-2026.1","provisional-2026.1"]'),
        ('record_counts', '{"Somchai Savings":1}'),
        ('record_counts', '{"accounts":1250.0}'),
        ('record_counts', '{"accounts":"1250.00"}'),
        ('record_counts', '{"accounts":-1}'),
        ('record_counts', '{"balance":1}'),
        ('record_counts', '[1]'),
        ('record_counts', 'not json'),
        ('created_at_utc', '2026-10-17T03:04:05.000+07:00'),
        ('created_at_utc', '2026-02-30T03:04:05Z'),
        ('origin_dataset_id', '0123456789ABCDEF0123456789ABCDEF'),
        ('app_version', '1.0.0'),
        ('schema_version', '01'),
        ('ledger_revision', '-1'),
        ('prototype', 'yes'),
      ]) {
        final rows = {...manifest().toRows(), key: value};
        expect(
          failure(BackupManifest.fromRows(rows)),
          ManifestError.malformedValue,
          reason: '$key=$value',
        );
      }
    });

    test('a newer backup_format_version is incompatibleNewer', () {
      final rows = {...manifest().toRows(), 'backup_format_version': '2'};
      expect(failure(BackupManifest.fromRows(rows)), ManifestError.newerFormat);
      expect(
        ManifestError.newerFormat.outcome,
        RecoveryOutcome.incompatibleNewer,
      );
      expect(ManifestError.unknownKey.outcome, RecoveryOutcome.damaged);
      expect(ManifestError.missingKey.outcome, RecoveryOutcome.damaged);
      expect(ManifestError.malformedValue.outcome, RecoveryOutcome.damaged);
    });

    test('the writer refuses values the reader would reject', () {
      expect(
        () => BackupManifest(
          appVersion: '1.0.0+1',
          schemaVersion: 1,
          ledgerRevision: 0,
          createdAtUtc: DateTime(2026, 10, 17), // local time
          originDatasetId: '0123456789abcdef0123456789abcdef',
          policyIds: const [],
          recordCounts: const {},
          prototype: true,
        ),
        throwsArgumentError,
      );
      expect(
        () => BackupManifest(
          appVersion: '1.0.0+1',
          schemaVersion: 1,
          ledgerRevision: 0,
          createdAtUtc: DateTime.utc(2026, 10, 17),
          originDatasetId: '0123456789abcdef0123456789abcdef',
          policyIds: const [],
          recordCounts: const {'Somchai Savings': 1},
          prototype: true,
        ),
        throwsArgumentError,
      );
    });

    test('the model has no field for amounts, names, notes or OCR text', () {
      final source = File('lib/features/recovery/domain/backup_manifest.dart')
          .readAsStringSync();
      for (final word in ['amount', 'note', 'balance', 'ocr', 'category']) {
        expect(
          RegExp(
            'final [^;]*\\b\\w*$word\\w*\\s*;',
            caseSensitive: false,
          ).hasMatch(source),
          isFalse,
          reason: word,
        );
      }
    });
  });

  test('recovery domain files have no Flutter, IO or network import', () {
    for (final name in [
      'backup_container.dart',
      'backup_manifest.dart',
      'passphrase_policy.dart',
      'recovery_outcomes.dart',
    ]) {
      final source = File('lib/features/recovery/domain/$name')
          .readAsStringSync();
      final imports = source
          .split('\n')
          .where((l) => l.startsWith('import '))
          .join('\n');
      expect(imports, isNot(contains('package:')), reason: name);
      expect(imports, isNot(contains('dart:io')), reason: name);
      expect(source, isNot(contains('double')), reason: name);
    }
  });
}
