/// Read-only planning queries (004 T012): decode the planning rows of one
/// transaction into the planning domain records.
///
/// Every decoder is exact. A row that cannot be decoded is reported as the
/// sanitized `LedgerDataCorrupt` (a code, never content), so the dataset
/// enters the recoverable unavailable state as for 002 rows. Snapshots are
/// decoded exactly as saved, including those whose policy ID this build
/// does not implement (shown as saved, never re-evaluated). No write.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/money/money.dart';
import '../../ledger/data/ledger_database.dart';
import '../../ledger/data/ledger_mapping.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import '../application/anniversary_review.dart';
import '../application/benchmark_records.dart';
import '../application/payments.dart';
import '../application/planning_commands.dart';
import '../application/planning_models.dart';
import '../application/policy_evaluator.dart';
import '../application/snapshots.dart';
import '../application/start_assertions.dart';
import '../domain/hijri_calendar.dart';
import '../domain/policy_result.dart';
import '../domain/policy_version.dart';

Never _corrupt(String code) => throw LedgerDataCorrupt(code);

/// The stored `state` text of a voided payment revision.
const String voidPaymentState = 'void';

String paymentStateName(PaymentState state) => switch (state) {
  PaymentState.confirmed => 'confirmed',
  PaymentState.voided => voidPaymentState,
};

PaymentState _paymentState(String name) => switch (name) {
  'confirmed' => PaymentState.confirmed,
  voidPaymentState => PaymentState.voided,
  _ => _corrupt('paymentState'),
};

/// The current planning revision.
Future<int> planningRevisionOf(LedgerDatabase db) async =>
    (await db.select(db.planningMeta).getSingle()).planningRevision;

PlanningReceipt _receipt(PlanningReceiptRow row) => PlanningReceipt(
  commandId: CommandId(row.commandId),
  kind: decodeEnum(PlanningCommandKind.values, row.kind),
  payloadDigest: row.payloadDigest,
  resultingPlanningRevision: row.resultingPlanningRevision,
  ledgerCommandId: row.ledgerCommandId == null
      ? null
      : CommandId(row.ledgerCommandId!),
);

/// The planning receipt of [id], if committed.
Future<PlanningReceipt?> planningReceiptOf(
  LedgerDatabase db,
  CommandId id,
) async {
  final row = await (db.select(
    db.planningCommandReceipts,
  )..where((r) => r.commandId.equals(id.value))).getSingleOrNull();
  return row == null ? null : _receipt(row);
}

/// The 002 command kind of every committed ledger receipt (for the history
/// read model), read in the caller's transaction.
Future<Map<CommandId, OperationKind>> commandKindsOf(LedgerDatabase db) async {
  final names = {for (final k in OperationKind.values) k.name: k};
  return {
    for (final row in await db.select(db.commandReceipts).get())
      CommandId(row.commandId): ?names[row.kind],
  };
}

PlanningDate _planningDate(String gregorian, String? hijri, String convention) {
  final date = PlanningDate.tryOf(decodeIsoDate(gregorian));
  if (date == null || date.conventionId != convention) _corrupt('convention');
  if (hijri != null && date.hijri.toIso() != hijri) _corrupt('hijri');
  return date;
}

HijriDate? _hijri(String? iso) =>
    iso == null ? null : (HijriDate.tryParseIso(iso) ?? _corrupt('hijri'));

Ratio? _optionalRatio(String? numerator, String? denominator) {
  if (numerator == null && denominator == null) return null;
  if (numerator == null || denominator == null) _corrupt('ratio');
  return decodeRatio(numerator, denominator);
}

StoredBenchmarkPrice _price(BenchmarkPriceRow r) => StoredBenchmarkPrice(
  record: BenchmarkPriceRecord(
    id: r.id,
    priceDate: decodeIsoDate(r.priceDate),
    price: decodeMoney(r.priceMinor, r.currency),
    unitCode: decodeEnum(BenchmarkUnitCode.values, r.unitCode),
    unitMassMg: r.unitMassMg,
    purity: decodeRatio(r.purityNumerator, r.purityDenominator),
    source: r.source,
    replacesId: r.replacesId,
  ),
  replacementReason: r.replacementReason,
  recordedAtUtc: decodeInstant(r.recordedAtUtc),
);

StartAssertionRecord _assertion(StartAssertionRow r) => StartAssertionRecord(
  id: r.id,
  priorId: r.priorId,
  state: decodeEnum(AssertionState.values, r.state),
  kind: decodeEnum(AssertionKind.values, r.kind),
  start: _planningDate(r.startDate, null, r.conventionId),
  end: r.endDate == null
      ? null
      : _planningDate(r.endDate!, null, r.conventionId),
  enteredCalendar: decodeEnum(EnteredCalendar.values, r.enteredCalendar),
  enteredHijriStart: _hijri(r.enteredHijri),
  enteredHijriEnd: _hijri(r.enteredHijriEnd),
  evidenceSource: decodeEnum(AssertionEvidenceSource.values, r.evidenceSource),
  reason: r.reason,
);

