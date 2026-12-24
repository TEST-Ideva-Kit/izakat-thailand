/// Revision-bound ledger queries: filtered history pages, as-of balances
/// and overview totals.
///
/// Every result is stamped with the single ledger revision it was read at;
/// nothing mixes revisions. A history cursor is bound to its revision and
/// filter: once the ledger advances, the next page reports
/// [HistoryRevisionChanged] and the caller refreshes from the first page.
/// Unknown balances, missing FX and unresolved coverage stay explicit
/// (incomplete) and are never shown as zero.
library;

import 'package:drift/drift.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../domain/accounts.dart';
import '../domain/aggregation.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/replay.dart';
import 'ledger_database.dart';
import 'ledger_mapping.dart';
import 'ledger_repository.dart';

/// History filters; empty sets mean "any".
final class HistoryFilter implements Canonical {
  HistoryFilter({
    this.from,
    this.to,
    Set<AccountId> accountIds = const {},
    Set<EntryType> types = const {},
    Set<String> categoryIds = const {},
    this.includeVoided = false,
    this.newestFirst = false,
  }) : accountIds = Set.unmodifiable(accountIds),
       types = Set.unmodifiable(types),
       categoryIds = Set.unmodifiable(categoryIds);

  final CalendarDate? from;
  final CalendarDate? to;
  final Set<AccountId> accountIds;
  final Set<EntryType> types;
  final Set<String> categoryIds;
  final bool includeVoided;

  /// Reverses the stable display order. Home previews use this to fetch the
  /// newest records before applying their small page limit. History keeps its
  /// chronological default.
  final bool newestFirst;

  @override
  List<Object?> get canonicalFields => [
    from,
    to,
    [for (final a in accountIds) a.value]..sort(),
    [for (final t in types) t.name]..sort(),
    [...categoryIds]..sort(),
    includeVoided,
    newestFirst,
  ];

  String get fingerprint => canonicalEncode(this);
}

/// Opaque position in a history listing, bound to one ledger revision.
final class HistoryCursor {
  const HistoryCursor._display(
    this.revision,
    this._afterDisplayKey,
    this._filter,
  ) : _afterEffectiveDate = null,
      _afterRecordedAtUtc = null,
      _afterOperationId = null;

  const HistoryCursor._recent(
    this.revision,
    this._filter, {
    required this._afterEffectiveDate,
    required this._afterRecordedAtUtc,
    required this._afterOperationId,
  }) : _afterDisplayKey = null;

  final LedgerRevision revision;
  final String? _afterDisplayKey;
  final String? _afterEffectiveDate;
  final int? _afterRecordedAtUtc;
  final String? _afterOperationId;
  final String _filter;
}

sealed class HistoryResult {
  const HistoryResult();
}

/// One page in stable display order (effective date, known instant, ID).
/// Display order is not chronology evidence for date-only entries.
final class HistoryPage extends HistoryResult {
  HistoryPage({
    required this.revision,
    required List<OperationRevision> entries,
    this.next,
  }) : entries = List.unmodifiable(entries);

  final LedgerRevision revision;

  /// Current revisions of the matching operations.
  final List<OperationRevision> entries;

  /// Null on the last page.
  final HistoryCursor? next;
}

/// The ledger advanced (or the filter changed) since the cursor was issued;
/// reload from the first page at [current].
final class HistoryRevisionChanged extends HistoryResult {
  const HistoryRevisionChanged(this.current);

  final LedgerRevision current;
}

/// The history could not be read (dataset locked, unavailable or failed).
/// Carries no error text.
final class HistoryUnavailable extends HistoryResult {
  const HistoryUnavailable();
}

/// What an overview shows: totals as of [asOf] in [reportingCurrency].
final class OverviewQuery {
  const OverviewQuery({
    required this.asOf,
    required this.reportingCurrency,
    this.cashFlowFrom,
  });

  final CalendarDate asOf;
  final Currency reportingCurrency;

  /// When set, period cash flow from this date through [asOf].
  final CalendarDate? cashFlowFrom;
}

/// Overview computed from one snapshot. Every figure is for [revision].
final class OverviewView {
  OverviewView({
    required this.revision,
    required this.query,
    required this.aggregate,
    required Map<AccountId, AccountBalance> balances,
    required this.reportingWealth,
    required List<ReviewIssue> ledgerIssues,
    this.cashFlow,
  }) : balances = Map.unmodifiable(balances),
       ledgerIssues = List.unmodifiable(ledgerIssues);

  final LedgerRevision revision;
  final OverviewQuery query;

  /// Per-currency recorded wealth and the known selected subtotal.
  final AggregateView aggregate;

  /// Owned balance of every account (counted or not) as of the date.
  final Map<AccountId, AccountBalance> balances;

