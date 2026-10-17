/// Serialized, atomic ledger writes with durable command receipts.
///
/// One repository owns one open [LedgerDatabase]. Every database access runs
/// through a single serial queue, so submissions from several callers commit
/// one at a time, and [quiesce] can wait for the in-flight transaction to
/// settle before the database is closed.
///
/// A submission is one database transaction:
///
/// 1. look up the command receipt first: an identical retry returns its
///    saved receipt even when the ledger revision has since advanced, and a
///    reused ID with another payload is a conflict;
/// 2. check the expected ledger revision;
/// 3. load the confirmed ledger and run the caller's planner against it;
/// 4. append every revision with all its legs and fees (plus accounts,
///    selections, aggregation and evidence rows);
/// 5. invalidate dependent projections;
/// 6. persist the receipt and advance the ledger revision by one.
///
/// Either all of it commits or none of it does. A success result and the
/// commit notification are produced only after the commit. The schema backs
/// this up: deferred foreign keys reject a revision without its receipt, and
/// triggers tie every revision bump to exactly one receipt.
///
/// No Flutter import, so a plain Dart process can drive it (crash tests).
library;

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../domain/accounts.dart';
import '../domain/aggregation.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/selections.dart';
import '../domain/transfers.dart';
import 'ledger_database.dart';
import 'ledger_mapping.dart';

/// Named storage boundaries where tests inject failures or process death.
enum FaultPoint {
  /// After the receipt lookup, revision check and planning; nothing written.
  beforeWrite,

  /// After the first movement row of the command was written.
  betweenLegs,

  /// After every revision row, before the receipt.
  beforeReceipt,

  /// After the receipt and revision bump, before COMMIT.
  afterReceiptBeforeCommit,

  /// After COMMIT, before the result is returned to the caller.
  afterCommitBeforeAck,
}

/// Test hook called at each [FaultPoint]. It may throw (a failure) or never
/// complete (a process about to be killed). Production passes none.
typedef FaultInjector = FutureOr<void> Function(
  FaultPoint point,
  CommandId command,
);

/// What kind of storage failure made the open dataset unusable.
enum LedgerFailureKind {
  /// Persisted data could not be decoded or SQLite reported corruption.
  corrupt,

  /// The storage could not be read or written.
  io,

  /// Any other unexpected failure while reading the ledger.
  unknown,
}

/// A sanitized storage failure. Never carries SQL, content or platform text.
final class LedgerStorageFailure implements Exception {
  const LedgerStorageFailure(this.kind);

  final LedgerFailureKind kind;

  @override
  String toString() => 'LedgerStorageFailure(${kind.name})';
}

/// Classifies [error] as a fatal storage failure, or null when it is not one
/// (for example an injected test fault or a constraint rejection).
LedgerFailureKind? classifyStorageError(Object error) {
  var e = error;
  for (var i = 0; i < 4; i++) {
    if (e is DriftRemoteException) {
      e = e.remoteCause;
    } else if (e is DriftWrappedException && e.cause != null) {
      e = e.cause!;
    } else if (e is CouldNotRollBackException) {
      e = e.cause;
    } else {
      break;
    }
  }
  if (e is LedgerStorageFailure) return e.kind;
  if (e is LedgerDataCorrupt) return LedgerFailureKind.corrupt;
  if (e is SqliteException) {
    return switch (e.resultCode) {
      11 || 26 => LedgerFailureKind.corrupt, // CORRUPT, NOTADB
      3 || 8 || 10 || 13 || 14 => LedgerFailureKind.io, // PERM..CANTOPEN
      _ => null,
    };
  }
  return null;
}

/// A write refused inside the transaction (rolled back, not a failure).
final class _WriteRejection implements Exception {
  const _WriteRejection(this.result);

  final CommandResult result;
}

/// A ledger command inside [LedgerRepository.transact] was refused while
/// writing (for example conflicting FX evidence); the whole transaction,
/// including the caller's part, rolled back. Carries only the result.
final class LedgerWriteRejected implements Exception {
  const LedgerWriteRejected(this.result);

  final CommandResult result;

  @override
  String toString() => 'LedgerWriteRejected';
}

/// What one ledger command did inside a write transaction.
final class _Submission {
  CommandResult? result;
  LedgerRevision? committed;
  LedgerSnapshot? base;
  LedgerChanges? written;
  CommandId? commandId;
}

/// The ledger side of one write transaction opened by
/// [LedgerRepository.transact]. [submit] runs the same receipt-first check,
/// planner, writes, receipt and revision bump as [LedgerRepository.submit],
/// inside the caller's transaction instead of its own (no nested
/// transaction). Valid only while the transaction body runs.
final class LedgerTransaction {
  LedgerTransaction._(this._repository, this.today, this.recordedAtUtc);

  final LedgerRepository _repository;
  final CalendarDate today;
  final DateTime recordedAtUtc;
  final _Submission _submission = _Submission();
  bool _submitted = false;

  /// The open database. The caller writes only its own (non-ledger) tables
  /// through it; ledger rows are written only by [submit].
  LedgerDatabase get db => _repository._db;

  Future<LedgerRevision> currentRevision() async =>
      LedgerRevision((await _repository._meta()).ledgerRevision);

  /// The confirmed ledger at the current revision of this transaction.
  Future<LedgerSnapshot> snapshot() async => _repository._loadSnapshot(
    await currentRevision(),
    today: today,
    recordedAtUtc: recordedAtUtc,
  );

  Future<CommandReceipt?> receiptFor(CommandId id) => _repository._receipt(id);

