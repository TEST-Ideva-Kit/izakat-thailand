/// Estimate snapshots, the canonical inputs encoding, its digest and
/// revision causes (004 T009, FR-014 to FR-016; RES-03, DEB-04).
///
/// A snapshot is built from an anniversary review exactly as it would be
/// saved: every data-model field, the 002 `canonicalEncode` of the exact
/// 003 input plus the planning input issues (`inputs_encoding`), and its
/// SHA-256 (`inputs_digest`, D-10). The encoding is enough to re-run the
/// evaluation without the ledger. A snapshot is immutable; a later change
/// produces a revision notice with itemised causes and a new, linked
/// preview, never an edit. A snapshot whose policy ID this build does not
/// implement is not re-evaluated. Every amount is a provisional planning
/// estimate, never a certified obligation. Pure Dart.
library;

import 'dart:convert';

import '../../../core/crypto/sha256.dart';
import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import '../domain/benchmark.dart';
import '../domain/hawl_evaluator.dart';
import '../domain/policy_input.dart';
import '../domain/policy_result.dart';
import '../domain/policy_version.dart';
import 'anniversary_review.dart';
import 'planning_models.dart';
import 'policy_evaluator.dart';
import 'policy_input_assembler.dart';

// ---------------------------------------------------------------------------
// Canonical inputs encoding

const String _inputsTag = 'izakat.policyInputs';
const int _inputsFormat = 1;

int _byId<T>(String Function(T) id, T a, T b) => id(a).compareTo(id(b));

List<Object?> _accountsPart(PolicyInput input) => [
  for (final a
      in input.accounts.toList()
        ..sort((x, y) => _byId((PolicyAccount p) => p.id, x, y)))
    [a.id, a.type, a.currency, a.restrictedOrDisputed],
];

List<Object?> _movementsPart(PolicyInput input) => [
  for (final m
      in input.movements.toList()
        ..sort((x, y) => _byId((MovementFact f) => f.id, x, y)))
    [
      m.id,
      m.effective,
      m.kind,
      m.accountId,
      m.amount,
      m.fromAccountId,
      m.toAccountId,
      m.toAmount,
      m.target,
      m.category,
    ],
];

List<Object?> _selectionsPart(PolicyInput input) => [
  for (final s
      in input.selections.toList()
        ..sort((x, y) => _byId((PolicySelection p) => p.id, x, y)))
    [s.id, s.accountId, s.effective, s.mode, s.specifiedAmount, s.reason],
];

List<Object?> _benchmarksPart(PolicyInput input) => [
  for (final b
      in input.benchmarks.toList()..sort((x, y) => x.date.compareTo(y.date)))
    [
      b.date,
      b.price,
      b.unit.unitMassMg,
      b.unit.purity,
      b.source,
      b.userSupplied,
    ],
];

List<Object?> _fxPart(PolicyInput input) => [
  for (final r
      in input.fxRates.toList()
        ..sort((x, y) => _byId((RateEvidence e) => e.id, x, y)))
    [
      r.id,
      r.rate.base,
      r.rate.quote,
      r.rate.quotePerBase,
      r.asOf,
      r.origin,
      r.source,
      r.recordedAtUtc.microsecondsSinceEpoch,
    ],
];

List<Object?> _assertionsPart(PolicyInput input) => [
  for (final a
      in input.assertions.toList()
        ..sort((x, y) => _byId((StartAssertion s) => s.id, x, y)))
    [a.id, a.date, a.source, a.reason],
];

/// The canonical structure of an evaluation's inputs: the exact 003 input
/// (null when it could not be built), the planning input issues and the
/// accounts whose 002 balance was unknown at the as-of date. Lists are in
/// a fixed order, so input order never changes the encoding.
List<Object?> canonicalInputs(
  PolicyInput? input,
  List<PlanningInputIssue> issues,
  Set<AccountId> unknownBalanceAccounts,
) => [
  _inputsTag,
  _inputsFormat,
  input == null
      ? null
      : [
          input.asOf,
          input.reportingCurrency,
          _accountsPart(input),
          _movementsPart(input),
          _selectionsPart(input),
          _benchmarksPart(input),
          _fxPart(input),
          _assertionsPart(input),
        ],
  orderedIssues(issues),
  [for (final id in unknownBalanceAccounts) id.value]..sort(),
];

