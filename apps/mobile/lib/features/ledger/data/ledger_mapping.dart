/// Exact, fail-closed mapping between domain values and ledger rows.
///
/// Persisted values are untrusted on the way back: any malformed currency,
/// enum name, date or rational raises [LedgerDataCorrupt] (a sanitized code,
/// no content) instead of being guessed, defaulted or coerced to zero.
/// No Flutter import, so a plain Dart process can use it.
library;

import 'package:drift/drift.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../domain/accounts.dart' as domain;
import '../domain/aggregation.dart' as domain;
import '../domain/ledger_models.dart';
import '../domain/selections.dart' as domain;
import 'ledger_database.dart';

/// Persisted data that cannot be decoded exactly. Never carries content.
final class LedgerDataCorrupt implements Exception {
  const LedgerDataCorrupt(this.code);

  final String code;

  @override
  String toString() => 'LedgerDataCorrupt($code)';
}

Never _corrupt(String code) => throw LedgerDataCorrupt(code);

final RegExp _digits = RegExp(r'^[0-9]+$');
final RegExp _signedDigits = RegExp(r'^-?[0-9]+$');

int _strictInt(String text, String code) =>
    _digits.hasMatch(text) && text.length <= 9
    ? int.parse(text)
    : _corrupt(code);

// ---------------------------------------------------------------------------
// Primitives

String encodeCurrency(Currency currency) =>
    '${currency.code}:${currency.minorDigits}:${currency.registryVersion}';

Currency decodeCurrency(String text) {
  final parts = text.split(':');
  if (parts.length != 3) _corrupt('currency');
  return Currency.fromPersisted(
        parts[0],
        _strictInt(parts[1], 'currency'),
        registryVersion: _strictInt(parts[2], 'currency'),
      ) ??
      _corrupt('currency');
}

Money decodeMoney(int minor, String currency) =>
    Money(decodeCurrency(currency), minorUnits: minor);

Money? decodeOptionalMoney(int? minor, String? currency) {
  if (minor == null && currency == null) return null;
  if (minor == null || currency == null) _corrupt('money');
  return decodeMoney(minor, currency);
}

T decodeEnum<T extends Enum>(List<T> values, String name) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  _corrupt('enum');
}

T? decodeOptionalEnum<T extends Enum>(List<T> values, String? name) =>
    name == null ? null : decodeEnum(values, name);

CalendarDate decodeIsoDate(String text) =>
    CalendarDate.tryParseIso(text) ?? _corrupt('date');

DateTime decodeInstant(int micros) =>
    DateTime.fromMicrosecondsSinceEpoch(micros, isUtc: true);

int encodeInstant(DateTime instant) => instant.toUtc().microsecondsSinceEpoch;

BigInt decodeBigInt(String text, {bool signed = false}) {
  if (!(signed ? _signedDigits : _digits).hasMatch(text)) _corrupt('integer');
  return BigInt.parse(text);
}

/// A rational stored in lowest terms; anything else is corrupt.
Ratio decodeRatio(String numerator, String denominator, {bool signed = false}) {
  final n = decodeBigInt(numerator, signed: signed);
  final d = decodeBigInt(denominator);
  final ratio = Ratio.of(n, d);
  if (ratio is! MoneyOk<Ratio>) _corrupt('ratio');
  final value = ratio.value;
  if (value.numerator != n || value.denominator != d) _corrupt('ratio');
  return value;
}

// ---------------------------------------------------------------------------
// Effective dates

/// Column values of an [EffectiveDate].
typedef DateColumns = ({
  String effectiveDate,
  String timeZoneId,
  String dateSource,
  String timePrecision,
  int? localTimeSeconds,
  int? utcOffsetMinutes,
  int? instantUtcMicros,
  String? interpretationCalendar,
  String? interpretationOrder,
  String? interpretationText,
});