  /// Counted known balances converted with exact-date FX evidence; null
  /// when conversion overflowed. Incomplete when any rate is missing.
  final ReportingTotal? reportingWealth;

  /// Coverage, negative-balance and chronology review items from replay.
  final List<ReviewIssue> ledgerIssues;
  final CashFlowSummary? cashFlow;

  /// Wealth is complete only with every balance known and every currency
  /// converted. Incomplete totals are never presented as zero.
  bool get wealthComplete =>
      aggregate.wealthComplete && reportingWealth is CompleteReportingTotal;

  ProjectionRows get projectionRows => ProjectionRows(
    asOf: query.asOf,
    balances: balances,
    issues: [...ledgerIssues, ...aggregate.wealthIssues],
  );
}

/// Computes an overview from one consistent snapshot. Pure.
OverviewView computeOverview(LedgerSnapshot snapshot, OverviewQuery query) {
  final context = snapshot.context;
  final replay = LedgerReplay.of(context);
  final accounts = context.accounts.values.toList()
    ..sort((a, b) => a.id.value.compareTo(b.id.value));
  final view = aggregate(
    accounts: accounts,
    revisions: context.current,
    selections: snapshot.selections,
    groups: context.groups,
    aggregationRevisions: context.aggregationRevisions,
    asOf: query.asOf,
    balanceOf: replay.balanceOf,
  );
  final balances = {
    for (final a in accounts) a.id: replay.balanceAt(a.id, query.asOf),
  };
  final counted = [
    for (final id in view.countedAccounts)
      if (balances[id] case KnownBalance(:final amount)) amount,
  ];
  final reporting = convertForReporting(
    contributions: counted,
    reporting: query.reportingCurrency,
    rates: RateTable(snapshot.reportingRates),
    asOf: query.asOf,
  );
  final from = query.cashFlowFrom;
  return OverviewView(
    revision: snapshot.revision,
    query: query,
    aggregate: view,
    balances: balances,
    reportingWealth: reporting is MoneyOk<ReportingTotal>
        ? reporting.value
        : null,
    ledgerIssues: replay.issues,
    cashFlow: from == null
        ? null
        : cashFlow(
            revisions: context.current,
            groups: context.groups,
            aggregationRevisions: context.aggregationRevisions,
            from: from,
            to: query.asOf,
          ),
  );
}

/// The persisted projection of one as-of date: a rebuildable cache with
/// the ledger revision it was computed for. It is current only when not
/// [stale] and [inputRevision] equals the current ledger revision.
final class PublishedProjection {
  PublishedProjection({
    required this.inputRevision,
    required this.stale,
    required Map<AccountId, AccountBalance> balances,
    required List<ReviewIssue> issues,
  }) : balances = Map.unmodifiable(balances),
       issues = List.unmodifiable(issues);

  final LedgerRevision inputRevision;

  /// True when a later commit invalidated any of its rows.
  final bool stale;
  final Map<AccountId, AccountBalance> balances;
  final List<ReviewIssue> issues;
}

class LedgerQueries {
  LedgerQueries(this._repository);

  final LedgerRepository _repository;

