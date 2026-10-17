/// Report read models (FR-020, FR-022, FR-023) and their CSV rows
/// (FR-021, data-model "CSV export columns").
///
/// - The ledger summary and history carry 002 values unchanged: totals
///   come from the 002 overview projection, never from arithmetic here.
/// - Payment and assessment lines carry 004 port values
///   (`planning_ports.dart`). A payment line has no amount still to be paid
///   and no total; `alsoRecordedAsSpending` flags a payment whose linked
///   002 expense already counts it. Every assessment line that is not both
///   certified and under an approved policy is provisional and carries the
///   selected-scope and provisional label keys (plus the unapproved-policy
///   key unless approved). The remaining amount after the user's
///   allocations is omitted while allocation rules are unapproved.
/// - Unknown values are null (CSV: an empty cell plus a status), never 0.
///
/// Models hold private text (account names, notes) and money, so they
/// keep the default `toString`. Pure Dart: no Flutter, IO or network
/// dependency.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/aggregation.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import '../../zakat/application/planning_models.dart'
    show provisionalLabelKey, selectedScopeLabelKey, unapprovedPolicyLabelKey;
import '../../zakat/application/planning_ports.dart';
import 'csv_writer.dart';

/// Exportable reports; the names are the `export_history.kind` codes.
enum ExportKind { csvSummary, csvHistory, csvPayments }

// ---------------------------------------------------------------------------
// Ledger summary

/// What an account's selection contributes as of the summary date
/// (`selected_status`).
enum SelectedStatus {
  selected,
  excluded,
  undecided,

  /// A specified amount whose balance changed since confirmation.
  stale,

  /// Full or specified, but the owned balance is unknown.
  unknown,

  /// No selection covers the date.
  missing,
  conflicting,
}

/// One account as of the summary date.
final class SummaryAccountLine {
  SummaryAccountLine({
    required this.accountId,
    required this.accountName,
    required this.accountType,
    required this.currency,
    required this.archived,
    required this.recordedAmount,
    required this.unknownReason,
    required this.selectionMode,
    required this.selectedAmount,
    required this.selectedStatus,
    required this.lastValuationDate,
    required List<ReviewIssueCode> issues,
  }) : issues = List.unmodifiable(issues);

  final AccountId accountId;

  /// Private text.
  final String accountName;
  final AccountType accountType;
  final Currency currency;
  final bool archived;

  /// The owned balance at the close of the date; null when unknown.
  final Money? recordedAmount;
  final UnknownBalanceReason? unknownReason;

  /// The governing selection's mode; null without one.
  final SelectionMode? selectionMode;

  /// The selected amount; null unless [selectedStatus] is `selected`. An
  /// exclusion is the user's deliberate zero, reported by its status.
  final Money? selectedAmount;
  final SelectedStatus selectedStatus;

  /// The latest active valuation or reconciliation on or before the date.
  final CalendarDate? lastValuationDate;

  /// Issue codes naming this account.
  final List<ReviewIssueCode> issues;
}

/// The 002 summary as of [asOf], read at one ledger revision.
final class LedgerSummaryReport {
  LedgerSummaryReport({
    required this.revision,
    required this.asOf,
    required this.selectionLabel,
    required Map<String, Money> recordedWealth,
    required Map<String, Money> selectedKnownSubtotal,
    required this.wealthComplete,
    required this.selectionComplete,
    required List<SummaryAccountLine> accounts,
    required List<AccountId> excludedAccountIds,
    required List<AccountId> undecidedAccountIds,
    required List<ReviewIssue> issues,
  }) : recordedWealth = Map.unmodifiable(recordedWealth),
       selectedKnownSubtotal = Map.unmodifiable(selectedKnownSubtotal),
       accounts = List.unmodifiable(accounts),
       excludedAccountIds = List.unmodifiable(excludedAccountIds),
       undecidedAccountIds = List.unmodifiable(undecidedAccountIds),
       issues = List.unmodifiable(issues);