DateColumns encodeDate(EffectiveDate date) {
  final time = date.localTime;
  final interpretation = date.interpretation;
  return (
    effectiveDate: date.date.toIso(),
    timeZoneId: date.timeZoneId,
    dateSource: date.source.name,
    timePrecision: date.precision.name,
    localTimeSeconds: time == null
        ? null
        : time.hour * 3600 + time.minute * 60 + time.second,
    utcOffsetMinutes: date.utcOffsetMinutes,
    instantUtcMicros: date.instantUtc == null
        ? null
        : encodeInstant(date.instantUtc!),
    interpretationCalendar: interpretation?.calendar.name,
    interpretationOrder: interpretation?.order.name,
    interpretationText: interpretation?.originalText,
  );
}

EffectiveDate decodeDate(DateColumns c) {
  final date = decodeIsoDate(c.effectiveDate);
  final source = decodeEnum(DateEvidenceSource.values, c.dateSource);
  final precision = decodeEnum(TimePrecision.values, c.timePrecision);
  DateInterpretation? interpretation;
  if (c.interpretationCalendar != null ||
      c.interpretationOrder != null ||
      c.interpretationText != null) {
    if (c.interpretationCalendar == null ||
        c.interpretationOrder == null ||
        c.interpretationText == null) {
      _corrupt('interpretation');
    }
    interpretation = DateInterpretation(
      calendar: decodeEnum(DateCalendar.values, c.interpretationCalendar!),
      order: decodeEnum(DateFieldOrder.values, c.interpretationOrder!),
      originalText: c.interpretationText!,
    );
  }
  if (c.timeZoneId.isEmpty) _corrupt('timeZone');
  switch (precision) {
    case TimePrecision.dateOnly:
      if (c.localTimeSeconds != null ||
          c.utcOffsetMinutes != null ||
          c.instantUtcMicros != null) {
        _corrupt('dateOnly');
      }
      return EffectiveDate.dateOnly(
        date: date,
        timeZoneId: c.timeZoneId,
        source: source,
        interpretation: interpretation,
      );
    case TimePrecision.instant:
      final seconds = c.localTimeSeconds;
      final offset = c.utcOffsetMinutes;
      final instant = c.instantUtcMicros;
      if (seconds == null || offset == null || instant == null) {
        _corrupt('instant');
      }
      final time =
          LocalTime.tryCreate(
            seconds ~/ 3600,
            seconds % 3600 ~/ 60,
            seconds % 60,
          ) ??
          _corrupt('instant');
      final value =
          EffectiveDate.instant(
            date: date,
            time: time,
            utcOffsetMinutes: offset,
            timeZoneId: c.timeZoneId,
            source: source,
            interpretation: interpretation,
          ) ??
          _corrupt('instant');
      // The stored instant is redundant; it must agree with the evidence.
      if (encodeInstant(value.instantUtc!) != instant) _corrupt('instant');
      return value;
  }
}

/// Stable display order key: effective date, then known instants before
/// date-only items (instant order), then operation ID. It mirrors
/// `compareOperationsForDisplay` and is never chronology evidence.
String displayKey(EffectiveDate date, OperationId id) {
  final instant = date.instantUtc;
  // Offset keeps every supported instant (years 1-9999) positive.
  const offset = 1000000000000000000;
  final instantKey = instant == null
      ? '1|${'0' * 19}'
      : '0|${(encodeInstant(instant) + offset).toString().padLeft(19, '0')}';
  return '${date.date.toIso()}|$instantKey|${id.value}';
}

// ---------------------------------------------------------------------------
// Accounts

String accountTypeName(domain.AccountType type) => type.name;

domain.Account decodeAccount(AccountRow row) => domain.Account(
  id: AccountId(row.id),
  name: row.name,
  type: domain.AccountType.fromCode(row.type) ?? _corrupt('accountType'),
  currency: decodeCurrency(row.currency),
  archived: row.archived,
  investmentSubtype: row.investmentSubtype,
  tickerLabel: row.tickerLabel,
);