/// The decoded inputs of a stored encoding.
final class DecodedInputs {
  DecodedInputs(
    this.input,
    List<PlanningInputIssue> issues,
    Set<AccountId> unknownBalanceAccounts,
  ) : issues = List.unmodifiable(issues),
      unknownBalanceAccounts = Set.unmodifiable(unknownBalanceAccounts);

  final PolicyInput? input;
  final List<PlanningInputIssue> issues;
  final Set<AccountId> unknownBalanceAccounts;
}

/// Decodes an encoding made by [canonicalInputs]. Throws
/// [FormatException] for anything else.
DecodedInputs decodeInputs(String encoding) {
  final reader = _Reader(encoding);
  final top = _list(reader.read());
  if (!reader.done) throw const FormatException('trailing data');
  if (top.length != 5 || top[0] != _inputsTag || top[1] != _inputsFormat) {
    throw const FormatException('not a policy inputs encoding');
  }
  final part = top[2];
  PolicyInput? input;
  if (part != null) {
    final p = _list(part);
    final result = PolicyInput.validate(
      asOf: p[0]! as CalendarDate,
      reportingCurrency: p[1]! as Currency,
      accounts: [for (final a in _list(p[2])) _account(_list(a))],
      movements: [for (final m in _list(p[3])) _movement(_list(m))],
      selections: [for (final s in _list(p[4])) _selection(_list(s))],
      benchmarks: [for (final b in _list(p[5])) _benchmark(_list(b))],
      fxRates: [for (final r in _list(p[6])) _rate(_list(r))],
      assertions: [for (final a in _list(p[7])) _assertion(_list(a))],
    );
    input = switch (result) {
      PolicyInputOk(:final input) => input,
      PolicyInputRejected() => throw const FormatException('invalid input'),
    };
  }
  final issues = [for (final raw in _list(top[3])) _issue(raw)];
  return DecodedInputs(input, issues, {
    for (final id in _list(top[4])) AccountId(id! as String),
  });
}

/// Decodes a stored canonical list of enum names (for example a snapshot's
/// reason codes). Throws [FormatException] for anything else.
List<T> decodeEnumList<T extends Enum>(String encoding, List<T> values) {
  final reader = _Reader(encoding);
  final items = _list(reader.read());
  if (!reader.done) throw const FormatException('trailing data');
  return [for (final item in items) _enum(values, item)];
}

/// Decodes a stored canonical list of planning input issues. Throws
/// [FormatException] for anything else.
List<PlanningInputIssue> decodeIssueList(String encoding) {
  final reader = _Reader(encoding);
  final items = _list(reader.read());
  if (!reader.done) throw const FormatException('trailing data');
  return [for (final raw in items) _issue(raw)];
}

PlanningInputIssue _issue(Object? raw) {
  final fields = _list(raw);
  return PlanningInputIssue(_enum(PlanningInputIssueCode.values, fields[0]), [
    for (final s in _list(fields[1])) s! as String,
  ]);
}

final class _EnumName {
  const _EnumName(this.name);

  final String name;
}

final class _Tagged {
  const _Tagged(this.tag, this.items);

  final String tag;
  final List<Object?> items;
}

List<Object?> _list(Object? value) => switch (value) {
  _Tagged(:final items) => items,
  _ => throw const FormatException('expected a list'),
};

T _enum<T extends Enum>(List<T> values, Object? value) => switch (value) {
  _EnumName(:final name) => values.firstWhere(
    (v) => v.name == name,
    orElse: () => throw const FormatException('unknown enum value'),
  ),
  _ => throw const FormatException('expected an enum'),
};

PolicyAccount _account(List<Object?> f) => PolicyAccount(
  id: f[0]! as String,
  type: _enum(PolicyAccountType.values, f[1]),
  currency: f[2]! as Currency,
  restrictedOrDisputed: f[3]! as bool,
);

