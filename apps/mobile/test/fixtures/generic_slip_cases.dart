// Synthetic OCR text for the generic label-based Thai slip template (005
// D-02, product-owner decision 2026-10-24). Each layout style imitates only
// the label wording and line arrangement of a common kind of Thai slip; every
// name, reference, amount and date is invented, and no real bank name,
// account number or person appears (spec D-02). The style-to-slip mapping is
// recorded in validation/ocr-spike.md, not here.
import 'package:mobile/features/capture/domain/slip_templates.dart';

OcrText _ocr(String text) => OcrText.fromText(text);

/// Style 1: colon labels, each value on the next line, fee after the amount.
final OcrText styleNextLine = _ocr('''
โอนเงินสำเร็จ
17 ต.ค. 69 14:35 น.
ผู้โอน สังเคราะห์
xxx-x-x0000-x
เลขที่รายการ:
SYNREF0000000001
จำนวน:
1,250.00 บาท
ค่าธรรมเนียม:
0.00 บาท
''');

/// Style 2: labels and values on one line, a spaced reference, no marker.
final OcrText styleSameLine = _ocr('''
โอนเงินสำเร็จ
17 ต.ค. 2569 - 09:15
รหัสอ้างอิง: SYN 2026 1017 0001
ไปยัง ผู้รับ สังเคราะห์
จำนวนเงิน 1,250.00
''');

/// Style 3: English labels, numeric Buddhist Era date, currency in the label.
final OcrText styleEnglishLabels = _ocr('''
Transfer Successful
17/10/2569 14:35
To
SYNTHETIC PAYEE
Amount (THB)
1,250.00
Fee 0.00
Ref. No. SYNK00000001
''');

/// Style 4: bill-payment total, Thai digits throughout.
final OcrText styleThaiDigits = _ocr('''
ชำระเงินสำเร็จ
๑๗ ต.ค. ๖๙ ๑๔:๓๕
ยอดชำระทั้งหมด
๑,๒๕๐.๐๐ บาท
เลขที่รายการ ๐๑๒๓๔๕๖๗๘๙
''');

/// Style 5: wallet payment with a ฿ prefix and a numeric two-digit year.
final OcrText styleWallet = _ocr('''
ชำระเงินสำเร็จ
ยอดเงิน ฿1,250.00
ไปยัง ร้านค้าสังเคราะห์
วันที่ 17/10/69 14:35
เลขอ้างอิง 26101714350000
''');

/// Style 6: an English-only slip with a day/month-ambiguous date.
final OcrText styleEnglishOnly = _ocr('''
Transfer successful
Date 03/04/2026
Total amount THB 1,250.00
Fee THB 0.00
To: Synthetic Payee
Reference no: SYNE-000001
''');

/// OCR variants: SARA AM as NIKHAHIT + SARA AA, and a dropped MAI THO.
final OcrText styleOcrVariants = _ocr(
  'ชําระเงินสําเร็จ\n'
  'ยอดชำระทังหมด\n'
  '1,250.00 บาท\n'
  'จํานวนเงิน 1,250.00 บาท\n',
);

/// A fee label sits between the amount label and the only amount, which
/// belongs to the fee.
final OcrText feeBeforeValue = _ocr('''
จำนวนเงิน
ค่าธรรมเนียม
10.00 บาท
เลขที่รายการ SYNREF0000000002
''');

/// Two amount labels that disagree.
final OcrText conflictingAmounts = _ocr('''
จำนวนเงิน 1,250.00 บาท
ยอดรวมทั้งหมด 1,260.00 บาท
''');

/// The same amount under two labels and in two notations.
final OcrText agreeingAmounts = _ocr('''
จำนวนเงิน 1,250.00 บาท
Total THB 1,250.00
''');

/// Two references and two dates that disagree.
final OcrText conflictingReferencesAndDates = _ocr('''
17 ต.ค. 69
18 ต.ค. 69
จำนวนเงิน 1,250.00 บาท
เลขที่รายการ SYNREF0000000003
Ref: SYNREF0000000004
''');

/// Balance lines carry amount-like labels and values; none may be read.
final OcrText balanceLines = _ocr('''
จำนวนเงิน 1,250.00 บาท
ยอดเงินคงเหลือ 99,999.00 บาท
Available balance THB 88,888.00
''');

/// Only balance lines: nothing is a slip label.
final OcrText balanceOnly = _ocr('''
ยอดเงินคงเหลือ 99,999.00 บาท
Balance: THB 88,888.00
''');

/// An amount label but no reference, payee, fee or date.
final OcrText amountOnly = _ocr('''
จำนวนเงิน 1,250.00 บาท
''');

/// Digits, a baht amount and a reference-like code, but no label at all.
final OcrText noLabels = _ocr('''
1,250.00 บาท
SYNREF0000000005
17/10/2569
''');

/// Labelled values that do not parse: excess decimals, a count, a short or
/// digit-free reference and a foreign currency.
final OcrText unreadableValues = _ocr('''
จำนวนเงิน 1,250.005 บาท
จำนวน 2 รายการ
ค่าธรรมเนียม USD 1.00
เลขที่รายการ: AB12
Ref: SUCCESSFUL
''');

/// A count line followed by an amount: the value after a non-empty
/// remainder is never looked for on later lines.
final OcrText countThenAmount = _ocr('''
จำนวน 2 รายการ
500.00 บาท
''');