domain.Account decodeAccountRevision(AccountRevisionRow row) => domain.Account(
  id: AccountId(row.accountId),
  name: row.name,
  type: domain.AccountType.fromCode(row.type) ?? _corrupt('accountType'),
  currency: decodeCurrency(row.currency),
  archived: row.archived,
  investmentSubtype: row.investmentSubtype,
  tickerLabel: row.tickerLabel,
);

// ---------------------------------------------------------------------------
// Operation revisions

/// Child rows of one operation revision, grouped for decoding.
final class RevisionRows {
  RevisionRows(this.revision);

  final OperationRevisionRow revision;
  final List<MovementRow> movements = [];
  TransferDetailRow? transfer;
  ObservationRow? observation;
  final List<ObservationCoverageRow> coverage = [];
}

String revisionKey(String operationId, int revision) =>
    '$operationId@$revision';

List<OperationId> _coverageIds(
  List<ObservationCoverageRow> rows,
  String scope,
  String disposition,
) {
  final selected =
      rows
          .where((r) => r.scope == scope && r.disposition == disposition)
          .toList()
        ..sort((a, b) => a.position.compareTo(b.position));
  for (var i = 0; i < selected.length; i++) {
    if (selected[i].position != i) _corrupt('coveragePosition');
  }
  return [for (final r in selected) OperationId(r.coveredOperationId)];
}

TransferEndpoint _endpoint(String? accountId, String? label) {
  if ((accountId == null) == (label == null)) _corrupt('endpoint');
  return accountId != null
      ? TrackedEndpoint(AccountId(accountId))
      : UntrackedEndpoint(label!);
}

FxRate? _decodeRate(String? base, String? quote, String? num, String? den) {
  if (base == null && quote == null && num == null && den == null) return null;
  if (base == null || quote == null || num == null || den == null) {
    _corrupt('rate');
  }
  final rate = FxRate.of(
    decodeCurrency(base),
    decodeCurrency(quote),
    decodeRatio(num, den),
  );
  return rate is MoneyOk<FxRate> ? rate.value : _corrupt('rate');
}

RateEvidence decodeRateEvidence(FxEvidenceRow row) {
  final rate = _decodeRate(
    row.base,
    row.quote,
    row.rateNumerator,
    row.rateDenominator,
  )!;
  return RateEvidence(
    id: row.id,
    rate: rate,
    asOf: decodeIsoDate(row.asOf),
    origin: decodeEnum(RateOrigin.values, row.origin),
    source: row.source,
    recordedAtUtc: decodeInstant(row.recordedAtUtc),
  );
}

FxEvidenceCompanion encodeRateEvidence(
  RateEvidence evidence, {
  required int ledgerRevision,
  String? replacesId,
}) => FxEvidenceCompanion.insert(
  replacesId: Value(replacesId),
  id: evidence.id,
  base: encodeCurrency(evidence.rate.base),
  quote: encodeCurrency(evidence.rate.quote),
  rateNumerator: evidence.rate.quotePerBase.numerator.toString(),
  rateDenominator: evidence.rate.quotePerBase.denominator.toString(),
  asOf: evidence.asOf.toIso(),
  origin: evidence.origin.name,
  source: evidence.source,
  userSupplied: evidence.isUserSupplied,
  recordedAtUtc: encodeInstant(evidence.recordedAtUtc),
  ledgerRevision: ledgerRevision,
);

/// Whether two rate evidence records are the same persisted fact.
bool sameRateEvidence(RateEvidence a, RateEvidence b) =>
    a.id == b.id &&
    a.rate == b.rate &&
    a.rate.base.registryVersion == b.rate.base.registryVersion &&
    a.rate.quote.registryVersion == b.rate.quote.registryVersion &&
    a.asOf == b.asOf &&
    a.origin == b.origin &&
    a.source == b.source &&
    encodeInstant(a.recordedAtUtc) == encodeInstant(b.recordedAtUtc);