EffectiveDate _effective(Object? value) {
  final f = _list(value);
  final interpretation = f[6] == null
      ? null
      : () {
          final p = _list(f[6]);
          return DateInterpretation(
            calendar: _enum(DateCalendar.values, p[0]),
            order: _enum(DateFieldOrder.values, p[1]),
            originalText: p[2]! as String,
          );
        }();
  final date = f[0]! as CalendarDate;
  final zone = f[1]! as String;
  final source = _enum(DateEvidenceSource.values, f[2]);
  return switch (_enum(TimePrecision.values, f[3])) {
    TimePrecision.dateOnly => EffectiveDate.dateOnly(
      date: date,
      timeZoneId: zone,
      source: source,
      interpretation: interpretation,
    ),
    TimePrecision.instant =>
      EffectiveDate.instant(
            date: date,
            time: f[4]! as LocalTime,
            utcOffsetMinutes: f[5]! as int,
            timeZoneId: zone,
            source: source,
            interpretation: interpretation,
          ) ??
          (throw const FormatException('invalid instant')),
  };
}

MovementFact _movement(List<Object?> f) {
  final id = f[0]! as String;
  final effective = _effective(f[1]);
  final kind = _enum(MovementKind.values, f[2]);
  if (kind == MovementKind.transfer) {
    return MovementFact.transfer(
      id: id,
      effective: effective,
      fromAccountId: f[5]! as String,
      toAccountId: f[6]! as String,
      amount: f[4]! as Money,
      toAmount: f[7]! as Money,
    );
  }
  if (kind.isTarget) {
    return MovementFact.target(
      id: id,
      effective: effective,
      kind: kind,
      accountId: f[3]! as String,
      target: f[8]! as Money,
    );
  }
  return MovementFact.flow(
    id: id,
    effective: effective,
    kind: kind,
    accountId: f[3]! as String,
    amount: f[4]! as Money,
    category: f[9] as String?,
  );
}

PolicySelection _selection(List<Object?> f) => PolicySelection(
  id: f[0]! as String,
  accountId: f[1]! as String,
  effective: f[2]! as CalendarDate,
  mode: _enum(SelectionMode.values, f[3]),
  specifiedAmount: f[4] as Money?,
  reason: f[5] as String?,
);

BenchmarkPrice _benchmark(List<Object?> f) =>
    BenchmarkPrice.tryCreate(
      date: f[0]! as CalendarDate,
      price: f[1]! as Money,
      unit: BenchmarkUnit(unitMassMg: f[2]! as int, purity: f[3]! as Ratio),
      source: f[4]! as String,
      userSupplied: f[5]! as bool,
    ) ??
    (throw const FormatException('invalid benchmark'));

RateEvidence _rate(List<Object?> f) => RateEvidence(
  id: f[0]! as String,
  rate: switch (FxRate.of(
    f[1]! as Currency,
    f[2]! as Currency,
    f[3]! as Ratio,
  )) {
    MoneyOk(:final value) => value,
    MoneyFailure() => throw const FormatException('invalid rate'),
  },
  asOf: f[4]! as CalendarDate,
  origin: _enum(RateOrigin.values, f[5]),
  source: f[6]! as String,
  recordedAtUtc: DateTime.fromMicrosecondsSinceEpoch(f[7]! as int, isUtc: true),
);

StartAssertion _assertion(List<Object?> f) => StartAssertion(
  id: f[0]! as String,
  date: f[1]! as CalendarDate,
  source: f[2]! as String,
  reason: f[3]! as String,
);

/// Reads the length-prefixed 002 canonical encoding.
final class _Reader {
  _Reader(this.text);

  final String text;
  int _i = 0;

  bool get done => _i == text.length;

  String _next() {
    if (_i >= text.length) throw const FormatException('truncated');
    return text[_i++];
  }

  String _until(String end) {
    final at = text.indexOf(end, _i);
    if (at < 0) throw const FormatException('truncated');
    final value = text.substring(_i, at);
    _i = at + 1;
    return value;
  }

  String _string() {
    final length = int.parse(_until(':'));
    if (length < 0 || _i + length > text.length) {
      throw const FormatException('bad string length');
    }
    final value = text.substring(_i, _i + length);
    _i += length;
    return value;
  }

