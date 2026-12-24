/// Local reports and the deliberate plaintext CSV export (plan "Reports
/// and export design"; FR-020 to FR-023).
///
/// - **Ledger summary.** Totals, exclusions and issues come from the 002
///   overview projection (`LedgerService.watchOverview`); account lines
///   from `readLedgerView`; valuation dates from `queryHistory`. All three
///   must share one ledger revision, or the read is retried.
/// - **History.** Every page of `queryHistory` with the caller's filter,
///   restarted from the first page when the ledger advances.
/// - **Payments and assessments.** Only through 004's read-only
///   `PaymentHistorySource`/`AssessmentReportSource`; without a wired
///   source the section is `planningNotWired` ("available after Zakat
///   planning"). Nothing here adds money: no payment total, no spending
///   total, no amount still to be paid.
/// - **Export.** Only with a warning acknowledgement. The CSV is built in
///   memory, handed to the `ExportDeliveryPort`, then zero-filled; no
///   file is written. `export_history` gets the kind, acknowledgement
///   time and outcome code only.
///
/// Results carry codes only; nothing is logged. No Flutter import.
library;

import 'dart:async';
import 'dart:typed_data';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/application/ledger_service.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_queries.dart';
import '../../ledger/data/projection_runner.dart' show OverviewState;
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import '../../recovery/application/ports.dart';
import '../../zakat/application/planning_ports.dart';
import '../../zakat/data/planning_sources.dart';
import '../domain/csv_writer.dart';
import '../domain/report_models.dart';

/// Why a report could not be read. Non-financial codes only.
enum ReportUnavailableReason {
  /// The dataset is locked, closed or failed.
  storageUnavailable,

  /// The ledger kept advancing while the report was read.
  revisionChanged,

  /// No 004 source is wired in this build.
  planningNotWired,

  /// The planning schema is not installed in this dataset.
  planningNotInstalled,
}

sealed class ReportResult<T> {
  const ReportResult();
}

final class ReportReady<T> extends ReportResult<T> {
  const ReportReady(this.report);

  final T report;

  @override
  String toString() => 'ReportReady';
}

final class ReportUnavailable<T> extends ReportResult<T> {
  const ReportUnavailable(this.reason);

  final ReportUnavailableReason reason;

  @override
  String toString() => 'ReportUnavailable(${reason.name})';
}

/// One export attempt as stored in `export_history`: never the content.
final class ExportHistoryEntry {
  const ExportHistoryEntry({
    required this.kind,
    required this.outcome,
    required this.warningAcknowledgedAtUtc,
    required this.createdAtUtc,
  });

  final ExportKind kind;
  final DeliveryOutcome outcome;
  final DateTime warningAcknowledgedAtUtc;
  final DateTime createdAtUtc;
}

/// Where export outcomes are recorded (`LedgerExportHistoryLog`). History
/// is advisory: a log that cannot write never changes an export outcome.
abstract interface class ExportHistoryLog {
  Future<void> record(ExportHistoryEntry entry);
}

/// What to export.
sealed class ExportRequest {
  const ExportRequest();
}

/// The ledger summary as of the export's `meta.asOf`.
final class SummaryExportRequest extends ExportRequest {
  const SummaryExportRequest({required this.reportingCurrency});

  final Currency reportingCurrency;
}

final class HistoryExportRequest extends ExportRequest {
  const HistoryExportRequest(this.filter);

  final HistoryFilter filter;
}

final class PaymentsExportRequest extends ExportRequest {
  const PaymentsExportRequest(this.query);

  final PaymentHistoryQuery query;
}

/// Why nothing was generated.
enum ExportRefusal {
  warningNotAcknowledged,
  storageUnavailable,
  revisionChanged,
  planningNotWired,
  planningNotInstalled,
}

sealed class ExportResult {
  const ExportResult();
}

/// Bytes were generated and handed to the delivery port.
final class ExportAttempted extends ExportResult {
  const ExportAttempted(this.outcome);

  final DeliveryOutcome outcome;

  @override
  String toString() => 'ExportAttempted(${outcome.name})';
}

/// Nothing was generated, delivered or recorded.
final class ExportNotGenerated extends ExportResult {
  const ExportNotGenerated(this.reason);

  final ExportRefusal reason;

  @override
  String toString() => 'ExportNotGenerated(${reason.name})';
}