  /// Submits one ledger command in this transaction (at most once). A
  /// returned rejection wrote nothing; a refusal while writing throws and
  /// rolls the whole transaction back.
  Future<CommandResult> submit(
    LedgerCommand command, {
    required LedgerPlanner planner,
  }) async {
    if (_submitted) throw StateError('one ledger command per transaction');
    _submitted = true;
    await _repository._submitIn(
      _submission,
      command,
      planner: planner,
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
    return _submission.result!;
  }
}

/// Raised once the repository is quiescing or closed.
final class LedgerStoreClosed implements Exception {
  const LedgerStoreClosed();

  @override
  String toString() => 'LedgerStoreClosed';
}

/// The confirmed ledger at one revision, as domain values.
final class LedgerSnapshot {
  LedgerSnapshot({
    required this.revision,
    required this.context,
    required Map<AccountId, List<SelectionRevision>> selections,
    required List<RateEvidence> suppliedRates,
    required Map<String, OwnershipEvidence> ownership,
    required Map<AccountId, int> accountRevisions,
    Set<String> categoryIds = const {},
    Map<String, String> rateReplacements = const {},
    Map<String, String> rateRetirements = const {},
    List<AggregationRevision>? aggregationHistory,
  }) : categoryIds = Set.unmodifiable(categoryIds),
       rateReplacements = Map.unmodifiable(rateReplacements),
       rateRetirements = Map.unmodifiable(rateRetirements),
       aggregationHistory = List.unmodifiable(
         aggregationHistory ?? context.aggregationRevisions,
       ),
       selections = Map.unmodifiable(selections),
       suppliedRates = List.unmodifiable(suppliedRates),
       ownership = Map.unmodifiable(ownership),
       accountRevisions = Map.unmodifiable(accountRevisions);

  final LedgerRevision revision;
  final LedgerContext context;

  /// Selection history per account.
  final Map<AccountId, List<SelectionRevision>> selections;

  /// User-supplied FX evidence: stored with transfers or standalone,
  /// replaced records included.
  final List<RateEvidence> suppliedRates;

  /// Replaced standalone evidence ID to the ID of its replacement.
  final Map<String, String> rateReplacements;

  /// Retired standalone evidence ID to the retirement reason.
  final Map<String, String> rateRetirements;

  /// Every representation choice, superseded ones included (the context
  /// holds only the effective ones), ordered by ID.
  final List<AggregationRevision> aggregationHistory;

  /// Ownership derivation evidence, keyed by operation revision token.
  final Map<String, OwnershipEvidence> ownership;

  /// Current account revision numbers.
  final Map<AccountId, int> accountRevisions;

  /// IDs of every local category label (active or archived). Revisions may
  /// reference only these (foreign key).
  final Set<String> categoryIds;

  /// Every dated rate usable for reporting: supplied evidence plus the exact
  /// rates implied by active cross-currency transfers on their own dates.
  late final List<RateEvidence> reportingRates = [
    for (final r in suppliedRates)
      if (!rateReplacements.containsKey(r.id) &&
          !rateRetirements.containsKey(r.id))
        r,
    for (final r in context.current)
      if (r.isActive && r.transfer?.impliedRate != null)
        impliedRateEvidence(
          r,
          id: 'implied_${r.revisionToken}',
          source: 'transfer',
        )!,
  ];

  late final List<SelectionRevision> allSelections = [
    for (final list in selections.values) ...list,
  ];
}

/// One stored account revision.
final class AccountRevisionRecord {
  const AccountRevisionRecord({
    required this.revision,
    required this.account,
    required this.recordedAtUtc,
    this.reason,
  });

  final int revision;
  final Account account;
  final String? reason;
  final DateTime recordedAtUtc;
}

/// A new or changed account definition. The repository assigns the next
/// account revision.
final class AccountChange {
  const AccountChange(this.account, {this.reason});

  final Account account;
  final String? reason;
}

/// Ownership derivation evidence recorded with an opening revision.
final class OwnershipRecord {
  const OwnershipRecord(this.revision, this.accountId, this.evidence);

  final OperationRevision revision;
  final AccountId accountId;
  final OwnershipEvidence evidence;
}

/// Standalone user-supplied FX evidence, optionally replacing an earlier
/// standalone record.
final class RateRecord {
  const RateRecord(this.evidence, {this.replaces});

  final RateEvidence evidence;
  final String? replaces;
}

/// Retirement of a standalone FX evidence record without replacement.
final class RateRetirement {
  const RateRetirement(this.evidenceId, this.reason);

  final String evidenceId;
  final String reason;
}

/// Everything one command writes; committed together or not at all.
final class LedgerChanges {
  LedgerChanges({
    List<OperationRevision> revisions = const [],
    List<AccountChange> accounts = const [],
    List<SelectionRevision> selections = const [],
    List<AggregationGroup> groups = const [],
    List<AggregationRevision> aggregationRevisions = const [],
    List<OwnershipRecord> ownership = const [],
    List<RateRecord> rates = const [],
    List<RateRetirement> retirements = const [],
  }) : revisions = List.unmodifiable(revisions),
       rates = List.unmodifiable(rates),
       retirements = List.unmodifiable(retirements),
       accounts = List.unmodifiable(accounts),
       selections = List.unmodifiable(selections),
       groups = List.unmodifiable(groups),
       aggregationRevisions = List.unmodifiable(aggregationRevisions),
       ownership = List.unmodifiable(ownership);