  Currency _currency(String code, String digits) {
    final minor = int.parse(digits);
    final bundled = CurrencyRegistry.bundled.lookup(code);
    if (bundled != null && bundled.minorDigits == minor) return bundled;
    return Currency.fromPersisted(code, minor, registryVersion: 0) ??
        (throw const FormatException('bad currency'));
  }

  Object? read() {
    final tag = _next();
    switch (tag) {
      case 'n':
        _until(';');
        return null;
      case 't':
        _until(';');
        return true;
      case 'f':
        _until(';');
        return false;
      case 'i':
        return int.parse(_until(';'));
      case 'b':
        return BigInt.parse(_until(';'));
      case 's':
        return _string();
      case 'e':
        if (_next() != 's') throw const FormatException('bad enum');
        return _EnumName(_string());
      case 'c':
        final parts = _until(';').split(':');
        return _currency(parts[0], parts[1]);
      case 'm':
        final parts = _until(';').split(':');
        return Money(
          _currency(parts[0], parts[1]),
          minorUnits: int.parse(parts[2]),
        );
      case 'r':
        final parts = _until(';').split('/');
        return Ratio.exact(BigInt.parse(parts[0]), BigInt.parse(parts[1]));
      case 'd':
        return CalendarDate.tryParseIso(_until(';')) ??
            (throw const FormatException('bad date'));
      case 'h':
        final parts = _until(';').split(':').map(int.parse).toList();
        return LocalTime.tryCreate(parts[0], parts[1], parts[2]) ??
            (throw const FormatException('bad time'));
      case 'p' || 'x' || 'l' || 'o':
        final count = int.parse(_until('['));
        final items = [for (var k = 0; k < count; k++) read()];
        if (_next() != ']') throw const FormatException('bad list');
        return _Tagged(tag, items);
      default:
        throw FormatException('unknown tag $tag');
    }
  }
}

// ---------------------------------------------------------------------------
// Snapshot values

enum SnapshotBaseKind { complete, subtotal, unknown }

/// The result fields of a snapshot, recomputable from its stored inputs.
final class SnapshotResult {
  SnapshotResult({
    required this.policyStatusCode,
    required this.displayStatus,
    required this.evidence,
    required List<ReviewReason> reasons,
    required List<PlanningInputIssue> inputIssues,
    required this.hawlStart,
    required this.hawlStartEvidence,
    required this.baseKind,
    required this.baseMinor,
    required this.knownSubtotalMinor,
    required this.thresholdMinor,
    required this.thresholdExact,
    required this.amountKind,
    required this.zakatMinor,
    required this.zakatExact,
    required this.wasRounded,
  }) : reasons = List.unmodifiable(reasons),
       inputIssues = List.unmodifiable(inputIssues);

  final ZakatStatus? policyStatusCode;
  final ZakatStatus displayStatus;
  final EvidenceQuality? evidence;
  final List<ReviewReason> reasons;
  final List<PlanningInputIssue> inputIssues;
  final PlanningDate? hawlStart;
  final EvidenceQuality? hawlStartEvidence;
  final SnapshotBaseKind baseKind;
  final int? baseMinor;
  final int? knownSubtotalMinor;
  final int? thresholdMinor;
  final Ratio? thresholdExact;
  final AmountKind amountKind;
  final int? zakatMinor;
  final Ratio? zakatExact;
  final bool wasRounded;

  String get canonical => canonicalEncode([
    policyStatusCode,
    displayStatus,
    evidence,
    reasons,
    inputIssues,
    hawlStart,
    hawlStartEvidence,
    baseKind,
    baseMinor,
    knownSubtotalMinor,
    thresholdMinor,
    thresholdExact,
    amountKind,
    zakatMinor,
    zakatExact,
    wasRounded,
  ]);

  @override
  bool operator ==(Object other) =>
      other is SnapshotResult && other.canonical == canonical;

  @override
  int get hashCode => canonical.hashCode;

  @override
  String toString() => 'SnapshotResult($canonical)';
}

