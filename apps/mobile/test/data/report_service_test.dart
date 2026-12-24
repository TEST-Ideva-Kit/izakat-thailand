// 005 T019: the report service over the 002 queries (real encrypted
// database seeded through `LedgerService`) and the 004 report ports (fakes
// with 004's types), plus the in-memory CSV export through the delivery
// port with outcome-only `export_history` rows. Synthetic data only; every
// assessment is a provisional planning estimate under an UNAPPROVED policy.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';
import 'package:mobile/features/recovery/adapters/app_private_delivery.dart';
import 'package:mobile/features/recovery/application/ports.dart';
import 'package:mobile/features/reports/application/report_service.dart';
import 'package:mobile/features/reports/data/export_history_store.dart';
import 'package:mobile/features/reports/domain/csv_writer.dart';
import 'package:mobile/features/reports/domain/report_models.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/planning_ports.dart';

import '../fixtures/ledger_cases.dart';
import '../support/fake_recovery_ports.dart';
import '../support/fake_report_sources.dart';
import '../support/ledger_harness.dart';
import '../support/service_harness.dart';

/// A store whose session can be "locked" (null).
final class _LockableStore implements LedgerStoreAccess {
  _LockableStore(this.inner);

  final TestStore inner;
  bool locked = false;

  @override
  LedgerSession? get session => locked ? null : inner.session;
}

/// Keeps the handed-over buffer itself (not a copy) to check zero-filling.
final class _RetainingDelivery implements ExportDeliveryPort {
  Uint8List? handed;
  List<int>? copyAtHandOver;

  @override
  Future<DeliveryOutcome> deliver({
    required String name,
    required ExportMediaType mediaType,
    required Uint8List bytes,
  }) async {
    handed = bytes;
    copyAtHandOver = List.of(bytes);
    return DeliveryOutcome.delivered;
  }
}

final class _ThrowingDelivery implements ExportDeliveryPort {
  @override
  Future<DeliveryOutcome> deliver({
    required String name,
    required ExportMediaType mediaType,
    required Uint8List bytes,
  }) async => throw const FileSystemException('synthetic');
}

/// Strict RFC 4180 parse of a UTF-8 CSV with a BOM and CRLF records.
List<List<String>> _parseCsv(Uint8List bytes) {
  expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
  final text = utf8.decode(bytes.sublist(3));
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var i = 0;
  var quoted = false;
  while (i < text.length) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        quoted = false;
      } else {
        field.write(c);
      }
      i++;
      continue;
    }
    if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      row.add(field.toString());
      field.clear();
    } else if (c == '\r') {
      expect(text[i + 1], '\n');
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
      i++;
    } else {
      expect(c, isNot('\n'), reason: 'bare LF');
      field.write(c);
    }
    i++;
  }
  expect(row, isEmpty, reason: 'last record ends in CRLF');
  return rows;
}

/// Rows of [type] as column-ID maps.
List<Map<String, String>> _records(List<List<String>> rows, String type) {
  final header = rows.first;
  return [
    for (final r in rows.skip(1))
      if (r.first == type) {for (final (i, id) in header.indexed) id: r[i]},
  ];
}

ExportMeta _meta({CalendarDate? asOf}) => ExportMeta(
  scopeStatement: 'Based on user-selected inputs only.',
  selectionLabel: 'Based on the assets and amounts you selected.',
  generatedAtUtc: fixedClock(),
  asOf: asOf ?? day(3, 20),
  language: 'en',
  appVersion: '0.1.0-test',
  prototype: true,
  prototypeNotice: 'synthetic-data prototype; not a Zakat determination',
  encryptionNotice: 'none — this file is not an encrypted backup',
);