  final LedgerRevision revision;
  final CalendarDate asOf;

  /// "Based on the assets and amounts you selected."
  final SelectionLabel selectionLabel;

  /// Known recorded wealth per currency code (002 aggregate).
  final Map<String, Money> recordedWealth;

  /// Known selected amounts per currency code; a labelled subtotal unless
  /// [selectionComplete].
  final Map<String, Money> selectedKnownSubtotal;
  final bool wealthComplete;
  final bool selectionComplete;

  /// Every account, ordered by ID.
  final List<SummaryAccountLine> accounts;
  final List<AccountId> excludedAccountIds;
  final List<AccountId> undecidedAccountIds;

  /// Ledger, wealth and selection review items.
  final List<ReviewIssue> issues;
}

// ---------------------------------------------------------------------------
// History

/// The effect of a history line on its account.
enum HistoryDirection {
  incoming,
  outgoing,

  /// A valuation or reconciliation: an observed absolute value.
  observed,
}

/// One account effect of one operation's current revision. A transfer has
/// one line per tracked endpoint; a fee is carried on its payer's line.
final class HistoryReportLine {
  const HistoryReportLine({
    required this.operationId,
    required this.effectiveDate,
    required this.entryType,
    required this.direction,
    required this.accountId,
    required this.accountName,
    required this.counterpartName,
    required this.amount,
    required this.fee,
    required this.categoryName,
    required this.note,
    required this.source,
    required this.state,
  });

  final OperationId operationId;
  final EffectiveDate effectiveDate;
  final EntryType entryType;
  final HistoryDirection? direction;
  final AccountId? accountId;

  /// Private text.
  final String? accountName;

  /// The other transfer endpoint (account name or untracked label).
  final String? counterpartName;

  /// A non-negative magnitude in the account's currency; null for a
  /// fee-only line.
  final Money? amount;
  final Money? fee;
  final String? categoryName;

  /// Private text.
  final String? note;
  final EntrySource source;
  final RecordState state;
}

/// History lines in 002 display order, read at one ledger revision.
final class HistoryReport {
  HistoryReport({
    required this.revision,
    required List<HistoryReportLine> lines,
  }) : lines = List.unmodifiable(lines);

  final LedgerRevision revision;
  final List<HistoryReportLine> lines;
}

// ---------------------------------------------------------------------------
// Payments (004)

/// One 004 payment record. There is deliberately no amount still to be
/// paid and no balance (FR-023).
final class PaymentReportLine {
  PaymentReportLine({
    required this.paymentId,
    required this.state,
    required this.amount,
    required this.effectiveDate,
    required List<String> linkedAssessmentIds,
    required this.receiptAttached,
    required this.alsoRecordedAsSpending,
    required this.linkedExpenseVoided,
    required this.ledgerLink,
    required this.linkedOperationId,
    required this.advancePaymentReview,
    required this.note,
  }) : linkedAssessmentIds = List.unmodifiable(linkedAssessmentIds);

  /// Copies a port view. Linked assessments are the active allocations'
  /// snapshots, in order, without repeats.
  factory PaymentReportLine.fromView(PaymentRecordView view) {
    final active = [
      for (final a in view.allocations)
        if (a.state == AllocationState.active) a,
    ];
    return PaymentReportLine(
      paymentId: view.paymentId,
      state: view.state,
      amount: view.amount,
      effectiveDate: view.effectiveDate,
      linkedAssessmentIds: {for (final a in active) a.snapshotId}.toList(),
      receiptAttached: view.receiptAttached,
      alsoRecordedAsSpending: view.reflectedInBalances,
      linkedExpenseVoided: view.linkedExpenseVoided,
      ledgerLink: view.ledgerLink,
      linkedOperationId: view.linkedOperationId,
      advancePaymentReview: active.any((a) => a.advancePaymentReview),
      note: view.note,
    );
  }

