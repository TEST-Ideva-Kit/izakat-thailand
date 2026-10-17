// 005 T022: the payment-history and assessment reports over 004's real
// read-only adapters (`LedgerPaymentHistorySource`,
// `LedgerAssessmentReportSource`, 004 T014) on a seeded encrypted
// database, the `csvPayments` export, and the reports' backup round trip.
// The 004 schema is consumed through its ports, unchanged. Synthetic data
// only; the policy is UNAPPROVED, every assessment is a provisional
// planning estimate and never certified, and no report shows an amount
// still to be paid.
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/reports/application/report_service.dart';
import 'package:mobile/features/reports/domain/csv_writer.dart';
import 'package:mobile/features/reports/domain/report_models.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/planning_ports.dart';
import 'package:mobile/features/zakat/data/planning_sources.dart';

import '../support/fake_recovery_ports.dart';
import '../support/ledger_harness.dart';
import '../support/recovery_harness.dart';
import '../support/service_harness.dart';
import '../zakat/support/planning_store.dart';

/// A store whose session can be "locked" (null).
final class _LockableStore implements LedgerStoreAccess {
  _LockableStore(this.inner);

  final LedgerStoreAccess inner;
  bool locked = false;

  @override
  LedgerSession? get session => locked ? null : inner.session;
}

ExportMeta _meta() => ExportMeta(
  scopeStatement: 'Based on user-selected inputs only.',
  selectionLabel: 'Based on the assets and amounts you selected.',
  generatedAtUtc: fixedClock(),
  asOf: testToday,
  language: 'th',
  appVersion: '0.1.0-test',
  prototype: true,
  prototypeNotice: 'synthetic-data prototype; not a Zakat determination',
  encryptionNotice: 'none — this file is not an encrypted backup',
);

final DateTime _ackAt = DateTime.utc(2026, 4, 1, 8, 59);

/// `payment` rows of a delivered CSV as column-ID maps (no field in these
/// fixtures needs quoting).
List<Map<String, String>> _paymentRows(List<int> bytes) {
  final lines = utf8.decode(bytes.sublist(3)).split('\r\n')..removeLast();
  final header = lines.first.split(',');
  return [
    for (final line in lines.skip(1))
      if (line.startsWith('payment,'))
        {for (final (i, v) in line.split(',').indexed) header[i]: v},
  ];
}

RecordPaymentPayload _payment(
  String id,
  String date, {
  String amount = '1000.00',
  PaymentLedgerLink link = PaymentLedgerLink.none,
  OperationId? linked,
}) => RecordPaymentPayload(
  paymentId: id,
  amountText: amount,
  currencyCode: 'THB',
  effectiveDate: dateOnlyOn(date),
  link: link,
  linkedOperationId: linked,
);

