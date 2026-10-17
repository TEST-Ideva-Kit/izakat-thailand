// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appTitle => 'iZakat';

  @override
  String get appSubtitle => 'บัญชีเงินส่วนตัว';

  @override
  String get prototypeNotice =>
      'ต้นแบบนี้ใช้กับข้อมูลทดสอบสมมติเท่านั้น โปรดอย่ากรอกข้อมูลการเงินจริง';

  @override
  String get noCalculationNotice =>
      'ต้นแบบนี้บันทึกเฉพาะจำนวนเงินที่คุณกรอก ไม่ได้คำนวณซะกาต และไม่ได้ตัดสินว่าทรัพย์สินใดต้องจ่ายซะกาต';

  @override
  String get localStorageNotice =>
      'ข้อมูลของคุณเก็บไว้ในอุปกรณ์นี้เท่านั้น มีการเข้ารหัส และใช้งานได้แบบออฟไลน์ ไม่ต้องลงทะเบียนหรือสร้างบัญชีผู้ใช้';

  @override
  String get languageMenuTooltip => 'ภาษา';

  @override
  String get languageSystem => 'ภาษาของอุปกรณ์';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageThai => 'ไทย';

  @override
  String get aboutTooltip => 'เกี่ยวกับต้นแบบนี้';

  @override
  String get aboutTitle => 'เกี่ยวกับต้นแบบนี้';

  @override
  String get aboutStorageHeading => 'การจัดเก็บในอุปกรณ์';

  @override
  String get aboutScopeHeading => 'สิ่งที่ต้นแบบนี้ทำ';

  @override
  String get statusOpening => 'กำลังเปิดข้อมูลในอุปกรณ์…';

  @override
  String get statusCreating => 'กำลังสร้างบัญชีที่เข้ารหัสในอุปกรณ์…';

  @override
  String get statusResuming => 'กำลังตั้งค่าต่อ…';

  @override
  String get statusRecovering => 'กำลังดำเนินการกับข้อมูลในอุปกรณ์…';

  @override
  String get closedTitle => 'ข้อมูลของคุณถูกปิดอยู่';

  @override
  String get closedBody =>
      'ระบบปิดข้อมูลไว้เพื่อความปลอดภัย เปิดอีกครั้งเมื่อคุณพร้อม';

  @override
  String get reopenAction => 'เปิดอีกครั้ง';

  @override
  String get welcomeTitle => 'ยินดีต้อนรับ';

  @override
  String get welcomeBody =>
      'เริ่มบัญชีใหม่ที่เข้ารหัสในอุปกรณ์นี้ ระบบจะไม่จัดเก็บสิ่งใดจนกว่าคุณจะเลือกเริ่ม';

  @override
  String get createDatasetAction => 'เริ่มบัญชีใหม่ในอุปกรณ์';

  @override
  String get unavailableTitle => 'ยังเปิดข้อมูลของคุณไม่ได้ในขณะนี้';

  @override
  String get unavailablePreserved => 'ข้อมูลเดิมของคุณยังไม่ถูกลบหรือแทนที่';

  @override
  String get unavailableAssistance =>
      'แอปยืนยันไม่ได้ว่าข้อมูลนี้เป็นของชุดใด จึงจะไม่ลบสิ่งใดที่นี่ ไฟล์ของคุณยังถูกเก็บไว้';

  @override
  String get retryAction => 'ลองอีกครั้ง';

  @override
  String get resumeSetupAction => 'ตั้งค่าต่อ';

  @override
  String get resetAction => 'ลบข้อมูลในอุปกรณ์และเริ่มใหม่';

  @override
  String get resetConfirmTitle => 'ลบข้อมูลในอุปกรณ์หรือไม่';

  @override
  String get resetConfirmBody =>
      'การดำเนินการนี้จะลบบัญชีที่เข้ารหัสและกุญแจของบัญชีออกจากอุปกรณ์นี้อย่างถาวร และย้อนกลับไม่ได้ ระบบจะสร้างบัญชีใหม่ก็ต่อเมื่อคุณเลือกเริ่มใหม่ภายหลัง';

  @override
  String orphanKeysConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'การดำเนินการนี้จะลบกุญแจเข้ารหัสที่หลงเหลือ $count รายการออกจากอุปกรณ์นี้ โดยไม่เปิดข้อมูลบัญชีใด ๆ',
    );
    return '$_temp0';
  }

  @override
  String get removeKeysAction => 'ลบกุญแจที่หลงเหลือ';

  @override
  String get deletionPendingTitle => 'การลบยังไม่เสร็จ';

  @override
  String get deletionPendingBody =>
      'การลบข้อมูลในอุปกรณ์ที่คุณยืนยันไว้ถูกขัดจังหวะ ต้องลบให้เสร็จก่อนจึงจะใช้งานแอปได้';

  @override
  String get finishDeletionAction => 'ลบให้เสร็จ';

  @override
  String get finishDeletionConfirmBody =>
      'ลบข้อมูลในอุปกรณ์ที่คุณเลือกลบให้เสร็จหรือไม่ การดำเนินการนี้ย้อนกลับไม่ได้';

  @override
  String get cancelAction => 'ยกเลิก';

  @override
  String get confirmDeleteAction => 'ลบ';

  @override
  String get actionFailed => 'ดำเนินการนี้ไม่สำเร็จ โปรดลองอีกครั้ง';

  @override
  String get privacyCoverLabel => 'ซ่อนเนื้อหาไว้ขณะที่แอปทำงานอยู่เบื้องหลัง';

  @override
  String get foregroundFailedTitle => 'เปิดกลับมาอย่างปลอดภัยไม่ได้';

  @override
  String get foregroundFailedBody =>
      'เนื้อหาของคุณจะถูกซ่อนไว้จนกว่าจะตรวจสอบข้อมูลได้อีกครั้ง';

  @override
  String get showRecoveryAction => 'แสดงตัวเลือกการกู้คืน';

  @override
  String get startupFailedBody =>
      'เข้าถึงพื้นที่จัดเก็บในอุปกรณ์ไม่ได้ โปรดปิดแล้วเปิดแอปใหม่ ระบบไม่ได้สร้างหรือลบสิ่งใด';

  @override
  String get deletionOutcomeComplete => 'ลบข้อมูลในอุปกรณ์แล้ว';

  @override
  String get deletionOutcomePending => 'การลบยังไม่เสร็จ โปรดลองอีกครั้ง';

  @override
  String get deletionOutcomeConflict =>
      'ไม่ได้ลบสิ่งใด เพราะข้อมูลไม่ตรงกับที่คุณยืนยัน';

  @override
  String get deletionOutcomeStorageUnavailable =>
      'อ่านพื้นที่จัดเก็บไม่ได้ ไม่ได้ลบสิ่งใด';

  @override
  String get reasonMarkerInvalid =>
      'อ่านหรือจดจำบันทึกที่ระบุข้อมูลในอุปกรณ์ของคุณไม่ได้';

  @override
  String get reasonOrphanDatabase =>
      'พบไฟล์บัญชีแต่ไม่พบบันทึกที่ระบุไฟล์เหล่านั้น';

  @override
  String get reasonOrphanKey => 'พบกุญแจเข้ารหัสที่หลงเหลือโดยไม่มีข้อมูลบัญชี';

  @override
  String get reasonInterruptedInitialization =>
      'การตั้งค่าบัญชีถูกขัดจังหวะก่อนเสร็จ';

  @override
  String get reasonDatabaseMissing => 'ไม่พบไฟล์บัญชี';

  @override
  String get reasonDeletionPending => 'การลบที่ยืนยันไว้ถูกขัดจังหวะ';

  @override
  String get reasonKeyAbsent => 'ไม่พบกุญแจเข้ารหัสของบัญชี';

  @override
  String get reasonKeyLocked =>
      'พื้นที่จัดเก็บที่ปลอดภัยถูกล็อกอยู่ โปรดปลดล็อกอุปกรณ์แล้วลองอีกครั้ง';

  @override
  String get reasonKeyCorrupt => 'กุญแจเข้ารหัสของบัญชีเสียหาย';

  @override
  String get reasonKeyStoreFailure => 'อ่านพื้นที่จัดเก็บที่ปลอดภัยไม่ได้';

  @override
  String get reasonCipherUnavailable =>
      'การเข้ารหัสใช้ไม่ได้ในแอปรุ่นนี้หรือบนอุปกรณ์นี้';

  @override
  String get reasonDecryptionFailed =>
      'ถอดรหัสบัญชีด้วยกุญแจที่จัดเก็บไว้ไม่ได้';

  @override
  String get reasonDatabaseCorrupt => 'ไฟล์บัญชีเสียหาย';

  @override
  String get reasonIoFailure => 'อ่านพื้นที่จัดเก็บของอุปกรณ์ไม่ได้';

  @override
  String get reasonAlreadyOpen => 'บัญชีเปิดอยู่ในแอปแล้ว';

  @override
  String get reasonUnknown => 'เปิดบัญชีไม่ได้';

  @override
  String get schemaReady => 'บัญชีพร้อมใช้งาน';

  @override
  String get schemaTooNew =>
      'บัญชีนี้บันทึกโดยแอปรุ่นที่ใหม่กว่า โปรดอัปเดตแอปแล้วลองอีกครั้ง';

  @override
  String get schemaMigrationFailed =>
      'ปรับรูปแบบบัญชีไม่สำเร็จ ระบบยังเก็บรูปแบบเดิมไว้';

  @override
  String get schemaUnknown => 'ไฟล์บัญชีอยู่ในรูปแบบที่ไม่รู้จัก';

  @override
  String get schemaIdentityMismatch => 'ไฟล์บัญชีเป็นของชุดข้อมูลอื่นในอุปกรณ์';

  @override
  String get schemaIntegrityFailure => 'บัญชีไม่ผ่านการตรวจสอบความถูกต้อง';

  @override
  String get schemaIoFailure => 'อ่านหรือเขียนไฟล์บัญชีไม่ได้';

  @override
  String get conflictStaleRevision =>
      'มีการเปลี่ยนแปลงหลังจากที่คุณเปิดหน้านี้ โปรดตรวจสอบรายการล่าสุดแล้วลองอีกครั้ง';

  @override
  String get conflictCommandIdReused =>
      'คำขอนี้เคยใช้กับการเปลี่ยนแปลงอื่นแล้ว โปรดเริ่มการเปลี่ยนแปลงใหม่';

  @override
  String get issueAmbiguousDate =>
      'วันที่นี้อ่านได้มากกว่าหนึ่งแบบ โปรดเลือกวันที่ที่ต้องการ';

  @override
  String get issueFutureDate => 'วันที่นี้อยู่ในอนาคต จึงยังเป็นฉบับร่าง';

  @override
  String get issueUnknownBalance => 'ไม่ทราบยอดคงเหลือ';

  @override
  String get issueMissingSelection => 'ยังไม่ได้เลือกว่าจะนับรวมหรือไม่';

  @override
  String get issueUndecidedSelection => 'ยังไม่ได้ตัดสินใจว่าจะนับรวมหรือไม่';

  @override
  String get issueStaleSelection =>
      'จำนวนที่เลือกไว้ไม่เป็นปัจจุบันเพราะยอดคงเหลือเปลี่ยนไป โปรดยืนยันอีกครั้ง';

  @override
  String get issueConflictingSelection =>
      'มีตัวเลือกการนับรวมมากกว่าหนึ่งรายการ';

  @override
  String get issueMissingFx => 'ไม่มีอัตราแลกเปลี่ยนของวันที่นี้';

  @override
  String get issueConflictingFx => 'อัตราแลกเปลี่ยนของวันที่นี้ขัดแย้งกัน';

  @override
  String get issueConflictingMembership =>
      'บัญชีหนึ่งอยู่ในกลุ่มพอร์ตมากกว่าหนึ่งกลุ่ม';

  @override
  String get issueRepresentationNotChosen =>
      'โปรดเลือกว่าจะนับยอดรวมของพอร์ตหรือนับรายการที่ถือครอง';

  @override
  String get issueRepresentationSwitchUnreconciled =>
      'การเปลี่ยนวิธีนับพอร์ตต้องกระทบยอดก่อน';

  @override
  String get issueRepresentationCurrencyMismatch =>
      'พอร์ตและรายการที่ถือครองใช้สกุลเงินต่างกัน';

  @override
  String get issueConflictingRepresentation =>
      'มีวิธีนับพอร์ตที่ใช้งานอยู่มากกว่าหนึ่งวิธี';

  @override
  String get issueInactiveRepresentation =>
      'มุมมองพอร์ตนี้ไม่ใช่วิธีนับที่ใช้งานอยู่';

  @override
  String get issueCashFlowClassificationPending =>
      'โปรดเลือกว่าเงินนี้เป็นรายรับ รายจ่าย หรือไม่ใช่ทั้งสองอย่าง';

  @override
  String get issueAmountOverflow => 'จำนวนเงินมากเกินกว่าจะบันทึกได้';

  @override
  String get issueIncompleteTransfer =>
      'การโอนเกี่ยวข้องกับบัญชีที่ไม่ได้ติดตาม ยอดรวมจึงยังไม่ครบ';

  @override
  String get issueTransferResolutionPending =>
      'การเชื่อมโยงการโอนต้องมียอดเริ่มต้นหรือการตรวจยอดก่อน';

  @override
  String get issueRebaseConfirmationRequired =>
      'ยอดเริ่มต้นของบัญชีที่เชื่อมโยงอาจรวมการโอนนี้แล้ว โปรดยืนยัน';

  @override
  String get issueNegativeBalance => 'การเปลี่ยนแปลงนี้จะทำให้ยอดคงเหลือติดลบ';

  @override
  String get issueChronologyUncertain =>
      'ผลนี้ขึ้นกับลำดับของรายการในวันเดียวกัน โปรดตรวจสอบลำดับ';

  @override
  String get issueUnresolvedCoverage =>
      'รายการบางรายการในวันเดียวกันยังไม่ได้ระบุว่ารวมอยู่ในการตรวจยอดนี้หรือไม่';

  @override
  String get issueCoverageCycle =>
      'การระบุก่อนหรือหลังของรายการเหล่านี้ขัดแย้งกันเอง';

  @override
  String get issueCoverageContradiction =>
      'การระบุก่อนหรือหลังขัดแย้งกับวันที่หรือเวลาที่บันทึกไว้';

  @override
  String get issueFeeConfirmationRequired =>
      'โปรดยืนยันค่าธรรมเนียมเพื่อคำนวณจำนวนก่อนหักค่าธรรมเนียม';

  @override
  String get issueMissingRemovedValue =>
      'โปรดกรอกมูลค่าที่บันทึกไว้ของส่วนที่ขายออก';

  @override
  String get issueDependentRecords =>
      'รายการคืนเงินหรือรายการกลับรายการที่เชื่อมโยงอยู่จะไม่สอดคล้องกับรายการเดิมอีกต่อไป';

  @override
  String get issueBeforeOpening => 'รายการนี้ลงวันที่ก่อนยอดเริ่มต้นของบัญชี';

  @override
  String get issueConflictingOpening =>
      'บัญชีนี้มียอดเริ่มต้นมากกว่าหนึ่งรายการ';

  @override
  String get fieldRequired => 'ต้องกรอกช่องนี้';

  @override
  String get fieldInvalidFormat => 'รูปแบบไม่ถูกต้อง';

  @override
  String get fieldInvalidDate => 'วันที่ไม่ถูกต้อง';

  @override
  String get fieldInvalidStableId => 'การอ้างอิงรายการไม่ถูกต้อง';

  @override
  String get fieldExcessPrecision => 'ทศนิยมมากเกินไปสำหรับสกุลเงินนี้';

  @override
  String get fieldOverflow => 'จำนวนเงินมากเกินไป';

  @override
  String get fieldCurrencyMismatch => 'สกุลเงินไม่ตรงกัน';

  @override
  String get fieldUnsupportedCurrency => 'ไม่รองรับสกุลเงินนี้';

  @override
  String get fieldUnsupportedAccountType => 'ไม่รองรับประเภทบัญชีนี้';

  @override
  String get fieldNotAllowedForAccountType => 'ใช้กับบัญชีประเภทนี้ไม่ได้';

  @override
  String get fieldCurrencyImmutable =>
      'เปลี่ยนสกุลเงินของบัญชีหลังจากบันทึกรายการแล้วไม่ได้';

  @override
  String get fieldMustBePositive => 'โปรดกรอกจำนวนที่มากกว่าศูนย์';

  @override
  String get fieldMustBeNonNegative => 'จำนวนต้องไม่ติดลบ';

  @override
  String get fieldExceedsOwnedBalance => 'จำนวนมากกว่าส่วนที่คุณเป็นเจ้าของ';

  @override
  String get fieldNotAllowedForMode =>
      'ใช้กับตัวเลือกการนับรวมที่เลือกไว้ไม่ได้';

  @override
  String get fieldInvalidShare => 'สัดส่วนความเป็นเจ้าของไม่ถูกต้อง';

  @override
  String get fieldUnknownBalance => 'ไม่ทราบยอดคงเหลือ';

  @override
  String get fieldNoChange => 'ไม่มีการเปลี่ยนแปลง';

  @override
  String get fieldInvalidGroup => 'กลุ่มพอร์ตไม่ถูกต้อง';

  @override
  String get fieldInvalidAdjustment => 'การปรับยอดไม่ถูกต้อง';

  @override
  String get fieldUnknownAccount => 'ไม่พบบัญชี';

  @override
  String get fieldInvalidLink => 'รายการที่เชื่อมโยงไม่ถูกต้อง';

  @override
  String get fieldExceedsRemaining => 'จำนวนมากกว่าส่วนที่เหลืออยู่';

  @override
  String get fieldBeforeOriginal => 'วันที่อยู่ก่อนรายการเดิม';

  @override
  String get fieldInvalidRecurrence => 'การตั้งค่าการทำซ้ำไม่ถูกต้อง';

  @override
  String get fieldSameAccount => 'โปรดเลือกบัญชีสองบัญชีที่ต่างกัน';

  @override
  String get fieldPrincipalMismatch => 'จำนวนเงินรวมกันไม่เท่ากับเงินต้น';

  @override
  String get fieldInvalidEndpoint => 'บัญชีฝั่งนี้ของการโอนไม่ถูกต้อง';

  @override
  String get fieldDoesNotMatchLedger => 'ไม่ตรงกับข้อมูลในบัญชี';

  @override
  String get fieldAlreadyVoided => 'รายการนี้ถูกยกเลิกไปแล้ว';

  @override
  String get fieldOpeningExists =>
      'บัญชีนี้มียอดเริ่มต้นแล้ว โปรดใช้การปรับสัดส่วนความเป็นเจ้าของหรือการตรวจยอดแทน';

  @override
  String get accountTypeCash => 'เงินสด';

  @override
  String get accountTypeBank => 'บัญชีธนาคาร';

  @override
  String get accountTypeEWallet =>
      'กระเป๋าเงินอิเล็กทรอนิกส์ (เงินที่ใช้จ่ายได้)';

  @override
  String get accountTypeInvestment => 'การลงทุน';

  @override
  String get selectionModeFull => 'ยอดคงเหลือทั้งหมด';

  @override
  String get selectionModeSpecified => 'จำนวนที่ระบุ';

  @override
  String get selectionModeExcluded => 'ไม่นับรวม';

  @override
  String get selectionModeUndecided => 'ยังไม่ได้ตัดสินใจ';

  @override
  String selectionStatusFull(String amount) {
    return 'ยอดคงเหลือทั้งหมด: $amount';
  }

  @override
  String selectionStatusSpecified(String amount) {
    return 'จำนวนที่ระบุ: $amount';
  }

  @override
  String get selectionStatusExcluded => 'ไม่นับรวมตามที่คุณเลือก';

  @override
  String get selectionStatusUndecided => 'ยังไม่ได้ตัดสินใจ';

  @override
  String selectionStatusStale(String amount) {
    return 'ไม่เป็นปัจจุบัน: ยอดคงเหลือเปลี่ยนไปหลังจากที่คุณเลือก $amount โปรดยืนยันอีกครั้ง';
  }

  @override
  String get selectionStatusUnknownBalance => 'เลือกแล้ว แต่ไม่ทราบยอดคงเหลือ';

  @override
  String get selectionStatusNone => 'ยังไม่ได้เลือก';

  @override
  String get selectionStatusConflicting =>
      'มีตัวเลือกที่ขัดแย้งกันในวันเดียวกัน โปรดตรวจสอบ';

  @override
  String get balanceUnknownNoOpening => 'ไม่ทราบ: ยังไม่มียอดเริ่มต้น';

  @override
  String get balanceUnknownOverflow => 'ไม่ทราบ: จำนวนมากเกินไป';

  @override
  String get balanceUnknownCurrency => 'ไม่ทราบ: สกุลเงินไม่ตรงกัน';

  @override
  String get balanceUnknownCoverage =>
      'ไม่ทราบ: ต้องตรวจสอบลำดับของรายการในวันเดียวกัน';

  @override
  String get balanceUnknownConflictingOpening =>
      'ไม่ทราบ: มียอดเริ่มต้นมากกว่าหนึ่งรายการ';

  @override
  String ownedBalanceText(String balance) {
    return 'ส่วนที่เป็นเจ้าของ: $balance';
  }

  @override
  String ownedBalanceOn(String date, String balance) {
    return 'ยอดคงเหลือส่วนที่เป็นเจ้าของ ณ $date: $balance';
  }

  @override
  String issueForSubject(String subject, String issue) {
    return '$subject: $issue';
  }

  @override
  String get loading => 'กำลังโหลด…';

  @override
  String get storageReadFailed =>
      'ยังอ่านข้อมูลของคุณไม่ได้ในขณะนี้ ระบบจะไม่แสดงสิ่งใดเป็นศูนย์';

  @override
  String get commandStorageUnavailable =>
      'บันทึกไม่ได้เพราะยังเข้าถึงข้อมูลของคุณไม่ได้ในขณะนี้ ไม่มีการเปลี่ยนแปลงใด';

  @override
  String get changeDateAction => 'เปลี่ยนวันที่';

  @override
  String get setupTitle => 'บัญชีของคุณ';

  @override
  String get setupAccountsHeading => 'บัญชี';

  @override
  String get setupEmpty => 'ยังไม่มีบัญชี';

  @override
  String get setupNoVerification =>
      'แอปไม่เชื่อมต่อหรือตรวจสอบกับธนาคาร กองทุน หรือโบรกเกอร์ของคุณ ชื่อบัญชี ประเภท และชื่อย่อหลักทรัพย์เป็นคำอธิบายของคุณเอง';

  @override
  String get addAccountAction => 'เพิ่มบัญชี';

  @override
  String investmentDescription(String details) {
    return '$details (คำอธิบายของคุณ ไม่ได้ตรวจสอบ)';
  }

  @override
  String get accountScreenTitle => 'บัญชีใหม่';

  @override
  String get accountNameLabel => 'ชื่อบัญชี';

  @override
  String get accountTypeLabel => 'ประเภทบัญชี';

  @override
  String get currencyLabel => 'สกุลเงิน';

  @override
  String get investmentSubtypeLabel =>
      'ประเภทการลงทุน (ไม่บังคับ เช่น กองทุนเพื่อการเลี้ยงชีพ)';

  @override
  String get tickerLabel => 'ชื่อย่อหรือรหัส (ไม่บังคับ)';

  @override
  String get investmentDetailsNote =>
      'เป็นคำอธิบายเท่านั้น แอปไม่ได้ตรวจสอบการถือครอง ราคา หรือชื่อย่อหลักทรัพย์';

  @override
  String get openingHeading => 'จำนวนที่คุณเป็นเจ้าของ';

  @override
  String get openingAmountLabel => 'จำนวนส่วนที่เป็นเจ้าของ';

  @override
  String get openingDateLabel => 'มูลค่า ณ วันที่';

  @override
  String get sharedAccountLabel => 'บัญชีร่วม: คำนวณส่วนของฉัน';

  @override
  String get wholeValueLabel => 'มูลค่าทั้งบัญชี';

  @override
  String get ownershipShareLabel => 'สัดส่วนของคุณ';

  @override
  String derivedOwnedText(String amount) {
    return 'จำนวนส่วนที่คุณเป็นเจ้าของ: $amount';
  }

  @override
  String get derivedRoundedText =>
      'ปัดเศษหนึ่งครั้งเป็นหน่วยที่เล็กที่สุดของสกุลเงิน';

  @override
  String confirmOwnedLabel(String amount) {
    return 'ฉันยืนยันว่าจำนวนส่วนที่ฉันเป็นเจ้าของคือ $amount';
  }

  @override
  String get confirmOwnedRequired => 'โปรดยืนยันจำนวนส่วนที่คุณเป็นเจ้าของก่อน';

  @override
  String get selectionHeading => 'นับรวมในจำนวนที่คุณเลือกหรือไม่';

  @override
  String get selectionExplanation =>
      'นี่เป็นการเลือกของคุณเอง ไม่ใช่การวินิจฉัยว่าทรัพย์สินใดต้องจ่ายซะกาต';

  @override
  String get selectionRequired => 'โปรดเลือกหนึ่งตัวเลือก';

  @override
  String get specifiedAmountLabel => 'จำนวนที่ระบุ';

  @override
  String specifiedBoundsHint(String amount) {
    return 'ตั้งแต่ 0 ถึง $amount';
  }

  @override
  String get rationaleLabel => 'หมายเหตุ (ไม่บังคับ)';

  @override
  String get saveAccountAction => 'บันทึกบัญชี';

  @override
  String get accountPartiallySaved =>
      'บันทึกบัญชีแล้ว แต่ยังไม่ครบทุกรายละเอียด โปรดแก้ไขช่องที่ระบุแล้วบันทึกอีกครั้ง';

  @override
  String selectionEditorTitle(String account) {
    return 'ตัวเลือกของ $account';
  }

  @override
  String currentSelectionLabel(String status) {
    return 'ตัวเลือกปัจจุบัน: $status';
  }

  @override
  String get selectionDateLabel => 'ตัวเลือกมีผลตั้งแต่';

  @override
  String get saveSelectionAction => 'บันทึกตัวเลือก';

  @override
  String get overviewTitle => 'ภาพรวม';

  @override
  String overviewAsOf(String date) {
    return 'ณ วันที่ $date';
  }

  @override
  String get overviewUpdating =>
      'กำลังปรับปรุงหลังการเปลี่ยนแปลงล่าสุด ตัวเลขที่แสดงเป็นของก่อนการเปลี่ยนแปลงนั้น';

  @override
  String get overviewFiguresNotConfirmed =>
      'รีเฟรชไม่สำเร็จ ตัวเลขนี้เป็นค่าที่อ่านได้ล่าสุดและอาจไม่เป็นปัจจุบัน จึงยังไม่ยืนยันว่าครบถ้วน';

  @override
  String get entrySavedAnnouncement => 'บันทึกรายการแล้ว';

  @override
  String get formCheckFields =>
      'ยังไม่ได้บันทึก โปรดตรวจสอบช่องที่มีข้อผิดพลาด';

  @override
  String get wealthHeading => 'ความมั่งคั่งที่บันทึกไว้';

  @override
  String get wealthComplete => 'ทราบยอดคงเหลือที่นับรวมทั้งหมดแล้ว';

  @override
  String get wealthIncomplete =>
      'ยังไม่ครบ: แสดงเฉพาะจำนวนที่ทราบ จำนวนที่ไม่ทราบไม่ได้นับเป็นศูนย์';

  @override
  String get wealthNoAccounts => 'ยังไม่มีบัญชี';

  @override
  String get noAmountKnown => 'ยังไม่ทราบจำนวน';

  @override
  String reportingTotal(String currency, String amount, String date) {
    return 'ยอดรวมเป็น $currency: $amount โดยใช้อัตราแลกเปลี่ยนของคุณ ณ วันที่ $date';
  }

  @override
  String reportingIncomplete(String currency, String date, String codes) {
    return 'รวมเป็น $currency ไม่ได้: ไม่มีอัตราแลกเปลี่ยน ณ วันที่ $date สำหรับ $codes จึงแสดงแยกตามสกุลเงิน';
  }

  @override
  String get reportingOverflow => 'ยอดรวมที่แปลงแล้วมากเกินกว่าจะแสดงได้';

  @override
  String get selectedHeading => 'จำนวนที่เลือก';

  @override
  String get selectedLabel => 'อ้างอิงจากทรัพย์สินและจำนวนเงินที่คุณเลือก';

  @override
  String get selectedSubtotalLabel => 'ยอดรวมที่เลือก';

  @override
  String get selectedKnownSubtotalLabel =>
      'ยอดรวมที่เลือกเท่าที่ทราบ (ยังไม่ครบ)';

  @override
  String get selectedComplete =>
      'ทุกบัญชีที่นับรวมมีตัวเลือกที่เป็นปัจจุบันแล้ว';

  @override
  String get selectedIncomplete =>
      'ยังไม่ครบ: รายการเหล่านี้ต้องการการเลือกหรือการตรวจสอบจากคุณ';

  @override
  String excludedByChoice(String names) {
    return 'ไม่นับรวมตามที่คุณเลือก (ไม่ใช่การวินิจฉัยว่าได้รับการยกเว้น): $names';
  }

  @override
  String get accountsHeading => 'บัญชี';

  @override
  String get countedText => 'นับรวม';

  @override
  String get alternativeText =>
      'มุมมองทางเลือกของพอร์ต: ไม่นับรวม จึงไม่มีการนับซ้ำ';

  @override
  String get notCountedText => 'ยังไม่นับรวมจนกว่าจะเลือกวิธีนับพอร์ต';

  @override
  String get manageAccountsAction => 'จัดการบัญชี';

  @override
  String get portfolioGroupsAction => 'กลุ่มพอร์ต';

  @override
  String get groupsTitle => 'กลุ่มพอร์ต';

  @override
  String get groupsIntro =>
      'หากบัญชีหนึ่งเป็นยอดรวมของพอร์ตและบัญชีอื่นเป็นรายการที่ถือครองในพอร์ตนั้น ให้จัดเป็นกลุ่มเพื่อให้เงินจำนวนเดียวกันถูกนับเพียงครั้งเดียว คุณเลือกได้ว่าจะนับมุมมองใด';

  @override
  String get groupsEmpty => 'ยังไม่มีกลุ่มพอร์ต';

  @override
  String groupName(String name) {
    return 'พอร์ต: $name';
  }

  @override
  String groupMembers(String total, String holdings) {
    return 'ยอดรวม: $total รายการที่ถือครอง: $holdings';
  }

  @override
  String get representationTotal => 'นับยอดรวมของพอร์ต';

  @override
  String get representationHoldings => 'นับรายการที่ถือครองแต่ละรายการ';

  @override
  String get representationNone => 'ยังไม่ได้เลือกวิธีนับ ยอดรวมจึงยังไม่ครบ';

  @override
  String representationActive(String choice, String date) {
    return 'ปัจจุบัน: $choice ตั้งแต่ $date';
  }

  @override
  String get switchDateLabel => 'ตัวเลือกมีผลตั้งแต่';

  @override
  String get chooseRepresentationAction => 'บันทึกวิธีนับ';

  @override
  String switchMismatch(
    String date,
    String total,
    String holdings,
    String difference,
  ) {
    return 'ณ สิ้นวันที่ $date มุมมองทั้งสองไม่เท่ากัน: ยอดรวมพอร์ต $total รายการที่ถือครอง $holdings ส่วนต่าง $difference โปรดอธิบายส่วนต่างเพื่อเปลี่ยนวิธีนับ';
  }

  @override
  String get adjustmentAccountLabel => 'ส่วนต่างเป็นของบัญชีใด';

  @override
  String get adjustmentAmountLabel =>
      'จำนวนที่ปรับ (ใช้เครื่องหมายลบสำหรับการลดลง)';

  @override
  String get adjustmentReasonLabel => 'เหตุผล';

  @override
  String get newGroupHeading => 'กลุ่มพอร์ตใหม่';

  @override
  String get groupTotalLabel => 'บัญชียอดรวมของพอร์ต';

  @override
  String get groupHoldingsLabel => 'บัญชีรายการที่ถือครอง';

  @override
  String get createGroupAction => 'สร้างกลุ่ม';

  @override
  String get entryTitle => 'รายการใหม่';

  @override
  String get entryDraftNote =>
      'รายการของคุณจะถูกเก็บเป็นฉบับร่างที่เข้ารหัสในอุปกรณ์นี้จนกว่าคุณจะบันทึก ฉบับร่างไม่เปลี่ยนยอดคงเหลือใด ๆ';

  @override
  String get entryTypeLabel => 'ประเภท';

  @override
  String get entryTypeIncome => 'รายรับ';

  @override
  String get entryTypeExpense => 'รายจ่าย';

  @override
  String get entryTypeRefund => 'เงินคืน';

  @override
  String get entryTypeReversal => 'การกลับรายการ';

  @override
  String get entryTypeTransfer => 'การโอน';

  @override
  String get entryTypeOpening => 'ยอดเริ่มต้น';

  @override
  String get entryTypeValuation => 'การประเมินมูลค่า';

  @override
  String get entryTypeReconciliation => 'การตรวจยอด';

  @override
  String get entryTypeOwnershipAdjustment => 'การปรับสัดส่วนความเป็นเจ้าของ';

  @override
  String get entryAmountLabel => 'จำนวนเงิน';

  @override
  String get entryAccountLabel => 'บัญชี';

  @override
  String get entryNoAccounts => 'โปรดเพิ่มบัญชีก่อน';

  @override
  String get entryDateLabel => 'วันที่';

  @override
  String get entryCategoryLabel => 'หมวดหมู่';

  @override
  String get entryNoCategory => 'ไม่มีหมวดหมู่';

  @override
  String get postEntryAction => 'บันทึกรายการ';

  @override
  String get keepDraftAction => 'เก็บเป็นฉบับร่าง';

  @override
  String get discardDraftAction => 'ทิ้งฉบับร่าง';

  @override
  String get draftUnreadable =>
      'แอปรุ่นนี้อ่านฉบับร่างนี้ไม่ได้ คุณทิ้งฉบับร่างนี้ได้โดยไม่กระทบสิ่งอื่น';

  @override
  String get refundOffsetsLabel => 'เงินคืนนี้หักล้างกับอะไร';

  @override
  String get refundOffsetsExpense => 'รายจ่าย';

  @override
  String get refundOffsetsUnknown =>
      'ยังไม่แน่ใจ (จะยังเป็นฉบับร่างและไม่นับเป็นรายรับ)';

  @override
  String get refundFromHistoryHint =>
      'หากต้องการคืนเงินของรายจ่ายรายการใด ให้เปิดรายการนั้นในประวัติ';

  @override
  String get dateTextLabel => 'หรือพิมพ์หรือวางวันที่ (ไม่บังคับ)';

  @override
  String get dateTextHelper => 'เช่น 2026-04-03 หรือ 03/04/2026';

  @override
  String get dateUnrecognized =>
      'ใช้รูปแบบ ปี-เดือน-วัน หรือ วัน/เดือน/ปี โดยใช้ปีสี่หลัก';

  @override
  String dateReadsAs(String date, String order, String calendar) {
    return 'อ่านได้เป็น $date ($order, $calendar)';
  }

  @override
  String get dateCandidatesHeading => 'คุณหมายถึงวันที่ใด';

  @override
  String get dateNeedsChoice => 'โปรดเลือกวันที่ที่คุณหมายถึงก่อนบันทึก';

  @override
  String dateCandidateReading(String order, String calendar) {
    return 'อ่านแบบ $order, $calendar';
  }

  @override
  String get dateSuggestedNotConfirmed =>
      'แนะนำตามการตั้งค่าภาษา จะยังไม่ถูกเลือกจนกว่าคุณจะเลือกเอง';

  @override
  String get dateOrderDayMonthYear => 'วัน/เดือน/ปี';

  @override
  String get dateOrderMonthDayYear => 'เดือน/วัน/ปี';

  @override
  String get dateOrderYearMonthDay => 'ปี-เดือน-วัน';

  @override
  String get dateCalendarGregorian => 'ปีคริสต์ศักราช (ค.ศ.)';

  @override
  String get dateCalendarBuddhistEra => 'ปีพุทธศักราช (พ.ศ.)';

  @override
  String get templatesTitle => 'ฉบับร่างและแม่แบบ';

  @override
  String get templatesIntro =>
      'ฉบับร่างและแม่แบบไม่เปลี่ยนยอดคงเหลือใด ๆ แม่แบบเพียงช่วยกรอกฉบับร่างที่คุณตรวจสอบและบันทึกเอง';

  @override
  String get draftsHeading => 'ฉบับร่าง';

  @override
  String get draftsEmpty => 'ไม่มีฉบับร่าง';

  @override
  String get draftNoAccount => 'ยังไม่มีบัญชี';

  @override
  String get draftNoAmount => 'ยังไม่มีจำนวนเงิน';

  @override
  String draftDateToConfirm(String text) {
    return 'วันที่ที่ต้องยืนยัน: $text';
  }

  @override
  String get draftOther => 'การเปลี่ยนแปลงที่บันทึกไว้และรอการตรวจสอบ';

  @override
  String get resumeDraftAction => 'ทำต่อ';

  @override
  String get dueHeading => 'รายการจากแม่แบบที่ถึงรอบแล้ว';

  @override
  String get dueEmpty => 'ยังไม่มีรายการจากแม่แบบ';

  @override
  String dueOccurrence(String template, String date) {
    return '$template สำหรับ $date';
  }

  @override
  String get createDraftAction => 'สร้างฉบับร่าง';

  @override
  String get dismissAction => 'ข้าม';

  @override
  String get templatesHeading => 'แม่แบบ';

  @override
  String get templatesEmpty => 'ไม่มีแม่แบบ';

  @override
  String get newTemplateAction => 'แม่แบบใหม่';

  @override
  String get editTemplateAction => 'แก้ไขแม่แบบ';

  @override
  String get archiveTemplateAction => 'เก็บแม่แบบ';

  @override
  String monthlyOn(int day, String date) {
    return 'ทุกเดือนวันที่ $day ตั้งแต่ $date';
  }

  @override
  String get templateNeverPosts => 'แม่แบบไม่บันทึกรายการเอง';

  @override
  String get templateNameLabel => 'ชื่อแม่แบบ';

  @override
  String get templateAmountLabel => 'จำนวนเงินเริ่มต้น (ไม่บังคับ)';

  @override
  String get templateMonthlyLabel => 'ทำซ้ำทุกเดือน';

  @override
  String get templateDayLabel => 'วันที่ของเดือน';

  @override
  String get templateStartsLabel => 'เริ่มวันที่';

  @override
  String get saveTemplateAction => 'บันทึกแม่แบบ';

  @override
  String get categoriesHeading => 'หมวดหมู่';

  @override
  String get categoriesEmpty => 'ไม่มีหมวดหมู่';

  @override
  String get categoryNameLabel => 'ชื่อหมวดหมู่ใหม่';

  @override
  String get addCategoryAction => 'เพิ่มหมวดหมู่';

  @override
  String get historyTitle => 'ประวัติ';

  @override
  String get historyFiltersHeading => 'ตัวกรอง';

  @override
  String get historyFromLabel => 'ตั้งแต่';

  @override
  String get historyToLabel => 'ถึง';

  @override
  String get historyAccountsLabel => 'บัญชี';

  @override
  String get historyTypesLabel => 'ประเภท';

  @override
  String get historyCategoriesLabel => 'หมวดหมู่';

  @override
  String get historyClearFilters => 'ล้างตัวกรองบัญชี ประเภท และหมวดหมู่';

  @override
  String get historyEntriesHeading => 'รายการ';

  @override
  String get historyEmpty => 'ไม่มีรายการที่ตรงกัน';

  @override
  String get historyLoadMore => 'แสดงเพิ่มเติม';

  @override
  String get historyReloaded =>
      'ข้อมูลบัญชีเปลี่ยนไป จึงโหลดรายการใหม่ตั้งแต่ต้น';

  @override
  String historyMovement(String account, String amount) {
    return '$account: $amount';
  }

  @override
  String get historyLinked => 'เชื่อมโยงกับรายการก่อนหน้า';

  @override
  String historyCategory(String name) {
    return 'หมวดหมู่: $name';
  }

  @override
  String get refundOrReverseAction => 'คืนเงินหรือกลับรายการ';

  @override
  String get reverseAction => 'กลับรายการ';

  @override
  String get cashFlowHeading => 'รายรับและรายจ่าย';

  @override
  String cashFlowScope(String from, String to) {
    return 'ทุกบัญชี ตั้งแต่ $from ถึง $to';
  }

  @override
  String get cashFlowExcludes =>
      'ไม่รวมยอดเริ่มต้น การโอนระหว่างบัญชีของคุณ และการปรับมูลค่า';

  @override
  String get cashFlowNone => 'ไม่มีรายรับหรือรายจ่ายในช่วงนี้';

  @override
  String cashFlowLine(String label, String amount) {
    return '$label: $amount';
  }

  @override
  String get cashFlowIncome => 'รายรับ';

  @override
  String get cashFlowIncomeReversals => 'รายรับที่กลับรายการ';

  @override
  String get cashFlowNetIncome => 'รายรับสุทธิ';

  @override
  String get cashFlowExpense => 'รายจ่าย';

  @override
  String get cashFlowRefunds => 'เงินคืน';

  @override
  String get cashFlowExpenseReversals => 'รายจ่ายที่กลับรายการ';

  @override
  String get cashFlowNetExpense =>
      'รายจ่ายสุทธิ (หลังหักเงินคืนและการกลับรายการ)';

  @override
  String get cashFlowPending => 'บางรายการยังไม่นับรวมจนกว่าจะระบุประเภท:';

  @override
  String get refundTitle => 'เงินคืนหรือการกลับรายการ';

  @override
  String refundOriginal(String type, String amount, String date) {
    return 'รายการเดิม: $type $amount วันที่ $date';
  }

  @override
  String refundRemaining(String amount) {
    return 'ยังคืนเงินหรือกลับรายการได้อีก: $amount';
  }

  @override
  String get refundRemainingUnknown => 'ไม่ทราบจำนวนที่เหลือ';

  @override
  String get refundNotPossible => 'รายการนี้คืนเงินหรือกลับรายการไม่ได้';

  @override
  String get refundKindLabel => 'รายการนี้คืออะไร';

  @override
  String get refundKindRefundHint =>
      'เงินที่ได้คืนจากรายจ่ายนี้ ช่วยลดรายจ่ายสุทธิและไม่ใช่รายรับ';

  @override
  String get refundKindReversalHint =>
      'ยกเลิกบางส่วนของรายการนี้ในบัญชีเดียวกัน';

  @override
  String get overviewNewEntry => 'รายการใหม่';

  @override
  String get overviewHistory => 'ประวัติ';

  @override
  String get overviewDrafts => 'ฉบับร่างและแม่แบบ';

  @override
  String historyEntryTitle(String type, String date) {
    return '$type · $date';
  }

  @override
  String get issueOwnershipBasisChanged =>
      'ยอดคงเหลือที่ใช้ยืนยันการปรับสัดส่วนความเป็นเจ้าของนี้เปลี่ยนไป เพราะมีการแก้ไขรายการก่อนหน้า โปรดตรวจสอบและแก้ไขการปรับนั้น';

  @override
  String get transferTitle => 'โอนระหว่างบัญชีของคุณ';

  @override
  String get transferExplanation =>
      'การย้ายเงินระหว่างบัญชีของคุณเองไม่ใช่รายรับหรือรายจ่าย ทั้งสองฝั่งจะถูกบันทึกพร้อมกัน มีเพียงค่าธรรมเนียมเท่านั้นที่เป็นรายจ่าย';

  @override
  String get transferFromLabel => 'จาก';

  @override
  String get transferToLabel => 'ไปยัง';

  @override
  String get transferUntrackedSide => 'บัญชีของฉันที่ไม่ได้ติดตามในแอปนี้';

  @override
  String get transferUntrackedHint =>
      'การโอนจะยังไม่ครบ และความมั่งคั่งทั้งหมดจะถูกระบุว่ายังไม่ครบ จนกว่าคุณจะเชื่อมโยงบัญชีนั้น';

  @override
  String get transferUntrackedLabel => 'ชื่อบัญชีที่ไม่ได้ติดตาม';

  @override
  String get transferAmountLabel => 'จำนวนเงิน';

  @override
  String get transferSentAmountLabel => 'จำนวนที่ส่ง';

  @override
  String get transferReceivedAmountLabel => 'จำนวนที่ได้รับ';

  @override
  String transferImpliedRate(String rate) {
    return 'อัตราจากจำนวนเหล่านี้: $rate';
  }

  @override
  String get transferRateEvidenceHint =>
      'ไม่บังคับ: อัตราที่คุณได้รับแจ้ง ซึ่งเก็บไว้เป็นหลักฐานตามวันที่เท่านั้น จำนวนทั้งสองข้างต้นยังเป็นข้อมูลหลัก';

  @override
  String transferRateLabel(String source, String destination) {
    return 'อัตราที่ได้รับแจ้ง: $source ต่อ 1 $destination';
  }

  @override
  String get transferFeeHeading => 'ค่าธรรมเนียม';

  @override
  String get transferFeeHint =>
      'ค่าธรรมเนียมจะถูกบันทึกเป็นรายจ่ายแยกต่างหากพร้อมการโอนนี้';

  @override
  String get transferFeeLabel => 'ค่าธรรมเนียม (ไม่บังคับ)';

  @override
  String transferFeePaidFrom(String account) {
    return 'จ่ายจาก $account';
  }

  @override
  String get reviewChangesAction => 'ตรวจสอบการเปลี่ยนแปลง';

  @override
  String get confirmTransferAction => 'ยืนยันการโอน';

  @override
  String get previewHeading => 'สิ่งที่จะเปลี่ยนแปลง';

  @override
  String get previewCannotSubmit => 'ยังบันทึกไม่ได้ โปรดดูเหตุผลด้านบน';

  @override
  String previewBalance(String account, String before, String after) {
    return '$account: $before → $after';
  }

  @override
  String previewWealth(String before, String after) {
    return 'ความมั่งคั่งที่บันทึกไว้: $before → $after';
  }

  @override
  String previewSelected(String before, String after) {
    return 'ยอดรวมที่เลือกเท่าที่ทราบ: $before → $after';
  }

  @override
  String previewSelection(String account, String before, String after) {
    return 'ตัวเลือกของ $account: $before → $after';
  }

  @override
  String previewNewIssue(String issue) {
    return 'ต้องตรวจสอบ: $issue';
  }

  @override
  String fxRateLine(String rate, String quote, String base) {
    return '$rate $quote ต่อ 1 $base';
  }

  @override
  String get fxTitle => 'อัตราแลกเปลี่ยน';

  @override
  String get fxIntro =>
      'อัตราที่คุณกรอกใช้ได้เฉพาะวันที่นั้นเท่านั้น ระบบไม่นำอัตราจากวันอื่นมาใช้แทน และจะแสดงยอดรวมแยกตามสกุลเงินแทน';

  @override
  String get fxRecordsHeading => 'อัตราที่บันทึกไว้';

  @override
  String get fxEmpty => 'ยังไม่มีอัตราที่บันทึกไว้';

  @override
  String fxRecordLine(String rate, String date) {
    return '$rate ณ วันที่ $date';
  }

  @override
  String fxSourceLine(String source) {
    return 'แหล่งที่มา: $source';
  }

  @override
  String get fxInUse => 'ใช้คำนวณยอดรวมของวันนี้';

  @override
  String get fxReplaced => 'ถูกแทนที่แล้ว เก็บไว้เป็นประวัติ';

  @override
  String fxRetired(String reason) {
    return 'เลิกใช้แล้ว: $reason';
  }

  @override
  String get fxWithTransfer => 'บันทึกพร้อมการโอน';

  @override
  String get fxReplaceAction => 'แทนที่';

  @override
  String get fxRetireAction => 'เลิกใช้';

  @override
  String get fxRetireTitle => 'เลิกใช้อัตรานี้หรือไม่';

  @override
  String get fxRetireBody =>
      'อัตรานี้จะไม่ถูกใช้คำนวณยอดรวมอีก แต่ยังเก็บไว้เป็นประวัติ';

  @override
  String get fxNewHeading => 'เพิ่มอัตรา';

  @override
  String get fxReplaceHeading => 'แทนที่อัตรา';

  @override
  String get fxBaseLabel => '1 หน่วยของ';

  @override
  String get fxQuoteLabel => 'มีค่าเท่ากับ';

  @override
  String fxRateLabel(String quote, String base) {
    return '$quote ต่อ 1 $base';
  }

  @override
  String get fxDateLabel => 'วันที่ของอัตรา';

  @override
  String get fxSourceLabel => 'แหล่งที่มาของอัตรา';

  @override
  String get fxSaveAction => 'บันทึกอัตรา';

  @override
  String get untrackedTitle => 'การโอนที่ยังไม่ครบ';

  @override
  String get untrackedIntro =>
      'การโอนเหล่านี้เกี่ยวข้องกับบัญชีของคุณที่ไม่ได้ติดตามในแอปนี้ ความมั่งคั่งทั้งหมดจึงยังไม่ครบ เชื่อมโยงบัญชีเพื่อให้การโอนเดิมครบถ้วน โดยไม่มีการนับซ้ำ';

  @override
  String get untrackedEmpty => 'ไม่มีการโอนที่ยังไม่ครบ';

  @override
  String untrackedIncoming(String from, String to, String amount) {
    return '$from → $to: $amount';
  }

  @override
  String untrackedOutgoing(String from, String to, String amount) {
    return '$from → $to: $amount';
  }

  @override
  String get untrackedLinkHeading => 'เชื่อมโยงฝั่งที่ไม่ได้ติดตามกับ';

  @override
  String get untrackedCounterpartLabel => 'จำนวนในบัญชีนั้น';

  @override
  String get untrackedRebaseLabel =>
      'ยอดเริ่มต้นของบัญชีนี้ซึ่งลงวันที่หลังการโอน รวมการโอนนี้ไว้แล้ว';

  @override
  String get untrackedLinkAction => 'เชื่อมโยงบัญชี';

  @override
  String get overviewTransfer => 'โอนเงิน';

  @override
  String get overviewFx => 'อัตราแลกเปลี่ยน';

  @override
  String get overviewUntracked => 'การโอนที่ยังไม่ครบ';

  @override
  String get observationTitle => 'อัปเดตมูลค่า';

  @override
  String get observationExplanation =>
      'กรอกยอดรวมที่คุณเป็นเจ้าของในขณะนี้ แอปจะคำนวณส่วนปรับจากประวัติที่บันทึกไว้ ยอดรวมนี้ไม่ได้ถูกบวกเป็นเงินใหม่และไม่ใช่รายรับ';

  @override
  String get observationKindLabel => 'ยอดรวมนี้คืออะไร';

  @override
  String get observationValuation => 'มูลค่าปัจจุบัน (เช่น การลงทุน)';

  @override
  String get observationReconciliation =>
      'ยอดตามรายการเดินบัญชี (เพื่อกระทบยอด)';

  @override
  String get observationDateLabel => 'มูลค่า ณ วันที่';

  @override
  String observationLedgerBalance(String date, String balance) {
    return 'ยอดคงเหลือที่บันทึกไว้ ณ สิ้นวันที่ $date: $balance';
  }

  @override
  String get observationTargetLabel => 'ยอดรวมใหม่ที่คุณเป็นเจ้าของ';

  @override
  String observationDerived(String amount) {
    return 'ส่วนปรับที่แอปจะบันทึก: $amount';
  }

  @override
  String get observationNotIncome =>
      'การเปลี่ยนแปลงมูลค่าไม่ใช่รายรับและไม่นับเป็นรายจ่าย';

  @override
  String get observationSaveAction => 'บันทึกมูลค่า';

  @override
  String get coverageHeading => 'ยอดรวมนี้รวมรายการในวันเดียวกันรายการใดบ้าง';

  @override
  String get coverageExplanation =>
      'ไม่ทราบลำดับของรายการเหล่านี้ในวันนั้น โปรดระบุว่าแต่ละรายการรวมอยู่ในยอดรวมแล้วหรือไม่ ระบบจะไม่บันทึกว่ากระทบยอดแล้วจนกว่าคุณจะตอบ';

  @override
  String get coverageIncluded => 'รวมอยู่ในยอดรวมแล้ว';

  @override
  String get coverageExcluded => 'เกิดขึ้นหลังยอดรวม';

  @override
  String get saleTitle => 'บันทึกการขาย';

  @override
  String get saleExplanation =>
      'การขายจะบันทึกมูลค่าก่อนขาย ย้ายเงินที่ได้ไปยังบัญชีเงินสด และบันทึกค่าธรรมเนียมเป็นรายจ่ายพร้อมกัน ไม่ต้องกรอกจำนวนหน่วย ราคา หรือต้นทุน';

  @override
  String get saleInvestmentLabel => 'การลงทุนที่ขาย';

  @override
  String get saleCashLabel => 'เงินที่ได้เข้าบัญชี';

  @override
  String saleRecordedValue(String date, String balance) {
    return 'มูลค่าที่บันทึกไว้ ณ สิ้นวันที่ $date: $balance';
  }

  @override
  String get saleKindLabel => 'ขายไปเท่าใด';

  @override
  String get saleFull => 'ทั้งหมด';

  @override
  String get salePartial => 'บางส่วน';

  @override
  String get saleRemovedLabel => 'มูลค่าที่บันทึกไว้ของส่วนที่ขาย';

  @override
  String get saleGrossLabel => 'เงินที่ได้ก่อนหักค่าธรรมเนียม';

  @override
  String get saleCashProceedsLabel => 'เงินที่ได้รับก่อนหักค่าธรรมเนียม';

  @override
  String get saleNetLabel => 'หรือเงินที่ได้หลังหักค่าธรรมเนียม';

  @override
  String get saleFeeLabel => 'ค่าธรรมเนียม';

  @override
  String get saleFeeConfirmLabel =>
      'ฉันยืนยันค่าธรรมเนียมนี้ (จำเป็นเพื่อคำนวณเงินที่ได้ก่อนหักค่าธรรมเนียม)';

  @override
  String get saleGainNote =>
      'กำไรหรือขาดทุนจากการขายเป็นการเปลี่ยนแปลงมูลค่า ไม่ใช่รายรับ';

  @override
  String get saleSaveAction => 'บันทึกการขาย';

  @override
  String get reviewTitle => 'ตรวจสอบตัวเลือกของคุณ';

  @override
  String get reviewIntro =>
      'บัญชีเหล่านี้ยังไม่มีตัวเลือกที่เป็นปัจจุบันสำหรับจำนวนที่เลือก จำนวนที่ระบุไว้ซึ่งไม่เป็นปัจจุบันจะไม่ถูกปรับให้อัตโนมัติ และไม่นับรวมจนกว่าคุณจะยืนยันตัวเลือก';

  @override
  String get reviewEmpty => 'ทุกบัญชีมีตัวเลือกที่เป็นปัจจุบันแล้ว';

  @override
  String get reviewStaleNotCounted => 'ไม่นับรวมในยอดรวมที่เลือกปัจจุบัน';

  @override
  String reviewKeepAction(String amount) {
    return 'ยืนยัน $amount อีกครั้ง';
  }

  @override
  String get reviewFullAction => 'ใช้ยอดคงเหลือทั้งหมด';

  @override
  String get reviewChangeAction => 'เลือกอย่างอื่น';

  @override
  String get overviewObservation => 'อัปเดตมูลค่า';

  @override
  String get overviewSale => 'บันทึกการขาย';

  @override
  String get overviewReview => 'ตรวจสอบตัวเลือก';

  @override
  String get historyRangeInvalid =>
      'วันที่ “ถึง” อยู่ก่อนวันที่ “ตั้งแต่” โปรดเลือกวันสิ้นสุดที่หลังกว่านี้';

  @override
  String get auditTitle => 'รายละเอียดรายการ';

  @override
  String get auditCurrentHeading => 'ฉบับปัจจุบัน';

  @override
  String get auditVoidedState => 'ยกเลิกแล้ว: ไม่นับรวมในยอดคงเหลือหรือยอดรวม';

  @override
  String get auditHistoryHeading => 'ประวัติฉบับแก้ไข';

  @override
  String auditVersionOriginal(String number) {
    return 'ฉบับที่ $number: ต้นฉบับ';
  }

  @override
  String auditVersionCorrection(String number) {
    return 'ฉบับที่ $number: การแก้ไข';
  }

  @override
  String auditVersionVoid(String number) {
    return 'ฉบับที่ $number: การยกเลิก';
  }

  @override
  String auditReason(String reason) {
    return 'เหตุผล: $reason';
  }

  @override
  String auditEffectiveDate(String date, String zone) {
    return 'วันที่มีผล: $date (เขตเวลา $zone)';
  }

  @override
  String auditRecordedAt(String date) {
    return 'บันทึกเมื่อ $date (เวลาที่บันทึก ไม่ใช่เวลาที่เกิดขึ้น)';
  }

  @override
  String get auditDateOnly => 'ระบุเฉพาะวันที่: ไม่ทราบลำดับภายในวัน';

  @override
  String get auditDependentsHeading => 'การคืนเงินและการกลับรายการที่เชื่อมโยง';

  @override
  String auditTarget(String amount) {
    return 'ยอดรวมที่ยืนยัน: $amount (คงตามที่คุณยืนยัน)';
  }

  @override
  String auditAdjustment(String amount) {
    return 'การปรับปรุงที่คำนวณได้: $amount (การเปลี่ยนแปลงมูลค่า ไม่ใช่รายรับ)';
  }

  @override
  String get auditAdjustmentUnknown =>
      'ยังไม่ทราบการปรับปรุงจนกว่าจะระบุลำดับในวันเดียวกัน';

  @override
  String get correctAction => 'แก้ไข';

  @override
  String get voidAction => 'ยกเลิกรายการ';

  @override
  String get correctionTitle => 'แก้ไขรายการ';

  @override
  String get voidTitle => 'ยกเลิกรายการ';

  @override
  String get correctionExplanation =>
      'การแก้ไขจะแทนที่รายละเอียดตั้งแต่วันที่มีผล ยอดคงเหลือหลังจากนั้นจะคำนวณใหม่ และฉบับเดิมยังอยู่ในประวัติพร้อมเหตุผลของคุณ';

  @override
  String get voidExplanation =>
      'การยกเลิกใช้กับรายการที่ไม่ควรถูกบันทึก: รายการจะไม่นับในยอดคงเหลือและยอดรวม และยังอยู่ในประวัติพร้อมเหตุผลของคุณ หากมีเงินคืนกลับมาจริงในภายหลัง ให้บันทึกการคืนเงินหรือการกลับรายการแทน';

  @override
  String get correctionReasonLabel => 'เหตุผลของการเปลี่ยนแปลงนี้ (จำเป็น)';

  @override
  String get correctionTargetLabel => 'ยอดรวมที่ยืนยัน';

  @override
  String get correctionNotEditable =>
      'แก้ไขรายการประเภทนี้ที่นี่ไม่ได้ คุณสามารถยกเลิกและบันทึกใหม่ได้';

  @override
  String previewAffectedFrom(String account, String from) {
    return '$account: ยอดคงเหลือตั้งแต่ $from จะคำนวณใหม่';
  }

  @override
  String previewAffectedRange(String account, String from, String until) {
    return '$account: ยอดคงเหลือตั้งแต่ $from ถึง $until จะคำนวณใหม่';
  }

  @override
  String previewAdjustment(String before, String after, String target) {
    return 'การปรับปรุงมูลค่าเปลี่ยนจาก $before เป็น $after ยอดรวมที่ยืนยัน $target คงเดิม';
  }

  @override
  String previewAdjustmentUnknown(String target) {
    return 'ยังคำนวณการปรับปรุงมูลค่าไม่ได้ ยอดรวมที่ยืนยัน $target คงเดิม';
  }

  @override
  String previewStaleSelection(String account) {
    return '$account: จำนวนที่ระบุจะไม่เป็นปัจจุบันจนกว่าคุณจะยืนยันอีกครั้ง';
  }

  @override
  String previewResolvedIssue(String text) {
    return 'แก้ไขแล้ว: $text';
  }

  @override
  String get correctionPreviewReloaded =>
      'ข้อมูลของคุณเปลี่ยนไปหลังการแสดงตัวอย่าง ระบบปรับปรุงตัวอย่างแล้ว โปรดตรวจสอบอีกครั้ง';

  @override
  String get confirmCorrectionAction => 'บันทึกการแก้ไข';

  @override
  String get confirmVoidAction => 'ยกเลิกรายการนี้';

  @override
  String get historyDetailsAction => 'รายละเอียด';

  @override
  String get historyShowVoided => 'แสดงรายการที่ยกเลิกแล้ว';

  @override
  String get historyVoided => 'ยกเลิกแล้ว';

  @override
  String get accountDetailsTitle => 'รายละเอียดบัญชี';

  @override
  String get accountDetailsAction => 'รายละเอียดและการเก็บถาวร';

  @override
  String get accountArchivedState =>
      'เก็บถาวรแล้ว: ซ่อนจากการบันทึกใหม่ ยอดคงเหลือยังนับรวมในยอดรวมของคุณ และประวัติยังอยู่';

  @override
  String get accountActiveState => 'ใช้งานอยู่: เลือกใช้ในการบันทึกใหม่ได้';

  @override
  String get accountHistoryHeading => 'การเปลี่ยนแปลงของบัญชี';

  @override
  String accountVersion(String number, String name) {
    return 'ฉบับที่ $number: $name';
  }

  @override
  String get accountVersionArchived => 'เก็บถาวร';

  @override
  String get archiveAction => 'เก็บบัญชีถาวร';

  @override
  String get restoreAction => 'นำบัญชีกลับมาใช้';

  @override
  String get archiveExplanation =>
      'การเก็บถาวรจะซ่อนบัญชีจากการบันทึกประจำ ยอดคงเหลือยังนับรวมในยอดรวมของคุณ และประวัติยังอยู่';

  @override
  String get ownershipHeading => 'เปลี่ยนจำนวนที่คุณเป็นเจ้าของ';

  @override
  String get ownershipExplanation =>
      'ใช้เมื่อสัดส่วนของคุณในบัญชีเปลี่ยนไป เช่น บัญชีร่วม เป็นการเปลี่ยนความเป็นเจ้าของตามวันที่ ไม่ใช่รายรับหรือรายจ่าย';

  @override
  String get ownershipNewAmountLabel =>
      'จำนวนที่คุณเป็นเจ้าของหลังการเปลี่ยนแปลง';

  @override
  String get ownershipSaveAction => 'บันทึกการเปลี่ยนความเป็นเจ้าของ';

  @override
  String get ownershipSaved => 'บันทึกการเปลี่ยนความเป็นเจ้าของแล้ว';

  @override
  String get setupArchived => 'เก็บถาวรแล้ว';

  @override
  String get overviewSettings => 'การตั้งค่าและข้อมูล';

  @override
  String get settingsTitle => 'การตั้งค่าและข้อมูล';

  @override
  String get settingsStorage =>
      'ข้อมูลของคุณเก็บไว้ในอุปกรณ์นี้เท่านั้น เข้ารหัสไว้ และไม่รวมอยู่ในการสำรองข้อมูลของอุปกรณ์';

  @override
  String get deleteDataHeading => 'ลบข้อมูลทั้งหมดในอุปกรณ์นี้';

  @override
  String get deleteDataExplanation =>
      'การดำเนินการนี้จะลบบัญชี รายการ ฉบับร่าง และการตั้งค่าทั้งหมดที่แอปนี้เก็บไว้ในอุปกรณ์นี้ รวมถึงกุญแจเข้ารหัสอย่างถาวร ย้อนกลับไม่ได้ และไม่มีข้อมูลสำรองให้กู้คืน';

  @override
  String get deleteDataDistinct =>
      'การลบนี้ต่างจากการยกเลิกรายการหรือการเก็บบัญชีถาวร ซึ่งยังเก็บประวัติของคุณไว้';

  @override
  String get deletionSeparateCopies =>
      'รูปภาพต้นฉบับและไฟล์ที่คุณส่งออกไว้เก็บแยกต่างหากและจะไม่ถูกลบ';

  @override
  String get deleteDataAction => 'ลบข้อมูลทั้งหมด';

  @override
  String get deleteDataConfirmTitle => 'ลบข้อมูลทั้งหมดหรือไม่';

  @override
  String get deleteDataUnderstand => 'ฉันเข้าใจว่าย้อนกลับไม่ได้';

  @override
  String get auditMissing =>
      'ไม่พบรายการนี้ อาจมีการเปลี่ยนแปลงจากที่อื่น โปรดย้อนกลับแล้วเปิดใหม่';

  @override
  String get accountEditSelectionAction => 'เปลี่ยนจำนวนที่นับรวม';

  @override
  String draftUnfinished(String what) {
    return '$what: ยังไม่เสร็จ';
  }

  @override
  String salePreSaleValue(String date, String amount) {
    return 'มูลค่าก่อนขายวันที่ $date ตามบันทึกของคุณ (รวมรายการวันเดียวกันที่คุณระบุว่าเกิดก่อน): $amount';
  }

  @override
  String get reviewKeepTooHigh =>
      'จำนวนนี้มากกว่ายอดคงเหลือปัจจุบัน จึงยืนยันซ้ำไม่ได้ ให้ใช้ยอดเต็มหรือเปลี่ยนจำนวน';

  @override
  String previewWealthKnown(String before, String after) {
    return 'ความมั่งคั่งที่บันทึกไว้เท่าที่ทราบ (ยังไม่ครบ ไม่นับจำนวนที่ไม่ทราบ): $before → $after';
  }

  @override
  String fieldLengthCounter(String current, String max) {
    return '$current/$max';
  }

  @override
  String get correctionRateHeading => 'อัตราแลกเปลี่ยนที่คุณระบุ';

  @override
  String get correctionRateKeep => 'ใช้อัตรานี้ต่อ';

  @override
  String get correctionRateEdit => 'ระบุอัตราของวันที่ของรายการ';

  @override
  String get correctionRateRemove =>
      'ลบอัตรานี้ (อัตราที่คำนวณจากสองจำนวนยังคงอยู่)';

  @override
  String correctionRateDated(String date) {
    return 'อัตรานี้ลงวันที่ $date และใช้ได้เฉพาะวันนั้น สำหรับวันที่ใหม่ ให้ระบุอัตราของวันนั้นหรือลบออก';
  }

  @override
  String ownershipOwnedOn(String date, String balance) {
    return 'เป็นเจ้าของ ณ วันที่ $date: $balance';
  }

  @override
  String get correctionMaybeSaved =>
      'ยืนยันการบันทึกไม่ได้ จึงอาจบันทึกไปแล้ว โปรดตรวจสอบประวัติของรายการ หรือลองอีกครั้ง ระบบจะไม่บันทึกซ้ำ';
}