  final String paymentId;
  final PaymentState state;
  final Money amount;
  final EffectiveDate effectiveDate;
  final List<String> linkedAssessmentIds;
  final bool receiptAttached;

  /// The linked 002 expense is active, so 002 spending already counts this
  /// payment; reports never add it again.
  final bool alsoRecordedAsSpending;
  final bool linkedExpenseVoided;
  final PaymentLedgerLink ledgerLink;
  final OperationId? linkedOperationId;

  /// An active allocation predates its estimate's anniversary (DEB-03).
  final bool advancePaymentReview;

  /// Private text.
  final String? note;
}

final class PaymentHistoryReport {
  PaymentHistoryReport({
    required this.ledgerRevision,
    required this.planningRevision,
    required List<PaymentReportLine> lines,
  }) : lines = List.unmodifiable(lines);

  factory PaymentHistoryReport.fromPage(PaymentHistoryPage page) =>
      PaymentHistoryReport(
        ledgerRevision: page.ledgerRevision,
        planningRevision: page.planningRevision,
        lines: [for (final p in page.payments) PaymentReportLine.fromView(p)],
      );

  final LedgerRevision ledgerRevision;
  final int planningRevision;

  /// Effective date, then payment ID (004 order).
  final List<PaymentReportLine> lines;
}

// ---------------------------------------------------------------------------
// Assessments (004)

/// A label an assessment line must show (004 "Presentation and wording").
enum AssessmentLabel {
  /// "Based on the assets and amounts you selected."
  selectedScope,

  /// A provisional planning estimate, not a ruling.
  provisional,

  /// The line's policy is not approved by a qualified reviewer.
  unapprovedPolicy,
}

/// One saved 004 assessment as reported (FR-022): always attributed to its
/// policy, labelled, and provisional unless certified under an approved
/// policy.
final class AssessmentReportLine {
  AssessmentReportLine._(this._view, List<String> labelKeys)
    : labelKeys = List.unmodifiable(labelKeys);

  /// Copies a port view, adding any required label key the view lacks.
  factory AssessmentReportLine.fromView(AssessmentReportView view) {
    final provisional = _provisional(view);
    final keys = <String>[...view.labelKeys];
    for (final key in [
      if (provisional) selectedScopeLabelKey,
      if (provisional) provisionalLabelKey,
      if (view.policyStatus != PolicyApprovalStatus.approved)
        unapprovedPolicyLabelKey,
    ]) {
      if (!keys.contains(key)) keys.add(key);
    }
    return AssessmentReportLine._(view, keys);
  }

  static bool _provisional(AssessmentReportView v) =>
      !(v.isCertified && v.policyStatus == PolicyApprovalStatus.approved);

  final AssessmentReportView _view;

  /// 004 label keys plus any required one the source left out.
  final List<String> labelKeys;

  /// [labelKeys] as the reports-owned labels the screens render, in order
  /// (presentation reads no 004 label key; T021). A key this build does not
  /// know is left out: the required three are always known.
  List<AssessmentLabel> get labels => [
    for (final key in labelKeys)
      ?switch (key) {
        selectedScopeLabelKey => AssessmentLabel.selectedScope,
        provisionalLabelKey => AssessmentLabel.provisional,
        unapprovedPolicyLabelKey => AssessmentLabel.unapprovedPolicy,
        _ => null,
      },
  ];

  /// True unless certified under an approved policy: true for every
  /// assessment in this increment.
  bool get provisional => _provisional(_view);

