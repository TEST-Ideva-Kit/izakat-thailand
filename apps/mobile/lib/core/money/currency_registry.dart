/// Supported currencies and their minor-unit precision.
///
/// The table is versioned separately from any religious policy. Posted values
/// persist their own precision, so a later table revision cannot reinterpret
/// previously stored minor units.
library;

final RegExp _currencyCode = RegExp(r'^[A-Z]{3}$');

/// Highest number of minor digits accepted from persisted data.
const int maxMinorDigits = 6;

/// A currency code with the precision its amounts were recorded in.
final class Currency {
  const Currency._(this.code, this.minorDigits, this.registryVersion);

  /// Restores a currency exactly as persisted with an operation.
  ///
  /// Returns null for malformed persisted data instead of guessing.
  static Currency? fromPersisted(
    String code,
    int minorDigits, {
    required int registryVersion,
  }) {
    if (!_currencyCode.hasMatch(code) ||
        minorDigits < 0 ||
        minorDigits > maxMinorDigits ||
        registryVersion < 0) {
      return null;
    }
    return Currency._(code, minorDigits, registryVersion);
  }

  /// ISO 4217 alphabetic code.
  final String code;

  /// Number of decimal digits in one major unit.
  final int minorDigits;

  /// Registry version that supplied this precision. Audit metadata only.
  final int registryVersion;

  /// Equality is code plus precision; the audit version does not change value.
  @override
  bool operator ==(Object other) =>
      other is Currency &&
      other.code == code &&
      other.minorDigits == minorDigits;

  @override
  int get hashCode => Object.hash(code, minorDigits);

  @override
  String toString() => '$code($minorDigits)';
}

/// A reviewed, bundled table of postable currencies.
final class CurrencyRegistry {
  const CurrencyRegistry._(this.version, this._minorDigits);

  /// Version 1: THB for ledger display plus USD and JPY for manual FX tests.
  static const CurrencyRegistry bundled = CurrencyRegistry._(1, {
    'THB': 2,
    'USD': 2,
    'JPY': 0,
  });

  final int version;
  final Map<String, int> _minorDigits;

  /// Supported codes in a stable order.
  List<String> get codes => _minorDigits.keys.toList()..sort();

  /// Returns the currency for [code], or null when it cannot be posted yet.
  Currency? lookup(String code) {
    final digits = _minorDigits[code];
    if (digits == null) return null;
    return Currency._(code, digits, version);
  }
}