OperationRevision decodeRevision(
  RevisionRows rows,
  Map<String, RateEvidence> rates,
) {
  final r = rows.revision;
  final movements = [...rows.movements]
    ..sort((a, b) => a.position.compareTo(b.position));
  for (var i = 0; i < movements.length; i++) {
    if (movements[i].position != i) _corrupt('movementPosition');
  }
  TransferDetails? transfer;
  final t = rows.transfer;
  if (t != null) {
    SaleEvidence? sale;
    if (t.saleKind != null) {
      sale = SaleEvidence(
        kind: decodeEnum(SaleKind.values, t.saleKind!),
        recordedPreSaleBalance:
            decodeOptionalMoney(t.salePreMinor, t.salePreCurrency) ??
            _corrupt('sale'),
        removedValue:
            decodeOptionalMoney(t.saleRemovedMinor, t.saleRemovedCurrency) ??
            _corrupt('sale'),
        grossProceeds:
            decodeOptionalMoney(t.saleGrossMinor, t.saleGrossCurrency) ??
            _corrupt('sale'),
        netProceeds: decodeOptionalMoney(t.saleNetMinor, t.saleNetCurrency),
        feeConfirmed: t.saleFeeConfirmed ?? _corrupt('sale'),
      );
    }
    final suppliedId = t.suppliedRateId;
    transfer = TransferDetails(
      source: _endpoint(t.sourceAccountId, t.sourceUntrackedLabel),
      destination: _endpoint(
        t.destinationAccountId,
        t.destinationUntrackedLabel,
      ),
      sourceAmount: decodeMoney(t.sourceAmountMinor, t.sourceAmountCurrency),
      destinationAmount: decodeMoney(
        t.destinationAmountMinor,
        t.destinationAmountCurrency,
      ),
      impliedRate: _decodeRate(
        t.impliedRateBase,
        t.impliedRateQuote,
        t.impliedRateNumerator,
        t.impliedRateDenominator,
      ),
      suppliedRate: suppliedId == null
          ? null
          : (rates[suppliedId] ?? _corrupt('suppliedRate')),
      fee: decodeOptionalMoney(t.feeMinor, t.feeCurrency),
      feeAccountId: t.feeAccountId == null ? null : AccountId(t.feeAccountId!),
      sale: sale,
    );
    if (transfer.isComplete != t.isComplete) _corrupt('transferComplete');
  }
  ObservationDetails? observation;
  final o = rows.observation;
  if (o != null) {
    observation = ObservationDetails(
      accountId: AccountId(o.accountId),
      target: decodeMoney(o.targetMinor, o.targetCurrency),
      kind: decodeEnum(ObservationKind.values, o.kind),
      coverage: ObservationCoverage(
        included: _coverageIds(rows.coverage, 'observation', 'included'),
        excluded: _coverageIds(rows.coverage, 'observation', 'excluded'),
        priorObservation: o.priorObservationId == null
            ? null
            : OperationId(o.priorObservationId!),
      ),
    );
  } else if (rows.coverage.any((c) => c.scope == 'observation')) {
    _corrupt('coverageScope');
  }
  ObservationCoverage? openingCoverage;
  if (r.hasOpeningCoverage) {
    openingCoverage = ObservationCoverage(
      included: _coverageIds(rows.coverage, 'opening', 'included'),
      excluded: _coverageIds(rows.coverage, 'opening', 'excluded'),
      priorObservation: r.openingPriorObservationId == null
          ? null
          : OperationId(r.openingPriorObservationId!),
    );
  } else if (rows.coverage.any((c) => c.scope == 'opening')) {
    _corrupt('coverageScope');
  }
  final effectiveDate = decodeDate((
    effectiveDate: r.effectiveDate,
    timeZoneId: r.timeZoneId,
    dateSource: r.dateSource,
    timePrecision: r.timePrecision,
    localTimeSeconds: r.localTimeSeconds,
    utcOffsetMinutes: r.utcOffsetMinutes,
    instantUtcMicros: r.instantUtcMicros,
    interpretationCalendar: r.interpretationCalendar,
    interpretationOrder: r.interpretationOrder,
    interpretationText: r.interpretationText,
  ));
  final operationId = OperationId(r.operationId);
  if (displayKey(effectiveDate, operationId) != r.displayKey) {
    _corrupt('displayKey');
  }
  try {
    return OperationRevision(
      operationId: operationId,
      revision: r.revision,
      parentRevision: r.parentRevision,
      commandId: CommandId(r.commandId),
      type: decodeEnum(EntryType.values, r.type),
      state: decodeEnum(RecordState.values, r.state),
      effectiveDate: effectiveDate,
      movements: [
        for (final m in movements)
          Movement(
            accountId: AccountId(m.accountId),
            amount: decodeMoney(m.amountMinor, m.amountCurrency),
            role: decodeEnum(MovementRole.values, m.role),
          ),
      ],
      source: decodeEnum(EntrySource.values, r.entrySource),
      recordedAtUtc: decodeInstant(r.recordedAtUtc),
      categoryId: r.categoryId,
      note: r.note,
      reason: r.reason,
      linkedOperationId: r.linkedOperationId == null
          ? null
          : OperationId(r.linkedOperationId!),
      offsetsEntryType: decodeOptionalEnum(
        EntryType.values,
        r.offsetsEntryType,
      ),
      transfer: transfer,
      observation: observation,
      openingCoverage: openingCoverage,
      adjustmentBasis: decodeOptionalMoney(r.basisMinor, r.basisCurrency),
    );
  } on ArgumentError {
    _corrupt('revision');
  }
}