/// Computes the result fields for the anniversary (as-of) date from a 003
/// result (null when no evaluation ran) and the planning issues.
SnapshotResult snapshotResultOf({
  required PolicyResult? result,
  required List<PlanningInputIssue> issues,
  required Set<AccountId> unknownBalances,
  required CalendarDate anniversary,
}) {
  final ordered = orderedIssues(issues);
  final display = displayStatusOf(result?.status, ordered);
  final assessment = result?.assessments
      .where((a) => a.anniversary.gregorian == anniversary)
      .firstOrNull;
  final amountKind = amountKindOf(
    hasAmount: assessment != null,
    policyStatus: assessment?.status,
    displayStatus: display,
  );
  final base = result == null
      ? const UnknownAmount()
      : baseAtAsOf(result, unknownBalances);
  final hawlStart = assessment?.hawlStart ?? result?.hawlStart;
  final hasAmount = amountKind != AmountKind.none;
  return SnapshotResult(
    policyStatusCode: result?.status,
    displayStatus: display,
    evidence: result?.evidence,
    reasons: result?.reasons ?? const [],
    inputIssues: ordered,
    hawlStart: hawlStart == null ? null : PlanningDate.of(hawlStart),
    hawlStartEvidence: hawlStart == null
        ? null
        : assessment?.evidence ?? result?.evidence,
    baseKind: switch (base) {
      KnownAmount() => SnapshotBaseKind.complete,
      SubtotalAmount() => SnapshotBaseKind.subtotal,
      UnknownAmount() => SnapshotBaseKind.unknown,
    },
    baseMinor: switch (base) {
      KnownAmount(:final amount) => amount.minorUnits,
      _ => null,
    },
    knownSubtotalMinor: switch (base) {
      SubtotalAmount(:final knownSubtotal) => knownSubtotal.minorUnits,
      _ => null,
    },
    thresholdMinor: result?.threshold?.ceiling.minorUnits,
    thresholdExact: result?.threshold?.exact,
    amountKind: amountKind,
    zakatMinor: hasAmount ? assessment!.estimate.amount.minorUnits : null,
    zakatExact: hasAmount ? assessment!.estimate.exact : null,
    wasRounded: hasAmount && assessment!.estimate.wasRounded,
  );
}

/// One account line of a snapshot (data model `assessment_contributions`).
final class SnapshotContribution {
  const SnapshotContribution({
    required this.accountId,
    required this.position,
    required this.accountNameAtSave,
    required this.accountType,
    required this.currency,
    required this.ownedMinor,
    required this.ownedKnown,
    required this.selectionMode,
    required this.specifiedMinor,
    required this.selectionFreshness,
    required this.contributionMinor,
    required this.contributionStatus,
    required this.fxEvidenceId,
    required this.fxRate,
    required this.wasRounded,
    required this.lastValuationDate,
    required this.anniversaryConfirmation,
  });

  final AccountId accountId;
  final int position;
  final String accountNameAtSave;
  final AccountType accountType;
  final Currency currency;

  /// Null when [ownedKnown] is false; never a zero for unknown.
  final int? ownedMinor;
  final bool ownedKnown;
  final SelectionMode? selectionMode;
  final int? specifiedMinor;
  final SelectionFreshness selectionFreshness;

  /// THB; null unless the contribution is known.
  final int? contributionMinor;
  final ContributionStatus contributionStatus;
  final String? fxEvidenceId;

  /// A copy of the rate used (quote per base).
  final Ratio? fxRate;
  final bool wasRounded;
  final CalendarDate? lastValuationDate;
  final AnniversaryConfirmation anniversaryConfirmation;
}

/// A benchmark record used at an evaluation point, copied into the
/// snapshot (data model `assessment_benchmarks_used`).
final class SnapshotBenchmark {
  const SnapshotBenchmark({
    required this.pointDate,
    required this.priceDate,
    required this.price,
    required this.unitMassMg,
    required this.purity,
    required this.source,
    required this.userSupplied,
  });

  final CalendarDate pointDate;

  /// Identifies the active record of that date at save time.
  final CalendarDate priceDate;
  final Money price;
  final int unitMassMg;
  final Ratio purity;
  final String source;
  final bool userSupplied;
}

/// A receipt during the hawl, itemised under RCP-01.
final class SnapshotReceipt {
  const SnapshotReceipt({
    required this.operationId,
    required this.effectiveDate,
    required this.amount,
  });

  final OperationId operationId;
  final CalendarDate effectiveDate;
  final Money amount;
}

