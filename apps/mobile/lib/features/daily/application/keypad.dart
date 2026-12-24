/// Calculator keypad input for quick entry (009 FR-005): digits, a decimal
/// point and + − × ÷, evaluated with × and ÷ first, exactly (rationals),
/// rounded half-up to satang at the end.
library;

const keypadOperators = ['+', '−', '×', '÷'];

/// Appends [key] (a digit, `.`, an operator, `⌫` or `C`) to [text],
/// keeping the expression well-formed.
String keypadPress(String text, String key) {
  if (key == 'C') return '';
  if (key == '⌫') return text.isEmpty ? '' : text.substring(0, text.length - 1);
  final last = text.isEmpty ? '' : text[text.length - 1];
  if (keypadOperators.contains(key)) {
    if (text.isEmpty) return text;
    if (keypadOperators.contains(last)) {
      return text.substring(0, text.length - 1) + key;
    }
    return text + key;
  }
  final number = text.split(RegExp('[+−×÷]')).last;
  if (key == '.') {
    if (number.contains('.')) return text;
    return text + (number.isEmpty ? '0.' : '.');
  }
  // At most two decimals and 12 integer digits per number.
  final dot = number.indexOf('.');
  if (dot >= 0 && number.length - dot > 2) return text;
  if (dot < 0 && number.replaceFirst(RegExp('^0+'), '').length >= 12) {
    return text;
  }
  if (number == '0') return text.substring(0, text.length - 1) + key;
  return text + key;
}

/// The value of [text] in minor units (satang), or null when empty,
/// incomplete, divided by zero, or not positive.
int? keypadValue(String text) {
  if (text.isEmpty) return null;
  final tokens = RegExp(r'(\d+(?:\.\d*)?)|([+−×÷])')
      .allMatches(text)
      .map((m) => m.group(0)!)
      .toList();
  if (tokens.join() != text || tokens.length.isEven) return null;
  (BigInt, BigInt) parse(String n) {
    final parts = n.split('.');
    final frac = parts.length > 1 ? parts[1] : '';
    return (
      BigInt.parse(parts[0] + frac.padRight(1, '0')),
      BigInt.from(10).pow(frac.isEmpty ? 1 : frac.length),
    );
  }

  // Terms joined by + and −, each a product of factors.
  final terms = <(BigInt, BigInt)>[];
  var sign = BigInt.one;
  var current = parse(tokens[0]);
  for (var i = 1; i < tokens.length; i += 2) {
    final op = tokens[i];
    final next = parse(tokens[i + 1]);
    switch (op) {
      case '×':
        current = (current.$1 * next.$1, current.$2 * next.$2);
      case '÷':
        if (next.$1 == BigInt.zero) return null;
        current = (current.$1 * next.$2, current.$2 * next.$1);
      default:
        terms.add((sign * current.$1, current.$2));
        sign = op == '+' ? BigInt.one : -BigInt.one;
        current = next;
    }
  }
  terms.add((sign * current.$1, current.$2));
  var num = BigInt.zero, den = BigInt.one;
  for (final (n, d) in terms) {
    num = num * d + n * den;
    den = den * d;
  }
  final hundred = BigInt.from(100);
  final scaled = num * hundred;
  // Half-up for positive values; non-positive results are rejected.
  if (scaled <= BigInt.zero) return null;
  final minor = (scaled * BigInt.two + den) ~/ (den * BigInt.two);
  if (minor <= BigInt.zero || minor > BigInt.from(1 << 52)) return null;
  return minor.toInt();
}