/// Insertable rows of one operation revision.
final class EncodedRevision {
  EncodedRevision({
    required this.revision,
    required this.movements,
    required this.coverage,
    this.transfer,
    this.observation,
  });

  final OperationRevisionsCompanion revision;
  final List<MovementsCompanion> movements;
  final TransferDetailsTableCompanion? transfer;
  final ObservationsCompanion? observation;
  final List<ObservationCoverageTableCompanion> coverage;
}

List<ObservationCoverageTableCompanion> _encodeCoverage(
  OperationRevision r,
  ObservationCoverage coverage,
  String scope,
  int? Function(OperationId id) pinnedRevision,
) => [
  for (final (disposition, ids) in [
    ('included', coverage.included),
    ('excluded', coverage.excluded),
  ])
    for (var i = 0; i < ids.length; i++)
      ObservationCoverageTableCompanion.insert(
        operationId: r.operationId.value,
        revision: r.revision,
        scope: scope,
        disposition: disposition,
        position: i,
        coveredOperationId: ids[i].value,
        pinnedRevision: Value(pinnedRevision(ids[i])),
      ),
];

EncodedRevision encodeRevision(
  OperationRevision r, {
  required int? Function(OperationId id) pinnedRevision,
}) {
  final d = encodeDate(r.effectiveDate);
  final openingCoverage = r.openingCoverage;
  final revision = OperationRevisionsCompanion.insert(
    operationId: r.operationId.value,
    revision: r.revision,
    parentRevision: Value(r.parentRevision),
    commandId: r.commandId.value,
    type: r.type.name,
    state: r.state.name,
    effectiveDate: d.effectiveDate,
    timeZoneId: d.timeZoneId,
    dateSource: d.dateSource,
    timePrecision: d.timePrecision,
    localTimeSeconds: Value(d.localTimeSeconds),
    utcOffsetMinutes: Value(d.utcOffsetMinutes),
    instantUtcMicros: Value(d.instantUtcMicros),
    interpretationCalendar: Value(d.interpretationCalendar),
    interpretationOrder: Value(d.interpretationOrder),
    interpretationText: Value(d.interpretationText),
    displayKey: displayKey(r.effectiveDate, r.operationId),
    entrySource: r.source.name,
    categoryId: Value(r.categoryId),
    note: Value(r.note),
    reason: Value(r.reason),
    recordedAtUtc: encodeInstant(r.recordedAtUtc),
    linkedOperationId: Value(r.linkedOperationId?.value),
    offsetsEntryType: Value(r.offsetsEntryType?.name),
    hasOpeningCoverage: openingCoverage != null,
    openingPriorObservationId: Value(openingCoverage?.priorObservation?.value),
    basisMinor: Value(r.adjustmentBasis?.minorUnits),
    basisCurrency: Value(
      r.adjustmentBasis == null
          ? null
          : encodeCurrency(r.adjustmentBasis!.currency),
    ),
  );
  final movements = [
    for (var i = 0; i < r.movements.length; i++)
      MovementsCompanion.insert(
        operationId: r.operationId.value,
        revision: r.revision,
        position: i,
        accountId: r.movements[i].accountId.value,
        amountMinor: r.movements[i].amount.minorUnits,
        amountCurrency: encodeCurrency(r.movements[i].amount.currency),
        role: r.movements[i].role.name,
      ),
  ];
  TransferDetailsTableCompanion? transfer;
  final t = r.transfer;
  if (t != null) {
    final (sourceAccount, sourceLabel) = switch (t.source) {
      TrackedEndpoint(:final accountId) => (accountId.value, null),
      UntrackedEndpoint(:final label) => (null, label),
    };
    final (destinationAccount, destinationLabel) = switch (t.destination) {
      TrackedEndpoint(:final accountId) => (accountId.value, null),
      UntrackedEndpoint(:final label) => (null, label),
    };
    final rate = t.impliedRate;
    final sale = t.sale;
    transfer = TransferDetailsTableCompanion.insert(
      operationId: r.operationId.value,
      revision: r.revision,
      sourceAccountId: Value(sourceAccount),
      sourceUntrackedLabel: Value(sourceLabel),
      destinationAccountId: Value(destinationAccount),
      destinationUntrackedLabel: Value(destinationLabel),
      isComplete: t.isComplete,
      sourceAmountMinor: t.sourceAmount.minorUnits,
      sourceAmountCurrency: encodeCurrency(t.sourceAmount.currency),
      destinationAmountMinor: t.destinationAmount.minorUnits,
      destinationAmountCurrency: encodeCurrency(t.destinationAmount.currency),
      impliedRateBase: Value(rate == null ? null : encodeCurrency(rate.base)),
      impliedRateQuote: Value(rate == null ? null : encodeCurrency(rate.quote)),
      impliedRateNumerator: Value(rate?.quotePerBase.numerator.toString()),
      impliedRateDenominator: Value(rate?.quotePerBase.denominator.toString()),
      suppliedRateId: Value(t.suppliedRate?.id),
      feeMinor: Value(t.fee?.minorUnits),
      feeCurrency: Value(
        t.fee == null ? null : encodeCurrency(t.fee!.currency),
      ),
      feeAccountId: Value(t.fee == null ? null : t.feeAccountId?.value),
      saleKind: Value(sale?.kind.name),
      salePreMinor: Value(sale?.recordedPreSaleBalance.minorUnits),
      salePreCurrency: Value(
        sale == null
            ? null
            : encodeCurrency(sale.recordedPreSaleBalance.currency),
      ),
      saleRemovedMinor: Value(sale?.removedValue.minorUnits),
      saleRemovedCurrency: Value(
        sale == null ? null : encodeCurrency(sale.removedValue.currency),
      ),
      saleGrossMinor: Value(sale?.grossProceeds.minorUnits),
      saleGrossCurrency: Value(
        sale == null ? null : encodeCurrency(sale.grossProceeds.currency),
      ),
      saleNetMinor: Value(sale?.netProceeds?.minorUnits),
      saleNetCurrency: Value(
        sale?.netProceeds == null
            ? null
            : encodeCurrency(sale!.netProceeds!.currency),
      ),
      saleFeeConfirmed: Value(sale?.feeConfirmed),
    );
  }
  ObservationsCompanion? observation;
  final o = r.observation;
  final coverage = <ObservationCoverageTableCompanion>[];
  if (o != null) {
    observation = ObservationsCompanion.insert(
      operationId: r.operationId.value,
      revision: r.revision,
      accountId: o.accountId.value,
      targetMinor: o.target.minorUnits,
      targetCurrency: encodeCurrency(o.target.currency),
      kind: o.kind.name,
      priorObservationId: Value(o.coverage.priorObservation?.value),
    );
    coverage.addAll(
      _encodeCoverage(r, o.coverage, 'observation', pinnedRevision),
    );
  }
  if (openingCoverage != null) {
    coverage.addAll(
      _encodeCoverage(r, openingCoverage, 'opening', pinnedRevision),
    );
  }
  return EncodedRevision(
    revision: revision,
    movements: movements,
    transfer: transfer,
    observation: observation,
    coverage: coverage,
  );
}

