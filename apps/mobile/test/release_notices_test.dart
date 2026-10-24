// Third-party notices that Flutter does not collect from pub packages and
// that must ship on the licence page: thai-slip-ocr (MIT; label ideas for
// the generic slip template, 005 D-02 change of 2026-10-24), ONNX Runtime
// 1.28.0 (MIT, plus its third-party notices; native library) and the
// PaddleOCR PP-OCRv5 models (Apache-2.0; bundled assets). See
// specs/005-capture-recovery/validation/ocr-spike.md, "Licence notices".
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/third_party_notices.dart';
import 'package:mobile/core/crypto/sha256.dart';

/// SHA-256 of each notice file as fetched from upstream on 2026-10-24.
const Map<String, String> _digests = {
  'assets/licenses/thai-slip-ocr.LICENSE.txt':
      '9f3ad5c013ac2c5d831065287a53b517ad8f197fd50679b53508d38db5299ea1',
  'assets/licenses/onnxruntime.LICENSE.txt':
      '2f07c72751aed99790b8a4869cf2311df85a860b22ded05fa22803587a48922c',
  'assets/licenses/onnxruntime.ThirdPartyNotices.txt':
      '0e07b95f3a8d6230037707c5c4a2b554d12c4cb67369669ac255635528ffcee2',
  'assets/licenses/PaddleOCR.LICENSE.txt':
      '3840c5c0c61c294264d2dd77b8777be6ddd90121ef4e0e64abcd22edea581d6e',
};

String _text(LicenseEntry entry) =>
    entry.paragraphs.map((p) => p.text).join('\n');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(LicenseRegistry.reset);

  test('the notices are registered with the licence registry', () async {
    registerThirdPartyNotices();
    final entries = await LicenseRegistry.licenses.toList();
    List<String> textsFor(String package) => [
      for (final entry in entries)
        if (entry.packages.contains(package)) _text(entry),
    ];

    final slipOcr = textsFor(thaiSlipOcrPackage);
    expect(slipOcr, hasLength(1));
    expect(slipOcr.single, contains('MIT License'));
    expect(slipOcr.single, contains('Copyright (c) 2026 Wutthiwat'));

    final ort = textsFor(onnxRuntimePackage);
    expect(ort, hasLength(2));
    expect(ort.first, contains('Copyright (c) Microsoft Corporation'));
    expect(ort.last, contains('THIRD PARTY SOFTWARE NOTICES'));

    final models = textsFor(paddleOcrModelsPackage);
    expect(models, hasLength(1));
    expect(models.single, contains('Apache License'));
    expect(models.single, contains('Copyright (c) 2016 PaddlePaddle Authors'));
  });

  test('the notice files are the verbatim upstream texts and are bundled', () {
    expect(
      Directory('assets/licenses')
          .listSync()
          .whereType<File>()
          .map((f) => 'assets/licenses/${f.uri.pathSegments.last}')
          .toSet(),
      _digests.keys.toSet(),
    );
    for (final MapEntry(key: path, value: digest) in _digests.entries) {
      expect(sha256Hex(File(path).readAsBytesSync()), digest, reason: path);
    }
    expect(
      thirdPartyNotices.map((n) => n.asset).toSet(),
      _digests.keys.toSet(),
    );
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      pubspec,
      contains(RegExp(r'^\s+- assets/licenses/$', multiLine: true)),
    );
  });

  test('main registers the notices before the app runs', () {
    final main = File('lib/main.dart').readAsStringSync();
    final register = main.indexOf('registerThirdPartyNotices();');
    expect(register, isNonNegative);
    expect(register, lessThan(main.indexOf('runApp(')));
  });
}
