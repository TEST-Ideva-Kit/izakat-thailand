/// Serialized, atomic planning writes with durable planning receipts (004
/// T012; data model "Command lifecycle").
///
/// The planning repository runs on the 002 DB owner: every access goes
/// through the ledger repository's serial queue and one encrypted Drift
/// transaction, so planning and ledger writes commit one at a time. A
/// planning submission is one transaction:
///
/// 1. look up the planning receipt first: an identical retry returns its
///    saved receipt (and, for the combined command, the 002 receipt) even
///    when a revision has since advanced; a reused ID with another payload
///    is a conflict;
/// 2. check the expected planning revision and, for `saveSnapshot`, the
///    expected ledger revision;
/// 3. load the planning state and the confirmed ledger and run the planner;
/// 4. combined payment-and-expense command only: run the 002 receipt-first
///    check, planner and writes for the expense in the same transaction
///    (`LedgerRepository.transact`, never a nested or separate commit);
/// 5. append the planning rows, the planning receipt (linked to the 002
///    receipt) and advance the planning revision by one.
///
/// Either everything commits or nothing does; triggers and deferred
/// foreign keys back this up. A success and the commit notification are
/// produced only after COMMIT. Saved snapshots are append-only: no later
/// ledger or planning write can change them. Results and exceptions carry
/// no amounts, dates, names or SQL. No Flutter import.
library;

import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/time/effective_date.dart';
import '../../ledger/application/ledger_history.dart';
import '../../ledger/data/ledger_database.dart';
import '../../ledger/data/ledger_mapping.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../application/planning_commands.dart';
import 'planning_queries.dart';

/// Named storage boundaries where tests inject failures or process death.
enum PlanningFaultPoint {
  /// After the receipt lookup, revision checks and planning; nothing
  /// written.
  beforeWrite,

  /// Combined command: after the 002 expense, its receipt and the ledger
  /// revision bump were written, before any planning row.
  betweenParts,

  /// After every planning row, before the planning receipt.
  beforeReceipt,

  /// After the planning receipt and revision bump, before COMMIT.
  afterReceiptBeforeCommit,

  /// After COMMIT, before the result is returned to the caller.
  afterCommitBeforeAck,
}

/// Test hook called at each [PlanningFaultPoint]. It may throw (a failure)
/// or never complete (a process about to be killed). Production passes
/// none.
typedef PlanningFaultInjector = FutureOr<void> Function(
  PlanningFaultPoint point,
  CommandId command,
);

/// The confirmed ledger, its command kinds and the planning state, read in
/// one transaction (one ledger revision and one planning revision).
final class PlanningRead {
  PlanningRead(
    this.ledger,
    this.planning,
    Map<CommandId, OperationKind> commandKinds,
  ) : commandKinds = Map.unmodifiable(commandKinds);

  final LedgerSnapshot ledger;
  final PlanningState planning;
  final Map<CommandId, OperationKind> commandKinds;

  LedgerRevision get ledgerRevision => ledger.revision;

  int get planningRevision => planning.revision;

  /// The read-only 002 history read model narrowed to [asOf].
  LedgerHistorySnapshot historyAt(CalendarDate asOf) =>
      LedgerHistorySnapshot.fromLedger(
        revision: ledger.revision,
        asOf: asOf,
        context: ledger.context,
        selections: ledger.selections,
        suppliedRates: ledger.suppliedRates,
        rateReplacements: ledger.rateReplacements,
        rateRetirements: ledger.rateRetirements,
        commandKinds: commandKinds,
      );
}

/// A planning write refused inside the transaction (rolled back).
final class _PlanningRejection implements Exception {
  const _PlanningRejection(this.result);

  final PlanningCommandResult result;
}

class PlanningRepository {
  PlanningRepository(this._ledger, {PlanningFaultInjector? faultInjector})
    : _faults = faultInjector;

  final LedgerRepository _ledger;
  final PlanningFaultInjector? _faults;
  final StreamController<int> _commits = StreamController<int>.broadcast(
    sync: true,
  );

  /// Each committed planning revision, emitted only after its commit.
  Stream<int> get commits => _commits.stream;

  /// The 002 ledger commits on the same DB owner.
  Stream<LedgerRevision> get ledgerCommits => _ledger.commits;

  bool get isOpen => _ledger.isOpen;