// ---------------------------------------------------------------------------
// Ownership evidence

domain.OwnershipEvidence decodeOwnership(OwnershipEvidenceRow row) =>
    domain.OwnershipEvidence(
      wholeValue: decodeMoney(row.wholeMinor, row.wholeCurrency),
      share: decodeRatio(row.shareNumerator, row.shareDenominator),
      ownedAmount: decodeMoney(row.ownedMinor, row.ownedCurrency),
      exactOwnedMinorUnits: decodeRatio(
        row.exactNumerator,
        row.exactDenominator,
      ),
      wasRounded: row.wasRounded,
    );

OwnershipEvidenceTableCompanion encodeOwnership(
  OperationRevision revision,
  AccountId accountId,
  domain.OwnershipEvidence evidence,
) => OwnershipEvidenceTableCompanion.insert(
  operationId: revision.operationId.value,
  revision: revision.revision,
  accountId: accountId.value,
  wholeMinor: evidence.wholeValue.minorUnits,
  wholeCurrency: encodeCurrency(evidence.wholeValue.currency),
  shareNumerator: evidence.share.numerator.toString(),
  shareDenominator: evidence.share.denominator.toString(),
  ownedMinor: evidence.ownedAmount.minorUnits,
  ownedCurrency: encodeCurrency(evidence.ownedAmount.currency),
  exactNumerator: evidence.exactOwnedMinorUnits.numerator.toString(),
  exactDenominator: evidence.exactOwnedMinorUnits.denominator.toString(),
  wasRounded: evidence.wasRounded,
);