  /// A page of matching current revisions. [cursor] continues a listing;
  /// it is rejected once the ledger revision or filter differs.
  Future<HistoryResult> history(
    HistoryFilter filter, {
    HistoryCursor? cursor,
    int pageSize = 50,
  }) {
    if (pageSize < 1) throw ArgumentError.value(pageSize, 'pageSize');
    final fingerprint = filter.fingerprint;
    return _repository.exclusiveLocal((db) async {
      final meta = await db.select(db.datasetMeta).getSingle();
      final revision = LedgerRevision(meta.ledgerRevision);
      if (cursor != null &&
          (cursor.revision != revision || cursor._filter != fingerprint)) {
        return HistoryRevisionChanged(revision);
      }
      final where = <String>[];
      final args = <Variable<Object>>[];
      String placeholders(Iterable<String> values) {
        for (final v in values) {
          args.add(Variable.withString(v));
        }
        return List.filled(values.length, '?').join(', ');
      }

      if (!filter.includeVoided) where.add("r.state = 'confirmed'");
      if (filter.from != null) {
        where.add('r.effective_date >= ?');
        args.add(Variable.withString(filter.from!.toIso()));
      }
      if (filter.to != null) {
        where.add('r.effective_date <= ?');
        args.add(Variable.withString(filter.to!.toIso()));
      }
      if (filter.types.isNotEmpty) {
        where.add(
          'r.type IN (${placeholders([for (final t in filter.types) t.name])})',
        );
      }
      if (filter.categoryIds.isNotEmpty) {
        where.add('r.category_id IN (${placeholders(filter.categoryIds)})');
      }
      if (filter.accountIds.isNotEmpty) {
        final ids = [for (final a in filter.accountIds) a.value];
        where.add(
          '(EXISTS (SELECT 1 FROM movements m WHERE m.operation_id = '
          'r.operation_id AND m.revision = r.revision AND m.account_id IN '
          '(${placeholders(ids)})) OR EXISTS (SELECT 1 FROM observations ob '
          'WHERE ob.operation_id = r.operation_id AND ob.revision = '
          'r.revision AND ob.account_id IN (${placeholders(ids)})) OR EXISTS '
          '(SELECT 1 FROM transfer_details t WHERE t.operation_id = '
          'r.operation_id AND t.revision = r.revision AND '
          '(t.source_account_id IN (${placeholders(ids)}) OR '
          't.destination_account_id IN (${placeholders(ids)}))))',
        );
      }
      if (cursor != null) {
        if (filter.newestFirst) {
          where.add(
            '(r.effective_date < ? OR (r.effective_date = ? AND '
            '(r.recorded_at_utc < ? OR (r.recorded_at_utc = ? AND '
            'r.operation_id < ?))))',
          );
          final date = cursor._afterEffectiveDate;
          final recordedAt = cursor._afterRecordedAtUtc;
          final operationId = cursor._afterOperationId;
          if (date == null || recordedAt == null || operationId == null) {
            return HistoryRevisionChanged(revision);
          }
          args.addAll([
            Variable.withString(date),
            Variable.withString(date),
            Variable.withInt(recordedAt),
            Variable.withInt(recordedAt),
            Variable.withString(operationId),
          ]);
        } else {
          final key = cursor._afterDisplayKey;
          if (key == null) return HistoryRevisionChanged(revision);
          where.add('r.display_key > ?');
          args.add(Variable.withString(key));
        }
      }
      args.add(Variable.withInt(pageSize + 1));
      final rows = await db
          .customSelect(
            'SELECT r.operation_id, r.revision, r.display_key, '
            'r.effective_date, r.recorded_at_utc '
            'FROM operation_revisions r JOIN operations o ON o.id = '
            'r.operation_id AND o.current_revision = r.revision '
            '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
            'ORDER BY ${filter.newestFirst ? 'r.effective_date DESC, r.recorded_at_utc DESC, r.operation_id DESC' : 'r.display_key ASC'} LIMIT ?',
            variables: args,
            readsFrom: {db.operationRevisions, db.operations},
          )
          .get();
      final page = rows.take(pageSize).toList();
      final entries = await _loadRevisions(db, [
        for (final r in page)
          (r.read<String>('operation_id'), r.read<int>('revision')),
      ]);
      return HistoryPage(
        revision: revision,
        entries: entries,
        next: rows.length > pageSize
            ? filter.newestFirst
                  ? HistoryCursor._recent(
                      revision,
                      fingerprint,
                      afterEffectiveDate: page.last.read<String>(
                        'effective_date',
                      ),
                      afterRecordedAtUtc: page.last.read<int>(
                        'recorded_at_utc',
                      ),
                      afterOperationId: page.last.read<String>('operation_id'),
                    )
                  : HistoryCursor._display(
                      revision,
                      page.last.read<String>('display_key'),
                      fingerprint,
                    )
            : null,
      );
    });
  }

  /// The persisted projection for [asOf], or null when none was published.
  /// Rows of one date always share one input revision.
  Future<PublishedProjection?> publishedProjection(CalendarDate asOf) async {
    final iso = asOf.toIso();
    final (rows, items) = await _repository.exclusiveLocal(
      (db) async => (
        await (db.select(
          db.balanceProjection,
        )..where((p) => p.asOf.equals(iso))).get(),
        await (db.select(db.reviewItems)
              ..where((r) => r.asOf.equals(iso))
              ..orderBy([(r) => OrderingTerm.asc(r.id)]))
            .get(),
      ),
    );
    // Decoded outside the storage queue: the rows are a rebuildable cache,
    // so an unreadable row means "no published projection", not a failure.
    try {
      return _decodeProjection(rows, items);
    } on Object {
      return null;
    }
  }

  static PublishedProjection? _decodeProjection(
    List<BalanceProjectionRow> rows,
    List<ReviewItemRow> items,
  ) {
    if (rows.isEmpty && items.isEmpty) return null;
    final revisions = {
      for (final r in rows) r.inputRevision,
      for (final i in items) i.inputRevision,
    };
    if (revisions.length != 1) return null;
    return PublishedProjection(
      inputRevision: LedgerRevision(revisions.single),
      stale: rows.any((r) => r.stale) || items.any((i) => i.stale),
      balances: {
        for (final r in rows)
          AccountId(r.accountId): r.known
              ? KnownBalance(
                  decodeMoney(r.balanceMinor!, r.balanceCurrency!),
                  const [],
                )
              : UnknownBalance(
                  decodeEnum(UnknownBalanceReason.values, r.unknownReason!),
                ),
      },
      issues: [
        for (final i in items)
          ReviewIssue(
            decodeEnum(ReviewIssueCode.values, i.code),
            i.subjects.isEmpty ? const [] : i.subjects.split(','),
          ),
      ],
    );
  }