/// The current revisions of every page of one history listing.
sealed class _Collected {
  const _Collected();
}

final class _Entries extends _Collected {
  const _Entries(this.revision, this.entries);

  final LedgerRevision revision;
  final List<OperationRevision> entries;
}

final class _Restart extends _Collected {
  const _Restart();
}

final class _Unavailable extends _Collected {
  const _Unavailable();
}

class ReportService {
  ReportService({
    required this._ledger,
    required this._clock,
    required this._delivery,
    this._payments,
    this._assessments,
    this._exportHistory,
    this._historyPageSize = 200,
    this._attempts = 3,
  });

  /// The production wiring: 004's own read-only adapters over [store] (004
  /// T014, `zakat/data/planning_sources.dart`), so the composition root
  /// imports nothing from the planning feature for reports (004 G7).
  factory ReportService.withPlanningSources({
    required LedgerService ledger,
    required LedgerStoreAccess store,
    required Clock clock,
    required ExportDeliveryPort delivery,
    ExportHistoryLog? exportHistory,
  }) => ReportService(
    ledger: ledger,
    clock: clock,
    delivery: delivery,
    payments: LedgerPaymentHistorySource(store, clock: clock),
    assessments: LedgerAssessmentReportSource(store, clock: clock),
    exportHistory: exportHistory,
  );

  final LedgerService _ledger;
  final Clock _clock;
  final ExportDeliveryPort _delivery;
  final PaymentHistorySource? _payments;
  final AssessmentReportSource? _assessments;
  final ExportHistoryLog? _exportHistory;
  final int _historyPageSize;

  /// Consistent-read attempts before `revisionChanged`.
  final int _attempts;

  static const Set<EntryType> _observationTypes = {
    EntryType.valuation,
    EntryType.reconciliation,
  };

  /// The 002 summary as of [asOf]. Totals use [reportingCurrency] only for
  /// the overview query; per-currency totals are reported unchanged.
  Future<ReportResult<LedgerSummaryReport>> readSummary({
    required CalendarDate asOf,
    required Currency reportingCurrency,
  }) async {
    for (var attempt = 0; attempt < _attempts; attempt++) {
      final OverviewState overview;
      final LedgerView view;
      try {
        overview = await _settledOverview(
          OverviewQuery(asOf: asOf, reportingCurrency: reportingCurrency),
        );
        view = await _ledger.readLedgerView(asOf: asOf);
      } on Object {
        return const ReportUnavailable(
          ReportUnavailableReason.storageUnavailable,
        );
      }
      final observations = await _collect(
        HistoryFilter(to: asOf, types: _observationTypes),
      );
      switch (observations) {
        case _Unavailable():
          return const ReportUnavailable(
            ReportUnavailableReason.storageUnavailable,
          );
        case _Restart():
          continue;
        case _Entries(:final revision, :final entries):
          if (overview.revision != view.revision || revision != view.revision) {
            continue;
          }
          return ReportReady(_summary(overview.view, view, entries));
      }
    }
    return const ReportUnavailable(ReportUnavailableReason.revisionChanged);
  }

  /// Every entry matching [filter], in 002 display order.
  Future<ReportResult<HistoryReport>> readHistory(HistoryFilter filter) async {
    for (var attempt = 0; attempt < _attempts; attempt++) {
      switch (await _collect(filter)) {
        case _Unavailable():
          return const ReportUnavailable(
            ReportUnavailableReason.storageUnavailable,
          );
        case _Restart():
          continue;
        case _Entries(:final revision, :final entries):
          final LedgerView view;
          final Map<String, String> categories;
          try {
            view = await _ledger.readLedgerView(asOf: _clock.today());
            categories = {
              for (final c in await _ledger.listCategories()) c.id: c.name,
            };
          } on Object {
            return const ReportUnavailable(
              ReportUnavailableReason.storageUnavailable,
            );
          }
          if (view.revision != revision) continue;
          final names = {
            for (final a in view.accounts) a.account.id: a.account.name,
          };
          return ReportReady(
            HistoryReport(
              revision: revision,
              lines: [
                for (final r in entries) ..._historyLines(r, names, categories),
              ],
            ),
          );
      }
    }
    return const ReportUnavailable(ReportUnavailableReason.revisionChanged);
  }