// ---------------------------------------------------------------------------
// Selections

domain.SelectionRevision decodeSelection(SelectionRevisionRow row) {
  final currency = decodeCurrency(row.currency);
  domain.BalanceFingerprint? fingerprint;
  if (row.hasFingerprint) {
    final contributors = row.fingerprintContributors!;
    fingerprint = domain.BalanceFingerprint.of(
      AccountId(row.accountId),
      domain.KnownBalance(
        decodeMoney(row.fingerprintOwnedMinor!, row.fingerprintCurrency!),
        contributors.isEmpty ? const [] : contributors.split(','),
      ),
    );
  }
  final mode = decodeEnum(domain.SelectionMode.values, row.mode);
  return domain.SelectionRevision(
    id: row.id,
    accountId: AccountId(row.accountId),
    currency: currency,
    effectiveDate: decodeDate((
      effectiveDate: row.effectiveDate,
      timeZoneId: row.timeZoneId,
      dateSource: row.dateSource,
      timePrecision: row.timePrecision,
      localTimeSeconds: row.localTimeSeconds,
      utcOffsetMinutes: row.utcOffsetMinutes,
      instantUtcMicros: row.instantUtcMicros,
      interpretationCalendar: row.interpretationCalendar,
      interpretationOrder: row.interpretationOrder,
      interpretationText: row.interpretationText,
    )),
    mode: mode,
    specifiedAmount: row.specifiedMinor == null
        ? null
        : Money(currency, minorUnits: row.specifiedMinor!),
    rationale: row.rationale,
    priorRevisionId: row.priorRevisionId,
    fingerprint: fingerprint,
    recordedAtUtc: decodeInstant(row.recordedAtUtc),
  );
}