PaymentRecord _payment(ZakatPaymentRevisionRow r) => PaymentRecord(
  paymentId: r.paymentId,
  revision: r.revision,
  priorRevision: r.priorRevision,
  state: _paymentState(r.state),
  amount: decodeMoney(r.amountMinor, r.currency),
  effectiveDate: decodeDate((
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
  )),
  note: r.note,
  ledgerLink: decodeEnum(PaymentLedgerLink.values, r.ledgerLink),
  linkedOperationId: r.linkedOperationId == null
      ? null
      : OperationId(r.linkedOperationId!),
  reason: r.reason,
);

PaymentAllocation _allocation(PaymentAllocationRow r) => PaymentAllocation(
  id: r.id,
  paymentId: r.paymentId,
  snapshotId: r.snapshotId,
  amount: decodeMoney(r.amountMinor, r.currency),
  state: decodeEnum(AllocationState.values, r.state),
  priorId: r.priorId,
  reviewNote: decodeOptionalEnum(AllocationReviewNote.values, r.reviewNote),
);

T _format<T>(T Function() decode) {
  try {
    return decode();
  } on FormatException {
    _corrupt('snapshot');
  }
}

/// The policy a stored snapshot names: the implemented version, or an
/// unapproved placeholder carrying only its ID (`policyUnknownToBuild`).
PolicyVersion _policyOf(String id, String convention) =>
    policyById(id) ??
    PolicyVersion.unapproved(
      id: id,
      parameters: provisional2026_1.parameters,
      calendarConvention: convention,
    );

AssessmentSnapshot _snapshot(
  AssessmentSnapshotRow r,
  List<AssessmentContributionRow> contributions,
  List<AssessmentBenchmarkRow> benchmarks,
  List<AssessmentReceiptRow> receipts,
) {
  final convention = r.conventionId;
  return AssessmentSnapshot(
    id: r.id,
    supersedesId: r.supersedesId,
    asOfDate: decodeIsoDate(r.asOfDate),
    anniversary: _planningDate(
      r.anniversaryDate,
      r.anniversaryHijri,
      convention,
    ),
    conventionId: convention,
    policy: _policyOf(r.policyId, convention),
    ledgerRevision: LedgerRevision(r.ledgerRevision),
    planningRevision: r.planningRevision,
    currency: decodeCurrency(r.currency),
    inputsEncoding: _format(() => utf8.decode(r.inputsEncoding)),
    inputsDigest: r.inputsDigest,
    explanation: r.explanation,
    result: SnapshotResult(
      policyStatusCode: decodeOptionalEnum(
        ZakatStatus.values,
        r.policyStatusCode,
      ),
      displayStatus: decodeEnum(ZakatStatus.values, r.displayStatus),
      evidence: decodeOptionalEnum(EvidenceQuality.values, r.evidence),
      reasons: _format(() => decodeEnumList(r.reasons, ReviewReason.values)),
      inputIssues: _format(() => decodeIssueList(r.inputIssues)),
      hawlStart: r.hawlStartDate == null
          ? null
          : _planningDate(r.hawlStartDate!, r.hawlStartHijri, convention),
      hawlStartEvidence: decodeOptionalEnum(
        EvidenceQuality.values,
        r.hawlStartEvidence,
      ),
      baseKind: decodeEnum(SnapshotBaseKind.values, r.baseKind),
      baseMinor: r.baseMinor,
      knownSubtotalMinor: r.knownSubtotalMinor,
      thresholdMinor: r.thresholdMinor,
      thresholdExact: _optionalRatio(
        r.thresholdExactNumerator,
        r.thresholdExactDenominator,
      ),
      amountKind: decodeEnum(AmountKind.values, r.amountKind),
      zakatMinor: r.zakatMinor,
      zakatExact: _optionalRatio(
        r.zakatExactNumerator,
        r.zakatExactDenominator,
      ),
      wasRounded: r.wasRounded,
    ),
    contributions: [
      for (final c in contributions)
        SnapshotContribution(
          accountId: AccountId(c.accountId),
          position: c.position,
          accountNameAtSave: c.accountNameAtSave,
          accountType: decodeEnum(AccountType.values, c.accountType),
          currency: decodeCurrency(c.currency),
          ownedMinor: c.ownedMinor,
          ownedKnown: c.ownedStatus == 'known',
          selectionMode: decodeOptionalEnum(
            SelectionMode.values,
            c.selectionMode,
          ),
          specifiedMinor: c.specifiedMinor,
          selectionFreshness: decodeEnum(
            SelectionFreshness.values,
            c.selectionFreshness,
          ),
          contributionMinor: c.contributionMinor,
          contributionStatus: decodeEnum(
            ContributionStatus.values,
            c.contributionStatus,
          ),
          fxEvidenceId: c.fxEvidenceId,
          fxRate: _optionalRatio(c.fxRateNumerator, c.fxRateDenominator),
          wasRounded: c.wasRounded,
          lastValuationDate: c.lastValuationDate == null
              ? null
              : decodeIsoDate(c.lastValuationDate!),
          anniversaryConfirmation: decodeEnum(
            AnniversaryConfirmation.values,
            c.anniversaryConfirmation,
          ),
        ),
    ],
    benchmarksUsed: [
      for (final b in benchmarks)
        SnapshotBenchmark(
          pointDate: decodeIsoDate(b.pointDate),
          priceDate: decodeIsoDate(b.priceDate),
          price: decodeMoney(b.priceMinor, b.priceCurrency),
          unitMassMg: b.unitMassMg,
          purity: decodeRatio(b.purityNumerator, b.purityDenominator),
          source: b.source,
          userSupplied: b.userSupplied,
        ),
    ],
    receipts: [
      for (final x in receipts)
        SnapshotReceipt(
          operationId: OperationId(x.operationId),
          effectiveDate: decodeIsoDate(x.effectiveDate),
          amount: decodeMoney(x.amountMinor, x.currency),
        ),
    ],
  );
}