/// One immutable estimate snapshot, exactly as it would be saved.
final class AssessmentSnapshot {
  AssessmentSnapshot({
    required this.id,
    required this.supersedesId,
    required this.asOfDate,
    required this.anniversary,
    required this.conventionId,
    required PolicyVersion policy,
    required this.ledgerRevision,
    required this.planningRevision,
    required this.currency,
    required this.inputsEncoding,
    required this.inputsDigest,
    required this.explanation,
    required this.result,
    required List<SnapshotContribution> contributions,
    required List<SnapshotBenchmark> benchmarksUsed,
    required List<SnapshotReceipt> receipts,
  }) : policyId = policy.id,
       policyStatus = policy.status,
       contributions = List.unmodifiable(contributions),
       benchmarksUsed = List.unmodifiable(benchmarksUsed),
       receipts = List.unmodifiable(receipts);

  final String id;

  /// The snapshot this one revises, if any.
  final String? supersedesId;
  final CalendarDate asOfDate;
  final PlanningDate anniversary;
  final String conventionId;
  final String policyId;
  final PolicyStatus policyStatus;
  final LedgerRevision ledgerRevision;
  final int planningRevision;
  final Currency currency;

  /// The 002 canonical encoding of the exact 003 input plus the planning
  /// input issues; stored as its UTF-8 bytes.
  final String inputsEncoding;

  /// 64 lowercase hex digits: SHA-256 of the UTF-8 [inputsEncoding].
  final String inputsDigest;

  /// Canonical encoding of the explanation codes; no free text.
  final String explanation;
  final SnapshotResult result;
  final List<SnapshotContribution> contributions;
  final List<SnapshotBenchmark> benchmarksUsed;
  final List<SnapshotReceipt> receipts;

  List<int> get inputsBytes => utf8.encode(inputsEncoding);

  String get formulaKey => formulaBaseTimesRateKey;

  List<String> get labelKeys => planningLabelKeys;

  /// Derived, never stored: false for an unapproved policy, and false for
  /// every policy in this increment.
  bool get isCertified => false;

  ZakatStatus? get policyStatusCode => result.policyStatusCode;
  ZakatStatus get displayStatus => result.displayStatus;
  EvidenceQuality? get evidence => result.evidence;
  List<ReviewReason> get reasons => result.reasons;
  List<PlanningInputIssue> get inputIssues => result.inputIssues;
  PlanningDate? get hawlStart => result.hawlStart;
  EvidenceQuality? get hawlStartEvidence => result.hawlStartEvidence;
  SnapshotBaseKind get baseKind => result.baseKind;
  int? get baseMinor => result.baseMinor;
  int? get knownSubtotalMinor => result.knownSubtotalMinor;
  int? get thresholdMinor => result.thresholdMinor;
  Ratio? get thresholdExact => result.thresholdExact;
  AmountKind get amountKind => result.amountKind;
  int? get zakatMinor => result.zakatMinor;
  Ratio? get zakatExact => result.zakatExact;
  bool get wasRounded => result.wasRounded;
}

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;