  String get snapshotId => _view.snapshotId;
  String? get supersedesSnapshotId => _view.supersedesSnapshotId;
  String? get supersededBySnapshotId => _view.supersededBySnapshotId;
  String? get withdrawnReason => _view.withdrawnReason;
  String get policyId => _view.policyId;
  PolicyApprovalStatus get policyStatus => _view.policyStatus;
  bool get isCertified => _view.isCertified;
  String get conventionId => _view.conventionId;
  PlanningDate get anniversary => _view.anniversary;
  PlanningDate? get hawlStart => _view.hawlStart;
  String? get evidence => _view.evidence;
  String? get policyStatusCode => _view.policyStatusCode;
  String get displayStatus => _view.displayStatus;
  List<String> get reasons => _view.reasons;
  List<String> get inputIssues => _view.inputIssues;
  List<ScopeLineView> get scope => _view.scope;
  List<BenchmarkEvidenceView> get benchmarks => _view.benchmarks;
  List<FxEvidenceUsedView> get fxRates => _view.fxRates;
  AmountView get base => _view.base;
  Money? get threshold => _view.threshold;
  AmountKind get amountKind => _view.amountKind;

  /// A provisional or illustrative planning estimate (see [amountKind]);
  /// never a certified result or a sum the user must pay.
  Money? get amount => _view.amount;
  bool get wasRounded => _view.wasRounded;
  String get formulaKey => _view.formulaKey;
  String get inputsDigest => _view.inputsDigest;

  /// The user's own allocations to this estimate.
  Money? get allocatedTotal => _view.allocatedTotal;

  /// Null while allocation rules are unapproved (D-03), as in this
  /// increment; otherwise still shown only as "remaining after your
  /// allocations (provisional)".
  Money? get remainingAfterAllocations => _view.allocationRulesApproved
      ? _view.remainingAfterUserAllocations
      : null;
}

final class AssessmentReport {
  AssessmentReport({
    required this.planningRevision,
    required List<AssessmentReportLine> lines,
  }) : lines = List.unmodifiable(lines);

  final int planningRevision;

  /// Anniversary, then snapshot ID (004 order).
  final List<AssessmentReportLine> lines;
}

// ---------------------------------------------------------------------------
// CSV rows

String _short(String id) => id.length <= 8 ? id : id.substring(0, 8);

String _yesNo(bool value) => value ? 'yes' : 'no';

CsvCell _plain(String code) => CsvCell.text(code);

/// Amount cell and its status: a negative balance is never written as a
/// magnitude without its sign, so it is empty with status `negative`.
(CsvCell, String) _signedAmount(Money? amount, String knownStatus) =>
    switch (amount) {
      null => (CsvCell.empty, 'unknown'),
      final m when m.isNegative => (CsvCell.empty, 'negative'),
      final m => (CsvCell.amount(m), knownStatus),
    };

/// `selection` total rows, `account` rows and `issue` rows of `csvSummary`.
List<CsvRecord> summaryCsvRecords(LedgerSummaryReport report) {
  final asOf = CsvCell.date(report.asOf);
  final currencies = {
    ...report.recordedWealth.keys,
    ...report.selectedKnownSubtotal.keys,
  }.toList()..sort();
  return [
    for (final code in currencies)
      () {
        final (recorded, recordedStatus) = _signedAmount(
          report.recordedWealth[code],
          report.wealthComplete ? 'complete' : 'incomplete',
        );
        final (selected, selectedStatus) = _signedAmount(
          report.selectedKnownSubtotal[code],
          report.selectionComplete ? 'complete' : 'incomplete',
        );
        return CsvRecord(CsvRecordType.selection, {
          'key': _plain('totals'),
          'currency': _plain(code),
          'recorded_amount': recorded,
          'recorded_status': _plain(recordedStatus),
          'selected_amount': selected,
          'selected_status': _plain(selectedStatus),
          'as_of': asOf,
        });
      }(),
    for (final a in report.accounts)
      () {
        final (recorded, recordedStatus) = _signedAmount(
          a.recordedAmount,
          'known',
        );
        final (selected, _) = _signedAmount(a.selectedAmount, '');
        return CsvRecord(CsvRecordType.account, {
          'account_id_short': _plain(_short(a.accountId.value)),
          'account_name': CsvCell.text(a.accountName),
          'account_type': _plain(a.accountType.name),
          'currency': _plain(a.currency.code),
          'recorded_amount': recorded,
          'recorded_status': _plain(recordedStatus),
          if (a.selectionMode case final mode?)
            'selection_mode': _plain(mode.name),
          'selected_amount': selected,
          'selected_status': _plain(
            a.selectedAmount != null && a.selectedAmount!.isNegative
                ? 'negative'
                : a.selectedStatus.name,
          ),
          'as_of': asOf,
          if (a.lastValuationDate case final date?)
            'last_valuation_date': CsvCell.date(date),
          'issues': _plain(a.issues.map((i) => i.name).join(' ')),
        });
      }(),
    for (final issue in report.issues)
      CsvRecord(CsvRecordType.issue, {
        'key': _plain(issue.code.name),
        'value': _plain(issue.subjects.map(_short).join(' ')),
      }),
  ];
}