Map<String, List<T>> _bySnapshot<T>(List<T> rows, String Function(T) key) {
  final map = <String, List<T>>{};
  for (final row in rows) {
    map.putIfAbsent(key(row), () => []).add(row);
  }
  return map;
}

/// Every planning record at the current planning revision, read in the
/// caller's transaction. Lists are in a deterministic (ID) order.
Future<PlanningState> loadPlanningState(LedgerDatabase db) async {
  final revision = await planningRevisionOf(db);
  final prices = await (db.select(
    db.benchmarkPrices,
  )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  final retirements = await (db.select(
    db.benchmarkPriceRetirements,
  )..orderBy([(t) => OrderingTerm.asc(t.priceId)])).get();
  final assertions = await (db.select(
    db.startAssertions,
  )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  final contributions = _bySnapshot(
    await (db.select(
      db.assessmentContributions,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get(),
    (r) => r.snapshotId,
  );
  final benchmarks = _bySnapshot(
    await (db.select(
      db.assessmentBenchmarksUsed,
    )..orderBy([(t) => OrderingTerm.asc(t.pointDate)])).get(),
    (r) => r.snapshotId,
  );
  final receipts = _bySnapshot(
    await (db.select(
      db.assessmentReceipts,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get(),
    (r) => r.snapshotId,
  );
  final withdrawn = {
    for (final a in await db.select(db.snapshotAnnotations).get())
      if (a.kind == 'withdrawn') a.snapshotId: a.reason,
  };
  final snapshots = await (db.select(
    db.assessmentSnapshots,
  )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  final paymentRows =
      await (db.select(db.zakatPaymentRevisions)..orderBy([
            (t) => OrderingTerm.asc(t.paymentId),
            (t) => OrderingTerm.asc(t.revision),
          ]))
          .get();
  // The stored pointers must agree with the revision history.
  final heads = <String, int>{};
  for (final r in paymentRows) {
    heads[r.paymentId] = r.revision;
  }
  final pointers = await db.select(db.zakatPayments).get();
  if (pointers.length != heads.length ||
      pointers.any((p) => heads[p.id] != p.currentRevision)) {
    _corrupt('paymentPointer');
  }
  final allocations = await (db.select(
    db.paymentAllocations,
  )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  return PlanningState(
    revision: revision,
    prices: [for (final r in prices) _price(r)],
    retirements: [
      for (final r in retirements)
        BenchmarkRetirement(priceId: r.priceId, reason: r.reason),
    ],
    assertions: [for (final r in assertions) _assertion(r)],
    snapshots: [
      for (final r in snapshots)
        StoredSnapshot(
          snapshot: _snapshot(
            r,
            contributions[r.id] ?? const [],
            benchmarks[r.id] ?? const [],
            receipts[r.id] ?? const [],
          ),
          storedPolicyStatus: r.policyStatus,
          knownToBuild: policyById(r.policyId) != null,
          recordedAtUtc: decodeInstant(r.recordedAtUtc),
          withdrawnReason: withdrawn[r.id],
        ),
    ],
    payments: [for (final r in paymentRows) _payment(r)],
    allocations: [for (final r in allocations) _allocation(r)],
  );
}

/// Every referenced policy ID (for the 005 backup manifest).
Future<Set<String>> referencedPolicyIdsOf(LedgerDatabase db) async => {
  for (final r in await db.select(db.assessmentSnapshots).get()) r.policyId,
};
