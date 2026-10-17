// Backup passphrase policy (005 T012, D-06 proposal plus the T001 raw-key
// finding). Every passphrase here is synthetic.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/recovery/domain/passphrase_policy.dart';

PassphraseKey accepted(PassphraseCheck check) =>
    (check as PassphraseAccepted).key;

List<PassphraseIssue> issues(PassphraseCheck check) =>
    (check as PassphraseRejected).issues;

PassphraseCheck newPassphrase(String text) =>
    validateNewPassphrase(text, confirmation: text);

void main() {
  group('length', () {
    test('11 characters are rejected and 12 accepted', () {
      expect(issues(newPassphrase('a' * 11)), [PassphraseIssue.tooShort]);
      expect(newPassphrase('a' * 12), isA<PassphraseAccepted>());
    });

    test('128 characters are accepted and 129 rejected', () {
      expect(newPassphrase('b' * 128), isA<PassphraseAccepted>());
      expect(issues(newPassphrase('b' * 129)), [PassphraseIssue.tooLong]);
    });

    test('length counts Unicode scalar values after canonicalisation', () {
      // 12 Thai scalar values, one of them a decomposed SARA AM pair.
      const decomposed = 'กขคงจฉชซฌญํา';
      expect(decomposed.runes.length, 12);
      expect(issues(newPassphrase(decomposed)), [PassphraseIssue.tooShort]);
      expect(newPassphrase('ก$decomposed'), isA<PassphraseAccepted>());
    });
  });

  group('allowed characters', () {
    test('printable ASCII including space is accepted', () {
      expect(
        newPassphrase('correct horse ~!@#\$%^&*()'),
        isA<PassphraseAccepted>(),
      );
      final everyPrintable = String.fromCharCodes([
        for (var c = 0x20; c <= 0x7e; c++) c,
      ]);
      expect(newPassphrase(everyPrintable), isA<PassphraseAccepted>());
    });

    test('Thai is accepted, alone and mixed with ASCII', () {
      expect(newPassphrase('สวัสดีปีใหม่ไทย'), isA<PassphraseAccepted>());
      expect(newPassphrase('ฉันชอบ coffee 2569'), isA<PassphraseAccepted>());
      expect(newPassphrase('ราคา ฿ ๑๒๓ ๙๘๗'), isA<PassphraseAccepted>());
    });

    test('emoji, Latin combining marks and other scripts are rejected', () {
      for (final text in [
        'synthetic pass 😀',
        'cafe\u0301 synthetic pass', // combining acute
        'синтетический пароль',
        '合成パスワード合成パスワード',
        'synthetic\tpassword',
        'synthetic\npassword',
        'synthetic\u00a0password', // no-break space
        'synthetic pass\u0e3b\u0e3e', // unassigned in the Thai block
        'synthetic pass\u0e5c', // beyond U+0E5B
        'synthetic pass \ud800', // lone surrogate
      ]) {
        expect(
          issues(newPassphrase(text)),
          contains(PassphraseIssue.disallowedCharacter),
          reason: text.runes.map((r) => r.toRadixString(16)).join(' '),
        );
      }
    });
  });

  group('SARA AM canonicalisation', () {
    test('U+0E4D U+0E32 is canonicalised to U+0E33', () {
      expect(canonicalPassphrase('นํา'), 'นำ');
      expect(canonicalPassphrase('กำ'), 'กำ');
      expect(canonicalPassphrase('าํ'), 'าํ');
    });

    test('both spellings derive the same key bytes', () {
      const composed = 'น้ำใจดีมีสุขทุกวัน';
      final decomposed = composed.replaceAll('ำ', 'ํา');
      expect(decomposed, isNot(composed));
      final a = accepted(newPassphrase(composed));
      final b = accepted(
        validateNewPassphrase(decomposed, confirmation: composed),
      );
      expect(
        a.use((bytes) => List.of(bytes)),
        b.use((bytes) => List.of(bytes)),
      );
    });
  });

  group('raw-key syntax that bypasses the KDF (T001 finding)', () {
    test('a canonical passphrase beginning raw:, x\' or X\' is rejected', () {
      for (final text in [
        'raw:${'a' * 32}',
        'raw:${'a' * 48}',
        'raw:${'0' * 64}',
        "x'${'0' * 64}'",
        "X'${'0' * 64}'",
        'raw: an ordinary long phrase',
        "x'mas is a long phrase",
      ]) {
        expect(
          issues(newPassphrase(text)),
          contains(PassphraseIssue.rawKeySyntax),
          reason: text,
        );
      }
    });

    test('the same text elsewhere, or other cases, is not raw-key syntax', () {
      for (final text in [
        'my raw:${'a' * 32}',
        "Raw:${'a' * 32}",
        "RAW:${'a' * 32}",
        " x'${'0' * 64}'",
        "xx'${'0' * 64}'",
      ]) {
        expect(newPassphrase(text), isA<PassphraseAccepted>(), reason: text);
      }
    });

    test('restore keying also refuses raw-key syntax', () {
      expect(restorePassphraseKey("x'${'0' * 64}'"), isA<PassphraseRejected>());
      expect(issues(restorePassphraseKey('raw:${'a' * 32}')), [
        PassphraseIssue.rawKeySyntax,
      ]);
    });
  });

  group('confirmation and key bytes', () {
    test('a confirmation mismatch is rejected', () {
      expect(
        issues(
          validateNewPassphrase(
            'synthetic passphrase 1',
            confirmation: 'synthetic passphrase 2',
          ),
        ),
        [PassphraseIssue.confirmationMismatch],
      );
    });

    test('every issue found is reported', () {
      expect(
        issues(validateNewPassphrase('raw:😀', confirmation: 'other')),
        unorderedEquals([
          PassphraseIssue.confirmationMismatch,
          PassphraseIssue.disallowedCharacter,
          PassphraseIssue.tooShort,
          PassphraseIssue.rawKeySyntax,
        ]),
      );
    });

    test('key bytes are UTF-8 of the canonical form', () {
      const text = 'กำไร synthetic ๒๕๖๙';
      final decomposed = text.replaceAll('ำ', 'ํา');
      final key = accepted(newPassphrase(decomposed));
      expect(key.use((bytes) => List.of(bytes)), utf8.encode(text));
      expect(key.use(hexKey), utf8.encode(text).map(_hex2).join());
    });

    test('hexKey gives lowercase hex digits only', () {
      expect(hexKey(Uint8List.fromList([0, 15, 16, 255])), '000f10ff');
    });

    test('the buffer is zero-filled after use and cannot be reused', () {
      final key = accepted(newPassphrase('synthetic passphrase'));
      late Uint8List seen;
      key.use((bytes) => seen = bytes);
      expect(seen.any((b) => b != 0), isTrue);
      key.dispose();
      expect(seen, everyElement(0));
      expect(key.isDisposed, isTrue);
      expect(() => key.use((bytes) => bytes.length), throwsStateError);
      key.dispose(); // idempotent
    });

    test('restore keying applies only the safety rules', () {
      // A short passphrase is not rejected at restore, so a later policy
      // change never strands an existing backup.
      final key = accepted(restorePassphraseKey('short'));
      expect(key.use((bytes) => List.of(bytes)), utf8.encode('short'));
      expect(issues(restorePassphraseKey('')), [PassphraseIssue.tooShort]);
      final thai = accepted(restorePassphraseKey('นํา'));
      expect(thai.use((b) => List.of(b)), utf8.encode('นำ'));
    });

    test('nothing prints the passphrase', () {
      const secret = 'synthetic-secret-passphrase';
      final key = accepted(newPassphrase(secret));
      expect(key.toString(), isNot(contains(secret)));
      final rejected = validateNewPassphrase(secret, confirmation: 'x');
      expect(rejected.toString(), isNot(contains(secret)));
    });
  });

  test('passphrase_policy.dart has no Flutter, IO or network import', () {
    final source = File('lib/features/recovery/domain/passphrase_policy.dart')
        .readAsStringSync();
    final imports = source
        .split('\n')
        .where((l) => l.startsWith('import '))
        .toList();
    expect(imports, everyElement(startsWith("import 'dart:")));
    expect(imports.join(), isNot(contains('dart:io')));
  });
}

String _hex2(int b) => b.toRadixString(16).padLeft(2, '0');