final DateTime _ackAt = DateTime.utc(2026, 4, 1, 8, 59);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TempDataset ds;
  late TestStore inner;
  late _LockableStore store;
  late LedgerService ledger;
  late LedgerExportHistoryLog exportLog;
  late FakeDelivery delivery;

  ReportService service({
    PaymentHistorySource? payments,
    AssessmentReportSource? assessments,
    ExportDeliveryPort? port,
    int historyPageSize = 200,
  }) => ReportService(
    ledger: ledger,
    clock: FixedClock(),
    payments: payments,
    assessments: assessments,
    delivery: port ?? delivery,
    exportHistory: exportLog,
    historyPageSize: historyPageSize,
  );

  Future<CommandReceipt> ok(String id, CommandPayload payload) async {
    final result = await ledger.submit(
      LedgerCommand(
        id: CommandId(id),
        expectedRevision: await ledger.currentRevision(),
        payload: payload,
      ),
    );
    expect(result, isA<Committed>(), reason: describeResult(result));
    return (result as Committed).receipt;
  }

  /// Story 5 seed: 340,000 cash (full), 120,000 fund (undecided, valued on
  /// 15 March) and 9,000 stocks (excluded) on 1 March: recorded wealth
  /// 469,000 and a known selected subtotal 340,000, incomplete. Later
  /// entries (after the 20 March summary date) feed the history.
  setUp(() async {
    ds = await TempDataset.create('izakat_t019_');
    inner = TestStore(ds);
    await inner.open();
    store = _LockableStore(inner);
    ledger = LedgerService(
      store: store,
      clock: FixedClock(),
      ids: CounterIds(),
    );
    exportLog = LedgerExportHistoryLog(store);
    delivery = FakeDelivery();
    for (final (id, type, whole, mode) in [
      ('cash', 'cash', 340000, SelectionMode.full),
      ('fund', 'investment', 120000, SelectionMode.undecided),
      ('stocks', 'investment', 9000, SelectionMode.excluded),
    ]) {
      await ok(
        'acc_$id',
        CreateAccountPayload(
          accountId: AccountId(id),
          name: 'Synthetic $id',
          typeCode: type,
          currencyCode: 'THB',
        ),
      );
      await ok(
        'open_$id',
        OpeningPayload(
          accountId: AccountId(id),
          amount: baht(whole),
          effectiveDate: on(3, 1),
        ),
      );
      await ok(
        'sel_$id',
        ConfirmSelectionPayload(
          selectionId: 'sel_$id',
          accountId: AccountId(id),
          effectiveDate: on(3, 1),
          mode: mode,
        ),
      );
    }
    await ok(
      'val_fund',
      ObservationPayload(
        accountId: const AccountId('fund'),
        target: baht(120000),
        kind: ObservationKind.valuation,
        effectiveDate: on(3, 15),
      ),
    );
    expect(
      await ledger.saveCategory(id: 'food', name: 'Synthetic food'),
      LocalWriteResult.saved,
    );
    await ok(
      'lunch',
      EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: baht(1250),
        effectiveDate: on(3, 25),
        categoryId: 'food',
        note: '=Synthetic lunch',
      ),
    );
    await ok(
      'gift',
      EntryPayload(
        type: RoutineEntryType.income,
        accountId: const AccountId('cash'),
        amount: baht(500),
        effectiveDate: on(3, 26),
      ),
    );
    await ok(
      'dca',
      TransferPayload(
        source: const TrackedEndpoint(AccountId('cash')),
        destination: const TrackedEndpoint(AccountId('fund')),
        sourceAmount: baht(5000),
        fee: baht(10),
        feeAccountId: const AccountId('cash'),
        effectiveDate: on(3, 27),
      ),
    );
    await ok(
      'void_gift',
      const VoidOperationPayload(
        operationId: OperationId('gift'),
        baseRevision: 1,
        reason: 'Entered twice',
      ),
    );
  });

  tearDown(() async {
    await inner.close();
    await ds.delete();
  });

  group('ledger summary (002 projections)', () {
    test('recorded wealth 469,000 and the selected subtotal 340,000, '
        'incomplete and labelled, with exclusions, undecided accounts and '
        'valuation dates', () async {
      final result = await service().readSummary(
        asOf: day(3, 20),
        reportingCurrency: thb,
      );
      final summary = (result as ReportReady<LedgerSummaryReport>).report;
      expect(summary.asOf, day(3, 20));
      expect(summary.revision, await ledger.currentRevision());
      expect(summary.recordedWealth, {'THB': baht(469000)});
      expect(summary.wealthComplete, isTrue);
      expect(summary.selectedKnownSubtotal, {'THB': baht(340000)});
      expect(summary.selectionComplete, isFalse);
      expect(summary.selectionLabel, SelectionLabel.userSelected);
      expect(summary.excludedAccountIds, [const AccountId('stocks')]);
      expect(summary.undecidedAccountIds, [const AccountId('fund')]);
      expect(
        summary.issues.map((i) => i.code),
        contains(ReviewIssueCode.undecidedSelection),
      );

      SummaryAccountLine line(String id) =>
          summary.accounts.singleWhere((a) => a.accountId == AccountId(id));
      expect(summary.accounts.map((a) => a.accountId.value), [
        'cash',
        'fund',
        'stocks',
      ]);
      final cash = line('cash');
      expect(cash.accountName, 'Synthetic cash');
      expect(cash.recordedAmount, baht(340000));
      expect(cash.selectionMode, SelectionMode.full);
      expect(cash.selectedAmount, baht(340000));
      expect(cash.selectedStatus, SelectedStatus.selected);
      expect(cash.lastValuationDate, isNull);
      final fund = line('fund');
      expect(fund.recordedAmount, baht(120000));
      expect(fund.selectionMode, SelectionMode.undecided);
      expect(fund.selectedAmount, isNull, reason: 'undecided is never 0');
      expect(fund.selectedStatus, SelectedStatus.undecided);
      expect(fund.lastValuationDate, day(3, 15));
      expect(fund.issues, [ReviewIssueCode.undecidedSelection]);
      final stocks = line('stocks');
      expect(stocks.selectionMode, SelectionMode.excluded);
      expect(stocks.selectedStatus, SelectedStatus.excluded);
      expect(stocks.recordedAmount, baht(9000));
    });

    test('a valuation after the as-of date is not shown; balances follow '
        'the date', () async {
      final summary = ((await service().readSummary(
        asOf: day(3, 10),
        reportingCurrency: thb,
      )) as ReportReady<LedgerSummaryReport>).report;
      expect(
        summary.accounts.every((a) => a.lastValuationDate == null),
        isTrue,
      );
      final later = ((await service().readSummary(
        asOf: day(3, 31),
        reportingCurrency: thb,
      )) as ReportReady<LedgerSummaryReport>).report;
      // 469,000 - 1,250 lunch - 10 fee; the voided gift and the transfer
      // principal leave the total unchanged. Totals come from 002.
      expect(later.recordedWealth, {'THB': baht(467740)});
    });

    test('the summary CSV rows: totals, account lines and issues; unknown '
        'or undecided values are empty with a status, never 0', () async {
      final summary = ((await service().readSummary(
        asOf: day(3, 20),
        reportingCurrency: thb,
      )) as ReportReady<LedgerSummaryReport>).report;
      final rows = _parseCsv(
        encodeCsv(
          columns: csvSummaryColumns,
          meta: _meta(),
          records: summaryCsvRecords(summary),
        ),
      );
      expect(rows.first, [...csvLeadingColumns, ...csvSummaryColumns]);
      final totals = _records(rows, 'selection').single;
      expect(totals['key'], 'totals');
      expect(totals['currency'], 'THB');
      expect(totals['recorded_amount'], '469000.00');
      expect(totals['recorded_status'], 'complete');
      expect(totals['selected_amount'], '340000.00');
      expect(totals['selected_status'], 'incomplete');
      expect(totals['as_of'], '2026-03-20');
      final accounts = _records(rows, 'account');
      expect(accounts.map((a) => a['account_name']), [
        'Synthetic cash',
        'Synthetic fund',
        'Synthetic stocks',
      ]);
      final fund = accounts[1];
      expect(fund['account_id_short'], 'fund');
      expect(fund['account_type'], 'investment');
      expect(fund['recorded_amount'], '120000.00');
      expect(fund['recorded_status'], 'known');
      expect(fund['selection_mode'], 'undecided');
      expect(fund['selected_amount'], '');
      expect(fund['selected_status'], 'undecided');
      expect(fund['last_valuation_date'], '2026-03-15');
      expect(fund['issues'], 'undecidedSelection');
      expect(accounts[2]['selected_status'], 'excluded');
      expect(accounts[2]['selection_mode'], 'excluded');
      final issues = _records(rows, 'issue');
      expect(
        issues.map((i) => (i['key'], i['value'])),
        contains(('undecidedSelection', 'fund')),
      );
    });
  });

  group('history (002 queryHistory)', () {
    Future<List<OperationId>> directIds(HistoryFilter filter) async {
      final ids = <OperationId>[];
      HistoryCursor? cursor;
      do {
        final page = await ledger.queryHistory(
          filter,
          cursor: cursor,
          pageSize: 2,
        ) as HistoryPage;
        ids.addAll(page.entries.map((e) => e.operationId));
        cursor = page.next;
      } while (cursor != null);
      return ids;
    }

    test('lists every page of queryHistory in its order, with the same '
        'filters', () async {
      for (final filter in [
        HistoryFilter(),
        HistoryFilter(includeVoided: true),
        HistoryFilter(accountIds: {const AccountId('fund')}),
        HistoryFilter(types: {EntryType.expense, EntryType.income}),
        HistoryFilter(from: day(3, 20), to: day(3, 26), includeVoided: true),
        HistoryFilter(categoryIds: {'food'}),
      ]) {
        final report = ((await service(
          historyPageSize: 2,
        ).readHistory(filter)) as ReportReady<HistoryReport>).report;
        expect(report.revision, await ledger.currentRevision());
        final ids = <OperationId>[];
        for (final l in report.lines) {
          if (ids.isEmpty || ids.last != l.operationId) ids.add(l.operationId);
        }
        expect(ids, await directIds(filter), reason: filter.fingerprint);
      }
    });

    test('entry lines carry type, direction, magnitude, fee, category, '
        'note, source and state', () async {
      final report = ((await service().readHistory(
        HistoryFilter(includeVoided: true),
      )) as ReportReady<HistoryReport>).report;
      HistoryReportLine one(String id) =>
          report.lines.singleWhere((l) => l.operationId == OperationId(id));
      final lunch = one('lunch');
      expect(lunch.entryType, EntryType.expense);
      expect(lunch.direction, HistoryDirection.outgoing);
      expect(lunch.amount, baht(1250));
      expect(lunch.accountName, 'Synthetic cash');
      expect(lunch.categoryName, 'Synthetic food');
      expect(lunch.note, '=Synthetic lunch');
      expect(lunch.source, EntrySource.manual);
      expect(lunch.state, RecordState.confirmed);
      expect(lunch.effectiveDate.date, day(3, 25));

      final gift = one('gift');
      expect(gift.state, RecordState.voided);
      expect(gift.direction, HistoryDirection.incoming);

      final dca = report.lines
          .where((l) => l.operationId == const OperationId('dca'))
          .toList();
      expect(dca.map((l) => (l.accountName, l.direction, l.amount, l.fee)), [
        ('Synthetic cash', HistoryDirection.outgoing, baht(5000), baht(10)),
        ('Synthetic fund', HistoryDirection.incoming, baht(5000), null),
      ]);
      expect(dca.map((l) => l.counterpartName), [
        'Synthetic fund',
        'Synthetic cash',
      ]);

      final valuation = one('val_fund');
      expect(valuation.entryType, EntryType.valuation);
      expect(valuation.direction, HistoryDirection.observed);
      expect(valuation.amount, baht(120000));
      expect(valuation.accountName, 'Synthetic fund');

      final rows = _parseCsv(
        encodeCsv(
          columns: csvHistoryColumns,
          meta: _meta(),
          records: historyCsvRecords(report),
        ),
      );
      final entries = _records(rows, 'entry');
      expect(entries, hasLength(report.lines.length));
      final lunchRow = entries.singleWhere(
        (e) => e['operation_id_short'] == 'lunch',
      );
      expect(lunchRow['effective_date'], '2026-03-25');
      expect(lunchRow['date_precision'], 'dateOnly');
      expect(lunchRow['entry_type'], 'expense');
      expect(lunchRow['direction'], 'out');
      expect(lunchRow['currency'], 'THB');
      expect(lunchRow['amount'], '1250.00');
      expect(lunchRow['fee_amount'], '');
      expect(lunchRow['category'], 'Synthetic food');
      expect(lunchRow['note'], "'=Synthetic lunch", reason: 'formula guard');
      expect(lunchRow['source'], 'manual');
      expect(lunchRow['revision_state'], 'active');
      final giftRow = entries.singleWhere(
        (e) => e['operation_id_short'] == 'gift',
      );
      expect(giftRow['revision_state'], 'void');
      expect(giftRow['direction'], 'in');
      final dcaCash = entries.firstWhere(
        (e) => e['operation_id_short'] == 'dca',
      );
      expect(dcaCash['fee_amount'], '10.00');
      expect(dcaCash['counterpart_account_name'], 'Synthetic fund');
    });
  });

  group('payment history (004 PaymentHistorySource, fake)', () {
    test('without a wired source the section is "available after Zakat '
        'planning"', () async {
      expect(
        await service().readPayments(const PaymentHistoryQuery()),
        isA<ReportUnavailable<PaymentHistoryReport>>().having(
          (r) => r.reason,
          'reason',
          ReportUnavailableReason.planningNotWired,
        ),
      );
    });

    test('source unavailability maps to a code', () async {
      for (final (reason, expected) in [
        (
          PlanningSourceUnavailable.notInstalled,
          ReportUnavailableReason.planningNotInstalled,
        ),
        (
          PlanningSourceUnavailable.storageUnavailable,
          ReportUnavailableReason.storageUnavailable,
        ),
      ]) {
        final result = await service(
          payments: FakePaymentHistorySource(PaymentHistoryUnavailable(reason)),
        ).readPayments(const PaymentHistoryQuery());
        expect((result as ReportUnavailable).reason, expected);
        expect('$result', 'ReportUnavailable(${expected.name})');
      }
    });

    test('payments are listed with their fields and the query passes '
        'through', () async {
      final source = FakePaymentHistorySource(
        fakePaymentPage([
          fakePayment(
            'pay_linked_expense',
            satangs: 125000,
            date: day(2, 1),
            link: PaymentLedgerLink.existingExpense,
            linkedOperationId: 'lunch',
            reflectedInBalances: true,
            receiptAttached: true,
            allocations: const [],
          ),
          fakePayment(
            'pay_allocated',
            satangs: 50000,
            date: day(2, 3),
            note: 'Synthetic note',
            allocations: [
              PaymentAllocationView(
                snapshotId: 'snap_a',
                amount: baht(300),
                state: AllocationState.active,
                advancePaymentReview: true,
              ),
              PaymentAllocationView(
                snapshotId: 'snap_old',
                amount: baht(200),
                state: AllocationState.withdrawn,
                advancePaymentReview: false,
              ),
            ],
          ),
          fakePayment('pay_void', state: PaymentState.voided),
        ]),
      );
      final query = PaymentHistoryQuery(
        from: day(1, 1),
        to: day(3, 1),
        includeVoided: true,
      );
      final report = ((await service(
        payments: source,
      ).readPayments(query)) as ReportReady<PaymentHistoryReport>).report;
      expect(source.queries.single, same(query));
      expect(report.ledgerRevision, LedgerRevision(7));
      expect(report.planningRevision, 3);
      expect(report.lines.map((l) => l.paymentId), [
        'pay_linked_expense',
        'pay_allocated',
        'pay_void',
      ]);
      final linked = report.lines[0];
      expect(linked.amount, Money(thb, minorUnits: 125000));
      expect(linked.effectiveDate.date, day(2, 1));
      expect(linked.alsoRecordedAsSpending, isTrue);
      expect(linked.receiptAttached, isTrue);
      expect(linked.ledgerLink, PaymentLedgerLink.existingExpense);
      expect(linked.linkedOperationId, const OperationId('lunch'));
      expect(linked.linkedAssessmentIds, isEmpty);
      final allocated = report.lines[1];
      expect(allocated.linkedAssessmentIds, ['snap_a']);
      expect(allocated.advancePaymentReview, isTrue);
      expect(allocated.alsoRecordedAsSpending, isFalse);
      expect(allocated.note, 'Synthetic note');
      expect(report.lines[2].state, PaymentState.voided);

      final rows = _parseCsv(
        encodeCsv(
          columns: csvPaymentsColumns,
          meta: _meta(),
          records: paymentCsvRecords(report),
        ),
      );
      final payments = _records(rows, 'payment');
      expect(payments.map((p) => p['payment_id_short']), [
        'pay_link',
        'pay_allo',
        'pay_void',
      ]);
      expect(payments[0]['amount'], '1250.00');
      expect(payments[0]['currency'], 'THB');
      expect(payments[0]['effective_date'], '2026-02-01');
      expect(payments[0]['receipt_attached'], 'yes');
      expect(payments[0]['also_recorded_as_spending'], 'yes');
      expect(payments[0]['operation_id_short'], 'lunch');
      expect(payments[1]['linked_assessment_short'], 'snap_a');
      expect(payments[1]['receipt_attached'], 'no');
      expect(payments[1]['also_recorded_as_spending'], 'no');
      expect(payments[1]['advance_payment_review'], 'yes');
      expect(payments[2]['payment_state'], 'void');
    });

    test('no outstanding balance and no payment total: payments never '
        'change ledger totals (a payment also recorded as spending is '
        'flagged, not counted twice)', () async {
      for (final column in csvPaymentsColumns) {
        expect(
          column,
          isNot(matches(RegExp('outstanding|remaining|balance|due|owed'))),
        );
      }
      final without = ((await service().readSummary(
        asOf: day(3, 31),
        reportingCurrency: thb,
      )) as ReportReady<LedgerSummaryReport>).report;
      final payments = FakePaymentHistorySource(
        fakePaymentPage([
          fakePayment(
            'pay_lunch',
            satangs: 125000,
            link: PaymentLedgerLink.existingExpense,
            linkedOperationId: 'lunch',
            reflectedInBalances: true,
          ),
        ]),
      );
      final wired = service(payments: payments);
      final withPayments = ((await wired.readSummary(
        asOf: day(3, 31),
        reportingCurrency: thb,
      )) as ReportReady<LedgerSummaryReport>).report;
      expect(withPayments.recordedWealth, without.recordedWealth);
      expect(withPayments.selectedKnownSubtotal, without.selectedKnownSubtotal);
      expect(payments.queries, isEmpty, reason: 'the summary is 002 only');
      final line = ((await wired.readPayments(
        const PaymentHistoryQuery(),
      )) as ReportReady<PaymentHistoryReport>).report.lines.single;
      expect(line.alsoRecordedAsSpending, isTrue);
    });
  });

  group('assessments (004 AssessmentReportSource, fake)', () {
    test('without a wired source the section is "available after Zakat '
        'planning"', () async {
      expect(
        (await service().readAssessments(const AssessmentReportQuery()))
            as ReportUnavailable,
        isA<ReportUnavailable>().having(
          (r) => r.reason,
          'reason',
          ReportUnavailableReason.planningNotWired,
        ),
      );
    });

    test('every line carries the policy ID, its unapproved status, '
        'isCertified false and the provisional labels; no remaining amount '
        'without approved allocation rules', () async {
      final source = FakeAssessmentReportSource(
        fakeAssessmentPage([
          fakeAssessment('snap_a'),
          // A source that forgot its labels still gets them.
          fakeAssessment('snap_b', labelKeys: const []),
          fakeAssessment(
            'snap_c',
            policyId: 'future-2027.1',
            policyStatus: PolicyApprovalStatus.unknownToBuild,
          ),
          // Approved but not certified: still provisional.
          fakeAssessment(
            'snap_d',
            policyStatus: PolicyApprovalStatus.approved,
            labelKeys: const [selectedScopeLabelKey],
          ),
        ]),
      );
      const query = AssessmentReportQuery(includeWithdrawn: false);
      final report = ((await service(
        assessments: source,
      ).readAssessments(query)) as ReportReady<AssessmentReport>).report;
      expect(source.queries.single, same(query));
      expect(report.planningRevision, 3);
      expect(report.lines.map((l) => l.snapshotId), [
        'snap_a',
        'snap_b',
        'snap_c',
        'snap_d',
      ]);
      for (final line in report.lines) {
        expect(line.isCertified, isFalse);
        expect(line.provisional, isTrue);
        expect(line.remainingAfterAllocations, isNull);
        expect(
          line.labelKeys,
          containsAll([selectedScopeLabelKey, provisionalLabelKey]),
        );
      }
      final a = report.lines[0];
      expect(a.policyId, 'provisional-2026.1');
      expect(a.policyStatus, PolicyApprovalStatus.unapproved);
      expect(a.labelKeys, planningLabelKeys);
      expect(a.amount, Money(thb, minorUnits: 1000000));
      expect(a.amountKind, AmountKind.provisional);
      expect(a.allocatedTotal, Money(thb, minorUnits: 200000));
      expect(a.scope.single.accountName, 'Synthetic bank');
      expect(a.anniversary.gregorian, day(1, 21));
      expect(a.displayStatus, 'dueProvisional');
      expect(report.lines[1].labelKeys, planningLabelKeys);
      expect(report.lines[2].policyId, 'future-2027.1');
      expect(report.lines[2].policyStatus, PolicyApprovalStatus.unknownToBuild);
      expect(report.lines[2].labelKeys, contains(unapprovedPolicyLabelKey));
      expect(report.lines[3].labelKeys, [
        selectedScopeLabelKey,
        provisionalLabelKey,
      ]);
    });

    test('source unavailability maps to a code', () async {
      final result = await service(
        assessments: FakeAssessmentReportSource(
          const AssessmentReportUnavailable(
            PlanningSourceUnavailable.notInstalled,
          ),
        ),
      ).readAssessments(const AssessmentReportQuery());
      expect(
        (result as ReportUnavailable).reason,
        ReportUnavailableReason.planningNotInstalled,
      );
    });
  });

  group('CSV export (in memory, delivery port, export_history)', () {
    Future<List<Map<String, Object?>>> historyRows() async => [
      for (final r
          in await inner.ledger.db
              .customSelect(
                'SELECT * FROM export_history ORDER BY created_at_utc',
              )
              .get())
        r.data,
    ];

    List<String> datasetFiles() =>
        [for (final e in ds.dir.listSync(recursive: true)) e.path]..sort();

    test('nothing is generated or delivered without the warning '
        'acknowledgement', () async {
      final before = datasetFiles();
      final result = await service().exportCsv(
        SummaryExportRequest(reportingCurrency: thb),
        meta: _meta(),
        warningAcknowledgedAtUtc: null,
      );
      expect(
        result,
        isA<ExportNotGenerated>().having(
          (r) => r.reason,
          'reason',
          ExportRefusal.warningNotAcknowledged,
        ),
      );
      expect(delivery.deliveries, isEmpty);
      expect(await historyRows(), isEmpty);
      expect(datasetFiles(), before);
    });

    test('an acknowledged summary export hands in-memory CSV bytes to the '
        'port, writes no file and records the outcome only', () async {
      final before = datasetFiles();
      final result = await service().exportCsv(
        SummaryExportRequest(reportingCurrency: thb),
        meta: _meta(),
        warningAcknowledgedAtUtc: _ackAt,
      );
      expect(result, isA<ExportAttempted>());
      expect((result as ExportAttempted).outcome, DeliveryOutcome.delivered);
      expect('$result', 'ExportAttempted(delivered)');
      final handed = delivery.deliveries.single;
      expect(handed.mediaType, ExportMediaType.csv);
      expect(isDeliverableName(handed.name), isTrue);
      expect(handed.name, 'jaizakat-summary-2026-04-01.csv');
      final rows = _parseCsv(handed.bytes);
      expect(rows.first, [...csvLeadingColumns, ...csvSummaryColumns]);
      final meta = _records(rows, 'meta');
      expect(meta.map((m) => m['key']), csvMetaKeys);
      expect(
        meta.singleWhere((m) => m['key'] == 'encryption')['value'],
        contains('not an encrypted backup'),
      );
      expect(
        _records(rows, 'selection').single['recorded_amount'],
        '469000.00',
      );
      expect(datasetFiles(), before, reason: 'no plaintext file is written');

      final rowsLogged = await historyRows();
      expect(rowsLogged, hasLength(1));
      final logged = rowsLogged.single;
      expect(logged.keys.toSet(), {
        'id',
        'kind',
        'warning_acknowledged_at_utc',
        'outcome',
        'created_at_utc',
      });
      expect(logged['kind'], 'csvSummary');
      expect(logged['outcome'], 'delivered');
      expect(
        logged['warning_acknowledged_at_utc'],
        _ackAt.microsecondsSinceEpoch,
      );
      final entries = await exportLog.entries();
      expect(entries.single.kind, ExportKind.csvSummary);
      expect(entries.single.outcome, DeliveryOutcome.delivered);
      expect(entries.single.warningAcknowledgedAtUtc, _ackAt);
      expect(entries.single.createdAtUtc, fixedClock());
    });

    test('history and payments exports use their columns and kinds', () async {
      final payments = FakePaymentHistorySource(
        fakePaymentPage([fakePayment('pay_one')]),
      );
      final s = service(payments: payments);
      await s.exportCsv(
        HistoryExportRequest(HistoryFilter()),
        meta: _meta(),
        warningAcknowledgedAtUtc: _ackAt,
      );
      await s.exportCsv(
        const PaymentsExportRequest(PaymentHistoryQuery()),
        meta: _meta(),
        warningAcknowledgedAtUtc: _ackAt,
      );
      expect(delivery.deliveries.map((d) => d.name), [
        'jaizakat-history-2026-04-01.csv',
        'jaizakat-payments-2026-04-01.csv',
      ]);
      expect(_parseCsv(delivery.deliveries[0].bytes).first, [
        ...csvLeadingColumns,
        ...csvHistoryColumns,
      ]);
      final paymentRows = _parseCsv(delivery.deliveries[1].bytes);
      expect(paymentRows.first, [...csvLeadingColumns, ...csvPaymentsColumns]);
      expect(_records(paymentRows, 'payment'), hasLength(1));
      expect((await historyRows()).map((r) => r['kind']), [
        'csvHistory',
        'csvPayments',
      ]);
    });

    test('cancelled, failed and unavailable deliveries are recorded as '
        'codes; a throwing port is "failed"; the buffer is zero-filled after '
        'hand-over', () async {
      delivery.script([
        DeliveryOutcome.cancelled,
        DeliveryOutcome.failed,
        DeliveryOutcome.notAvailableInThisBuild,
      ]);
      final outcomes = <DeliveryOutcome>[];
      for (final port in <ExportDeliveryPort>[
        delivery,
        delivery,
        delivery,
        const AppPrivateDelivery(),
        _ThrowingDelivery(),
      ]) {
        final result = await service(port: port).exportCsv(
          SummaryExportRequest(reportingCurrency: thb),
          meta: _meta(),
          warningAcknowledgedAtUtc: _ackAt,
        );
        outcomes.add((result as ExportAttempted).outcome);
      }
      expect(outcomes, [
        DeliveryOutcome.cancelled,
        DeliveryOutcome.failed,
        DeliveryOutcome.notAvailableInThisBuild,
        DeliveryOutcome.notAvailableInThisBuild,
        DeliveryOutcome.failed,
      ]);
      expect((await historyRows()).map((r) => r['outcome']).toList()..sort(), [
        'cancelled',
        'failed',
        'failed',
        'notAvailableInThisBuild',
        'notAvailableInThisBuild',
      ]);

      final retaining = _RetainingDelivery();
      await service(port: retaining).exportCsv(
        SummaryExportRequest(reportingCurrency: thb),
        meta: _meta(),
        warningAcknowledgedAtUtc: _ackAt,
      );
      expect(retaining.copyAtHandOver, isNotEmpty);
      expect(retaining.handed!.every((b) => b == 0), isTrue);
    });

    test('a report that cannot be read is not generated, delivered or '
        'recorded', () async {
      final result = await service().exportCsv(
        const PaymentsExportRequest(PaymentHistoryQuery()),
        meta: _meta(),
        warningAcknowledgedAtUtc: _ackAt,
      );
      expect(
        (result as ExportNotGenerated).reason,
        ExportRefusal.planningNotWired,
      );
      expect(delivery.deliveries, isEmpty);
      expect(await historyRows(), isEmpty);
    });
  });

  group('locked dataset and privacy', () {
    test('every report and export is unavailable while locked, with codes '
        'only', () async {
      store.locked = true;
      final s = service(
        payments: FakePaymentHistorySource(fakePaymentPage(const [])),
      );
      final summary = await s.readSummary(
        asOf: day(3, 20),
        reportingCurrency: thb,
      );
      expect(
        (summary as ReportUnavailable).reason,
        ReportUnavailableReason.storageUnavailable,
      );
      expect(
        ((await s.readHistory(HistoryFilter())) as ReportUnavailable).reason,
        ReportUnavailableReason.storageUnavailable,
      );
      final export = await s.exportCsv(
        SummaryExportRequest(reportingCurrency: thb),
        meta: _meta(),
        warningAcknowledgedAtUtc: _ackAt,
      );
      expect(
        (export as ExportNotGenerated).reason,
        ExportRefusal.storageUnavailable,
      );
      expect('$export', 'ExportNotGenerated(storageUnavailable)');
      expect(delivery.deliveries, isEmpty);
      // History is advisory: a log that cannot write drops the entry
      // without throwing.
      await exportLog.record(
        ExportHistoryEntry(
          kind: ExportKind.csvSummary,
          outcome: DeliveryOutcome.delivered,
          warningAcknowledgedAtUtc: _ackAt,
          createdAtUtc: fixedClock(),
        ),
      );
      store.locked = false;
      final ready = await s.readSummary(
        asOf: day(3, 20),
        reportingCurrency: thb,
      );
      expect('$ready', 'ReportReady');
      expect(await exportLog.entries(), isEmpty);
    });

    test('report sources print nothing and name no outstanding amount', () {
      for (final path in [
        'lib/features/reports/domain/report_models.dart',
        'lib/features/reports/application/report_service.dart',
        'lib/features/reports/data/export_history_store.dart',
      ]) {
        final source = File(path).readAsStringSync();
        expect(source, isNot(contains('print(')), reason: path);
        expect(source, isNot(contains('debugPrint')), reason: path);
        expect(source, isNot(contains('dart:developer')), reason: path);
        expect(source, isNot(contains('package:flutter/')), reason: path);
        expect(source, isNot(contains('double')), reason: path);
        expect(
          source.toLowerCase(),
          isNot(contains('outstanding')),
          reason: path,
        );
      }
    });
  });
}