  /// Owned balance of [accountId] at the close of [asOf], from one
  /// consistent snapshot, with the revision it was read at.
  Future<(LedgerRevision, AccountBalance)> balanceAsOf(
    AccountId accountId,
    CalendarDate asOf, {
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) async {
    final s = await _repository.readSnapshot(
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
    return (s.revision, LedgerReplay.of(s.context).balanceAt(accountId, asOf));
  }

  /// The confirmed ledger and the command kind of every receipt, read in
  /// one transaction at one revision, for the read-only history read model
  /// (004 T003). Kinds this build does not know are left out. Nothing is
  /// written.
  Future<(LedgerSnapshot, Map<CommandId, OperationKind>)> historyRows({
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) => _repository.readSnapshotWith(
    (db) async {
      final names = {for (final k in OperationKind.values) k.name: k};
      return {
        for (final row in await db.select(db.commandReceipts).get())
          CommandId(row.commandId): ?names[row.kind],
      };
    },
    today: today,
    recordedAtUtc: recordedAtUtc,
  );

  /// The overview at the current revision. The last result per query is
  /// memoized by ledger revision: an overview depends only on the confirmed
  /// ledger at that revision and the query, so a repeated read at the same
  /// revision returns it without replaying.
  Future<OverviewView> overview(
    OverviewQuery query, {
    required CalendarDate today,
    required DateTime recordedAtUtc,
  }) async {
    final snapshot = await _repository.readSnapshot(
      today: today,
      recordedAtUtc: recordedAtUtc,
    );
    final key = _queryKey(query);
    final memo = _overviews[key];
    if (memo != null && memo.revision == snapshot.revision) return memo;
    final view = computeOverview(snapshot, query);
    // Keep results of the current revision only.
    _overviews
      ..removeWhere((_, v) => v.revision != snapshot.revision)
      ..[key] = view;
    return view;
  }

  final Map<String, OverviewView> _overviews = {};

  /// Number of memoized overviews (all of one ledger revision).
  int get cachedOverviews => _overviews.length;

  /// Drops memoized overviews (financial view cache), for example when the
  /// session closes on background, lock or deletion.
  void clearCache() => _overviews.clear();

  static String _queryKey(OverviewQuery q) =>
      '${q.asOf.toIso()}|${q.reportingCurrency.code}:'
      '${q.reportingCurrency.minorDigits}|${q.cashFlowFrom?.toIso()}';

  /// Decodes the listed revisions in the given order.
  static Future<List<OperationRevision>> _loadRevisions(
    LedgerDatabase db,
    List<(String, int)> keys,
  ) async {
    if (keys.isEmpty) return const [];
    final ids = {for (final k in keys) k.$1}.toList();
    final rates = {
      for (final r in await db.select(db.fxEvidence).get())
        r.id: decodeRateEvidence(r),
    };
    final wanted = {for (final k in keys) revisionKey(k.$1, k.$2)};
    final grouped = <String, RevisionRows>{};
    for (final row in await (db.select(
      db.operationRevisions,
    )..where((r) => r.operationId.isIn(ids))).get()) {
      final key = revisionKey(row.operationId, row.revision);
      if (wanted.contains(key)) grouped[key] = RevisionRows(row);
    }
    RevisionRows? of(String id, int revision) =>
        grouped[revisionKey(id, revision)];
    for (final m in await (db.select(
      db.movements,
    )..where((m) => m.operationId.isIn(ids))).get()) {
      of(m.operationId, m.revision)?.movements.add(m);
    }
    for (final t in await (db.select(
      db.transferDetailsTable,
    )..where((t) => t.operationId.isIn(ids))).get()) {
      of(t.operationId, t.revision)?.transfer = t;
    }
    for (final o in await (db.select(
      db.observations,
    )..where((o) => o.operationId.isIn(ids))).get()) {
      of(o.operationId, o.revision)?.observation = o;
    }
    for (final c in await (db.select(
      db.observationCoverageTable,
    )..where((c) => c.operationId.isIn(ids))).get()) {
      of(c.operationId, c.revision)?.coverage.add(c);
    }
    return [
      for (final k in keys)
        decodeRevision(
          grouped[revisionKey(k.$1, k.$2)] ??
              (throw const LedgerDataCorrupt('history')),
          rates,
        ),
    ];
  }
}