String _direction(HistoryDirection d) => switch (d) {
  HistoryDirection.incoming => 'in',
  HistoryDirection.outgoing => 'out',
  HistoryDirection.observed => 'observed',
};

String _revisionState(RecordState s) => switch (s) {
  RecordState.confirmed => 'active',
  RecordState.voided => 'void',
};

/// `entry` rows of `csvHistory`.
List<CsvRecord> historyCsvRecords(HistoryReport report) => [
  for (final l in report.lines)
    CsvRecord(CsvRecordType.entry, {
      'effective_date': CsvCell.date(l.effectiveDate.date),
      'date_precision': _plain(l.effectiveDate.precision.name),
      'entry_type': _plain(l.entryType.name),
      if (l.direction case final d?) 'direction': _plain(_direction(d)),
      if (l.accountName case final name?) 'account_name': CsvCell.text(name),
      if (l.counterpartName case final name?)
        'counterpart_account_name': CsvCell.text(name),
      if ((l.amount ?? l.fee)?.currency case final currency?)
        'currency': _plain(currency.code),
      if (l.amount case final amount?) 'amount': CsvCell.amount(amount),
      if (l.fee case final fee?) 'fee_amount': CsvCell.amount(fee),
      if (l.categoryName case final category?)
        'category': CsvCell.text(category),
      if (l.note case final note?) 'note': CsvCell.text(note),
      'source': _plain(l.source.name),
      'revision_state': _plain(_revisionState(l.state)),
      'operation_id_short': _plain(_short(l.operationId.value)),
    }),
];

/// `payment` rows of `csvPayments`.
List<CsvRecord> paymentCsvRecords(PaymentHistoryReport report) => [
  for (final p in report.lines)
    CsvRecord(CsvRecordType.payment, {
      'payment_id_short': _plain(_short(p.paymentId)),
      'effective_date': CsvCell.date(p.effectiveDate.date),
      'date_precision': _plain(p.effectiveDate.precision.name),
      'currency': _plain(p.amount.currency.code),
      'amount': CsvCell.amount(p.amount),
      'payment_state': _plain(switch (p.state) {
        PaymentState.confirmed => 'confirmed',
        PaymentState.voided => 'void',
      }),
      'linked_assessment_short': _plain(
        p.linkedAssessmentIds.map(_short).join(' '),
      ),
      'receipt_attached': _plain(_yesNo(p.receiptAttached)),
      'also_recorded_as_spending': _plain(_yesNo(p.alsoRecordedAsSpending)),
      'linked_expense_voided': _plain(_yesNo(p.linkedExpenseVoided)),
      'ledger_link': _plain(p.ledgerLink.name),
      if (p.linkedOperationId case final id?)
        'operation_id_short': _plain(_short(id.value)),
      'advance_payment_review': _plain(_yesNo(p.advancePaymentReview)),
      if (p.note case final note?) 'note': CsvCell.text(note),
    }),
];