SelectionRevisionsCompanion encodeSelection(
  domain.SelectionRevision s, {
  required String commandId,
}) {
  final d = encodeDate(s.effectiveDate);
  final f = s.fingerprint;
  if (f != null && f.contributors.any((c) => c.contains(','))) {
    _corrupt('fingerprint');
  }
  return SelectionRevisionsCompanion.insert(
    id: s.id,
    accountId: s.accountId.value,
    currency: encodeCurrency(s.currency),
    effectiveDate: d.effectiveDate,
    timeZoneId: d.timeZoneId,
    dateSource: d.dateSource,
    timePrecision: d.timePrecision,
    localTimeSeconds: Value(d.localTimeSeconds),
    utcOffsetMinutes: Value(d.utcOffsetMinutes),
    instantUtcMicros: Value(d.instantUtcMicros),
    interpretationCalendar: Value(d.interpretationCalendar),
    interpretationOrder: Value(d.interpretationOrder),
    interpretationText: Value(d.interpretationText),
    mode: s.mode.name,
    specifiedMinor: Value(s.specifiedAmount?.minorUnits),
    rationale: Value(s.rationale),
    priorRevisionId: Value(s.priorRevisionId),
    hasFingerprint: f != null,
    fingerprintCurrency: Value(f == null ? null : encodeCurrency(f.currency)),
    fingerprintOwnedMinor: Value(f?.ownedMinorUnits),
    fingerprintContributors: Value(f?.contributors.join(',')),
    commandId: commandId,
    recordedAtUtc: encodeInstant(s.recordedAtUtc),
  );
}

// ---------------------------------------------------------------------------
// Aggregation

domain.AggregationGroup decodeGroup(
  String id,
  List<AggregationMemberRow> members,
) {
  final totals = members.where((m) => m.role == 'total').toList();
  if (totals.length != 1) _corrupt('groupTotal');
  final holdings = members.where((m) => m.role == 'holding').toList()
    ..sort((a, b) => a.position.compareTo(b.position));
  if (holdings.isEmpty || holdings.length + 1 != members.length) {
    _corrupt('groupMembers');
  }
  return domain.AggregationGroup(
    id: id,
    totalAccountId: AccountId(totals.single.accountId),
    holdingAccountIds: [for (final h in holdings) AccountId(h.accountId)],
  );
}

domain.AggregationRevision decodeAggregationRevision(
  AggregationRevisionRow row,
) {
  domain.SwitchReconciliation? reconciliation;
  final reconciled = decodeOptionalMoney(
    row.reconciledMinor,
    row.reconciledCurrency,
  );
  if (reconciled != null) {
    final adjustment = decodeOptionalMoney(
      row.adjustmentMinor,
      row.adjustmentCurrency,
    );
    reconciliation = domain.SwitchReconciliation(
      reconciledValue: reconciled,
      adjustment: adjustment == null
          ? null
          : domain.ExplainedAdjustment(
              accountId: AccountId(
                row.adjustmentAccountId ?? _corrupt('adjustment'),
              ),
              amount: adjustment,
              reason: row.adjustmentReason ?? _corrupt('adjustment'),
            ),
    );
  }
  return domain.AggregationRevision(
    id: row.id,
    groupId: row.groupId,
    effectiveDate: decodeIsoDate(row.effectiveDate),
    representation: decodeEnum(
      domain.Representation.values,
      row.representation,
    ),
    reason: row.reason,
    reconciliation: reconciliation,
    adjustmentOperationId: row.adjustmentOperationId == null
        ? null
        : OperationId(row.adjustmentOperationId!),
    supersedesRevisionId: row.supersedesId,
  );
}