  final List<OperationRevision> revisions;
  final List<AccountChange> accounts;
  final List<SelectionRevision> selections;
  final List<AggregationGroup> groups;
  final List<AggregationRevision> aggregationRevisions;
  final List<OwnershipRecord> ownership;
  final List<RateRecord> rates;
  final List<RateRetirement> retirements;

  /// Operation IDs written, in order, for the receipt.
  List<OperationId> get operationIds {
    final ids = <OperationId>[];
    for (final r in revisions) {
      if (!ids.contains(r.operationId)) ids.add(r.operationId);
    }
    return ids;
  }
}

/// A planner's decision for one command.
sealed class WritePlan {
  const WritePlan();
}

final class WriteChanges extends WritePlan {
  const WriteChanges(this.changes);

  final LedgerChanges changes;
}

/// Nothing is written; [result] is returned to the caller.
final class WriteRejected extends WritePlan {
  const WriteRejected(this.result);

  final CommandResult result;
}

/// Validates one command against the confirmed ledger, inside the write
/// transaction. Must be pure: no I/O, no clock.
typedef LedgerPlanner = WritePlan Function(LedgerSnapshot snapshot);

/// Derived values computed from one input revision, for publication.
final class ProjectionRows {
  ProjectionRows({
    required this.asOf,
    required Map<AccountId, AccountBalance> balances,
    required List<ReviewIssue> issues,
  }) : balances = Map.unmodifiable(balances),
       issues = List.unmodifiable(issues);

  final CalendarDate asOf;
  final Map<AccountId, AccountBalance> balances;
  final List<ReviewIssue> issues;
}

class LedgerRepository {
  /// [onFatal] is told (synchronously, once) when a corruption or I/O
  /// failure makes the open dataset unusable; afterwards every call fails
  /// with [LedgerStorageFailure]. It must not wait for this repository.
  LedgerRepository(this._db, {FaultInjector? faultInjector, this._onFatal})
    : _faults = faultInjector;

  final LedgerDatabase _db;
  final FaultInjector? _faults;
  final void Function(LedgerFailureKind kind)? _onFatal;
  LedgerFailureKind? _failed;

  /// The decoded confirmed ledger at one revision. This repository is the
  /// only writer, so the cache is advanced from each committed change set
  /// and dropped whenever [exclusive] might have written ledger rows, on a
  /// fatal failure and on [quiesce]. Every read still checks the stored
  /// ledger revision first.
  LedgerSnapshot? _cache;
  final StreamController<LedgerRevision> _commits =
      StreamController<LedgerRevision>.broadcast(sync: true);
  Future<void> _tail = Future<void>.value();
  bool _closing = false;

  /// Each committed ledger revision, emitted only after its commit.
  Stream<LedgerRevision> get commits => _commits.stream;

  /// False once [quiesce] started or a fatal failure occurred.
  bool get isOpen => !_closing && _failed == null;

  /// The fatal failure seen, if any.
  LedgerFailureKind? get failure => _failed;

