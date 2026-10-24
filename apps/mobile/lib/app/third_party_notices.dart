/// Licence notices that Flutter does not collect from pub packages, added
/// to the licence registry so they ship on the licence page: the native
/// ONNX Runtime library, the bundled PaddleOCR models and thai-slip-ocr,
/// whose label ideas the generic slip template adapts. The texts are the
/// verbatim upstream files under `assets/licenses/`.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Package names shown on the licence page.
const String thaiSlipOcrPackage = 'thai-slip-ocr';
const String onnxRuntimePackage = 'ONNX Runtime';
const String paddleOcrModelsPackage = 'PaddleOCR PP-OCRv5 models';

/// One bundled notice file and the packages it covers.
typedef ThirdPartyNotice = ({String package, String asset});

/// Every bundled notice, in licence-page order.
const List<ThirdPartyNotice> thirdPartyNotices = [
  (
    package: thaiSlipOcrPackage,
    asset: 'assets/licenses/thai-slip-ocr.LICENSE.txt',
  ),
  (
    package: onnxRuntimePackage,
    asset: 'assets/licenses/onnxruntime.LICENSE.txt',
  ),
  (
    package: onnxRuntimePackage,
    asset: 'assets/licenses/onnxruntime.ThirdPartyNotices.txt',
  ),
  (
    package: paddleOcrModelsPackage,
    asset: 'assets/licenses/PaddleOCR.LICENSE.txt',
  ),
];

/// Adds [thirdPartyNotices] to [LicenseRegistry]. The files load only when
/// the licence page reads the registry. Call once, at startup.
void registerThirdPartyNotices() {
  LicenseRegistry.addLicense(() async* {
    for (final notice in thirdPartyNotices) {
      yield LicenseEntryWithLineBreaks([
        notice.package,
      ], await rootBundle.loadString(notice.asset));
    }
  });
}
