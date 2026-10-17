/// Benchmark price records (004 T005, FR-004; NIS-03 to NIS-06).
///
/// A record is a user-entered, dated, source-labelled gold price in THB
/// minor units for one 003 quote unit. The unit's mass and purity are
/// copied into the record so a later change of the unit table cannot
/// reinterpret an old price. Corrections replace or retire a record with a
/// reason; nothing is deleted. Only active records (neither replaced nor
/// retired) reach the policy input. Exact minor units; no prices are
/// inferred, interpolated or defaulted. Pure Dart.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/ledger_models.dart';
import '../domain/benchmark.dart';
import '../domain/hijri_calendar.dart';

/// The 003 quote units a price can be entered for.
enum BenchmarkUnitCode {
  /// Per gram of fine gold.
  fineGram,

  /// Per baht-weight of 96.5% bar gold (not the ornament weight).
  thaiBar965;

  BenchmarkUnit get unit => switch (this) {
    fineGram => BenchmarkUnit.fineGram,
    thaiBar965 => BenchmarkUnit.thaiBar965,
  };
}

/// One stored benchmark price record.
final class BenchmarkPriceRecord {
  const BenchmarkPriceRecord({
    required this.id,
    required this.priceDate,
    required this.price,
    required this.unitCode,
    required this.unitMassMg,
    required this.purity,
    required this.source,
    this.replacesId,
  });

  final String id;
  final CalendarDate priceDate;

  /// THB minor units, positive.
  final Money price;
  final BenchmarkUnitCode unitCode;

  /// Copied from the 003 unit table when the record was made.
  final int unitMassMg;
  final Ratio purity;
  final String source;

  /// The record this one replaces (a correction), if any.
  final String? replacesId;

  /// Every record in this increment is entered by the user.
  bool get userSupplied => true;

  /// The 003 value, using the copied mass and purity.
  BenchmarkPrice toPolicyPrice() => BenchmarkPrice.tryCreate(
    date: priceDate,
    price: price,
    unit: BenchmarkUnit(unitMassMg: unitMassMg, purity: purity),
    source: source,
    userSupplied: userSupplied,
  )!;
}

/// Retirement of a record without a replacement.
final class BenchmarkRetirement {
  const BenchmarkRetirement({required this.priceId, required this.reason});

  final String priceId;
  final String reason;
}

enum BenchmarkRecordStatus { active, replaced, retired }

BenchmarkRecordStatus benchmarkStatus(
  BenchmarkPriceRecord record,
  List<BenchmarkPriceRecord> records,
  List<BenchmarkRetirement> retirements,
) {
  if (retirements.any((r) => r.priceId == record.id)) {
    return BenchmarkRecordStatus.retired;
  }
  if (records.any((r) => r.replacesId == record.id)) {
    return BenchmarkRecordStatus.replaced;
  }
  return BenchmarkRecordStatus.active;
}

bool _isActive(
  String id,
  List<BenchmarkPriceRecord> records,
  List<BenchmarkRetirement> retirements,
) {
  for (final r in records) {
    if (r.id == id) {
      return benchmarkStatus(r, records, retirements) ==
          BenchmarkRecordStatus.active;
    }
  }
  return false;
}

/// Validates a new price, or a replacement of the active record
/// [replacesId]. A second active price on one date must be a replacement
/// (one price per date reaches the policy input).
Validated<BenchmarkPriceRecord> validateBenchmarkPrice({
  required String id,
  required CalendarDate? priceDate,
  required String priceText,
  required String currencyCode,
  required BenchmarkUnitCode? unit,
  required String source,
  required CalendarDate today,
  List<BenchmarkPriceRecord> existing = const [],
  List<BenchmarkRetirement> retirements = const [],
  String? replacesId,
  CurrencyRegistry currencies = CurrencyRegistry.bundled,
}) {
  final errors = <FieldError>[];
  if (!isValidStableId(id) || existing.any((r) => r.id == id)) {
    errors.add(const FieldError('id', FieldErrorCode.invalidStableId));
  }
  if (priceDate == null) {
    errors.add(const FieldError('priceDate', FieldErrorCode.required));
  } else if (priceDate.isAfter(today) ||
      toHijri(priceDate) is! CalendarOk<HijriDate>) {
    errors.add(const FieldError('priceDate', FieldErrorCode.invalidDate));
  } else if ((replacesId == null ||
          _isActive(replacesId, existing, retirements)) &&
      existing.any(
        (r) =>
            r.priceDate == priceDate &&
            r.id != replacesId &&
            _isActive(r.id, existing, retirements),
      )) {
    errors.add(const FieldError('priceDate', FieldErrorCode.invalidDate));
  }

  Money? price;
  final currency = currencies.lookup(currencyCode);
  if (currency == null) {
    errors.add(
      const FieldError('currency', FieldErrorCode.unsupportedCurrency),
    );
  } else if (currency.code != 'THB') {
    errors.add(const FieldError('currency', FieldErrorCode.currencyMismatch));
  } else {
    switch (Money.parse(priceText, currency)) {
      case MoneyOk(:final value):
        if (value.isPositive) {
          price = value;
        } else {
          errors.add(const FieldError('price', FieldErrorCode.mustBePositive));
        }
      case MoneyFailure(:final code):
        errors.add(FieldError('price', fieldErrorFromMoney(code)));
    }
  }

  if (unit == null) {
    errors.add(const FieldError('unit', FieldErrorCode.required));
  }
  final trimmed = source.trim();
  if (trimmed.isEmpty) {
    errors.add(const FieldError('source', FieldErrorCode.required));
  }
  if (replacesId != null && !_isActive(replacesId, existing, retirements)) {
    errors.add(const FieldError('replacesId', FieldErrorCode.invalidLink));
  }
  if (errors.isNotEmpty) return Invalid(List.unmodifiable(errors));

  final quote = unit!.unit;
  return Valid(
    BenchmarkPriceRecord(
      id: id,
      priceDate: priceDate!,
      price: price!,
      unitCode: unit,
      unitMassMg: quote.unitMassMg,
      purity: quote.purity,
      source: trimmed,
      replacesId: replacesId,
    ),
  );
}

/// Validates retiring the active record [priceId] with a reason.
Validated<BenchmarkRetirement> validateBenchmarkRetirement({
  required String priceId,
  required String reason,
  required List<BenchmarkPriceRecord> records,
  required List<BenchmarkRetirement> retirements,
}) {
  final errors = <FieldError>[
    if (!_isActive(priceId, records, retirements))
      const FieldError('priceId', FieldErrorCode.invalidLink),
    if (reason.trim().isEmpty)
      const FieldError('reason', FieldErrorCode.required),
  ];
  if (errors.isNotEmpty) return Invalid(errors);
  return Valid(BenchmarkRetirement(priceId: priceId, reason: reason.trim()));
}

/// The 003 prices of the active records, ordered by date.
List<BenchmarkPrice> activeBenchmarkPrices(
  List<BenchmarkPriceRecord> records,
  List<BenchmarkRetirement> retirements,
) => [
  for (final r in records)
    if (benchmarkStatus(r, records, retirements) ==
        BenchmarkRecordStatus.active)
      r.toPolicyPrice(),
]..sort((a, b) => a.date.compareTo(b.date));