  /// Submits a planning-only [command]. See the library documentation.
  /// The combined command is accepted only through [submitWithExpense].
  Future<PlanningCommandResult> submit(
    PlanningCommand command, {
    required PlanningPlanner planner,
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) {
    if (command.payload is RecordPaymentWithExpensePayload) {
      return Future.value(
        PlanningValidationFailed(const [
          FieldError('expenseCommandId', FieldErrorCode.required),
        ]),
      );
    }
    return _run(
      command,
      null,
      null,
      planner: planner,
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
  }

  /// Submits the combined `recordPaymentWithExpense` [command] with the 002
  /// [expense] it names: both commit in one transaction or neither does. A
  /// retry with both IDs returns both receipts.
  Future<PlanningCommandResult> submitWithExpense(
    PlanningCommand command,
    LedgerCommand expense, {
    required PlanningPlanner planner,
    required LedgerPlanner ledgerPlanner,
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) {
    final payload = command.payload;
    if (payload is! RecordPaymentWithExpensePayload ||
        payload.expenseCommandId != expense.id ||
        expense.id == command.id) {
      return Future.value(
        PlanningValidationFailed(const [
          FieldError('expenseCommandId', FieldErrorCode.invalidLink),
        ]),
      );
    }
    return _run(
      command,
      expense,
      ledgerPlanner,
      planner: planner,
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
  }

  /// The ledger and planning state read in one transaction. Throws the
  /// sanitized ledger storage errors (`LedgerStoreClosed`,
  /// `LedgerStorageFailure`).
  Future<PlanningRead> read({
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) async {
    final (snapshot, (planning, kinds)) = await _ledger.readSnapshotWith(
      (db) async => (await loadPlanningState(db), await commandKindsOf(db)),
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
    return PlanningRead(snapshot, planning, kinds);
  }

  Future<int> currentRevision() => _ledger.exclusiveLocal(planningRevisionOf);

  /// Both revisions, read in one transaction.
  Future<(LedgerRevision, int)> currentRevisions() => _ledger.exclusiveLocal((
    db,
  ) async {
    final meta = await db.select(db.datasetMeta).getSingle();
    return (LedgerRevision(meta.ledgerRevision), await planningRevisionOf(db));
  });

  Future<PlanningReceipt?> receiptFor(CommandId id) =>
      _ledger.exclusiveLocal((db) => planningReceiptOf(db, id));

  /// Every referenced policy ID, read in one transaction.
  Future<Set<String>> referencedPolicyIds() =>
      _ledger.exclusiveLocal(referencedPolicyIdsOf);

  /// Stops announcing commits (the ledger repository owns the database).
  Future<void> close() => _commits.close();

  Future<void> _fault(PlanningFaultPoint point, CommandId id) async {
    final injector = _faults;
    if (injector != null) await injector(point, id);
  }

  Future<PlanningCommandResult> _run(
    PlanningCommand command,
    LedgerCommand? expense,
    LedgerPlanner? ledgerPlanner, {
    required PlanningPlanner planner,
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) async {
    PlanningCommandResult? early;
    PlanningReceipt? receipt;
    CommandReceipt? ledgerReceipt;
    try {
      await _ledger.transact(
        (tx) async {
          final db = tx.db;
          final current = await planningRevisionOf(db);
          final existing = await planningReceiptOf(db, command.id);
          if (existing != null) {
            final linked = existing.ledgerCommandId;
            if (existing.payloadDigest == command.payloadDigest &&
                linked == expense?.id) {
              early = PlanningAlreadyCommitted(
                existing,
                ledgerReceipt: linked == null
                    ? null
                    : await tx.receiptFor(linked),
              );
            } else {
              early = const PlanningConflict(ConflictReason.commandIdReused);
            }
            return;
          }
          final ledgerNow = await tx.currentRevision();
          final expectedLedger = command.expectedLedgerRevision;
          if (command.expectedPlanningRevision != current ||
              (expectedLedger != null && expectedLedger != ledgerNow)) {
            early = const PlanningConflict(ConflictReason.staleRevision);
            return;
          }
          final state = await loadPlanningState(db);
          final PlanningChanges changes;
          switch (planner(state, await tx.snapshot())) {
            case PlanningReject(:final result):
              early = result;
              return;
            case PlanningWrite(changes: final accepted):
              changes = accepted;
          }
          await _fault(PlanningFaultPoint.beforeWrite, command.id);
          if (expense != null) {
            ledgerReceipt = switch (await tx.submit(
              expense,
              planner: ledgerPlanner!,
            )) {
              Committed(:final receipt) => receipt,
              // Committed alone earlier: it cannot be this command's part.
              AlreadyCommitted() => throw const _PlanningRejection(
                PlanningConflict(ConflictReason.commandIdReused),
              ),
              Conflict(:final reason) => throw _PlanningRejection(
                PlanningConflict(reason),
              ),
              StorageUnavailable() => throw const _PlanningRejection(
                PlanningStorageUnavailable(),
              ),
              final CommandResult other => throw _PlanningRejection(
                PlanningLedgerRejected(other),
              ),
            };
            await _fault(PlanningFaultPoint.betweenParts, command.id);
          }
          await _write(db, command, changes, recordedAtUtc);
          await _fault(PlanningFaultPoint.beforeReceipt, command.id);
          final next = current + 1;
          final written = PlanningReceipt(
            commandId: command.id,
            kind: command.payload.kind,
            payloadDigest: command.payloadDigest,
            resultingPlanningRevision: next,
            ledgerCommandId: expense?.id,
          );
          await db
              .into(db.planningCommandReceipts)
              .insert(
                PlanningCommandReceiptsCompanion.insert(
                  commandId: command.id.value,
                  kind: written.kind.name,
                  payloadDigest: written.payloadDigest,
                  resultingPlanningRevision: next,
                  ledgerCommandId: Value(expense?.id.value),
                  recordedAtUtc: encodeInstant(recordedAtUtc),
                ),
              );
          final bumped = await db.customUpdate(
            'UPDATE planning_meta SET planning_revision = ? '
            'WHERE singleton = 1 AND planning_revision = ?',
            variables: [Variable.withInt(next), Variable.withInt(current)],
            updates: {db.planningMeta},
          );
          if (bumped != 1) throw const LedgerDataCorrupt('planningRevision');
          await _fault(PlanningFaultPoint.afterReceiptBeforeCommit, command.id);
          receipt = written;
        },
        today: today,
        recordedAtUtc: recordedAtUtc,
      );
    } on _PlanningRejection catch (rejection) {
      // Rolled back; nothing changed.
      return rejection.result;
    } on LedgerWriteRejected catch (rejection) {
      return PlanningLedgerRejected(rejection.result);
    } on Object {
      // The transaction rolled back (or never started): nothing changed.
      return const PlanningStorageUnavailable();
    }
    final result = early;
    if (result != null) return result;
    final committed = receipt!;
    if (!_commits.isClosed) _commits.add(committed.resultingPlanningRevision);
    await _fault(PlanningFaultPoint.afterCommitBeforeAck, command.id);
    return PlanningCommitted(committed, ledgerReceipt: ledgerReceipt);
  }

  Future<void> _write(
    LedgerDatabase db,
    PlanningCommand command,
    PlanningChanges changes,
    DateTime recordedAtUtc,
  ) async {
    final commandId = command.id.value;
    final recordedAt = encodeInstant(recordedAtUtc);

    for (final write in changes.prices) {
      final r = write.record;
      await db
          .into(db.benchmarkPrices)
          .insert(
            BenchmarkPricesCompanion.insert(
              id: r.id,
              priceDate: r.priceDate.toIso(),
              currency: encodeCurrency(r.price.currency),
              priceMinor: r.price.minorUnits,
              unitCode: r.unitCode.name,
              unitMassMg: r.unitMassMg,
              purityNumerator: '${r.purity.numerator}',
              purityDenominator: '${r.purity.denominator}',
              source: r.source,
              userSupplied: r.userSupplied,
              replacesId: Value(r.replacesId),
              replacementReason: Value(write.replacementReason),
              commandId: commandId,
              recordedAtUtc: recordedAt,
            ),
          );
    }
    for (final r in changes.retirements) {
      await db
          .into(db.benchmarkPriceRetirements)
          .insert(
            BenchmarkPriceRetirementsCompanion.insert(
              priceId: r.priceId,
              reason: r.reason,
              commandId: commandId,
              recordedAtUtc: recordedAt,
            ),
          );
    }
    for (final a in changes.assertions) {
      await db
          .into(db.startAssertions)
          .insert(
            StartAssertionsCompanion.insert(
              id: a.id,
              priorId: Value(a.priorId),
              state: a.state.name,
              kind: a.kind.name,
              startDate: a.startDate.toIso(),
              endDate: Value(a.endDate?.toIso()),
              enteredCalendar: a.enteredCalendar.name,
              enteredHijri: Value(a.enteredHijriStart?.toIso()),
              enteredHijriEnd: Value(a.enteredHijriEnd?.toIso()),
              conventionId: a.conventionId,
              evidenceSource: a.evidenceSource.name,
              reason: a.reason,
              commandId: commandId,
              recordedAtUtc: recordedAt,
            ),
          );
    }
    for (final write in changes.snapshots) {
      await _writeSnapshot(db, write, commandId, recordedAt);
    }
    for (final a in changes.annotations) {
      await db
          .into(db.snapshotAnnotations)
          .insert(
            SnapshotAnnotationsCompanion.insert(
              id: a.id,
              snapshotId: a.snapshotId,
              kind: 'withdrawn',
              reason: a.reason,
              commandId: commandId,
              recordedAtUtc: recordedAt,
            ),
          );
    }
    for (final p in changes.payments) {
      final date = encodeDate(p.effectiveDate);
      await db
          .into(db.zakatPaymentRevisions)
          .insert(
            ZakatPaymentRevisionsCompanion.insert(
              paymentId: p.paymentId,
              revision: p.revision,
              priorRevision: Value(p.priorRevision),
              state: paymentStateName(p.state),
              amountMinor: p.amount.minorUnits,
              currency: encodeCurrency(p.amount.currency),
              effectiveDate: date.effectiveDate,
              timeZoneId: date.timeZoneId,
              dateSource: date.dateSource,
              timePrecision: date.timePrecision,
              localTimeSeconds: Value(date.localTimeSeconds),
              utcOffsetMinutes: Value(date.utcOffsetMinutes),
              instantUtcMicros: Value(date.instantUtcMicros),
              interpretationCalendar: Value(date.interpretationCalendar),
              interpretationOrder: Value(date.interpretationOrder),
              interpretationText: Value(date.interpretationText),
              note: Value(p.note),
              ledgerLink: p.ledgerLink.name,
              linkedOperationId: Value(p.linkedOperationId?.value),
              reason: Value(p.reason),
              commandId: commandId,
              recordedAtUtc: recordedAt,
            ),
          );
      if (p.revision == 1) {
        await db
            .into(db.zakatPayments)
            .insert(
              ZakatPaymentsCompanion.insert(
                id: p.paymentId,
                currentRevision: 1,
              ),
            );
      } else {
        final moved = await db.customUpdate(
          'UPDATE zakat_payments SET current_revision = ? '
          'WHERE id = ? AND current_revision = ?',
          variables: [
            Variable.withInt(p.revision),
            Variable.withString(p.paymentId),
            Variable.withInt(p.revision - 1),
          ],
          updates: {db.zakatPayments},
        );
        if (moved != 1) throw const LedgerDataCorrupt('paymentPointer');
      }
    }
    for (final a in changes.allocations) {
      await db
          .into(db.paymentAllocations)
          .insert(
            PaymentAllocationsCompanion.insert(
              id: a.id,
              paymentId: a.paymentId,
              snapshotId: a.snapshotId,
              amountMinor: a.amount.minorUnits,
              currency: encodeCurrency(a.amount.currency),
              state: a.state.name,
              priorId: Value(a.priorId),
              reviewNote: Value(a.reviewNote?.name),
              commandId: commandId,
              recordedAtUtc: recordedAt,
            ),
          );
    }
  }

  Future<void> _writeSnapshot(
    LedgerDatabase db,
    SnapshotWrite write,
    String commandId,
    int recordedAt,
  ) async {
    final s = write.snapshot;
    final r = s.result;
    await db
        .into(db.assessmentSnapshots)
        .insert(
          AssessmentSnapshotsCompanion.insert(
            id: s.id,
            supersedesId: Value(s.supersedesId),
            asOfDate: s.asOfDate.toIso(),
            anniversaryDate: s.anniversary.gregorian.toIso(),
            anniversaryHijri: s.anniversary.hijri.toIso(),
            hawlStartDate: Value(r.hawlStart?.gregorian.toIso()),
            hawlStartHijri: Value(r.hawlStart?.hijri.toIso()),
            hawlStartEvidence: Value(r.hawlStartEvidence?.name),
            conventionId: s.conventionId,
            policyId: s.policyId,
            policyStatus: s.policyStatus.name,
            policyStatusCode: Value(r.policyStatusCode?.name),
            displayStatus: r.displayStatus.name,
            evidence: Value(r.evidence?.name),
            reasons: canonicalEncode(r.reasons),
            inputIssues: canonicalEncode(r.inputIssues),
            baseKind: r.baseKind.name,
            baseMinor: Value(r.baseMinor),
            knownSubtotalMinor: Value(r.knownSubtotalMinor),
            thresholdMinor: Value(r.thresholdMinor),
            thresholdExactNumerator: Value(
              r.thresholdExact?.numerator.toString(),
            ),
            thresholdExactDenominator: Value(
              r.thresholdExact?.denominator.toString(),
            ),
            amountKind: r.amountKind.name,
            zakatMinor: Value(r.zakatMinor),
            zakatExactNumerator: Value(r.zakatExact?.numerator.toString()),
            zakatExactDenominator: Value(r.zakatExact?.denominator.toString()),
            wasRounded: r.wasRounded,
            formulaKey: s.formulaKey,
            currency: encodeCurrency(s.currency),
            ledgerRevision: s.ledgerRevision.value,
            planningRevision: s.planningRevision,
            inputsEncoding: Uint8List.fromList(utf8.encode(s.inputsEncoding)),
            inputsDigest: s.inputsDigest,
            explanation: s.explanation,
            commandId: commandId,
            recordedAtUtc: recordedAt,
          ),
        );
    for (final c in s.contributions) {
      await db
          .into(db.assessmentContributions)
          .insert(
            AssessmentContributionsCompanion.insert(
              snapshotId: s.id,
              accountId: c.accountId.value,
              position: c.position,
              accountNameAtSave: c.accountNameAtSave,
              accountType: c.accountType.name,
              currency: encodeCurrency(c.currency),
              ownedMinor: Value(c.ownedMinor),
              ownedStatus: c.ownedKnown ? 'known' : 'unknown',
              selectionMode: Value(c.selectionMode?.name),
              specifiedMinor: Value(c.specifiedMinor),
              selectionFreshness: c.selectionFreshness.name,
              contributionMinor: Value(c.contributionMinor),
              contributionStatus: c.contributionStatus.name,
              fxEvidenceId: Value(c.fxEvidenceId),
              fxRateNumerator: Value(c.fxRate?.numerator.toString()),
              fxRateDenominator: Value(c.fxRate?.denominator.toString()),
              wasRounded: c.wasRounded,
              lastValuationDate: Value(c.lastValuationDate?.toIso()),
              anniversaryConfirmation: c.anniversaryConfirmation.name,
            ),
          );
    }
    for (final (i, b) in s.benchmarksUsed.indexed) {
      final record = write.benchmarkRecords[i];
      await db
          .into(db.assessmentBenchmarksUsed)
          .insert(
            AssessmentBenchmarksUsedCompanion.insert(
              snapshotId: s.id,
              pointDate: b.pointDate.toIso(),
              benchmarkPriceId: record.id,
              priceDate: b.priceDate.toIso(),
              priceMinor: b.price.minorUnits,
              priceCurrency: encodeCurrency(b.price.currency),
              unitCode: record.unitCode.name,
              unitMassMg: b.unitMassMg,
              purityNumerator: '${b.purity.numerator}',
              purityDenominator: '${b.purity.denominator}',
              source: b.source,
              userSupplied: b.userSupplied,
            ),
          );
    }
    for (final (i, x) in s.receipts.indexed) {
      await db
          .into(db.assessmentReceipts)
          .insert(
            AssessmentReceiptsCompanion.insert(
              snapshotId: s.id,
              position: i,
              operationId: x.operationId.value,
              effectiveDate: x.effectiveDate.toIso(),
              amountMinor: x.amount.minorUnits,
              currency: encodeCurrency(x.amount.currency),
            ),
          );
    }
  }
}
