// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appTitle => 'JaiZakat';

  @override
  String get appSubtitle => 'บัญชีเงินส่วนตัว';

  @override
  String get prototypeNotice =>
      'ต้นแบบนี้ใช้กับข้อมูลทดสอบสมมติเท่านั้น โปรดอย่ากรอกข้อมูลการเงินจริง';

  @override
  String get noCalculationNotice =>
      'หน้าบัญชีเงินบันทึกเฉพาะสิ่งที่คุณกรอก การวางแผนซะกาตเป็นเพียงการประมาณการชั่วคราว และไม่ได้ตัดสินว่าทรัพย์สินใดต้องจ่ายซะกาต';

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
  String get fxCurrencyPending => '…';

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
      'การดำเนินการนี้จะลบบัญชี รายการ ฉบับร่าง การตั้งค่า สลิปในกล่อง และข้อมูลสำรองทั้งหมดที่แอปนี้เก็บไว้ในอุปกรณ์นี้ รวมถึงกุญแจเข้ารหัสอย่างถาวร ย้อนกลับไม่ได้';

  @override
  String get deleteDataDistinct =>
      'การลบนี้ต่างจากการยกเลิกรายการหรือการเก็บบัญชีถาวร ซึ่งยังเก็บประวัติของคุณไว้';

  @override
  String get deletionSeparateCopies =>
      'ข้อมูลสำรองหรือไฟล์ที่คุณส่งออก สำเนาที่คุณแชร์ให้แอปหรือบุคคลอื่น และรูปภาพต้นฉบับ เก็บแยกต่างหากและจะไม่ถูกลบ';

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

  @override
  String get zakatPlanningEntryTitle => 'วางแผนซะกาต';

  @override
  String get zakatPlanningEntrySubtitle =>
      'ประมาณการชั่วคราวจากจำนวนเงินที่คุณเลือก';

  @override
  String get zakatPlanningTitle => 'วางแผนซะกาต';

  @override
  String get zakatPlanningBannerTitle => 'ชั่วคราว · นโยบายที่ยังไม่อนุมัติ';

  @override
  String get zakatPlanningSelectedScopeLabel =>
      'อิงจากทรัพย์สินและจำนวนเงินที่คุณเลือก';

  @override
  String get zakatPlanningProvisionalLabel =>
      'ประมาณการเพื่อการวางแผนแบบชั่วคราว — ไม่ใช่คำวินิจฉัยทางศาสนา และไม่ใช่ภาระที่ได้รับการรับรอง';

  @override
  String zakatPlanningUnapprovedPolicyLabel(String policyId) {
    return 'นโยบาย $policyId: ยังไม่ได้รับการอนุมัติจากผู้ทรงคุณวุฒิในมัซฮับชาฟิอี';
  }

  @override
  String get zakatPlanningDisabledExplanation =>
      'การวางแผนซะกาตปิดอยู่ในรุ่นนี้ เพราะนโยบายยังไม่ได้รับการอนุมัติจากผู้ทรงคุณวุฒิในมัซฮับชาฟิอี บัญชีเงินของคุณยังใช้งานได้ตามปกติ';

  @override
  String zakatPlanningUnavailable(String code) {
    return 'ขณะนี้ใช้การวางแผนซะกาตไม่ได้ (รหัส: $code) บัญชีเงินของคุณยังใช้งานได้ตามปกติ';
  }

  @override
  String get zakatPlanningUpdating => 'กำลังปรับปรุงตามบันทึกล่าสุดของคุณ…';

  @override
  String zakatPlanningAsOf(String date) {
    return 'ณ วันที่ $date';
  }

  @override
  String get zakatPlanningHomeIntro =>
      'วางแผนจากประวัติที่คุณบันทึกไว้ ตัวเลขทุกตัวในส่วนนี้เป็นประมาณการเพื่อการวางแผนแบบชั่วคราว';

  @override
  String get zakatPlanningTasksHeading => 'สิ่งที่ต้องทำ';

  @override
  String get zakatPlanningTaskAnniversaryReached =>
      'ครบรอบปีแล้ว—ตรวจทานมูลค่า';

  @override
  String zakatPlanningTrackingIndicator(String status) {
    return 'การติดตาม: $status';
  }

  @override
  String zakatPlanningEvidenceIndicator(String evidence) {
    return 'หลักฐาน: $evidence';
  }

  @override
  String zakatPlanningResultIndicator(String result) {
    return 'ผลการประเมิน: $result';
  }

  @override
  String get zakatPlanningStatusBelowNisab => 'ต่ำกว่านิศอบ';

  @override
  String get zakatPlanningStatusHawlRunning => 'อยู่ระหว่างนับฮาวล์';

  @override
  String get zakatPlanningStatusAnniversaryReached => 'ครบรอบปีแล้ว';

  @override
  String get zakatPlanningStatusNeedsReview => 'ต้องตรวจทาน';

  @override
  String get zakatPlanningResultProvisional => 'ประมาณการชั่วคราว';

  @override
  String get zakatPlanningResultNone => 'ยังไม่มีประมาณการ';

  @override
  String get zakatPlanningAmountIllustrative => 'ตัวอย่างประกอบ — ต้องตรวจทาน';

  @override
  String get zakatPlanningAmountNone => 'ไม่มีจำนวนเงิน';

  @override
  String get zakatPlanningEvidenceSupportedByRecords => 'มีบันทึกรองรับ';

  @override
  String get zakatPlanningEvidenceUserAttested => 'ผู้ใช้ยืนยันเอง';

  @override
  String get zakatPlanningEvidenceEstimated => 'ประมาณเอา';

  @override
  String get zakatPlanningEvidenceIncomplete => 'ข้อมูลไม่ครบ';

  @override
  String get zakatPlanningEvidenceNone => 'ไม่มีข้อมูล';

  @override
  String get zakatPlanningReasonsHeading => 'สิ่งที่ต้องตรวจทาน';

  @override
  String zakatPlanningWhatHelps(String help) {
    return 'สิ่งที่ช่วยได้: $help';
  }

  @override
  String get zakatPlanningReasonStartUnknown => 'ไม่ทราบวันเริ่มต้น';

  @override
  String get zakatPlanningHelpStartUnknown =>
      'บันทึกแรกของคุณถึงนิศอบอยู่แล้ว บันทึกจึงไม่แสดงว่าเริ่มเมื่อใด โปรดระบุว่าจำนวนเงินที่คุณเลือกถึงนิศอบครั้งแรกเมื่อใด หรือบันทึกประวัติก่อนหน้า';

  @override
  String get zakatPlanningReasonMissingBenchmark => 'ไม่มีราคาทองภายใน 30 วัน';

  @override
  String get zakatPlanningHelpMissingBenchmark =>
      'โปรดกรอกราคาทองที่ระบุวันที่ ภายใน 30 วันก่อนวันที่นี้';

  @override
  String get zakatPlanningReasonMissingFxRate => 'ไม่มีอัตราแลกเปลี่ยน';

  @override
  String get zakatPlanningHelpMissingFxRate =>
      'โปรดกรอกอัตราแลกเปลี่ยนของวันเดียวกันสำหรับจำนวนเงินสกุลต่างประเทศ';

  @override
  String get zakatPlanningReasonUndecidedSelection => 'ยังไม่ได้เลือก';

  @override
  String get zakatPlanningHelpUndecidedSelection =>
      'โปรดเลือกว่าจะนับบัญชีนี้หรือไม่ จากหน้าประวัติขอบเขต';

  @override
  String get zakatPlanningReasonStaleSelection =>
      'จำนวนที่ระบุอาจไม่เป็นปัจจุบัน';

  @override
  String get zakatPlanningHelpStaleSelection =>
      'ยอดคงเหลือเปลี่ยนหลังจากที่คุณระบุจำนวน โปรดยืนยันจำนวนอีกครั้ง';

  @override
  String get zakatPlanningReasonScopeChangeOnly =>
      'เปลี่ยนเพราะการเลือกของคุณเท่านั้น';

  @override
  String get zakatPlanningHelpScopeChangeOnly =>
      'ผลเปรียบเทียบเปลี่ยนเพียงเพราะคุณเปลี่ยนสิ่งที่นับรวม โปรดตรวจว่าตรงกับเงินของคุณจริง';

  @override
  String get zakatPlanningReasonIncompleteTransfer => 'การโอนยังไม่ครบ';

  @override
  String get zakatPlanningHelpIncompleteTransfer =>
      'การโอนมีฝั่งที่ไม่ได้ติดตาม โปรดเชื่อมโยง หรือระบุว่าเงินไปที่ใด';

  @override
  String get zakatPlanningReasonDeclaredInvestment => 'รวมการลงทุนที่แจ้งไว้';

  @override
  String get zakatPlanningHelpDeclaredInvestment =>
      'มูลค่าการลงทุนเป็นค่าที่คุณประเมินเอง โปรดบันทึกมูลค่าที่ระบุวันที่เพื่อตรวจสอบ';

  @override
  String get zakatPlanningReasonBenchmarkOnlyCrossing =>
      'เปลี่ยนเพราะราคาทองเท่านั้น';

  @override
  String get zakatPlanningHelpBenchmarkOnlyCrossing =>
      'มีเพียงราคาทองที่ทำให้ผลเปรียบเทียบเปลี่ยน โปรดตรวจราคาที่กรอกไว้ในช่วงวันที่นี้';

  @override
  String get zakatPlanningReasonFxOnlyCrossing =>
      'เปลี่ยนเพราะอัตราแลกเปลี่ยนเท่านั้น';

  @override
  String get zakatPlanningHelpFxOnlyCrossing =>
      'มีเพียงอัตราแลกเปลี่ยนที่ทำให้ผลเปรียบเทียบเปลี่ยน โปรดตรวจอัตราที่กรอกไว้ในช่วงวันที่นี้';

  @override
  String get zakatPlanningReasonAdjustmentTiming =>
      'จังหวะเวลาของการประเมินมูลค่า';

  @override
  String get zakatPlanningHelpAdjustmentTiming =>
      'การประเมินมูลค่าทำให้ฐานเปลี่ยน โปรดบันทึกว่ามูลค่าเปลี่ยนจริงเมื่อใด';

  @override
  String get zakatPlanningReasonRestrictedOrDisputed =>
      'เงินที่ถูกจำกัดหรือมีข้อพิพาท';

  @override
  String get zakatPlanningHelpRestrictedOrDisputed =>
      'เงินบางส่วนถูกจำกัดหรือมีข้อพิพาท ผู้ตรวจทานต้องพิจารณาว่าควรนับอย่างไร';

  @override
  String get zakatPlanningReasonChronologyUnknown => 'ไม่ทราบลำดับภายในวัน';

  @override
  String get zakatPlanningHelpChronologyUnknown =>
      'มีหลายรายการในวันเดียวกันและลำดับอาจเปลี่ยนผล โปรดเพิ่มเวลาของแต่ละรายการ';

  @override
  String get zakatPlanningReasonAssertionConflict =>
      'วันเริ่มต้นที่คุณระบุขัดกับบันทึกของคุณ';

  @override
  String get zakatPlanningHelpAssertionConflict =>
      'บันทึกแสดงจุดที่ต่ำกว่านิศอบหลังวันที่คุณระบุ โปรดตรวจทั้งสองอย่าง แล้วแก้ไขหรือถอนวันเริ่มต้น';

  @override
  String get zakatPlanningReasonUnsupportedTransition =>
      'มีรายการที่ใช้ในที่นี้ไม่ได้';

  @override
  String get zakatPlanningHelpUnsupportedTransition =>
      'รายการประเภทนี้ยังไม่มีกฎการวางแผนที่ผ่านการตรวจ โปรดตรวจประวัติของรายการ';

  @override
  String get zakatPlanningReasonNegativeBalance => 'ยอดคงเหลือติดลบ';

  @override
  String get zakatPlanningHelpNegativeBalance =>
      'ยอดที่เลือกต่ำกว่าศูนย์และจะไม่ถูกนำมาหัก โปรดตรวจบันทึกของบัญชี';

  @override
  String get zakatPlanningReasonAnniversaryBeforeRecords =>
      'ครบรอบปีก่อนบันทึกแรก';

  @override
  String get zakatPlanningHelpAnniversaryBeforeRecords =>
      'วันครบรอบปีของวันเริ่มต้นอยู่ก่อนบันทึกแรกของคุณ จึงตรวจสอบไม่ได้ โปรดบันทึกประวัติก่อนหน้า';

  @override
  String get zakatPlanningReasonConflictingFxRates => 'อัตราแลกเปลี่ยนขัดกัน';

  @override
  String get zakatPlanningHelpConflictingFxRates =>
      'มีอัตราแลกเปลี่ยนมากกว่าหนึ่งอัตราในวันนี้ โปรดเก็บไว้เพียงอัตราเดียว';

  @override
  String get zakatPlanningIssueRepresentationUnresolved =>
      'ยังไม่ได้เลือกมุมมองพอร์ต';

  @override
  String get zakatPlanningHelpRepresentationUnresolved =>
      'โปรดเลือกว่าพอร์ตนับเป็นยอดรวมหรือรายการถือครอง และกระทบยอดเมื่อสลับ';

  @override
  String get zakatPlanningIssueLedgerReviewOpen =>
      'มีรายการในบัญชีเงินที่ต้องตรวจทาน';

  @override
  String get zakatPlanningHelpLedgerReviewOpen =>
      'บัญชีที่นับรวมมีรายการที่ต้องตรวจทาน เช่น ไม่ทราบยอดคงเหลือ โปรดแก้ไขในบัญชีเงิน';

  @override
  String get zakatPlanningIssueDateOutOfRange =>
      'วันที่อยู่นอกช่วงปฏิทินที่รองรับ';

  @override
  String get zakatPlanningHelpDateOutOfRange =>
      'โปรดใช้วันที่ระหว่างปี 1900 ถึง 2199';

  @override
  String get zakatPlanningIssueUnmappedOperation =>
      'มีรายการที่ยังไม่มีกฎการวางแผน';

  @override
  String get zakatPlanningHelpUnmappedOperation =>
      'รายการประเภทนี้แสดงในข้อมูลสำหรับวางแผนไม่ได้ โปรดตรวจประวัติของรายการ';

  @override
  String get zakatPlanningIssueAnniversaryValueUnconfirmed =>
      'ยังไม่ได้ยืนยันมูลค่าการลงทุนของวันที่นี้';

  @override
  String get zakatPlanningHelpAnniversaryValueUnconfirmed =>
      'โปรดบันทึกมูลค่าของวันที่นี้ หรือยืนยันว่ามูลค่าที่บันทึกไว้ยังใช้ได้';

  @override
  String get zakatPlanningIssuePolicyUnknownToBuild =>
      'แอปรุ่นนี้ไม่รู้จักนโยบายฉบับนี้';

  @override
  String get zakatPlanningHelpPolicyUnknownToBuild =>
      'ประมาณการนี้แสดงตามที่บันทึกไว้และจะไม่ถูกประเมินใหม่';

  @override
  String zakatPlanningClassification(String classification) {
    return 'ผลเปรียบเทียบ: $classification';
  }

  @override
  String get zakatPlanningClassificationBelow => 'ต่ำกว่าเกณฑ์';

  @override
  String get zakatPlanningClassificationMeets => 'ถึงเกณฑ์';

  @override
  String get zakatPlanningClassificationUnknown => 'เปรียบเทียบไม่ได้';

  @override
  String get zakatPlanningClassificationAmbiguous => 'ไม่ชัดเจนภายในวัน';

  @override
  String get zakatPlanningEventInterruption => 'ฮาวล์ขาดช่วง';

  @override
  String get zakatPlanningEventReachedAnniversary => 'ถึงวันครบรอบปีแล้ว';

  @override
  String get zakatPlanningEventStart => 'เริ่มนับฮาวล์';

  @override
  String get zakatPlanningEventReview => 'จุดที่ต้องตรวจทาน';

  @override
  String get zakatPlanningEventProjectedAnniversary =>
      'วันครบรอบปีที่คาดไว้ (ชั่วคราว)';

  @override
  String get zakatPlanningHijriMonth1 => 'มุฮัรรอม';

  @override
  String get zakatPlanningHijriMonth2 => 'ซอฟัร';

  @override
  String get zakatPlanningHijriMonth3 => 'รอบีอุลเอาวัล';

  @override
  String get zakatPlanningHijriMonth4 => 'รอบีอุษษานี';

  @override
  String get zakatPlanningHijriMonth5 => 'ญุมาดัลอูลา';

  @override
  String get zakatPlanningHijriMonth6 => 'ญุมาดัษษานี';

  @override
  String get zakatPlanningHijriMonth7 => 'รอญับ';

  @override
  String get zakatPlanningHijriMonth8 => 'ชะอ์บาน';

  @override
  String get zakatPlanningHijriMonth9 => 'รอมฎอน';

  @override
  String get zakatPlanningHijriMonth10 => 'เชาวาล';

  @override
  String get zakatPlanningHijriMonth11 => 'ซุลเกาะอ์ดะฮ์';

  @override
  String get zakatPlanningHijriMonth12 => 'ซุลฮิจญะฮ์';

  @override
  String zakatPlanningHijriDate(String day, String month, String year) {
    return '$day $month $year ฮ.ศ.';
  }

  @override
  String zakatPlanningDualDate(String gregorian, String hijri) {
    return '$gregorian · $hijri';
  }

  @override
  String zakatPlanningConvention(String conventionId) {
    return 'ปฏิทินฮิจเราะห์: $conventionId';
  }

  @override
  String get zakatPlanningTimelineTitle => 'ไทม์ไลน์และการเปรียบเทียบ';

  @override
  String get zakatPlanningEventsHeading => 'ไทม์ไลน์ฮาวล์';

  @override
  String get zakatPlanningNoEvents => 'ยังไม่มีการเริ่มนับฮาวล์ในบันทึกของคุณ';

  @override
  String get zakatPlanningPointsHeading => 'การเปรียบเทียบกับนิศอบ';

  @override
  String get zakatPlanningNoPoints => 'ยังไม่มีจุดเปรียบเทียบ';

  @override
  String zakatPlanningSelectedBase(String amount) {
    return 'ฐานที่เลือก: $amount';
  }

  @override
  String zakatPlanningKnownSubtotal(String amount) {
    return 'ทราบเพียงยอดย่อย: $amount';
  }

  @override
  String zakatPlanningUnconverted(String amounts) {
    return 'ยังไม่ได้แปลงสกุลเงิน: $amounts';
  }

  @override
  String get zakatPlanningBaseUnknown => 'ไม่ทราบฐานที่เลือก';

  @override
  String zakatPlanningThreshold(String amount) {
    return 'เกณฑ์นิศอบ: $amount';
  }

  @override
  String get zakatPlanningThresholdMissing =>
      'ไม่มีเกณฑ์นิศอบ: โปรดกรอกราคาทองที่ระบุวันที่';

  @override
  String zakatPlanningBenchmarkUsed(String date, String days) {
    return 'ราคาทองวันที่ $date อายุ $days วัน';
  }

  @override
  String get zakatPlanningUnobservedPrices =>
      'ไม่ได้ประเมินความเคลื่อนไหวของราคาระหว่างราคาทองที่คุณกรอก';

  @override
  String get zakatPlanningEnterFxAction => 'กรอกอัตราแลกเปลี่ยน';

  @override
  String get zakatPlanningAccountsHeading => 'บัญชีที่ไม่ได้นับเต็มจำนวน';

  @override
  String zakatPlanningAccountExcluded(String name) {
    return '$name: ไม่นับรวม';
  }

  @override
  String zakatPlanningAccountUndecided(String name) {
    return '$name: ยังไม่ได้เลือก';
  }

  @override
  String zakatPlanningAccountStale(String name) {
    return '$name: จำนวนที่ระบุอาจไม่เป็นปัจจุบัน';
  }

  @override
  String get zakatPlanningAccountsAllCounted => 'ทุกบัญชีนับตามที่คุณเลือก';

  @override
  String zakatPlanningSavedOn(String date, String amount) {
    return 'บันทึกไว้สำหรับวันที่ $date: $amount';
  }

  @override
  String get zakatPlanningPricesTitle => 'ราคาทอง';

  @override
  String get zakatPlanningScopeTitle => 'ประวัติขอบเขต';

  @override
  String get zakatPlanningStartDateTitle => 'วันเริ่มต้น';

  @override
  String get zakatPlanningEstimatesTitle => 'ประมาณการที่บันทึกไว้';

  @override
  String get zakatPlanningPaymentsTitle => 'การจ่าย';

  @override
  String get zakatPlanningReviewTitle => 'ตรวจทานวันครบรอบปี';

  @override
  String get zakatPlanningPricesIntro =>
      'กรอกราคาทองที่คุณตรวจดู พร้อมวันที่และแหล่งที่มา แอปไม่ดึงหรือเติมราคาให้';

  @override
  String get zakatPlanningPriceNewHeading => 'ราคาทองใหม่';

  @override
  String zakatPlanningPriceReplaceHeading(String date) {
    return 'แทนที่ราคาของวันที่ $date';
  }

  @override
  String get zakatPlanningPriceUnitHeading => 'ราคาต่อหน่วย';

  @override
  String get zakatPlanningUnitFineGram => 'กรัมของทองคำบริสุทธิ์ (99.99%)';

  @override
  String get zakatPlanningUnitThaiBar => 'บาททองคำแท่ง 96.5% (15.244 กรัม)';

  @override
  String get zakatPlanningUnitShortFineGram => 'กรัมทองคำบริสุทธิ์';

  @override
  String get zakatPlanningUnitShortThaiBar => 'บาททองคำแท่ง 96.5%';

  @override
  String get zakatPlanningOrnamentWarning =>
      'โปรดใช้ราคาทองคำแท่ง อย่ากรอกราคาทองรูปพรรณเป็นราคาทองคำแท่ง';

  @override
  String get zakatPlanningPriceLabel => 'ราคา';

  @override
  String get zakatPlanningPriceSourceLabel =>
      'แหล่งที่มา (ที่ที่คุณเห็นราคานี้)';

  @override
  String get zakatPlanningReasonLabel => 'เหตุผล';

  @override
  String get zakatPlanningReasonRequired => 'โปรดระบุเหตุผล';

  @override
  String zakatPlanningThresholdPreview(String date, String amount) {
    return 'เกณฑ์นิศอบวันที่ $date: $amount (ทองคำบริสุทธิ์ 85 กรัม)';
  }

  @override
  String get zakatPlanningPriceFutureDate => 'วันที่ของราคาต้องไม่อยู่ในอนาคต';

  @override
  String get zakatPlanningPriceDateInvalid =>
      'โปรดใช้วันที่ที่ยังไม่มีราคาอื่นใช้อยู่';

  @override
  String get zakatPlanningUnitRequired => 'โปรดเลือกหน่วยของราคา';

  @override
  String get zakatPlanningSavePriceAction => 'บันทึกราคา';

  @override
  String get zakatPlanningReplaceAction => 'แทนที่';

  @override
  String get zakatPlanningRetireAction => 'เลิกใช้';

  @override
  String get zakatPlanningRetireTitle => 'เลิกใช้ราคานี้หรือไม่';

  @override
  String get zakatPlanningRetireBody =>
      'ราคานี้ยังอยู่ในประวัติ แต่จะไม่ถูกนำมาใช้อีก';

  @override
  String get zakatPlanningCancelAction => 'ยกเลิก';

  @override
  String get zakatPlanningPriceHistoryHeading => 'ประวัติราคา';

  @override
  String zakatPlanningPriceLine(String date, String price, String unit) {
    return '$date: $price ต่อ$unit';
  }

  @override
  String zakatPlanningPriceSource(String source) {
    return 'แหล่งที่มา: $source';
  }

  @override
  String get zakatPlanningInUse => 'ใช้อยู่';

  @override
  String zakatPlanningReplaced(String reason) {
    return 'ถูกแทนที่: $reason';
  }

  @override
  String zakatPlanningRetired(String reason) {
    return 'เลิกใช้: $reason';
  }

  @override
  String get zakatPlanningNoPrices => 'ยังไม่ได้กรอกราคาทอง';

  @override
  String get zakatPlanningSaved => 'บันทึกแล้ว';

  @override
  String get zakatPlanningScopeIntro =>
      'ตัวเลือกที่ระบุวันที่ว่านับอะไรบ้าง แก้ไขได้ที่หน้าการเลือกของบัญชีเงิน การวางแผนไม่เก็บสำเนาไว้';

  @override
  String zakatPlanningScopeLine(String date, String mode) {
    return 'ตั้งแต่ $date: $mode';
  }

  @override
  String zakatPlanningScopeSpecified(String date, String amount) {
    return 'ตั้งแต่ $date: ระบุ $amount';
  }

  @override
  String zakatPlanningScopeRationale(String rationale) {
    return 'เหตุผล: $rationale';
  }

  @override
  String get zakatPlanningScopeCurrent => 'ใช้อยู่วันนี้';

  @override
  String get zakatPlanningScopeNone => 'ยังไม่มีการเลือก';

  @override
  String get zakatPlanningFreshnessFresh => 'จำนวนที่ระบุเป็นปัจจุบัน';

  @override
  String get zakatPlanningFreshnessStale => 'จำนวนที่ระบุอาจไม่เป็นปัจจุบัน';

  @override
  String get zakatPlanningEditSelectionAction => 'เปลี่ยนการเลือก';

  @override
  String get zakatPlanningNoAccounts => 'ยังไม่มีบัญชี';

  @override
  String get zakatPlanningStartQuestion =>
      'คุณทราบหรือไม่ว่าจำนวนเงินที่คุณเลือกถึงนิศอบครั้งแรกเมื่อใด';

  @override
  String get zakatPlanningRecordsStartHeading => 'วันเริ่มต้นที่พบในบันทึก';

  @override
  String get zakatPlanningInferredStart => 'จากบันทึกของคุณ';

  @override
  String get zakatPlanningInferredNone => 'บันทึกของคุณไม่แสดงวันเริ่มต้น';

  @override
  String get zakatPlanningYourStartHeading => 'วันเริ่มต้นที่คุณระบุ';

  @override
  String get zakatPlanningAssertionNone => 'คุณยังไม่ได้ระบุวันเริ่มต้น';

  @override
  String zakatPlanningAssertionExact(String date) {
    return 'วันที่ทราบ: $date';
  }

  @override
  String zakatPlanningAssertionRange(String from, String to) {
    return 'ระหว่าง $from ถึง $to';
  }

  @override
  String zakatPlanningAssertionSource(String source) {
    return 'ที่มา: $source';
  }

  @override
  String zakatPlanningAssertionReason(String reason) {
    return 'เหตุผล: $reason';
  }

  @override
  String get zakatPlanningAssertionSuperseded => 'แก้ไขภายหลัง';

  @override
  String get zakatPlanningSourceRecorded => 'บันทึกที่ฉันมี';

  @override
  String get zakatPlanningSourceRecollection => 'ความทรงจำของฉัน';

  @override
  String get zakatPlanningSourceEstimate => 'การประมาณ';

  @override
  String zakatPlanningWindow(String from, String to) {
    return 'ช่วงวันครบรอบปีที่คาดไว้ (ชั่วคราว): $from ถึง $to';
  }

  @override
  String get zakatPlanningConflictRecord =>
      'บันทึกที่ขัดกัน: ต่ำกว่านิศอบในวันที่';

  @override
  String get zakatPlanningKindHeading => 'คุณทราบอะไร';

  @override
  String get zakatPlanningKindExact => 'วันที่แน่นอน';

  @override
  String get zakatPlanningKindRange => 'ช่วงวันที่';

  @override
  String get zakatPlanningSourceHeading => 'คุณทราบได้อย่างไร';

  @override
  String get zakatPlanningCalendarHeading => 'ปฏิทิน';

  @override
  String get zakatPlanningCalendarGregorian => 'สากล';

  @override
  String get zakatPlanningCalendarHijri => 'ฮิจเราะห์';

  @override
  String get zakatPlanningRangeFromLabel => 'วันที่เร็วที่สุด';

  @override
  String get zakatPlanningRangeToLabel => 'วันที่ช้าที่สุด';

  @override
  String get zakatPlanningHijriLabel => 'วันที่ฮิจเราะห์ (ปี-เดือน-วัน)';

  @override
  String get zakatPlanningHijriHelper => 'ตัวอย่าง 1447-05-29';

  @override
  String get zakatPlanningHijriInvalid =>
      'ไม่ใช่วันที่ฮิจเราะห์ในช่วงที่รองรับ';

  @override
  String zakatPlanningHijriReadsAs(String hijri, String gregorian) {
    return 'อ่านว่า $hijri = $gregorian';
  }

  @override
  String get zakatPlanningSaveStartAction => 'บันทึกวันเริ่มต้น';

  @override
  String get zakatPlanningReviseStartAction => 'บันทึกเป็นฉบับแก้ไข';

  @override
  String get zakatPlanningWithdrawStartAction => 'ถอนวันเริ่มต้น';

  @override
  String get zakatPlanningWithdrawStartTitle => 'ถอนวันเริ่มต้นของคุณหรือไม่';

  @override
  String get zakatPlanningWithdrawKeeps =>
      'ฉบับก่อนหน้ายังอยู่ในประวัติ และการขาดช่วงที่พบในบันทึกจะไม่ถูกลบ';

  @override
  String get zakatPlanningHistoryHeading => 'ประวัติ';

  @override
  String zakatPlanningWithdrawn(String reason) {
    return 'ถอนแล้ว: $reason';
  }

  @override
  String get zakatPlanningReviewIntro =>
      'มูลค่า ณ วันครบรอบปี ไม่ใช่มูลค่าวันนี้';

  @override
  String get zakatPlanningAnniversaryOf => 'วันครบรอบปี';

  @override
  String zakatPlanningItemOwned(String date, String balance) {
    return 'ที่มีอยู่ ณ วันที่ $date: $balance';
  }

  @override
  String zakatPlanningItemSelection(String mode) {
    return 'การเลือก: $mode';
  }

  @override
  String zakatPlanningItemContribution(String amount) {
    return 'นับเป็น: $amount';
  }

  @override
  String zakatPlanningItemNotCounted(String status) {
    return 'ไม่นับ: $status';
  }

  @override
  String get zakatPlanningContributionIncluded => 'นับรวม';

  @override
  String get zakatPlanningContributionExcluded => 'ไม่นับรวม';

  @override
  String get zakatPlanningContributionUndecided => 'ยังไม่ได้เลือก';

  @override
  String get zakatPlanningContributionStale => 'จำนวนที่ระบุอาจไม่เป็นปัจจุบัน';

  @override
  String get zakatPlanningContributionUnknown => 'ไม่ทราบยอดคงเหลือ';

  @override
  String get zakatPlanningContributionMissingFx => 'ไม่มีอัตราแลกเปลี่ยน';

  @override
  String zakatPlanningItemRate(String rate) {
    return 'แปลงที่อัตรา $rate';
  }

  @override
  String zakatPlanningItemLastValuation(String date) {
    return 'ประเมินมูลค่าล่าสุด: $date';
  }

  @override
  String get zakatPlanningItemNoValuation => 'ยังไม่มีการประเมินมูลค่า';

  @override
  String get zakatPlanningItemObserved =>
      'มีการประเมินมูลค่าในวันที่นี้ในบันทึกของคุณ';

  @override
  String get zakatPlanningItemConfirmed =>
      'คุณยืนยันว่ามูลค่าที่บันทึกไว้ใช้กับวันที่นี้ (ผู้ใช้ยืนยันเอง)';

  @override
  String get zakatPlanningRecordValueAction => 'บันทึกมูลค่าของวันที่นี้';

  @override
  String get zakatPlanningUseRecordedAction => 'ใช้มูลค่าที่บันทึกไว้';

  @override
  String zakatPlanningFormulaBaseTimesRate(
    String base,
    String rate,
    String amount,
  ) {
    return '$base × $rate = $amount';
  }

  @override
  String get zakatPlanningRounded => 'ปัดเศษเป็นหน่วยย่อยที่สุดของสกุลเงิน';

  @override
  String zakatPlanningPolicyLine(String policyId) {
    return 'นโยบาย $policyId (ยังไม่อนุมัติ)';
  }

  @override
  String get zakatPlanningPreviewAction => 'ดูประมาณการก่อนบันทึก';

  @override
  String get zakatPlanningPreviewHeading => 'ประมาณการที่จะบันทึก';

  @override
  String get zakatPlanningPreviewBody =>
      'จะบันทึกตามที่แสดงทุกประการ บันทึกที่เพิ่มภายหลังจะไม่เปลี่ยนประมาณการนี้';

  @override
  String zakatPlanningDigest(String digest) {
    return 'ลายนิ้วมือของข้อมูลนำเข้า: $digest';
  }

  @override
  String get zakatPlanningSaveEstimateAction => 'บันทึกประมาณการนี้';

  @override
  String get zakatPlanningStaleReload =>
      'บันทึกของคุณเปลี่ยนหลังการตรวจทานนี้ จึงยังไม่ได้บันทึกสิ่งใด โปรดโหลดการตรวจทานใหม่และตรวจอีกครั้ง';

  @override
  String get zakatPlanningReloadAction => 'โหลดใหม่';

  @override
  String get zakatPlanningEstimateSaved => 'บันทึกประมาณการแล้ว';

  @override
  String zakatPlanningEstimateFor(String date) {
    return 'ประมาณการของวันที่ $date';
  }

  @override
  String zakatPlanningEstimateAmount(String kind, String amount) {
    return '$kind: $amount';
  }

  @override
  String zakatPlanningAllocated(String amount) {
    return 'การจ่ายที่คุณจัดสรร: $amount';
  }

  @override
  String zakatPlanningRemaining(String amount) {
    return 'คงเหลือหลังการจัดสรรของคุณ: $amount (ชั่วคราว)';
  }

  @override
  String zakatPlanningAllocatedMore(String amount) {
    return 'คุณจัดสรรมากกว่าประมาณการ $amount (ชั่วคราว)';
  }

  @override
  String get zakatPlanningRevisedAvailable => 'มีประมาณการฉบับปรับปรุง';

  @override
  String get zakatPlanningCauseLedgerCorrection => 'รายการในบัญชีเงินเปลี่ยน';

  @override
  String get zakatPlanningCauseSelectionChange => 'การเลือกของคุณเปลี่ยน';

  @override
  String get zakatPlanningCauseBenchmarkChange => 'ราคาทองเปลี่ยน';

  @override
  String get zakatPlanningCauseFxChange => 'อัตราแลกเปลี่ยนเปลี่ยน';

  @override
  String get zakatPlanningCauseAssertionChange => 'วันเริ่มต้นของคุณเปลี่ยน';

  @override
  String get zakatPlanningCausePolicyVersion => 'ฉบับนโยบายเปลี่ยน';

  @override
  String zakatPlanningRevisedAmount(String amount) {
    return 'ฉบับปรับปรุง: $amount';
  }

  @override
  String get zakatPlanningSaveRevisionAction => 'บันทึกฉบับปรับปรุง';

  @override
  String get zakatPlanningRevises => 'ปรับปรุงจากประมาณการก่อนหน้า';

  @override
  String get zakatPlanningRevisedLater =>
      'มีฉบับปรับปรุงภายหลัง ฉบับเดิมยังแสดงอยู่';

  @override
  String get zakatPlanningWithdrawEstimateAction => 'ถอน';

  @override
  String get zakatPlanningWithdrawEstimateTitle => 'ถอนประมาณการนี้หรือไม่';

  @override
  String get zakatPlanningWithdrawEstimateBody =>
      'ประมาณการนี้ยังแสดงอยู่พร้อมเหตุผลของคุณ';

  @override
  String get zakatPlanningNoEstimates => 'ยังไม่มีประมาณการที่บันทึกไว้';

  @override
  String get zakatPlanningPaymentsIntro =>
      'บันทึกสิ่งที่คุณจ่าย การจ่ายเป็นบันทึกของคุณเอง ไม่ใช่หลักฐานว่ามีการแจกจ่ายหรือมีผู้รับซะกาตแล้ว';

  @override
  String get zakatPlanningPaymentNewHeading => 'การจ่ายใหม่';

  @override
  String get zakatPlanningPaymentAmountLabel => 'จำนวนเงิน';

  @override
  String get zakatPlanningPaymentCurrencyLabel => 'สกุลเงิน';

  @override
  String get zakatPlanningPaymentDateLabel => 'วันที่จ่าย';

  @override
  String get zakatPlanningPaymentNoteLabel => 'หมายเหตุ (ไม่บังคับ)';

  @override
  String get zakatPlanningLinkHeading => 'รายจ่ายในบัญชีเงิน';

  @override
  String get zakatPlanningLinkNone => 'ไม่เชื่อมกับรายจ่าย';

  @override
  String get zakatPlanningLinkExisting => 'เชื่อมกับรายจ่ายที่บันทึกไว้แล้ว';

  @override
  String get zakatPlanningLinkCreate => 'บันทึกเป็นรายจ่ายด้วย';

  @override
  String get zakatPlanningLinkExpenseLabel => 'รายจ่ายที่บันทึกไว้';

  @override
  String get zakatPlanningLinkAccountLabel => 'จ่ายจากบัญชี';

  @override
  String get zakatPlanningNoExpenses => 'ไม่มีรายจ่ายที่บันทึกไว้ในสกุลเงินนี้';

  @override
  String zakatPlanningDatedAmount(String date, String amount) {
    return '$date: $amount';
  }

  @override
  String get zakatPlanningSavePaymentAction => 'บันทึกการจ่าย';

  @override
  String get zakatPlanningNotReflected => 'ไม่ได้สะท้อนในยอดคงเหลือของคุณ';

  @override
  String get zakatPlanningReflected => 'บันทึกเป็นรายจ่ายในบัญชีเงินแล้ว';

  @override
  String get zakatPlanningLinkedVoided => 'รายจ่ายที่เชื่อมไว้ถูกยกเลิกแล้ว';

  @override
  String zakatPlanningVoided(String reason) {
    return 'ยกเลิกแล้ว: $reason';
  }

  @override
  String zakatPlanningPaymentLine(String amount, String date) {
    return 'จ่ายแล้ว $amount วันที่ $date';
  }

  @override
  String get zakatPlanningNoPayments => 'ยังไม่มีการจ่ายที่บันทึกไว้';

  @override
  String get zakatPlanningAllocateAction => 'จัดสรรให้ประมาณการที่บันทึกไว้';

  @override
  String zakatPlanningAllocateHeading(String amount) {
    return 'จัดสรร $amount';
  }

  @override
  String get zakatPlanningAllocationAmountLabel => 'จำนวนที่จัดสรร';

  @override
  String get zakatPlanningAdvanceNote =>
      'การจ่ายนี้ลงวันที่ก่อนวันครบรอบปี จะไม่ถูกจัดสรรจนกว่าคุณจะยืนยัน และการจัดสรรนั้นต้องตรวจทาน';

  @override
  String get zakatPlanningAdvanceConfirm => 'จัดสรรอยู่ดี (ต้องตรวจทาน)';

  @override
  String get zakatPlanningAdvanceRequired =>
      'โปรดยืนยันการจัดสรรการจ่ายที่ลงวันที่ก่อนวันครบรอบปี';

  @override
  String zakatPlanningForeignCurrency(String currency) {
    return 'ไม่มีประมาณการที่บันทึกไว้ในสกุล $currency และยังไม่มีกฎการแปลงสกุลเงินที่อนุมัติ จึงจัดสรรการจ่ายนี้ไม่ได้';
  }

  @override
  String get zakatPlanningNoEstimateToAllocate =>
      'ไม่มีประมาณการที่บันทึกไว้ซึ่งมีจำนวนเงินให้จัดสรร';

  @override
  String get zakatPlanningSaveAllocationAction => 'บันทึกการจัดสรร';

  @override
  String zakatPlanningAllocationLine(String amount, String date) {
    return 'จัดสรร $amount ให้ประมาณการของวันที่ $date';
  }

  @override
  String get zakatPlanningAllocationAdvance => 'จ่ายล่วงหน้า: ต้องตรวจทาน';

  @override
  String get captureInboxTitle => 'กล่องสลิป';

  @override
  String get slipFolderHelp =>
      'เลือกโฟลเดอร์ที่เก็บสลิปธนาคาร JaiZakat จะอ่านรูปที่รองรับบนอุปกรณ์นี้';

  @override
  String get slipChooseFolder => 'เลือกโฟลเดอร์สลิป';

  @override
  String get slipAutomaticSetting => 'อ่านสลิปอัตโนมัติ';

  @override
  String get slipScanNow => 'สแกนตอนนี้';

  @override
  String get slipNotNow => 'ไว้ทีหลัง';

  @override
  String get slipScanPrompt => 'พบสลิปใหม่ ต้องการสแกนตอนนี้ไหม';

  @override
  String slipReadingCount(int count) {
    return 'กำลังอ่านสลิปใหม่ (เหลือ $count รายการ)';
  }

  @override
  String slipScanResult(int posted, int pending) {
    return 'บันทึกแล้ว $posted รายการ · รอตรวจสอบ $pending รายการ';
  }

  @override
  String get slipFolderUnavailable =>
      'ไม่สามารถอ่านรูปบางรูปได้ คุณยังเพิ่มสลิปด้วยตนเองได้';

  @override
  String get captureViewImage => 'ดูสลิปต้นฉบับ';

  @override
  String get captureExtraDetails => 'หมวดหมู่และหมายเหตุ';

  @override
  String captureNeedsReviewCount(int count) {
    return '$count สลิปที่ต้องตรวจสอบ';
  }

  @override
  String get captureEarlierSlips => 'สลิปก่อนหน้า';

  @override
  String get captureInboxIntro =>
      'สลิปจะรออยู่ที่นี่จนกว่าคุณจะตรวจสอบ ไม่มีสิ่งใดถูกบันทึกลงในรายการของคุณจนกว่าคุณจะยืนยัน';

  @override
  String get captureInboxEmpty => 'ยังไม่มีสลิปในกล่อง';

  @override
  String get captureAddPhotoAction => 'เพิ่มสลิปจากรูปภาพ';

  @override
  String get captureTakePhotoAction => 'ถ่ายรูปสลิป';

  @override
  String get captureEnterManuallyAction => 'กรอกเอง';

  @override
  String get captureImageUnavailable =>
      'การเพิ่มสลิปจากรูปภาพใช้ไม่ได้บนโทรศัพท์เครื่องนี้ คุณกรอกสลิปเองได้';

  @override
  String get captureImageCancelled =>
      'ไม่ได้เลือกรูปภาพ จึงไม่มีสิ่งใดถูกเพิ่ม';

  @override
  String get captureImagePermissionDenied =>
      'JaiZakat เปิดรูปภาพไม่ได้เพราะไม่ได้รับอนุญาตให้เข้าถึง คุณกรอกสลิปเองได้';

  @override
  String get captureImagePermissionLimited =>
      'JaiZakat เห็นรูปภาพได้เพียงบางส่วน และไม่ได้เลือกสลิป คุณกรอกสลิปเองได้';

  @override
  String get captureImagePermissionRevoked =>
      'การเข้าถึงรูปภาพถูกปิด สลิปที่อยู่ในกล่องแล้วยังเก็บไว้ครบ คุณกรอกสลิปเองได้';

  @override
  String get captureImageTooLarge => 'รูปภาพนี้ใหญ่เกิน 15 MB จึงไม่ได้เพิ่ม';

  @override
  String get captureImageFailed => 'อ่านรูปภาพไม่ได้ จึงไม่มีสิ่งใดถูกเพิ่ม';

  @override
  String get captureImportEmpty => 'รูปภาพนี้ว่างเปล่า จึงไม่ได้เพิ่ม';

  @override
  String get captureImportUnsupportedType =>
      'เพิ่มได้เฉพาะรูปภาพ JPEG, PNG, HEIC หรือ WebP';

  @override
  String get captureImportExisting =>
      'รูปภาพนี้อยู่ในกล่องแล้ว จึงเปิดสลิปเดิมให้';

  @override
  String get captureStateAwaitingReview => 'รอตรวจสอบ';

  @override
  String get captureStateConfirming =>
      'กำลังบันทึก — จะเสร็จเมื่อข้อมูลของคุณพร้อมใช้งานอีกครั้ง';

  @override
  String get captureStatePosted => 'บันทึกแล้ว';

  @override
  String get captureStateDismissed => 'ปัดตกแล้ว';

  @override
  String captureItemLine(String label, String value) {
    return '$label: $value';
  }

  @override
  String get captureItemPossibleDuplicate => 'อาจซ้ำกัน';

  @override
  String get slipView => 'ดูสลิป';

  @override
  String slipSuggestedCurrency(Object code) {
    return 'แนะนำ $code จากรูปแบบสลิป SCB · แตะเพื่อยืนยัน';
  }

  @override
  String get slipSuggestedDate => 'วันที่แนะนำจากสลิป';

  @override
  String get slipToday => 'วันนี้';

  @override
  String get slipCalendar => 'เลือกวันที่';

  @override
  String get captureReviewTitle => 'ตรวจสอบสลิป';

  @override
  String get captureReviewIntro =>
      'ตรวจสอบทุกค่ากับสลิป จะไม่มีการบันทึกจนกว่าคุณจะเลือกประเภท บัญชี และวันที่ แล้วกดยืนยัน';

  @override
  String get captureSourceManual => 'กรอกเอง ไม่มีรูปภาพ';

  @override
  String get captureOcrNotRun =>
      'ยังไม่ได้อ่านข้อความจากรูปภาพนี้ กรอกค่าจากสลิปได้เลย';

  @override
  String get captureOcrRecognized => 'ตรวจสอบข้อมูลที่อ่านได้จากสลิป';

  @override
  String get captureOcrUnavailable =>
      'การอ่านข้อความจากรูปภาพยังไม่มีในรุ่นนี้ กรอกค่าจากสลิปได้เลย';

  @override
  String get captureOcrUnsupportedImage =>
      'รูปภาพนี้อ่านไม่ได้ กรอกค่าจากสลิปได้เลย';

  @override
  String get captureOcrFailed => 'อ่านข้อความไม่สำเร็จ กรอกค่าจากสลิปได้เลย';

  @override
  String get captureFieldsHeading => 'รายละเอียดอื่นในสลิป';

  @override
  String get captureFieldAmount => 'จำนวนเงิน';

  @override
  String get captureFieldCurrency => 'สกุลเงิน';

  @override
  String get captureFieldCurrencyHelper => 'รหัสสามตัวอักษร เช่น THB';

  @override
  String get captureFieldDate => 'วันที่';

  @override
  String get captureFieldTime => 'เวลา';

  @override
  String get captureFieldReference => 'เลขที่รายการ';

  @override
  String get captureFieldCounterparty => 'คู่รายการ';

  @override
  String get captureFieldFee => 'ค่าธรรมเนียม';

  @override
  String get captureFieldRead => 'อ่านจากสลิป';

  @override
  String get captureFieldNotRead => 'อ่านไม่ได้';

  @override
  String get captureFieldAmbiguous => 'อ่านได้หลายแบบ — โปรดเลือก';

  @override
  String get captureFieldUserEntered => 'คุณกรอกเอง';

  @override
  String get captureFieldUserCorrected => 'คุณแก้ไขแล้ว';

  @override
  String captureFieldOriginal(String value) {
    return 'อ่านจากสลิปได้ว่า $value';
  }

  @override
  String get captureFieldNotReadHint => 'พิมพ์ตามสลิป';

  @override
  String get captureDateHeading => 'วันที่ทำรายการ';

  @override
  String get captureDateSlipReadings => 'วันที่ในสลิปอ่านได้ว่า';

  @override
  String get captureDateOtherHint =>
      'หรือพิมพ์วันที่เอง ใช้ปีพุทธศักราช เช่น 2569 ได้ วันที่ที่พิมพ์จะใช้แทนวันที่ในสลิป';

  @override
  String get captureDirectionHeading => 'ประเภทรายการ';

  @override
  String get captureDirectionIncome => 'รายรับ';

  @override
  String get captureDirectionSpending => 'รายจ่าย';

  @override
  String get captureDirectionTransfer => 'โอนระหว่างบัญชี';

  @override
  String get captureAccountHeading => 'บัญชี';

  @override
  String get captureFromAccountHeading => 'จากบัญชี';

  @override
  String get captureToAccountHeading => 'ไปยังบัญชี';

  @override
  String get captureNoAccounts => 'เพิ่มบัญชีก่อน';

  @override
  String get captureCategoryHeading => 'หมวดหมู่ (ไม่บังคับ)';

  @override
  String get captureNoteLabel => 'บันทึกช่วยจำ (ไม่บังคับ)';

  @override
  String get captureConfirmAction => 'ยืนยันและบันทึก';

  @override
  String get captureSaveAction => 'บันทึกค่าไว้โดยยังไม่ลงรายการ';

  @override
  String get captureSaved =>
      'บันทึกข้อมูลสลิปแล้ว บัญชี หมวดหมู่ และหมายเหตุจะถูกบันทึกเมื่อยืนยันลงรายการเท่านั้น';

  @override
  String get captureEditRejected =>
      'บันทึกค่าบางค่าไม่ได้ โปรดตรวจสอบแล้วลองอีกครั้ง';

  @override
  String get captureDismissAction => 'ปัดตก';

  @override
  String get captureDismissTitle => 'ปัดตกสลิปนี้ไหม';

  @override
  String get captureDismissBody =>
      'สลิปจะยังอยู่ในกล่องในสถานะปัดตกพร้อมรูปภาพ เพื่อให้จำรูปเดิมได้หากเพิ่มอีกครั้ง รายการของคุณไม่เปลี่ยนแปลง';

  @override
  String get captureDeleteAction => 'ลบสลิป';

  @override
  String get captureDeleteTitle => 'ลบสลิปนี้ไหม';

  @override
  String get captureDeleteBody =>
      'การลบจะนำสลิป รูปภาพ ข้อความที่อ่านได้ และลายนิ้วมือของรูปภาพออกจาก JaiZakat รายการของคุณไม่เปลี่ยนแปลง และรูปภาพต้นฉบับในโทรศัพท์จะไม่ถูกลบ';

  @override
  String get captureDeletePostedRefused =>
      'สลิปนี้ผูกกับรายการแล้ว โปรดยกเลิกรายการในประวัติก่อน';

  @override
  String get captureDeleteConfirmingRefused =>
      'สลิปนี้ยังบันทึกไม่เสร็จ ลบได้หลังจากบันทึกเสร็จแล้ว';

  @override
  String get capturePostedTitle => 'บันทึกลงในรายการของคุณแล้ว';

  @override
  String get capturePostedCorrections =>
      'หากต้องการเปลี่ยน ให้แก้ไขหรือยกเลิกรายการในประวัติ';

  @override
  String get captureOpenEntryAction => 'เปิดรายการ';

  @override
  String get captureDuplicateTitle => 'อาจเป็นรายการซ้ำ';

  @override
  String get captureDuplicateIntro =>
      'สลิปนี้คล้ายกับรายการที่มีอยู่แล้วใน JaiZakat ไม่มีการรวมหรือลบสิ่งใด';

  @override
  String get captureDuplicateAmountDate =>
      'จำนวนเงินและสกุลเงินเท่ากัน วันที่ห่างกันไม่เกินหนึ่งวัน';

  @override
  String get captureDuplicateReference => 'เลขที่รายการเดียวกัน';

  @override
  String get captureDuplicateOtherSlip => 'สลิปอื่นในกล่อง';

  @override
  String get captureDuplicateOtherEntry => 'รายการในบันทึกของคุณ';

  @override
  String get captureOpenOtherSlipAction => 'เปิดสลิปอีกใบ';

  @override
  String get captureSeparateAction => 'นี่เป็นรายการแยกกัน';

  @override
  String get captureSameAction => 'เป็นรายการเดียวกัน';

  @override
  String get captureDuplicateSeparateRecorded =>
      'บันทึกว่าเป็นรายการแยกกันแล้ว';

  @override
  String get captureDuplicateSameRecorded =>
      'บันทึกว่าเป็นรายการเดียวกันแล้ว คุณปัดตกสลิปนี้ได้';

  @override
  String get captureDuplicateDecide =>
      'โปรดตัดสินใจเรื่องรายการที่อาจซ้ำทุกรายการก่อนบันทึก';

  @override
  String get captureIssueNotAwaitingReview => 'สลิปนี้แก้ไขไม่ได้แล้ว';

  @override
  String get captureIssueDirectionRequired => 'โปรดเลือกประเภทของสลิป';

  @override
  String get captureIssueAccountRequired => 'โปรดเลือกบัญชี';

  @override
  String get captureIssueTransferAccountsRequired =>
      'โปรดเลือกทั้งสองบัญชีของการโอน';

  @override
  String get captureIssueTransferAccountsSame => 'โปรดเลือกบัญชีที่ต่างกัน';

  @override
  String get captureIssueAmountRequired => 'โปรดกรอกจำนวนเงิน';

  @override
  String get captureIssueAmountInvalid =>
      'โปรดกรอกจำนวนเงินที่มากกว่าศูนย์ และมีทศนิยมไม่เกินที่สกุลเงินใช้';

  @override
  String get captureIssueCurrencyRequired => 'โปรดกรอกสกุลเงิน';

  @override
  String get captureIssueCurrencyUnsupported => 'ยังไม่รองรับสกุลเงินนี้';

  @override
  String get captureIssueDateRequired => 'โปรดเลือกวันที่ชำระเงิน';

  @override
  String get captureIssueDateMismatch =>
      'วันที่ไม่ตรงกับสลิป โปรดเลือกวันที่ชำระเงินอีกครั้ง';

  @override
  String get capturePending =>
      'บันทึกการยืนยันไว้แล้ว และจะทำต่อให้เสร็จเมื่อข้อมูลพร้อมใช้งาน จะไม่มีการบันทึกซ้ำ';

  @override
  String get backupTitle => 'สำรองข้อมูลแบบเข้ารหัส';

  @override
  String get backupIntro =>
      'ข้อมูลสำรองคือสำเนาของรายการทั้งหมดของคุณ ล็อกด้วยวลีรหัสสำรองข้อมูลที่คุณตั้งเอง';

  @override
  String get backupForgottenWarning =>
      'ไม่มีใคร รวมถึง JaiZakat กู้วลีรหัสสำรองข้อมูลที่ลืมได้ หากไม่มีวลีรหัสจะเปิดข้อมูลสำรองไม่ได้';

  @override
  String get backupSeparateFromDeviceLock =>
      'วลีรหัสสำรองข้อมูลแยกจากลายนิ้วมือ การปลดล็อกด้วยใบหน้า และการล็อกหน้าจอ';

  @override
  String get backupKeepCopyElsewhere =>
      'ข้อมูลสำรองเก็บไว้ใน JaiZakat บนโทรศัพท์เครื่องนี้ หากต้องการให้ปลอดภัยเมื่อโทรศัพท์สูญหาย ถูกรีเซ็ต หรือ JaiZakat ถูกลบ ให้ใช้ “บันทึกหรือแชร์” เพื่อเก็บสำเนาไว้ที่อื่น';

  @override
  String get backupPolicyRules =>
      'ใช้ 12 ถึง 128 ตัวอักษร: ตัวอักษร ตัวเลข ช่องว่าง เครื่องหมายวรรคตอน หรืออักษรไทย และห้ามขึ้นต้นด้วย \"raw:\" หรือ \"x\'\"';

  @override
  String get backupPassphraseLabel => 'วลีรหัสสำรองข้อมูล';

  @override
  String get backupPassphraseConfirmLabel => 'วลีรหัสสำรองข้อมูลอีกครั้ง';

  @override
  String get backupUnderstand =>
      'ฉันเข้าใจว่าวลีรหัสสำรองข้อมูลที่ลืมจะกู้คืนไม่ได้';

  @override
  String backupKeptCount(String count, String max) {
    return 'เก็บข้อมูลสำรองไว้บนโทรศัพท์เครื่องนี้ $count จาก $max ชุด';
  }

  @override
  String backupReplaceOldestNotice(String max) {
    return 'เก็บข้อมูลสำรองได้เพียง $max ชุด ข้อมูลสำรองใหม่จะแทนชุดที่เก่าที่สุดหลังจากตรวจสอบแล้ว';
  }

  @override
  String get backupReplaceOldest => 'แทนที่ข้อมูลสำรองที่เก่าที่สุด';

  @override
  String get backupCreateAction => 'สร้างข้อมูลสำรองแบบเข้ารหัส';

  @override
  String get backupStageSnapshot => 'กำลังคัดลอกรายการ…';

  @override
  String get backupStageContainer => 'กำลังเข้ารหัส…';

  @override
  String get backupStageVerifying => 'กำลังตรวจสอบข้อมูลสำรอง…';

  @override
  String get backupStageDone => 'กำลังเสร็จสิ้น…';

  @override
  String get backupCreatedVerified => 'สร้างและตรวจสอบข้อมูลสำรองแล้ว';

  @override
  String backupCreatedAt(String date) {
    return 'สร้างเมื่อ $date';
  }

  @override
  String backupCountAccounts(String count) {
    return 'บัญชี: $count';
  }

  @override
  String backupCountOperations(String count) {
    return 'รายการ: $count';
  }

  @override
  String backupCountRevisions(String count) {
    return 'ฉบับของรายการ: $count';
  }

  @override
  String backupCountAttachments(String count) {
    return 'รูปสลิป: $count';
  }

  @override
  String backupCountCaptureItems(String count) {
    return 'สลิปในกล่อง: $count';
  }

  @override
  String backupCountTemplates(String count) {
    return 'แม่แบบ: $count';
  }

  @override
  String backupCountAssessments(String count) {
    return 'ประมาณการที่บันทึกไว้: $count';
  }

  @override
  String backupCountPayments(String count) {
    return 'การจ่ายที่บันทึกไว้: $count';
  }

  @override
  String get backupShareAction => 'บันทึกหรือแชร์';

  @override
  String get deliveryNotAvailable =>
      'การบันทึกหรือแชร์ใช้ไม่ได้บนโทรศัพท์เครื่องนี้ ข้อมูลสำรองยังอยู่ใน JaiZakat';

  @override
  String get deliveryDelivered => 'ส่งต่อข้อมูลสำรองแล้ว';

  @override
  String get deliveryCancelled => 'ไม่มีการบันทึกหรือแชร์';

  @override
  String get deliveryFailed =>
      'บันทึกหรือแชร์ไม่สำเร็จ ข้อมูลสำรองยังอยู่ใน JaiZakat';

  @override
  String get backupIssueTooShort => 'ใช้อย่างน้อย 12 ตัวอักษร';

  @override
  String get backupIssueTooLong => 'ใช้ไม่เกิน 128 ตัวอักษร';

  @override
  String get backupIssueDisallowedCharacter =>
      'ใช้ได้เฉพาะตัวอักษร ตัวเลข ช่องว่าง เครื่องหมายวรรคตอน หรืออักษรไทย ห้ามใช้อีโมจิหรืออักษรภาษาอื่น';

  @override
  String get backupIssueRawKeySyntax =>
      'วลีรหัสสำรองข้อมูลห้ามขึ้นต้นด้วย \"raw:\" หรือ \"x\'\"';

  @override
  String get backupIssueConfirmationMismatch =>
      'วลีรหัสที่กรอกสองครั้งไม่ตรงกัน';

  @override
  String get backupOutcomeCancelled =>
      'ยกเลิกการสำรองข้อมูลแล้ว ไม่มีการเก็บสิ่งใดไว้';

  @override
  String backupOutcomeRetentionLimit(String max) {
    return 'มีข้อมูลสำรองครบ $max ชุดแล้ว โปรดเลือกแทนที่ชุดที่เก่าที่สุด';
  }

  @override
  String get backupOutcomeStorageUnavailable =>
      'ขณะนี้ข้อมูลของคุณไม่พร้อมใช้งาน จึงไม่ได้สร้างข้อมูลสำรอง';

  @override
  String get backupOutcomeStorageFull =>
      'พื้นที่ไม่พอสำหรับข้อมูลสำรอง ไม่มีการเก็บสิ่งใดไว้';

  @override
  String get backupOutcomeIoFailure =>
      'เขียนข้อมูลสำรองไม่ได้ ไม่มีการเก็บสิ่งใดไว้';

  @override
  String get backupOutcomeVerificationFailed =>
      'ข้อมูลสำรองไม่ผ่านการตรวจสอบจึงไม่ได้เก็บไว้ โปรดลองอีกครั้ง';

  @override
  String get restoreBackupTitle => 'กู้คืนจากข้อมูลสำรอง';

  @override
  String get restoreBackupIntro =>
      'การกู้คืนจะแทนที่รายการทั้งหมดบนโทรศัพท์เครื่องนี้ด้วยข้อมูลสำรอง ไม่มีการรวมข้อมูล';

  @override
  String get restoreBackupSources =>
      'เลือกข้อมูลสำรองที่เก็บไว้ใน JaiZakat บนโทรศัพท์เครื่องนี้ หรือนำเข้าไฟล์ข้อมูลสำรอง เช่น ไฟล์ที่บันทึกไว้จากโทรศัพท์เครื่องอื่น';

  @override
  String get restoreBackupNone => 'ไม่มีข้อมูลสำรองบนโทรศัพท์เครื่องนี้';

  @override
  String get restoreBackupPassphraseLabel => 'วลีรหัสสำรองข้อมูล';

  @override
  String get restoreBackupCheckAction => 'เปิดข้อมูลสำรอง';

  @override
  String get restoreBackupChecking => 'กำลังตรวจสอบข้อมูลสำรอง…';

  @override
  String get restoreBackupSummaryHeading => 'ข้อมูลสำรองนี้';

  @override
  String restoreBackupAppVersion(String version) {
    return 'สร้างด้วยแอปรุ่น $version';
  }

  @override
  String restoreBackupSchemaVersion(String version) {
    return 'รูปแบบข้อมูล $version';
  }

  @override
  String restoreBackupUnknownRules(String ids) {
    return 'ประมาณการที่บันทึกภายใต้กฎที่รุ่นนี้ไม่รู้จัก ($ids) จะกู้คืนไว้ให้ดูได้อย่างเดียว';
  }

  @override
  String get restoreBackupReplaceWarning =>
      'รายการปัจจุบันบนโทรศัพท์เครื่องนี้จะถูกแทนที่ด้วยข้อมูลสำรองนี้ ไม่มีการรวมข้อมูล';

  @override
  String get restoreBackupReplaceUnderstand =>
      'ฉันเข้าใจว่ารายการปัจจุบันจะถูกแทนที่';

  @override
  String get restoreBackupResetWarning =>
      'รายการปัจจุบันของคุณอ่านไม่ได้ การกู้คืนจะลบรายการเหล่านั้นและกุญแจของมัน เหมือนการรีเซ็ต';

  @override
  String get restoreBackupResetUnderstand =>
      'ฉันเข้าใจว่ารายการที่อ่านไม่ได้จะถูกลบ';

  @override
  String get restoreBackupFirstAction => 'สำรองรายการปัจจุบันก่อน';

  @override
  String get restoreBackupReplaceAction => 'แทนที่รายการปัจจุบันของฉัน';

  @override
  String get restoreBackupReplacing => 'กำลังกู้คืน… โปรดเปิด JaiZakat ไว้';

  @override
  String get restoreBackupCompleted => 'กู้คืนรายการจากข้อมูลสำรองแล้ว';

  @override
  String get restoreBackupChooseOther => 'เลือกข้อมูลสำรองอื่น';

  @override
  String get restoreOutcomeDamaged =>
      'ไฟล์นี้เสียหายหรือไม่ใช่ข้อมูลสำรองของ JaiZakat ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreOutcomeWrongPassphrase =>
      'วลีรหัสไม่ถูกต้อง ไม่มีสิ่งใดเปลี่ยนแปลง ลองอีกครั้งได้';

  @override
  String get restoreOutcomeIncompatibleNewer =>
      'โปรดอัปเดตแอปเพื่อกู้คืนข้อมูลสำรองนี้ ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreOutcomeIncompatibleOlder =>
      'ข้อมูลสำรองนี้เก่าเกินกว่าที่แอปรุ่นนี้รองรับ ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreOutcomeIncompatibleFormat =>
      'ข้อมูลสำรองนี้ใช้รูปแบบที่แอปรุ่นนี้อ่านไม่ได้ ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreOutcomeStorageFull =>
      'พื้นที่ไม่พอสำหรับการกู้คืน ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreOutcomeIoFailure =>
      'อ่านหรือเขียนข้อมูลสำรองไม่ได้ ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreImportFileOption => 'นำเข้าไฟล์ข้อมูลสำรอง';

  @override
  String get restoreImportFileHint => 'กรอกวลีรหัสของไฟล์ก่อน แล้วจึงเลือกไฟล์';

  @override
  String get restoreImportCancelled => 'ไม่ได้เลือกไฟล์ ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreImportPermissionDenied =>
      'JaiZakat ไม่ได้รับอนุญาตให้เปิดไฟล์นั้น ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreImportUnavailable =>
      'การนำเข้าไฟล์ข้อมูลสำรองใช้ไม่ได้บนโทรศัพท์เครื่องนี้ ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreImportFailed => 'เปิดไฟล์ไม่ได้ ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get restoreRefusalNotConfirmed => 'โปรดยืนยันการแทนที่ก่อน';

  @override
  String get restoreRefusalResetRequired =>
      'โปรดยืนยันว่ารายการที่อ่านไม่ได้จะถูกลบ';

  @override
  String get restoreRefusalIdentityConflict =>
      'รายการบนโทรศัพท์เครื่องนี้เปลี่ยนไปแล้ว โปรดเปิดข้อมูลสำรองอีกครั้ง';

  @override
  String get restoreRefusalNotReplaceable =>
      'ขณะนี้แทนที่รายการบนโทรศัพท์เครื่องนี้ไม่ได้ โปรดใช้การรีเซ็ตที่หน้าเริ่มต้นแทน';

  @override
  String get restoreRefusalCancelled =>
      'การกู้คืนหยุดลงเพราะ JaiZakat ถูกปิดหรือล็อก ไม่มีสิ่งใดเปลี่ยนแปลง';

  @override
  String get settingsBackupHeading => 'ข้อมูลสำรอง';

  @override
  String get reportsTitle => 'รายงาน';

  @override
  String get reportsEntryAction => 'รายงานและการส่งออก CSV';

  @override
  String get reportsIntro =>
      'รายงานสร้างขึ้นบนโทรศัพท์เครื่องนี้จากรายการของคุณ ไม่มีการส่งข้อมูลไปที่ใด';

  @override
  String get reportsSummaryTitle => 'สรุปบัญชี';

  @override
  String get reportsHistoryTitle => 'ประวัติรายการ';

  @override
  String get reportsPaymentsTitle => 'การจ่ายซะกาตที่บันทึกไว้';

  @override
  String get reportsAssessmentsTitle => 'ประมาณการวางแผนที่บันทึกไว้';

  @override
  String get reportsAsOfLabel => 'ณ วันที่';

  @override
  String reportsRecorded(String amount) {
    return 'บันทึกไว้: $amount';
  }

  @override
  String reportsSelectedAmount(String amount) {
    return 'ที่เลือก: $amount';
  }

  @override
  String get reportsSelectedStale =>
      'จำนวนที่ระบุไม่เป็นปัจจุบัน ยอดเงินเปลี่ยนไปแล้ว โปรดยืนยันอีกครั้ง';

  @override
  String reportsLastValuation(String date) {
    return 'บันทึกมูลค่าล่าสุดของวันที่ $date';
  }

  @override
  String reportsUndecided(String names) {
    return 'ยังไม่ได้ตัดสินใจ: $names';
  }

  @override
  String get reportsIssuesHeading => 'ต้องตรวจสอบ';

  @override
  String get reportsDirectionIn => 'เงินเข้า';

  @override
  String get reportsDirectionOut => 'เงินออก';

  @override
  String get reportsDirectionObserved => 'มูลค่าที่บันทึก';

  @override
  String reportsHistoryMovement(
    String direction,
    String account,
    String amount,
  ) {
    return '$direction: $account, $amount';
  }

  @override
  String reportsHistoryFee(String amount) {
    return 'ค่าธรรมเนียม: $amount';
  }

  @override
  String reportsHistoryCounterpart(String name) {
    return 'อีกฝั่ง: $name';
  }

  @override
  String reportsHistoryShowing(String shown, String total) {
    return 'แสดง $shown จาก $total บรรทัด';
  }

  @override
  String get reportsPaymentsNotice =>
      'รายการจ่ายแสดงตามที่คุณบันทึกไว้ในการวางแผนซะกาต JaiZakat ไม่คำนวณยอดคงเหลือ';

  @override
  String reportsPaymentTitle(String amount, String date) {
    return '$amount · $date';
  }

  @override
  String get reportsPaymentAlsoSpending =>
      'บันทึกเป็นรายจ่ายในบัญชีด้วย จึงนับเพียงครั้งเดียว';

  @override
  String get reportsPaymentExpenseVoided =>
      'รายจ่ายในบัญชีที่เชื่อมไว้ถูกยกเลิกแล้ว';

  @override
  String reportsPaymentLinked(String count) {
    return 'ประมาณการที่บันทึกไว้ที่เชื่อมโยง: $count';
  }

  @override
  String get reportsPaymentReceipt => 'แนบใบเสร็จแล้ว';

  @override
  String get reportsPaymentNoReceipt => 'ไม่ได้แนบใบเสร็จ';

  @override
  String get reportsPaymentAdvance =>
      'บันทึกไว้ก่อนวันที่ของประมาณการ โปรดตรวจสอบในการวางแผนซะกาต';

  @override
  String get reportsPaymentsEmpty => 'ไม่มีการจ่ายที่บันทึกไว้';

  @override
  String get reportsBannerTitle => 'ผลการวางแผนแบบชั่วคราว';

  @override
  String get reportsProvisionalLabel =>
      'ประมาณการเพื่อการวางแผนแบบชั่วคราว — ไม่ใช่คำวินิจฉัยทางศาสนา และไม่ใช่จำนวนเงินที่ยืนยันแล้ว';

  @override
  String reportsUnapprovedPolicyLabel(String policyId) {
    return 'นโยบาย $policyId: ยังไม่ได้รับการอนุมัติจากผู้ทรงคุณวุฒิในมัซฮับชาฟิอี';
  }

  @override
  String get reportsBannerReadOnly =>
      'ประมาณการที่บันทึกไว้แสดงเพื่ออ่านเท่านั้น แต่ละรายการแสดงนโยบายที่ใช้';

  @override
  String reportsAssessmentFor(String date) {
    return 'ประมาณการที่บันทึกไว้สำหรับวันที่ $date';
  }

  @override
  String reportsAssessmentPolicy(String policyId) {
    return 'นโยบาย: $policyId';
  }

  @override
  String get reportsPolicyUnknownToBuild =>
      'แอปรุ่นนี้ไม่มีนโยบายนี้ ประมาณการนี้แสดงเพื่ออ่านเท่านั้น';

  @override
  String reportsAssessmentProvisionalAmount(String amount) {
    return 'ประมาณการชั่วคราว: $amount';
  }

  @override
  String reportsAssessmentIllustrativeAmount(String amount) {
    return 'ประมาณการเพื่อประกอบ ต้องตรวจสอบ: $amount';
  }

  @override
  String get reportsAssessmentNoAmount => 'ไม่มีจำนวนประมาณการ';

  @override
  String reportsAssessmentAllocated(String amount) {
    return 'ที่คุณจัดสรรไว้: $amount';
  }

  @override
  String reportsAssessmentRemaining(String amount) {
    return 'คงเหลือหลังการจัดสรรของคุณ (ชั่วคราว): $amount';
  }

  @override
  String get reportsAssessmentRevises => 'แทนประมาณการก่อนหน้า';

  @override
  String get reportsAssessmentRevisedLater => 'ถูกแทนด้วยประมาณการที่ใหม่กว่า';

  @override
  String reportsAssessmentWithdrawn(String reason) {
    return 'ถอนแล้ว: $reason';
  }

  @override
  String get reportsAssessmentsEmpty => 'ไม่มีประมาณการที่บันทึกไว้';

  @override
  String get reportsUnavailableChanged =>
      'รายการของคุณเปลี่ยนแปลงระหว่างอ่านรายงาน โปรดลองอีกครั้ง';

  @override
  String get reportsPlanningNotWired => 'ใช้ได้หลังจากติดตั้งการวางแผนซะกาต';

  @override
  String get reportsPlanningNotInstalled =>
      'ยังไม่ได้ตั้งค่าการวางแผนซะกาตในรายการเหล่านี้';

  @override
  String get reportsExportAction => 'ส่งออกเป็น CSV';

  @override
  String get reportsExportWarningTitle => 'ไฟล์นี้ไม่ได้เข้ารหัส';

  @override
  String get reportsExportWarning =>
      'ไฟล์ CSV เป็นข้อความธรรมดา ใครก็ตามที่เปิดไฟล์ได้จะอ่านรายการเหล่านี้ได้ JaiZakat ไม่เก็บสำเนาไว้';

  @override
  String get reportsExportAcknowledge => 'ฉันเข้าใจว่าไฟล์นี้ไม่ได้เข้ารหัส';

  @override
  String get reportsExportConfirm => 'ส่งออก';

  @override
  String get reportsExportClose => 'ปิด';

  @override
  String get reportsExportWorking => 'กำลังเตรียมไฟล์…';

  @override
  String get reportsExportDelivered => 'ส่งไฟล์แล้ว JaiZakat ไม่เก็บสำเนาไว้';

  @override
  String get reportsExportNotAvailable =>
      'การบันทึกหรือแชร์ใช้ไม่ได้บนโทรศัพท์เครื่องนี้ ไม่มีการเขียนไฟล์';

  @override
  String get reportsExportFailed =>
      'การบันทึกหรือแชร์ล้มเหลว JaiZakat ไม่เก็บสำเนาไว้';

  @override
  String get reportsExportNeedsAcknowledgement =>
      'โปรดยืนยันว่าคุณเข้าใจว่าไฟล์ไม่ได้เข้ารหัส';

  @override
  String get reportsExportScope =>
      'อิงจากรายการและตัวเลือกที่บันทึกใน JaiZakat เท่านั้น';

  @override
  String get dailyAddRecord => 'บันทึกรายการ';

  @override
  String get dailyEntryTitle => 'บันทึกรายการ';

  @override
  String get dailyEntrySpending => 'รายจ่าย';

  @override
  String get dailyEntryIncome => 'รายรับ';

  @override
  String get dailyEntryTransfer => 'โอน';

  @override
  String get dailyEntryAmountLabel => 'จำนวนเงิน';

  @override
  String get dailyEntryAmountHint => 'พิมพ์จำนวนเงินด้วยแป้นตัวเลข';

  @override
  String get dailyEntryCategory => 'หมวดหมู่';

  @override
  String get dailyEntrySuggested => 'แนะนำจากรายการก่อนหน้าของคุณ';

  @override
  String get dailyEntryAccount => 'จากบัญชี';

  @override
  String get dailyEntryAccountIncome => 'เข้าบัญชี';

  @override
  String get dailyEntryNote => 'บันทึก (ร้านหรือรายละเอียด)';

  @override
  String get dailyEntrySave => 'บันทึก';

  @override
  String get dailyEntrySaved => 'บันทึกแล้ว';

  @override
  String get dailyEntryNeedAmount => 'ใส่จำนวนเงินที่มากกว่าศูนย์';

  @override
  String get dailyEntryNeedAccount => 'เลือกบัญชี';

  @override
  String get dailyEntryNoAccounts =>
      'เพิ่มบัญชีเงินบาท หรือใช้บันทึกแบบละเอียดสำหรับสกุลเงินอื่น';

  @override
  String get dailyEntryFailed => 'ยังไม่ได้บันทึก รายการยังอยู่ ลองอีกครั้ง';

  @override
  String get dailyKeyBackspace => 'ลบตัวเลขสุดท้าย';

  @override
  String get dailyKeyClear => 'ล้างจำนวนเงิน';

  @override
  String get dailyKeyPlus => 'บวก';

  @override
  String get dailyKeyMinus => 'ลบ';

  @override
  String get dailyKeyTimes => 'คูณ';

  @override
  String get dailyKeyDivide => 'หาร';

  @override
  String get dailyKeyPoint => 'จุดทศนิยม';

  @override
  String get dailyCategoryFood => 'อาหาร';

  @override
  String get dailyCategoryTransport => 'เดินทาง';

  @override
  String get dailyCategoryShopping => 'ช้อปปิ้ง';

  @override
  String get dailyCategoryBills => 'บิล';

  @override
  String get dailyCategoryHealth => 'สุขภาพ';

  @override
  String get dailyCategoryFamily => 'ครอบครัว';

  @override
  String get dailyCategorySadaqah => 'ซอดะเกาะฮ์';

  @override
  String get dailyCategorySalary => 'เงินเดือน';

  @override
  String get dailyCategoryOther => 'อื่น ๆ';

  @override
  String get dailyEntryAddTag => 'เพิ่มแท็ก';

  @override
  String dailyTag(String tag) {
    return 'แท็ก $tag';
  }

  @override
  String dailyRemoveTag(String tag) {
    return 'ลบแท็ก $tag';
  }

  @override
  String get homeActivity => 'รายการล่าสุด';

  @override
  String get fullEntry => 'บันทึกแบบละเอียด';

  @override
  String get homeTools => 'เครื่องมือเพิ่มเติม';

  @override
  String get homeEmptyActivity => 'รายการที่คุณบันทึกจะแสดงที่นี่';
}