  /// 004 payment records, or why they cannot be shown.
  Future<ReportResult<PaymentHistoryReport>> readPayments(
    PaymentHistoryQuery query,
  ) async {
    final source = _payments;
    if (source == null) {
      return const ReportUnavailable(ReportUnavailableReason.planningNotWired);
    }
    try {
      return switch (await source.readPaymentHistory(query)) {
        PaymentHistoryAvailable(:final page) => ReportReady(
          PaymentHistoryReport.fromPage(page),
        ),
        PaymentHistoryUnavailable(:final reason) => ReportUnavailable(
          _planningReason(reason),
        ),
      };
    } on Object {
      return const ReportUnavailable(
        ReportUnavailableReason.storageUnavailable,
      );
    }
  }

  /// Saved 004 assessments, labelled, or why they cannot be shown.
  Future<ReportResult<AssessmentReport>> readAssessments(
    AssessmentReportQuery query,
  ) async {
    final source = _assessments;
    if (source == null) {
      return const ReportUnavailable(ReportUnavailableReason.planningNotWired);
    }
    try {
      return switch (await source.readAssessments(query)) {
        AssessmentReportAvailable(
          :final planningRevision,
          :final assessments,
        ) =>
          ReportReady(
            AssessmentReport(
              planningRevision: planningRevision,
              lines: [
                for (final a in assessments) AssessmentReportLine.fromView(a),
              ],
            ),
          ),
        AssessmentReportUnavailable(:final reason) => ReportUnavailable(
          _planningReason(reason),
        ),
      };
    } on Object {
      return const ReportUnavailable(
        ReportUnavailableReason.storageUnavailable,
      );
    }
  }

