// Synthetic slip templates and OCR text for capture tests (005 T006).
// Every template, label, name, reference and amount is invented. No real bank
// name, account number or person appears here (spec D-02).
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;

/// Thai-label synthetic transfer slip. Dates need confirmation.
final RuleSlipTemplate syntheticA = RuleSlipTemplate(
  id: 'SYNTHETIC-A',
  version: 1,
  displayName: 'Synthetic slip A',
  currency: thb,
  signature: [RegExp(r'^SYNTHETIC-A TEST SLIP$')],
  rules: {
    SlipField.date: SlipFieldRule(
      RegExp(r'^([\d๐-๙]{1,2}\s*[ก-ฮะ-์.]+\s*[\d๐-๙]{2,4})(?:\s|$)'),
      SlipValueKind.date,
    ),
    SlipField.amount: SlipFieldRule(
      RegExp(r'^จำนวนเงิน\s*:?\s*(.+)$'),
      SlipValueKind.amount,
    ),
    SlipField.fee: SlipFieldRule(
      RegExp(r'^ค่าธรรมเนียม\s*:?\s*(.+)$'),
      SlipValueKind.amount,
    ),
    SlipField.reference: SlipFieldRule(
      RegExp(r'^เลขที่รายการ\s*:?\s*(\S+)$'),
      SlipValueKind.text,
    ),
    SlipField.counterpartyText: SlipFieldRule(
      RegExp(r'^ไปยัง\s*:?\s*(.+)$'),
      SlipValueKind.text,
    ),
  },
);

/// Latin-label synthetic receipt whose numeric dates are marked unambiguous
/// by the template (day/month/year), so a single valid reading resolves.
final RuleSlipTemplate syntheticB = RuleSlipTemplate(
  id: 'SYNTHETIC-B',
  version: 1,
  displayName: 'Synthetic slip B',
  currency: thb,
  unambiguousDates: true,
  signature: [RegExp(r'^SYNTHETIC-B TEST RECEIPT$')],
  rules: {
    SlipField.date: SlipFieldRule(
      RegExp(r'^Date:\s*(.+)$'),
      SlipValueKind.date,
    ),
    SlipField.amount: SlipFieldRule(
      RegExp(r'^Amount:\s*(.+)$'),
      SlipValueKind.amount,
    ),
    SlipField.reference: SlipFieldRule(
      RegExp(r'^Ref:\s*(\S+)$'),
      SlipValueKind.text,
    ),
  },
);

/// A deliberately loose synthetic template: its amount rule would match any
/// line with a baht amount, including balance lines.
final RuleSlipTemplate syntheticLoose = RuleSlipTemplate(
  id: 'SYNTHETIC-LOOSE',
  version: 1,
  displayName: 'Synthetic loose slip',
  currency: thb,
  signature: [RegExp(r'^SYNTHETIC-LOOSE$')],
  rules: {
    SlipField.amount: SlipFieldRule(
      RegExp(r'([\d๐-๙][\d๐-๙,]*\.[\d๐-๙]+\s*(?:บาท|THB))'),
      SlipValueKind.amount,
    ),
  },
);

OcrText ocr(String text) => OcrText.fromText(text);

/// Story 1 slip: 1,250.00 THB on 17 ต.ค. 69 with a balance line.
final OcrText slipA = ocr('''
SYNTHETIC-A TEST SLIP
โอนเงินสำเร็จ
17 ต.ค. 69 14:35 น.
จำนวนเงิน 1,250.00 บาท
ค่าธรรมเนียม 0.00 บาท
เลขที่รายการ: SYN000000001
ไปยัง ผู้รับ สังเคราะห์
ยอดคงเหลือ 99,999.00 บาท
''');

/// The same slip written with Thai digits and a four-digit BE year.
final OcrText slipAThaiDigits = ocr('''
SYNTHETIC-A TEST SLIP
๑๗ ต.ค. ๒๕๖๙ ๑๔:๓๕ น.
จำนวนเงิน ๑,๒๕๐.๐๐ บาท
เลขที่รายการ: SYN๐๐๐๐๐๐๐๐๒
''');

/// Incorrect OCR: the slip says 1,250.00 but the engine read 1,520.00.
final OcrText slipAMisread = ocr('''
SYNTHETIC-A TEST SLIP
17 ตุลาคม 2569
จำนวนเงิน 1,520.00 บาท
''');

/// Excess fractional digits must not be rounded.
final OcrText slipAExcessDecimals = ocr('''
SYNTHETIC-A TEST SLIP
จำนวนเงิน 1,250.005 บาท
''');

final OcrText slipB = ocr('''
SYNTHETIC-B TEST RECEIPT
Date: 17/10/2569
Amount: THB 1,250.00
Ref: SYNB-0001
Available balance: THB 88,888.00
''');

final OcrText slipBNumericAmbiguous = ocr('''
SYNTHETIC-B TEST RECEIPT
Date: 03/04/26
Amount: 1,250.00 THB
''');

final OcrText slipBUnknownCurrency = ocr('''
SYNTHETIC-B TEST RECEIPT
Date: 17/10/2026
Amount: USD 1,250.00
''');

/// Digits everywhere, but no supported template.
final OcrText unsupportedSlip = ocr('''
UNKNOWN SYNTHETIC LAYOUT
17/10/2569
จำนวนเงิน 1,250.00 บาท
Ref: 0000000000
''');

final OcrText looseWithAmount = ocr('''
SYNTHETIC-LOOSE
ยอดคงเหลือ 77,777.00 บาท
1,250.00 บาท
Available balance 66,666.00 THB
''');

final OcrText looseBalanceOnly = ocr('''
SYNTHETIC-LOOSE
ยอดเงินคงเหลือ 77,777.00 บาท
Balance: 66,666.00 THB
''');