  /// Runs [body] after every earlier access finished. Refuses new work once
  /// quiescing or failed. Corruption and I/O errors become a sanitized
  /// [LedgerStorageFailure] and are reported once through `onFatal`.
  Future<T> _serial<T>(Future<T> Function() body) {
    final failed = _failed;
    if (failed != null) return Future<T>.error(LedgerStorageFailure(failed));
    if (_closing) return Future<T>.error(const LedgerStoreClosed());
    final run = _tail.then((_) => body()).catchError((Object e, StackTrace s) {
      final kind = classifyStorageError(e);
      if (kind == null) Error.throwWithStackTrace(e, s);
      _fail(kind);
      throw LedgerStorageFailure(kind);
    });
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  void _fail(LedgerFailureKind kind) {
    if (_failed != null) return;
    _failed = kind;
    _cache = null;
    _onFatal?.call(kind);
  }

  /// Runs [body] in one transaction on the serial queue. [body] may write
  /// anything, so the decoded-snapshot cache is dropped.
  Future<T> exclusive<T>(Future<T> Function(LedgerDatabase db) body) =>
      _serial(() {
        _cache = null;
        return _db.transaction(() => body(_db));
      });

  /// Like [exclusive] for work that never writes ledger tables (drafts,
  /// settings, projection cache, history reads), so the decoded-snapshot
  /// cache stays valid.
  Future<T> exclusiveLocal<T>(Future<T> Function(LedgerDatabase db) body) =>
      _serial(() => _db.transaction(() => body(_db)));

  /// Stops accepting work and waits until the in-flight transaction has
  /// committed or rolled back. The owner closes the database afterwards.
  Future<void> quiesce() async {
    _closing = true;
    await _tail;
    _cache = null;
    await _commits.close();
  }

  /// Submits [command]. See the library documentation for the steps.
  /// [clearDraftUpdatedAtUtc], when given, restricts that deletion to the
  /// draft version that was loaded for submission.
  /// [clearDraftId] names an encrypted draft deleted in the same
  /// transaction when the command commits (or was already committed), so
  /// a failed submission always keeps its draft.
  Future<CommandResult> submit(
    LedgerCommand command, {
    required LedgerPlanner planner,
    required CalendarDate today,
    required DateTime recordedAtUtc,
    String? clearDraftId,
    DateTime? clearDraftUpdatedAtUtc,
  }) async {
    final submission = _Submission();
    try {
      await _serial(() async {
        await _db.transaction(
          () => _submitIn(
            submission,
            command,
            planner: planner,
            today: today,
            recordedAtUtc: recordedAtUtc,
            clearDraftId: clearDraftId,
            clearDraftUpdatedAtUtc: clearDraftUpdatedAtUtc,
          ),
        );
        // Still on the serial queue, right after COMMIT: no queued access
        // (for example an exclusive() write) can run between the commit and
        // the cache advancing, so the cache never hides a later write.
        _advanceAfterCommit(submission);
      });
    } on _WriteRejection catch (rejection) {
      // Rolled back; nothing changed.
      return rejection.result;
    } on Object {
      // The transaction rolled back (or never started): nothing changed.
      return const StorageUnavailable();
    }
    await _acknowledge(submission);
    return submission.result!;
  }

  /// Runs [body] in one write transaction on the serial queue (004 combined
  /// payment-and-expense command). [body] may submit one ledger command
  /// through [LedgerTransaction.submit] and write its own non-ledger
  /// tables; it must never write ledger tables directly. Throwing from
  /// [body] rolls everything back; a refusal while writing the ledger
  /// command surfaces as [LedgerWriteRejected]. A committed ledger command
  /// advances the cache and is announced only after COMMIT; the caller owns
  /// the acknowledgement point of the whole transaction.
  Future<T> transact<T>(
    Future<T> Function(LedgerTransaction tx) body, {
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) async {
    final tx = LedgerTransaction._(this, today, recordedAtUtc);
    final T value;
    try {
      value = await _serial(() async {
        final result = await _db.transaction(() => body(tx));
        _advanceAfterCommit(tx._submission);
        return result;
      });
    } on _WriteRejection catch (rejection) {
      throw LedgerWriteRejected(rejection.result);
    }
    await _acknowledge(tx._submission, ackFault: false);
    return value;
  }

  /// The in-transaction steps of one command (library documentation),
  /// shared by [submit] and [LedgerTransaction.submit].
  Future<void> _submitIn(
    _Submission out,
    LedgerCommand command, {
    required LedgerPlanner planner,
    required CalendarDate today,
    required DateTime recordedAtUtc,
    String? clearDraftId,
    DateTime? clearDraftUpdatedAtUtc,
  }) async {
    out.commandId = command.id;
    final current = LedgerRevision((await _meta()).ledgerRevision);
    final existing = await _receipt(command.id);
    switch (preflight(
      command,
      existingReceipt: existing,
      currentRevision: current,
    )) {
      case RespondWith(result: final early):
        if (early is AlreadyCommitted && clearDraftId != null) {
          await _deleteDraft(clearDraftId, clearDraftUpdatedAtUtc);
        }
        out.result = early;
        return;
      case ProceedWithCommand():
        break;
    }
    final snapshot = await _loadSnapshot(
      current,
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
    final plan = planner(snapshot);
    final WriteChanges accepted;
    switch (plan) {
      case WriteRejected(result: final rejected):
        out.result = rejected;
        return;
      case final WriteChanges changes:
        accepted = changes;
    }
    final changes = accepted.changes;
    final next = current.next();
    out.base = snapshot;
    out.written = changes;
    await _fault(FaultPoint.beforeWrite, command.id);
    await _writeChanges(command, changes, snapshot, next);
    await _invalidate(changes, snapshot);
    if (clearDraftId != null) {
      await _deleteDraft(clearDraftId, clearDraftUpdatedAtUtc);
    }
    await _fault(FaultPoint.beforeReceipt, command.id);
    final receipt = CommandReceipt(
      commandId: command.id,
      payloadDigest: command.payloadDigest,
      operationIds: changes.operationIds,
      resultingRevision: next,
    );
    await _writeReceipt(command, receipt, recordedAtUtc);
    final bumped = await _db.customUpdate(
      'UPDATE dataset_meta SET ledger_revision = ? '
      'WHERE singleton = 1 AND ledger_revision = ?',
      variables: [
        Variable.withInt(next.value),
        Variable.withInt(current.value),
      ],
      updates: {_db.datasetMeta},
    );
    if (bumped != 1) throw const LedgerDataCorrupt('revision');
    await _fault(FaultPoint.afterReceiptBeforeCommit, command.id);
    out.result = Committed(receipt);
    out.committed = next;
  }

  /// Advances the decoded-snapshot cache after a COMMIT that included
  /// [submission]. Runs on the serial queue.
  void _advanceAfterCommit(_Submission submission) {
    final next = submission.committed;
    if (next != null) {
      _cache = _failed == null
          ? _advance(submission.base!, submission.written!, next)
          : null;
    }
  }

  /// Announces a committed revision, then passes the acknowledgement point.
  Future<void> _acknowledge(
    _Submission submission, {
    bool ackFault = true,
  }) async {
    final revision = submission.committed;
    if (revision != null) {
      if (!_commits.isClosed) _commits.add(revision);
      if (ackFault) {
        await _fault(FaultPoint.afterCommitBeforeAck, submission.commandId!);
      }
    }
  }

  /// A consistent read of the confirmed ledger.
  Future<LedgerSnapshot> readSnapshot({
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) => exclusiveLocal((_) async {
    final current = LedgerRevision((await _meta()).ledgerRevision);
    return _loadSnapshot(current, today: today, recordedAtUtc: recordedAtUtc);
  });

  /// [readSnapshot] plus [extra] rows read in the same transaction, so both
  /// belong to one ledger revision. Read-only.
  Future<(LedgerSnapshot, T)> readSnapshotWith<T>(
    Future<T> Function(LedgerDatabase db) extra, {
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) => exclusiveLocal((db) async {
    final current = LedgerRevision((await _meta()).ledgerRevision);
    final snapshot = await _loadSnapshot(
      current,
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
    return (snapshot, await extra(db));
  });

  Future<LedgerRevision> currentRevision() => exclusiveLocal(
    (_) async => LedgerRevision((await _meta()).ledgerRevision),
  );

  /// Every revision of account [id], oldest first (empty when unknown).
  Future<List<AccountRevisionRecord>> accountHistory(AccountId id) =>
      exclusiveLocal((db) async {
        final rows =
            await (db.select(db.accountRevisions)
                  ..where((r) => r.accountId.equals(id.value))
                  ..orderBy([(r) => OrderingTerm.asc(r.revision)]))
                .get();
        return [
          for (final r in rows)
            AccountRevisionRecord(
              revision: r.revision,
              account: decodeAccountRevision(r),
              reason: r.reason,
              recordedAtUtc: decodeInstant(r.recordedAtUtc),
            ),
        ];
      });

  Future<CommandReceipt?> receiptFor(CommandId id) =>
      exclusiveLocal((_) => _receipt(id));

  /// Publishes [rows] only if [input] is still the current ledger revision;
  /// otherwise returns false and writes nothing (the caller rebuilds). Only
  /// the rows of `rows.asOf` are replaced, so overviews of different dates
  /// never overwrite each other.
  Future<bool> publishProjection(ProjectionRows rows, LedgerRevision input) =>
      exclusiveLocal((db) async {
        if ((await _meta()).ledgerRevision != input.value) return false;
        final asOf = rows.asOf.toIso();
        await (db.delete(
          db.balanceProjection,
        )..where((p) => p.asOf.equals(asOf))).go();
        await (db.delete(
          db.reviewItems,
        )..where((r) => r.asOf.equals(asOf))).go();
        for (final entry in rows.balances.entries) {
          final balance = entry.value;
          await db
              .into(db.balanceProjection)
              .insert(
                BalanceProjectionCompanion.insert(
                  accountId: entry.key.value,
                  asOf: rows.asOf.toIso(),
                  inputRevision: input.value,
                  stale: false,
                  known: balance is KnownBalance,
                  balanceMinor: Value(
                    balance is KnownBalance ? balance.amount.minorUnits : null,
                  ),
                  balanceCurrency: Value(
                    balance is KnownBalance
                        ? encodeCurrency(balance.amount.currency)
                        : null,
                  ),
                  unknownReason: Value(
                    balance is UnknownBalance ? balance.reason.name : null,
                  ),
                ),
              );
        }
        for (var i = 0; i < rows.issues.length; i++) {
          await db
              .into(db.reviewItems)
              .insert(
                ReviewItemsCompanion.insert(
                  asOf: rows.asOf.toIso(),
                  code: rows.issues[i].code.name,
                  subjects: rows.issues[i].subjects.join(','),
                  inputRevision: input.value,
                  stale: false,
                ),
              );
        }
        return true;
      });

  Future<void> _fault(FaultPoint point, CommandId id) async {
    final injector = _faults;
    if (injector != null) await injector(point, id);
  }

  Future<DatasetMetaRow> _meta() => _db.select(_db.datasetMeta).getSingle();

  /// Deletes the draft, but only the version that was submitted: when
  /// [updatedAtUtc] is given and the stored draft was saved again since, the
  /// newer draft is kept.
  Future<void> _deleteDraft(String id, DateTime? updatedAtUtc) =>
      (_db.delete(_db.drafts)..where(
            (d) => updatedAtUtc == null
                ? d.id.equals(id)
                : d.id.equals(id) &
                      d.updatedAtUtc.equals(encodeInstant(updatedAtUtc)),
          ))
          .go();

  Future<CommandReceipt?> _receipt(CommandId id) async {
    final row = await (_db.select(
      _db.commandReceipts,
    )..where((r) => r.commandId.equals(id.value))).getSingleOrNull();
    if (row == null) return null;
    final operations =
        await (_db.select(_db.receiptOperations)
              ..where((r) => r.commandId.equals(id.value))
              ..orderBy([(r) => OrderingTerm.asc(r.position)]))
            .get();
    return CommandReceipt(
      commandId: CommandId(row.commandId),
      payloadDigest: row.payloadDigest,
      operationIds: [for (final o in operations) OperationId(o.operationId)],
      resultingRevision: LedgerRevision(row.resultingRevision),
    );
  }

  Future<LedgerSnapshot> _loadSnapshot(
    LedgerRevision revision, {
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) async {
    final cached = _cache;
    if (cached != null && cached.revision == revision) {
      return _restamp(cached, today: today, recordedAtUtc: recordedAtUtc);
    }
    final loaded = await _loadFromRows(
      revision,
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
    _cache = loaded;
    return loaded;
  }

  /// [snapshot] with another current date and audit time.
  static LedgerSnapshot _restamp(
    LedgerSnapshot snapshot, {
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) {
    final c = snapshot.context;
    return LedgerSnapshot(
      revision: snapshot.revision,
      context: LedgerContext(
        accounts: c.accounts.values,
        revisions: c.revisions,
        today: today,
        recordedAtUtc: recordedAtUtc,
        groups: c.groups,
        aggregationRevisions: c.aggregationRevisions,
      ),
      selections: snapshot.selections,
      suppliedRates: snapshot.suppliedRates,
      ownership: snapshot.ownership,
      accountRevisions: snapshot.accountRevisions,
      categoryIds: snapshot.categoryIds,
      rateReplacements: snapshot.rateReplacements,
      rateRetirements: snapshot.rateRetirements,
      aggregationHistory: snapshot.aggregationHistory,
    );
  }

  /// The snapshot after [changes] committed on top of [base] as [revision],
  /// built the same way a full load would order it.
  static LedgerSnapshot _advance(
    LedgerSnapshot base,
    LedgerChanges changes,
    LedgerRevision revision,
  ) {
    final c = base.context;
    final accounts = Map<AccountId, Account>.of(c.accounts);
    final accountRevisions = Map<AccountId, int>.of(base.accountRevisions);
    for (final change in changes.accounts) {
      final id = change.account.id;
      accounts[id] = change.account;
      accountRevisions[id] = (accountRevisions[id] ?? 0) + 1;
    }
    final selections = {
      for (final e in base.selections.entries) e.key: [...e.value],
    };
    for (final s in changes.selections) {
      selections.putIfAbsent(s.accountId, () => []).add(s);
    }
    for (final list in selections.values) {
      list.sort((a, b) => a.id.compareTo(b.id));
    }
    final rates = {for (final r in base.suppliedRates) r.id: r};
    for (final r in changes.revisions) {
      final supplied = r.transfer?.suppliedRate;
      if (supplied != null) rates.putIfAbsent(supplied.id, () => supplied);
    }
    final replacements = Map<String, String>.of(base.rateReplacements);
    for (final record in changes.rates) {
      rates[record.evidence.id] = record.evidence;
      final replaced = record.replaces;
      if (replaced != null) replacements[replaced] = record.evidence.id;
    }
    final retirements = Map<String, String>.of(base.rateRetirements);
    for (final r in changes.retirements) {
      retirements[r.evidenceId] = r.reason;
    }
    final aggregationHistory = [
      ...base.aggregationHistory,
      ...changes.aggregationRevisions,
    ]..sort((a, b) => a.id.compareTo(b.id));
    final ownership = Map<String, OwnershipEvidence>.of(base.ownership);
    for (final o in changes.ownership) {
      ownership[revisionKey(
            o.revision.operationId.value,
            o.revision.revision,
          )] =
          o.evidence;
    }
    return LedgerSnapshot(
      revision: revision,
      context: LedgerContext(
        accounts: accounts.values,
        revisions: [...c.revisions, ...changes.revisions],
        today: c.today,
        recordedAtUtc: c.recordedAtUtc,
        groups: [...c.groups, ...changes.groups]
          ..sort((a, b) => a.id.compareTo(b.id)),
        aggregationRevisions: effectiveAggregationRevisions(aggregationHistory),
      ),
      selections: selections,
      suppliedRates: rates.values.toList()
        ..sort((a, b) => a.id.compareTo(b.id)),
      ownership: ownership,
      accountRevisions: accountRevisions,
      categoryIds: base.categoryIds,
      rateReplacements: replacements,
      rateRetirements: retirements,
      aggregationHistory: aggregationHistory,
    );
  }

  Future<LedgerSnapshot> _loadFromRows(
    LedgerRevision revision, {
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) async {
    final db = _db;
    final accountRows = await db.select(db.accounts).get();
    final rateRows = await db.select(db.fxEvidence).get();
    final rates = {for (final r in rateRows) r.id: decodeRateEvidence(r)};

    final grouped = <String, RevisionRows>{};
    for (final row in await db.select(db.operationRevisions).get()) {
      grouped[revisionKey(row.operationId, row.revision)] = RevisionRows(row);
    }
    RevisionRows owner(String operationId, int revision) =>
        grouped[revisionKey(operationId, revision)] ??
        (throw const LedgerDataCorrupt('orphan'));
    for (final m in await db.select(db.movements).get()) {
      owner(m.operationId, m.revision).movements.add(m);
    }
    for (final t in await db.select(db.transferDetailsTable).get()) {
      owner(t.operationId, t.revision).transfer = t;
    }
    for (final o in await db.select(db.observations).get()) {
      owner(o.operationId, o.revision).observation = o;
    }
    for (final c in await db.select(db.observationCoverageTable).get()) {
      owner(c.operationId, c.revision).coverage.add(c);
    }
    final revisions = [
      for (final rows in grouped.values) decodeRevision(rows, rates),
    ];

    // The stored current pointers must agree with the revision history.
    final tips = {
      for (final r in currentRevisions(revisions)) r.operationId.value: r,
    };
    final pointers = await db.select(db.operations).get();
    if (pointers.length != tips.length ||
        pointers.any((p) => tips[p.id]?.revision != p.currentRevision)) {
      throw const LedgerDataCorrupt('pointer');
    }

    // Account rows must equal their current revision row.
    final accountPointers = {
      for (final a in accountRows) a.id: a.currentRevision,
    };
    final currentAccountRevisions = {
      for (final r in await db.select(db.accountRevisions).get())
        if (accountPointers[r.accountId] == r.revision) r.accountId: r,
    };
    for (final a in accountRows) {
      final r = currentAccountRevisions[a.id];
      if (r == null ||
          r.name != a.name ||
          r.type != a.type ||
          r.currency != a.currency ||
          r.archived != a.archived ||
          r.investmentSubtype != a.investmentSubtype ||
          r.tickerLabel != a.tickerLabel) {
        throw const LedgerDataCorrupt('account');
      }
    }

    final selections = <AccountId, List<SelectionRevision>>{};
    for (final row in await db.select(db.selectionRevisions).get()) {
      final s = decodeSelection(row);
      selections.putIfAbsent(s.accountId, () => []).add(s);
    }
    for (final list in selections.values) {
      list.sort((a, b) => a.id.compareTo(b.id));
    }

    final members = <String, List<AggregationMemberRow>>{};
    for (final m in await db.select(db.aggregationMembers).get()) {
      members.putIfAbsent(m.groupId, () => []).add(m);
    }
    final groups = [
      for (final g in await db.select(db.aggregationGroups).get())
        decodeGroup(g.id, members[g.id] ?? const []),
    ]..sort((a, b) => a.id.compareTo(b.id));
    final aggregationRevisions = [
      for (final r in await db.select(db.aggregationRevisions).get())
        decodeAggregationRevision(r),
    ]..sort((a, b) => a.id.compareTo(b.id));

    final ownership = <String, OwnershipEvidence>{
      for (final o in await db.select(db.ownershipEvidenceTable).get())
        revisionKey(o.operationId, o.revision): decodeOwnership(o),
    };

    return LedgerSnapshot(
      revision: revision,
      context: LedgerContext(
        accounts: [for (final a in accountRows) decodeAccount(a)],
        revisions: revisions,
        today: today,
        recordedAtUtc: recordedAtUtc,
        groups: groups,
        aggregationRevisions: effectiveAggregationRevisions(
          aggregationRevisions,
        ),
      ),
      aggregationHistory: aggregationRevisions,
      rateRetirements: {
        for (final r in await db.select(db.fxEvidenceRetirements).get())
          r.evidenceId: r.reason,
      },
      selections: selections,
      suppliedRates: rates.values.toList()
        ..sort((a, b) => a.id.compareTo(b.id)),
      ownership: ownership,
      accountRevisions: {
        for (final a in accountRows) AccountId(a.id): a.currentRevision,
      },
      categoryIds: {for (final c in await db.select(db.categories).get()) c.id},
      rateReplacements: {
        for (final r in rateRows)
          if (r.replacesId != null) r.replacesId!: r.id,
      },
    );
  }

  Future<void> _writeChanges(
    LedgerCommand command,
    LedgerChanges changes,
    LedgerSnapshot snapshot,
    LedgerRevision next,
  ) async {
    final db = _db;
    final recordedAt = encodeInstant(snapshot.context.recordedAtUtc);

    for (final change in changes.accounts) {
      final a = change.account;
      final revision = (snapshot.accountRevisions[a.id] ?? 0) + 1;
      await db
          .into(db.accountRevisions)
          .insert(
            AccountRevisionsCompanion.insert(
              accountId: a.id.value,
              revision: revision,
              previousRevision: Value(revision == 1 ? null : revision - 1),
              commandId: command.id.value,
              name: a.name,
              type: accountTypeName(a.type),
              currency: encodeCurrency(a.currency),
              archived: a.archived,
              investmentSubtype: Value(a.investmentSubtype),
              tickerLabel: Value(a.tickerLabel),
              reason: Value(change.reason),
              recordedAtUtc: recordedAt,
            ),
          );
      await db
          .into(db.accounts)
          .insertOnConflictUpdate(
            AccountsCompanion.insert(
              id: a.id.value,
              name: a.name,
              type: accountTypeName(a.type),
              currency: encodeCurrency(a.currency),
              archived: a.archived,
              investmentSubtype: Value(a.investmentSubtype),
              tickerLabel: Value(a.tickerLabel),
              currentRevision: revision,
            ),
          );
    }

    final knownRates = {for (final r in snapshot.suppliedRates) r.id: r};
    var movementsWritten = 0;
    for (final revision in changes.revisions) {
      final supplied = revision.transfer?.suppliedRate;
      if (supplied != null) {
        final known = knownRates[supplied.id];
        if (known == null) {
          await db
              .into(db.fxEvidence)
              .insert(encodeRateEvidence(supplied, ledgerRevision: next.value));
          knownRates[supplied.id] = supplied;
        } else if (!sameRateEvidence(known, supplied)) {
          // A rejected write, not corruption: roll back and report it.
          throw const _WriteRejection(
            ValidationFailed([
              FieldError('suppliedRate', FieldErrorCode.invalidLink),
            ]),
          );
        }
      }
      final encoded = encodeRevision(
        revision,
        pinnedRevision: (id) => snapshot.context.tipOf(id)?.revision,
      );
      await db.into(db.operationRevisions).insert(encoded.revision);
      for (final movement in encoded.movements) {
        await db.into(db.movements).insert(movement);
        movementsWritten++;
        if (movementsWritten == 1) {
          await _fault(FaultPoint.betweenLegs, command.id);
        }
      }
      if (encoded.transfer != null) {
        await db.into(db.transferDetailsTable).insert(encoded.transfer!);
      }
      if (encoded.observation != null) {
        await db.into(db.observations).insert(encoded.observation!);
      }
      for (final coverage in encoded.coverage) {
        await db.into(db.observationCoverageTable).insert(coverage);
      }
      if (revision.revision == 1) {
        await db
            .into(db.operations)
            .insert(
              OperationsCompanion.insert(
                id: revision.operationId.value,
                currentRevision: 1,
              ),
            );
      } else {
        final moved = await db.customUpdate(
          'UPDATE operations SET current_revision = ? '
          'WHERE id = ? AND current_revision = ?',
          variables: [
            Variable.withInt(revision.revision),
            Variable.withString(revision.operationId.value),
            Variable.withInt(revision.revision - 1),
          ],
          updates: {db.operations},
        );
        if (moved != 1) throw const LedgerDataCorrupt('pointer');
      }
    }
    for (final record in changes.rates) {
      if (knownRates.containsKey(record.evidence.id)) {
        throw const _WriteRejection(
          ValidationFailed([FieldError('id', FieldErrorCode.invalidLink)]),
        );
      }
      await db
          .into(db.fxEvidence)
          .insert(
            encodeRateEvidence(
              record.evidence,
              ledgerRevision: next.value,
              replacesId: record.replaces,
            ),
          );
      knownRates[record.evidence.id] = record.evidence;
    }
    for (final retirement in changes.retirements) {
      await db
          .into(db.fxEvidenceRetirements)
          .insert(
            FxEvidenceRetirementsCompanion.insert(
              evidenceId: retirement.evidenceId,
              reason: retirement.reason,
              recordedAtUtc: recordedAt,
              ledgerRevision: next.value,
            ),
          );
    }
    for (final record in changes.ownership) {
      await db
          .into(db.ownershipEvidenceTable)
          .insert(
            encodeOwnership(record.revision, record.accountId, record.evidence),
          );
    }

    for (final selection in changes.selections) {
      await db
          .into(db.selectionRevisions)
          .insert(encodeSelection(selection, commandId: command.id.value));
    }

    for (final group in changes.groups) {
      await db
          .into(db.aggregationGroups)
          .insert(
            AggregationGroupsCompanion.insert(
              id: group.id,
              commandId: command.id.value,
              recordedAtUtc: recordedAt,
            ),
          );
      await db
          .into(db.aggregationMembers)
          .insert(
            AggregationMembersCompanion.insert(
              groupId: group.id,
              accountId: group.totalAccountId.value,
              role: 'total',
              position: 0,
            ),
          );
      for (var i = 0; i < group.holdingAccountIds.length; i++) {
        await db
            .into(db.aggregationMembers)
            .insert(
              AggregationMembersCompanion.insert(
                groupId: group.id,
                accountId: group.holdingAccountIds[i].value,
                role: 'holding',
                position: i,
              ),
            );
      }
    }

    final existing = snapshot.context.aggregationRevisions;
    for (final r in changes.aggregationRevisions) {
      AggregationRevision? prior;
      for (final e in existing) {
        if (e.groupId != r.groupId ||
            e.id == r.supersedesRevisionId ||
            e.effectiveDate.isAfter(r.effectiveDate)) {
          continue;
        }
        if (prior == null || e.effectiveDate.isAfter(prior.effectiveDate)) {
          prior = e;
        }
      }
      final reconciliation = r.reconciliation;
      final adjustment = reconciliation?.adjustment;
      await db
          .into(db.aggregationRevisions)
          .insert(
            AggregationRevisionsCompanion.insert(
              id: r.id,
              groupId: r.groupId,
              effectiveDate: r.effectiveDate.toIso(),
              representation: r.representation.name,
              priorRevisionId: Value(prior?.id),
              reason: Value(r.reason),
              reconciledMinor: Value(
                reconciliation?.reconciledValue.minorUnits,
              ),
              reconciledCurrency: Value(
                reconciliation == null
                    ? null
                    : encodeCurrency(reconciliation.reconciledValue.currency),
              ),
              adjustmentAccountId: Value(adjustment?.accountId.value),
              adjustmentMinor: Value(adjustment?.amount.minorUnits),
              adjustmentCurrency: Value(
                adjustment == null
                    ? null
                    : encodeCurrency(adjustment.amount.currency),
              ),
              adjustmentReason: Value(adjustment?.reason),
              adjustmentOperationId: Value(r.adjustmentOperationId?.value),
              supersedesId: Value(r.supersedesRevisionId),
              reviewStatus: reconciliation == null
                  ? 'notRequired'
                  : 'reconciled',
              commandId: command.id.value,
              recordedAtUtc: recordedAt,
            ),
          );
    }
  }

  /// Marks projections that depend on the changed accounts stale, and every
  /// review item (coverage and chronology issues span accounts).
  Future<void> _invalidate(
    LedgerChanges changes,
    LedgerSnapshot snapshot,
  ) async {
    final affected = <String>{};
    void addRevision(OperationRevision? r) {
      if (r == null) return;
      for (final m in r.movements) {
        affected.add(m.accountId.value);
      }
      final observed = r.observation;
      if (observed != null) affected.add(observed.accountId.value);
      for (final endpoint in [r.transfer?.source, r.transfer?.destination]) {
        if (endpoint is TrackedEndpoint) affected.add(endpoint.accountId.value);
      }
    }

    for (final r in changes.revisions) {
      addRevision(r);
      addRevision(snapshot.context.tipOf(r.operationId));
    }
    for (final a in changes.accounts) {
      affected.add(a.account.id.value);
    }
    if (affected.isNotEmpty) {
      await (_db.update(_db.balanceProjection)
            ..where((p) => p.accountId.isIn(affected)))
          .write(const BalanceProjectionCompanion(stale: Value(true)));
    }
    await _db
        .update(_db.reviewItems)
        .write(const ReviewItemsCompanion(stale: Value(true)));
  }

  Future<void> _writeReceipt(
    LedgerCommand command,
    CommandReceipt receipt,
    DateTime recordedAtUtc,
  ) async {
    await _db
        .into(_db.commandReceipts)
        .insert(
          CommandReceiptsCompanion.insert(
            commandId: command.id.value,
            kind: command.payload.kind.name,
            payloadDigest: receipt.payloadDigest,
            resultingRevision: receipt.resultingRevision.value,
            committedAtUtc: encodeInstant(recordedAtUtc),
          ),
        );
    for (var i = 0; i < receipt.operationIds.length; i++) {
      await _db
          .into(_db.receiptOperations)
          .insert(
            ReceiptOperationsCompanion.insert(
              commandId: command.id.value,
              position: i,
              operationId: receipt.operationIds[i].value,
            ),
          );
    }
  }
}