/// Builds the snapshot [review] would save. Nothing is written.
AssessmentSnapshot buildSnapshot(
  AnniversaryReview review, {
  required String id,
  String? supersedesId,
}) {
  final assembled = review.assembled;
  final input = switch (assembled) {
    AssembledPolicyInput(:final input) => input,
    PolicyInputUnavailable() => null,
  };
  final encoding = canonicalEncode(
    canonicalInputs(input, assembled.issues, assembled.unknownBalanceAccounts),
  );
  final policyResult = review.evaluation.result;
  final anniversary = review.asOf;
  final assessment = review.assessment;

  final receipts = <SnapshotReceipt>[];
  final used = <String>{};
  for (final r in assessment?.receipts ?? const <Receipt>[]) {
    final fact = input?.movements
        .where(
          (m) =>
              m.kind.isReceipt &&
              !used.contains(m.id) &&
              m.accountId == r.accountId &&
              m.date == r.date.gregorian &&
              m.amount == r.amount,
        )
        .firstOrNull;
    if (fact == null) continue;
    used.add(fact.id);
    final bare = fact.id.substring(3);
    final hash = bare.indexOf('#');
    receipts.add(
      SnapshotReceipt(
        operationId: OperationId(hash < 0 ? bare : bare.substring(0, hash)),
        effectiveDate: r.date.gregorian,
        amount: r.amount,
      ),
    );
  }

  return AssessmentSnapshot(
    id: id,
    supersedesId: supersedesId,
    asOfDate: anniversary,
    anniversary: review.anniversary,
    conventionId: review.anniversary.conventionId,
    policy: review.policy,
    ledgerRevision: review.ledgerRevision,
    planningRevision: review.evaluation.planningRevision,
    currency: _thb,
    inputsEncoding: encoding,
    inputsDigest: sha256Hex(utf8.encode(encoding)),
    explanation: canonicalEncode([
      'izakat.explanation',
      1,
      policyResult?.reasons ?? const <ReviewReason>[],
      orderedIssues(assembled.issues),
      [
        for (final p in policyResult?.timeline ?? const <TimelinePoint>[])
          [p.date.gregorian, p.transition, p.classification, p.reasons],
      ],
      formulaBaseTimesRateKey,
    ]),
    result: snapshotResultOf(
      result: policyResult,
      issues: assembled.issues,
      unknownBalances: assembled.unknownBalanceAccounts,
      anniversary: anniversary,
    ),
    contributions: [
      for (final (position, item) in review.items.indexed)
        SnapshotContribution(
          accountId: item.accountId,
          position: position,
          accountNameAtSave: item.accountName,
          accountType: item.accountType,
          currency: item.currency,
          ownedMinor: switch (item.owned) {
            KnownBalance(:final amount) => amount.minorUnits,
            UnknownBalance() => null,
          },
          ownedKnown: item.owned is KnownBalance,
          selectionMode: item.selectionMode,
          specifiedMinor: item.specified?.minorUnits,
          selectionFreshness: item.freshness,
          contributionMinor: item.contribution?.minorUnits,
          contributionStatus: item.contributionStatus,
          fxEvidenceId: item.rate?.id,
          fxRate: item.rate?.rate.quotePerBase,
          wasRounded: item.wasRounded,
          lastValuationDate: item.lastValuationDate,
          anniversaryConfirmation: item.confirmation,
        ),
    ],
    benchmarksUsed: [
      for (final p in policyResult?.timeline ?? const <TimelinePoint>[])
        if (p.threshold case final t?)
          SnapshotBenchmark(
            pointDate: p.date.gregorian,
            priceDate: t.price.date,
            price: t.price.price,
            unitMassMg: t.price.unit.unitMassMg,
            purity: t.price.unit.purity,
            source: t.price.source,
            userSupplied: t.price.userSupplied,
          ),
    ],
    receipts: receipts,
  );
}

// ---------------------------------------------------------------------------
// Re-evaluation

sealed class ReevaluationOutcome {
  const ReevaluationOutcome();
}

/// The stored encoding gives the stored result.
final class Reproduced extends ReevaluationOutcome {
  const Reproduced(this.result);

  final SnapshotResult result;
}

/// The stored encoding gives a different result.
final class Diverged extends ReevaluationOutcome {
  const Diverged(this.result);

  final SnapshotResult result;
}

/// The encoding does not match its stored digest.
final class DigestMismatch extends ReevaluationOutcome {
  const DigestMismatch();
}

/// The encoding cannot be decoded by this build.
final class Undecodable extends ReevaluationOutcome {
  const Undecodable();
}

/// The snapshot's policy ID is not implemented by this build
/// (`policyUnknownToBuild`): shown as saved, never re-evaluated.
final class NotReevaluableSnapshot extends ReevaluationOutcome {
  const NotReevaluableSnapshot();
}

ReevaluationOutcome reevaluateSnapshot(AssessmentSnapshot snapshot) =>
    reevaluateEncoding(
      policyId: snapshot.policyId,
      encoding: snapshot.inputsEncoding,
      digest: snapshot.inputsDigest,
      anniversary: snapshot.asOfDate,
      expected: snapshot.result,
    );