  /// Generates [request] as CSV in memory and hands it to the delivery
  /// port, only when [warningAcknowledgedAtUtc] records the user's
  /// acknowledgement that the file is not encrypted (UTC; throws
  /// [ArgumentError] otherwise). Without it nothing is generated.
  Future<ExportResult> exportCsv(
    ExportRequest request, {
    required ExportMeta meta,
    required DateTime? warningAcknowledgedAtUtc,
  }) async {
    if (warningAcknowledgedAtUtc == null) {
      return const ExportNotGenerated(ExportRefusal.warningNotAcknowledged);
    }
    if (!warningAcknowledgedAtUtc.isUtc) {
      throw ArgumentError.value(
        warningAcknowledgedAtUtc,
        'warningAcknowledgedAtUtc',
        'Not UTC',
      );
    }
    final (ExportKind, String, List<String>, List<CsvRecord>)? content;
    final ReportUnavailableReason? reason;
    switch (request) {
      case SummaryExportRequest(:final reportingCurrency):
        switch (await readSummary(
          asOf: meta.asOf,
          reportingCurrency: reportingCurrency,
        )) {
          case ReportReady(:final report):
            content = (
              ExportKind.csvSummary,
              'summary',
              csvSummaryColumns,
              summaryCsvRecords(report),
            );
            reason = null;
          case ReportUnavailable(reason: final r):
            content = null;
            reason = r;
        }
      case HistoryExportRequest(:final filter):
        switch (await readHistory(filter)) {
          case ReportReady(:final report):
            content = (
              ExportKind.csvHistory,
              'history',
              csvHistoryColumns,
              historyCsvRecords(report),
            );
            reason = null;
          case ReportUnavailable(reason: final r):
            content = null;
            reason = r;
        }
      case PaymentsExportRequest(:final query):
        switch (await readPayments(query)) {
          case ReportReady(:final report):
            content = (
              ExportKind.csvPayments,
              'payments',
              csvPaymentsColumns,
              paymentCsvRecords(report),
            );
            reason = null;
          case ReportUnavailable(reason: final r):
            content = null;
            reason = r;
        }
    }
    if (content == null) {
      return ExportNotGenerated(switch (reason!) {
        ReportUnavailableReason.storageUnavailable =>
          ExportRefusal.storageUnavailable,
        ReportUnavailableReason.revisionChanged =>
          ExportRefusal.revisionChanged,
        ReportUnavailableReason.planningNotWired =>
          ExportRefusal.planningNotWired,
        ReportUnavailableReason.planningNotInstalled =>
          ExportRefusal.planningNotInstalled,
      });
    }
    final (kind, label, columns, records) = content;
    final Uint8List bytes = encodeCsv(
      columns: columns,
      meta: meta,
      records: records,
    );
    DeliveryOutcome outcome;
    try {
      outcome = await _delivery.deliver(
        name: 'jaizakat-$label-${_clock.today().toIso()}.csv',
        mediaType: ExportMediaType.csv,
        bytes: bytes,
      );
    } on Object {
      outcome = DeliveryOutcome.failed;
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
    await _exportHistory?.record(
      ExportHistoryEntry(
        kind: kind,
        outcome: outcome,
        warningAcknowledgedAtUtc: warningAcknowledgedAtUtc,
        createdAtUtc: _clock.nowUtc(),
      ),
    );
    return ExportAttempted(outcome);
  }

  /// The first overview state that is not pending. The subscription is
  /// released without waiting, as the 002 screens do: `firstWhere` would
  /// also wait for the shared projection runner to finish any rebuild and
  /// close before the report could be shown (T021).
  Future<OverviewState> _settledOverview(OverviewQuery query) {
    final settled = Completer<OverviewState>();
    late final StreamSubscription<OverviewState> subscription;
    void release() => unawaited(subscription.cancel());
    subscription = _ledger
        .watchOverview(query)
        .listen(
          (state) {
            if (state.pending || settled.isCompleted) return;
            settled.complete(state);
            release();
          },
          onError: (Object error, StackTrace stack) {
            if (settled.isCompleted) return;
            settled.completeError(error, stack);
            release();
          },
          onDone: () {
            if (!settled.isCompleted) {
              settled.completeError(const LedgerStoreUnavailable());
            }
          },
        );
    return settled.future;
  }

  static ReportUnavailableReason _planningReason(
    PlanningSourceUnavailable reason,
  ) => switch (reason) {
    PlanningSourceUnavailable.storageUnavailable =>
      ReportUnavailableReason.storageUnavailable,
    PlanningSourceUnavailable.notInstalled =>
      ReportUnavailableReason.planningNotInstalled,
  };

  /// Every page of [filter], or a restart signal when the ledger advanced.
  Future<_Collected> _collect(HistoryFilter filter) async {
    final entries = <OperationRevision>[];
    LedgerRevision? revision;
    HistoryCursor? cursor;
    do {
      final HistoryResult page;
      try {
        page = await _ledger.queryHistory(
          filter,
          cursor: cursor,
          pageSize: _historyPageSize,
        );
      } on Object {
        return const _Unavailable();
      }
      switch (page) {
        case HistoryUnavailable():
          return const _Unavailable();
        case HistoryRevisionChanged():
          return const _Restart();
        case HistoryPage(revision: final r, entries: final e, :final next):
          revision ??= r;
          entries.addAll(e);
          cursor = next;
      }
    } while (cursor != null);
    return _Entries(revision, entries);
  }

  static LedgerSummaryReport _summary(
    OverviewView overview,
    LedgerView view,
    List<OperationRevision> observations,
  ) {
    final aggregate = overview.aggregate;
    final issues = {
      ...overview.ledgerIssues,
      ...aggregate.wealthIssues,
      ...aggregate.selectionIssues,
    }.toList();
    final lastValuation = <AccountId, CalendarDate>{};
    for (final r in observations) {
      final observed = r.observation;
      if (observed == null || !r.isActive) continue;
      final date = r.effectiveDate.date;
      final seen = lastValuation[observed.accountId];
      if (seen == null || date.isAfter(seen)) {
        lastValuation[observed.accountId] = date;
      }
    }
    final lines = [
      for (final a in view.accounts)
        () {
          final id = a.account.id;
          final (selected, status) = switch (a.selectionValue) {
            SelectedAmount(:final amount) => (amount, SelectedStatus.selected),
            ExcludedByUser() => (null, SelectedStatus.excluded),
            UndecidedSelection() => (null, SelectedStatus.undecided),
            StaleSpecified() => (null, SelectedStatus.stale),
            SelectionBalanceUnknown() => (null, SelectedStatus.unknown),
            NoSelection() => (null, SelectedStatus.missing),
            ConflictingSelections() => (null, SelectedStatus.conflicting),
          };
          final balance = a.balance;
          return SummaryAccountLine(
            accountId: id,
            accountName: a.account.name,
            accountType: a.account.type,
            currency: a.account.currency,
            archived: a.account.archived,
            recordedAmount: balance is KnownBalance ? balance.amount : null,
            unknownReason: balance is UnknownBalance ? balance.reason : null,
            selectionMode: a.governingSelection?.mode,
            selectedAmount: selected,
            selectedStatus: status,
            lastValuationDate: lastValuation[id],
            issues: {
              for (final i in issues)
                if (i.subjects.contains(id.value)) i.code,
            }.toList(),
          );
        }(),
    ];
    return LedgerSummaryReport(
      revision: view.revision,
      asOf: view.asOf,
      selectionLabel: aggregate.selectionLabel,
      recordedWealth: aggregate.recordedWealth,
      selectedKnownSubtotal: aggregate.selectedKnownSubtotal,
      wealthComplete: aggregate.wealthComplete,
      selectionComplete: aggregate.selectionComplete,
      accounts: lines,
      excludedAccountIds: aggregate.excludedAccounts,
      undecidedAccountIds: [
        for (final l in lines)
          if (l.selectedStatus == SelectedStatus.undecided) l.accountId,
      ],
      issues: issues,
    );
  }

  /// The account effects of one current revision: an observation's target,
  /// or one line per account with a non-fee movement (a transfer's tracked
  /// endpoints), each fee on its payer's line. Signs become a direction
  /// and a magnitude; nothing is added.
  static List<HistoryReportLine> _historyLines(
    OperationRevision r,
    Map<AccountId, String> names,
    Map<String, String> categories,
  ) {
    HistoryReportLine line({
      AccountId? account,
      HistoryDirection? direction,
      Money? amount,
      Money? fee,
      String? counterpart,
    }) => HistoryReportLine(
      operationId: r.operationId,
      effectiveDate: r.effectiveDate,
      entryType: r.type,
      direction: direction,
      accountId: account,
      accountName: account == null ? null : names[account] ?? account.value,
      counterpartName: counterpart,
      amount: amount,
      fee: fee,
      categoryName: r.categoryId == null
          ? null
          : categories[r.categoryId] ?? r.categoryId,
      note: r.note,
      source: r.source,
      state: r.state,
    );

    final observed = r.observation;
    if (observed != null) {
      return [
        line(
          account: observed.accountId,
          direction: HistoryDirection.observed,
          amount: observed.target.isNegative ? null : observed.target,
        ),
      ];
    }
    String endpointName(TransferEndpoint e) => switch (e) {
      TrackedEndpoint(:final accountId) => names[accountId] ?? accountId.value,
      UntrackedEndpoint(:final label) => label,
    };
    String? counterpartOf(AccountId account) {
      final t = r.transfer;
      if (t == null) return null;
      if (t.source case TrackedEndpoint(:final accountId)
          when accountId == account) {
        return endpointName(t.destination);
      }
      if (t.destination case TrackedEndpoint(:final accountId)
          when accountId == account) {
        return endpointName(t.source);
      }
      return null;
    }

    final lines = <HistoryReportLine>[];
    final fees = <Movement>[];
    for (final m in r.movements) {
      if (m.role == MovementRole.fee) {
        fees.add(m);
        continue;
      }
      final magnitude = _magnitude(m.amount);
      lines.add(
        line(
          account: m.accountId,
          direction: m.amount.isNegative
              ? HistoryDirection.outgoing
              : HistoryDirection.incoming,
          amount: magnitude,
          counterpart: counterpartOf(m.accountId),
        ),
      );
    }
    for (final f in fees) {
      final fee = _magnitude(f.amount);
      final at = lines.indexWhere(
        (l) => l.accountId == f.accountId && l.fee == null,
      );
      if (at < 0) {
        lines.add(
          line(
            account: f.accountId,
            direction: HistoryDirection.outgoing,
            fee: fee,
          ),
        );
        continue;
      }
      final l = lines[at];
      lines[at] = line(
        account: l.accountId,
        direction: l.direction,
        amount: l.amount,
        fee: fee,
        counterpart: l.counterpartName,
      );
    }
    return lines.isEmpty ? [line()] : lines;
  }

  /// The non-negative magnitude, or null if it is not representable.
  static Money? _magnitude(Money amount) {
    if (!amount.isNegative) return amount;
    return switch (amount.negated()) {
      MoneyOk(:final value) => value,
      MoneyFailure() => null,
    };
  }
}