EntryPayload _expense(int satangs, String date) => EntryPayload(
  type: RoutineEntryType.expense,
  accountId: const AccountId('bank'),
  amount: satang(satangs),
  effectiveDate: dateOnlyOn(date),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('reports over the real 004 adapters', () {
    late PlanningHarness h;
    late _LockableStore store;
    late FakeDelivery delivery;
    late ReportService reports;

    setUp(() async {
      h = await PlanningHarness.open('izakat_t022_');
      await h.seedFx03Ledger();
      await h.seedFx03Prices();
      expect(
        await h.save('save1', await h.preview('snap1')),
        isA<PlanningCommitted>(),
      );
      store = _LockableStore(h.store!);
      delivery = FakeDelivery();
      reports = ReportService(
        ledger: h.ledger,
        clock: FixedClock(),
        delivery: delivery,
        payments: LedgerPaymentHistorySource(store, clock: FixedClock()),
        assessments: LedgerAssessmentReportSource(store, clock: FixedClock()),
      );
    });
    tearDown(() async => h.dispose());

    Future<Map<String, Money>> recordedWealth() async =>
        ((await reports.readSummary(
          asOf: testToday,
          reportingCurrency: thb,
        )) as ReportReady<LedgerSummaryReport>).report.recordedWealth;

    test('payments are listed with 004 fields; a payment also recorded as '
        'spending is flagged and counted once (by 002); the CSV carries '
        'the 004 columns', () async {
      final kept = await h.ledgerOk('exp_kept', _expense(100000, '2026-02-01'));
      final voided = await h.ledgerOk(
        'exp_voided',
        _expense(200000, '2026-02-02'),
      );
      final beforePayments = await recordedWealth();

      await h.ok('p1', _payment('pay_none', '2026-02-03'));
      await h.ok(
        'p2',
        _payment(
          'pay_kept',
          '2026-02-01',
          link: PaymentLedgerLink.existingExpense,
          linked: kept.operationIds.single,
        ),
      );
      await h.ok(
        'p3',
        _payment(
          'pay_voided_link',
          '2026-02-02',
          link: PaymentLedgerLink.existingExpense,
          linked: voided.operationIds.single,
        ),
      );
      // Payment-only records never move a ledger total.
      expect(await recordedWealth(), beforePayments);
      await h.ledgerOk(
        'void_exp',
        const VoidOperationPayload(
          operationId: OperationId('exp_voided'),
          baseRevision: 1,
          reason: 'Duplicate',
        ),
      );
      final afterVoid = await recordedWealth();

      // A payment created with its expense: 002 counts the 500.00 expense
      // once, and the payment adds nothing more.
      final combined = await h.runCombined(
        h.command(
          'p4',
          RecordPaymentWithExpensePayload(
            paymentId: 'pay_created',
            amountText: '500.00',
            currencyCode: 'THB',
            effectiveDate: dateOnlyOn('2026-01-10'),
            expenseCommandId: const CommandId('exp_created'),
          ),
          await h.planningRevision(),
        ),
        LedgerCommand(
          id: const CommandId('exp_created'),
          expectedRevision: await h.ledgerRevision(),
          payload: _expense(50000, '2026-01-10'),
        ),
      );
      expect(combined, isA<PlanningCommitted>());
      final before = afterVoid['THB']!.minorUnits;
      expect((await recordedWealth())['THB']!.minorUnits, before - 50000);

      await h.ok(
        'p5',
        const AllocatePaymentPayload(
          allocationId: 'al1',
          paymentId: 'pay_created',
          snapshotId: 'snap1',
          amountText: '200.00',
          confirmAdvancePayment: true,
        ),
      );
      await h.ok('p6', _payment('pay_void', '2026-03-01'));
      await h.ok(
        'p7',
        const VoidPaymentPayload(
          paymentId: 'pay_void',
          baseRevision: 1,
          reason: 'Entered twice',
        ),
      );

      final report = ((await reports.readPayments(
        const PaymentHistoryQuery(includeVoided: true),
      )) as ReportReady<PaymentHistoryReport>).report;
      expect(report.ledgerRevision, await h.ledgerRevision());
      expect(report.planningRevision, await h.planningRevision());
      expect(report.lines.map((l) => l.paymentId), [
        'pay_created',
        'pay_kept',
        'pay_voided_link',
        'pay_none',
        'pay_void',
      ]);
      PaymentReportLine of(String id) =>
          report.lines.singleWhere((l) => l.paymentId == id);
      expect(of('pay_created').amount, satang(50000));
      expect(of('pay_created').effectiveDate.date, d('2026-01-10'));
      expect(of('pay_created').alsoRecordedAsSpending, isTrue);
      expect(of('pay_created').ledgerLink, PaymentLedgerLink.createdExpense);
      expect(of('pay_created').linkedAssessmentIds, ['snap1']);
      expect(of('pay_created').advancePaymentReview, isTrue);
      expect(of('pay_kept').alsoRecordedAsSpending, isTrue);
      expect(of('pay_voided_link').alsoRecordedAsSpending, isFalse);
      expect(of('pay_voided_link').linkedExpenseVoided, isTrue);
      expect(of('pay_none').alsoRecordedAsSpending, isFalse);
      expect(of('pay_none').linkedAssessmentIds, isEmpty);
      expect(of('pay_void').state, PaymentState.voided);
      for (final line in report.lines) {
        expect(line.receiptAttached, isFalse, reason: '004 T028 not landed');
      }

      final confirmedOnly = ((await reports.readPayments(
        const PaymentHistoryQuery(),
      )) as ReportReady<PaymentHistoryReport>).report;
      expect(
        confirmedOnly.lines.map((l) => l.paymentId),
        isNot(contains('pay_void')),
      );

      final result = await reports.exportCsv(
        const PaymentsExportRequest(PaymentHistoryQuery(includeVoided: true)),
        meta: _meta(),
        warningAcknowledgedAtUtc: _ackAt,
      );
      expect('$result', 'ExportAttempted(delivered)');
      final bytes = delivery.deliveries.single.bytes;
      expect(
        utf8.decode(bytes.sublist(3)).split('\r\n').first,
        [...csvLeadingColumns, ...csvPaymentsColumns].join(','),
      );
      final rows = _paymentRows(bytes);
      expect(rows.map((r) => r['payment_id_short']), [
        'pay_crea',
        'pay_kept',
        'pay_void',
        'pay_none',
        'pay_void',
      ]);
      expect(rows[0]['amount'], '500.00');
      expect(rows[0]['currency'], 'THB');
      expect(rows[0]['effective_date'], '2026-01-10');
      expect(rows[0]['linked_assessment_short'], 'snap1');
      expect(rows[0]['also_recorded_as_spending'], 'yes');
      expect(rows[0]['ledger_link'], 'createdExpense');
      expect(rows[0]['receipt_attached'], 'no');
      expect(rows[2]['also_recorded_as_spending'], 'no');
      expect(rows[2]['linked_expense_voided'], 'yes');
      expect(rows[4]['payment_state'], 'void');
    });

    test('saved assessments are labelled provisional and unapproved, never '
        'certified, with their policy ID and no remaining amount', () async {
      expect(
        await h.save(
          'save2',
          await h.preview('snap2', anniversary: d('2026-02-01')),
        ),
        isA<PlanningCommitted>(),
      );
      await h.ok(
        'withdraw2',
        const WithdrawSnapshotPayload(
          annotationId: 'w2',
          snapshotId: 'snap2',
          reason: 'Not an anniversary',
        ),
      );
      await h.ok('pay', _payment('pay1', '2026-02-15', amount: '300.00'));
      await h.ok(
        'alloc',
        const AllocatePaymentPayload(
          allocationId: 'al1',
          paymentId: 'pay1',
          snapshotId: 'snap1',
          amountText: '300.00',
        ),
      );

      final report = ((await reports.readAssessments(
        const AssessmentReportQuery(),
      )) as ReportReady<AssessmentReport>).report;
      expect(report.planningRevision, await h.planningRevision());
      expect(report.lines.map((l) => l.snapshotId), ['snap1', 'snap2']);
      for (final line in report.lines) {
        expect(line.policyId, 'provisional-2026.1');
        expect(line.policyStatus, PolicyApprovalStatus.unapproved);
        expect(line.isCertified, isFalse);
        expect(line.provisional, isTrue);
        expect(line.labelKeys, planningLabelKeys);
        expect(line.remainingAfterAllocations, isNull);
        expect(line.scope, isNotEmpty);
      }
      final original = report.lines.first;
      expect(original.anniversary.gregorian, fx03Anniversary);
      expect(original.allocatedTotal, satang(30000));
      expect(original.threshold, isNotNull);
      expect(original.benchmarks, isNotEmpty);
      expect(report.lines[1].withdrawnReason, 'Not an anniversary');

      final kept = ((await reports.readAssessments(
        const AssessmentReportQuery(includeWithdrawn: false),
      )) as ReportReady<AssessmentReport>).report;
      expect(kept.lines.map((l) => l.snapshotId), ['snap1']);
    });

    // Final review F4: the status comes from the build's policy, never from
    // the stored text alone; a contradicting row is corrupt.
    test('a stored policy status that contradicts the build\'s policy is '
        'corrupt, never shown as approved', () async {
      await h.db.customStatement('DROP TRIGGER assessment_snapshots_no_update');
      await h.db.customStatement(
        "UPDATE assessment_snapshots SET policy_status = 'approved' "
        "WHERE id = 'snap1'",
      );
      final result = await reports.readAssessments(
        const AssessmentReportQuery(),
      );
      expect(result, isA<ReportUnavailable>(), reason: '$result');
      expect(
        (result as ReportUnavailable).reason,
        ReportUnavailableReason.storageUnavailable,
      );
    });

    test('both sections are unavailable while the dataset is locked', () async {
      store.locked = true;
      expect(
        ((await reports.readPayments(
          const PaymentHistoryQuery(),
        )) as ReportUnavailable).reason,
        ReportUnavailableReason.storageUnavailable,
      );
      expect(
        ((await reports.readAssessments(
          const AssessmentReportQuery(),
        )) as ReportUnavailable).reason,
        ReportUnavailableReason.storageUnavailable,
      );
    });
  });

  test('payment and assessment reports survive the backup round trip '
      'unchanged', () async {
    final source = await RecoveryHarness.create();
    addTearDown(source.dispose);
    source.launch();
    expect((await source.lifecycle.createDataset()).phase, StoragePhase.open);
    final planning = PlanningHarness.attached(
      source.service,
      source.lifecycle.session!.repository,
    );
    await planning.seedFx03Ledger();
    await planning.seedFx03Prices();
    expect(
      await planning.save('c_save', await planning.preview('snap1')),
      isA<PlanningCommitted>(),
    );
    await planning.ok('c_pay', _payment('pay1', '2026-02-15'));
    await planning.ok(
      'c_alloc',
      const AllocatePaymentPayload(
        allocationId: 'al1',
        paymentId: 'pay1',
        snapshotId: 'snap1',
        amountText: '250.00',
      ),
    );

    ReportService over(RecoveryHarness r, FakeDelivery delivery) =>
        ReportService(
          ledger: r.service,
          clock: r.clock,
          delivery: delivery,
          payments: LedgerPaymentHistorySource(r.lifecycle, clock: r.clock),
          assessments: LedgerAssessmentReportSource(
            r.lifecycle,
            clock: r.clock,
          ),
        );

    Future<(List<int>, List<(String, String, String, Money?)>)> capture(
      RecoveryHarness r,
    ) async {
      final delivery = FakeDelivery();
      final service = over(r, delivery);
      await service.exportCsv(
        const PaymentsExportRequest(PaymentHistoryQuery(includeVoided: true)),
        meta: _meta(),
        warningAcknowledgedAtUtc: _ackAt,
      );
      final assessments = ((await service.readAssessments(
        const AssessmentReportQuery(),
      )) as ReportReady<AssessmentReport>).report;
      return (
        delivery.deliveries.single.bytes.toList(),
        [
          for (final l in assessments.lines)
            (l.snapshotId, l.policyId, l.labelKeys.join(' '), l.amount),
        ],
      );
    }

    final (paymentsCsv, assessmentLines) = await capture(source);
    expect(
      _paymentRows(paymentsCsv).single['linked_assessment_short'],
      'snap1',
    );
    expect(assessmentLines.single.$2, 'provisional-2026.1');

    final key = newPassphraseKey();
    final backup = await source.backupService().createBackup(key);
    key.dispose();
    expect(backup.outcome, BackupOutcome.verified, reason: '$backup');
    await source.lifecycle.background();

    final target = await source.clone();
    addTearDown(target.dispose);
    target.launch();
    expect((await target.lifecycle.start()).phase, StoragePhase.open);
    // A payment recorded after the backup, which the restore replaces.
    await PlanningHarness.attached(
      target.service,
      target.lifecycle.session!.repository,
    ).ok('c_later', _payment('pay_later', '2026-03-01'));
    final (laterCsv, _) = await capture(target);
    expect(_paymentRows(laterCsv), hasLength(2));
    final stageKey = restoreKey();
    final staged = await target.restoreService().stageFromOutbox(
      backup.name!,
      stageKey,
    );
    stageKey.dispose();
    expect(staged, isA<StageOk>(), reason: '$staged');
    final replaceKey = restoreKey();
    final restored = await target.restoreService().replace(
      (staged as StageOk).staged,
      replaceKey,
      ReplaceConfirmation(staged.staged),
    );
    replaceKey.dispose();
    expect(restored, isA<RestoreCompleted>(), reason: '$restored');
    expect(target.lifecycle.status.phase, StoragePhase.open);

    final (restoredCsv, restoredLines) = await capture(target);
    expect(restoredCsv, paymentsCsv);
    expect(restoredLines, assessmentLines);
  });
}