/// Re-runs the evaluation on a stored encoding without the ledger.
ReevaluationOutcome reevaluateEncoding({
  required String policyId,
  required String encoding,
  required String digest,
  required CalendarDate anniversary,
  required SnapshotResult expected,
}) {
  final policy = policyById(policyId);
  if (policy == null) return const NotReevaluableSnapshot();
  if (sha256Hex(utf8.encode(encoding)) != digest) {
    return const DigestMismatch();
  }
  final DecodedInputs decoded;
  try {
    decoded = decodeInputs(encoding);
  } on FormatException {
    return const Undecodable();
  }
  final input = decoded.input;
  PolicyResult? result;
  if (input != null) {
    result = switch (PolicyEvaluator(policy).evaluate(input)) {
      PolicyEvaluated(:final result) => result,
      PolicyEvaluationFailed() => null,
    };
  }
  final again = snapshotResultOf(
    result: result,
    issues: decoded.issues,
    unknownBalances: decoded.unknownBalanceAccounts,
    anniversary: anniversary,
  );
  return again == expected ? Reproduced(again) : Diverged(again);
}

// ---------------------------------------------------------------------------
// Revision notices

/// Why a re-evaluation of a saved anniversary differs, in display order.
enum RevisionCause {
  ledgerCorrection,
  selectionChange,
  benchmarkChange,
  fxChange,
  assertionChange,
  policyVersion,
}

sealed class RevisionNotice {
  const RevisionNotice();
}

final class NoRevision extends RevisionNotice {
  const NoRevision();
}

/// "A revised estimate is available": the causes and the preview that
/// saving the revision would store, linked to the original.
final class RevisedEstimate extends RevisionNotice {
  RevisedEstimate(List<RevisionCause> causes, this.preview)
    : causes = List.unmodifiable(causes);

  final List<RevisionCause> causes;
  final AssessmentSnapshot preview;
}

final class NotReevaluable extends RevisionNotice {
  const NotReevaluable(this.issue);

  final PlanningInputIssueCode issue;
}

/// Compares [saved] with a [fresh] review of the same anniversary on
/// current inputs. Never changes [saved].
RevisionNotice readRevisionNotice(
  AssessmentSnapshot saved,
  AnniversaryReview fresh, {
  required String previewId,
}) {
  if (policyById(saved.policyId) == null) {
    return const NotReevaluable(PlanningInputIssueCode.policyUnknownToBuild);
  }
  if (fresh.asOf != saved.asOfDate) {
    throw ArgumentError.value(fresh.asOf, 'fresh', 'another anniversary');
  }
  final preview = buildSnapshot(fresh, id: previewId, supersedesId: saved.id);
  final causes = <RevisionCause>{
    if (preview.policyId != saved.policyId) RevisionCause.policyVersion,
  };
  if (preview.inputsDigest != saved.inputsDigest) {
    final before = decodeInputs(saved.inputsEncoding);
    final after = decodeInputs(preview.inputsEncoding);
    final a = before.input;
    final b = after.input;
    String part(PolicyInput? input, List<Object?> Function(PolicyInput) of) =>
        input == null ? '' : canonicalEncode(of(input));
    bool differs(List<Object?> Function(PolicyInput) of) =>
        part(a, of) != part(b, of);
    final ledger =
        (a == null) != (b == null) ||
        differs(_accountsPart) ||
        differs(_movementsPart) ||
        canonicalEncode(before.issues) != canonicalEncode(after.issues) ||
        !_sameSet(before.unknownBalanceAccounts, after.unknownBalanceAccounts);
    if (ledger) causes.add(RevisionCause.ledgerCorrection);
    if (differs(_selectionsPart)) causes.add(RevisionCause.selectionChange);
    if (differs(_benchmarksPart)) causes.add(RevisionCause.benchmarkChange);
    if (differs(_fxPart)) causes.add(RevisionCause.fxChange);
    if (differs(_assertionsPart)) causes.add(RevisionCause.assertionChange);
  }
  if (causes.isEmpty && preview.result == saved.result) {
    return const NoRevision();
  }
  if (causes.isEmpty) causes.add(RevisionCause.ledgerCorrection);
  return RevisedEstimate(
    RevisionCause.values.where(causes.contains).toList(),
    preview,
  );
}

bool _sameSet(Set<AccountId> a, Set<AccountId> b) =>
    a.length == b.length && a.containsAll(b);
