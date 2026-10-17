// Release-scope wording matchers (002 T035, 004 T015 D-13, hardened after
// the T024 review and the 2026-10-18 final review). One copy, shared by test/release_scope_test.dart (ARB
// values and route names) and test/presentation/zakat_planning_test.dart
// (rendered text). Values are normalized with [normalizeWording] before
// matching. `\b` is used on English alternatives only: Dart's `\b` is
// ASCII-based and never matches between Thai characters. The Thai lists
// await the native reviewer (T026,
// specs/004-zakat-planning/validation/thai-string-review.md).

/// No obligation status, eligibility claim or account/login wording.
final RegExp forbiddenWording = RegExp(
  r'nisab|hawl|haul|zakat due|is due|due date|eligib|login|log in|sign in|'
  r'sign up|password|account login|นิศอบ|นิสาบ|ฮาวล์|ฮัวล์|ถึงกำหนด|ครบรอบ|'
  r'ครบกำหนด|เข้าสู่ระบบ|รหัสผ่าน|สมัครสมาชิก|มีสิทธิ์',
  caseSensitive: false,
);

/// The planning subset of [forbiddenWording], allowed only inside the
/// `zakatPlanning` ARB namespace (D-13).
final RegExp planningTerms = RegExp(
  r'nisab|hawl|haul|นิศอบ|นิสาบ|ฮาวล์|ฮัวล์|ครบรอบ',
  caseSensitive: false,
);

/// Obligation, amount-owed, settlement or certification claims.
final RegExp obligationClaims = RegExp(
  // English.
  r'you owe|\bowe\b|\bowed\b|\bowing\b|must pay|pay now|\bsettled\b|'
  r'accepted by|certified|obligat|\bdue\b|payable|outstanding|\bwajib|'
  r'\bfard|mandatory|should pay|need to pay|to pay\b|'
  r'\bpay (?:\d|\{|฿|thb)|paid in full|fully paid|required zakat|'
  r'overdue|unpaid|\bdues\b|\bliable\b|'
  r'(?:payment|zakat) (?:is )?(?:now )?required|'
  r'\bsettle\b|\bpay (?:your )?zakat\b|'
  // Thai.
  r'คุณต้องจ่าย|ต้องจ่าย|ต้องชำระ|ค้างจ่าย|ค้างชำระ|ค้าง|จ่ายทันที|'
  r'ชำระทันที|จ่ายครบ|ชำระครบ|ได้รับการยอมรับ|ได้รับการรับรอง|รับรองแล้ว|'
  r'ภาระ|หนี้|ควรจ่าย|ควรชำระ|ต้องออก|ออกซะกาต|ครบกำหนด|กำหนดจ่าย|'
  r'วาญิบ|วาจิบ|ฟัรฎู|(?:จ่าย|ชำระ) ?(?:\d|\{|฿)|'
  r'(?:จ่าย|ชำระ|ออก).{0,20}ครบถ้วน|ชำระเรียบร้อย|ถึงเวลาจ่าย|ถึงเวลาชำระ|'
  r'ต้อง(?:ให้|บริจาค)|ฟัรดู|ยังไม่(?:ได้)?(?:จ่าย|ชำระ)',
  caseSensitive: false,
);

/// Invisible format characters: soft hyphen, zero-width space, non-joiner
/// and joiner, word joiner, byte-order mark.
final RegExp _invisible = RegExp(r'[\u00AD\u200B-\u200D\u2060\uFEFF]');

/// Runs of whitespace (including line breaks, no-break and narrow no-break
/// spaces) and hyphen, dash and minus variants.
final RegExp _separators = RegExp(r'[\s\u00A0\u202F\u2010-\u2015\u2212-]+');

/// One separator left between two Thai characters.
final RegExp _thaiGap = RegExp(r'(?<=[\u0E00-\u0E7F]) (?=[\u0E00-\u0E7F])');

/// [text] with invisible characters removed, every separator run collapsed
/// to one space and the space between two Thai characters removed, so
/// `zakat` + no-break space + `due`, `Zakat-due`, `must` + line break +
/// `pay`, `ต้อง` + zero-width space + `จ่าย` and `ต้อง` + space or no-break
/// space + `ชำระ` match like their plain forms. Thai separates phrases, not
/// words, with spaces; the Thai patterns are therefore matched across them
/// (T024 round 2).
String normalizeWording(String text) => text
    .replaceAll(_invisible, '')
    .replaceAll(_separators, ' ')
    .replaceAll(_thaiGap, '');
