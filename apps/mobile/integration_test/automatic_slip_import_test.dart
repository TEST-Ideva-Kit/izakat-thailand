import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/application/automatic_slip_import.dart';
import 'package:mobile/features/capture/application/capture_service.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

import '../test/fixtures/capture_cases.dart';
import '../test/support/fake_capture_ports.dart';
import '../test/support/recovery_harness.dart';

final class _Folder implements SlipFolder {
  final entries = <String, int>{};
  bool automatic = true;

  @override
  Future<bool> choose() async => true;

  @override
  Future<bool> readAutomatic() async => automatic;

  @override
  Future<void> writeAutomatic(bool enabled) async => automatic = enabled;

  @override
  Future<List<FolderSlip>> candidates() async => [
    for (final id in entries.keys) (id: id, modified: 1, size: 64),
  ];

  @override
  Future<ImagePicked> read(FolderSlip slip) async => ImagePicked(
    Uint8List.fromList(List<int>.filled(64, entries[slip.id]!)),
    ImageMediaType.png,
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('foreground scan posts a validated slip once, leaves uncertain '
      'slips pending, and waits in ask-first mode', (tester) async {
    final harness = await RecoveryHarness.create();
    addTearDown(harness.dispose);
    await harness.seed(entries: 0);
    final folder = _Folder()
      ..entries.addAll({'verified': 1, 'uncertain': 2, 'copied': 1});
    final fixtureOcr = FakeOcr(
      results: [
        OcrRecognized(
          ocr(
            'SYNTHETIC-B TEST RECEIPT\nDate: 15/03/2026\nAmount: 125.00 THB\nRef: TEST-REF1',
          ),
          engineId: 'fixture',
          engineVersion: '1',
        ),
        OcrRecognized(
          ocr('SYNTHETIC-B TEST RECEIPT\nDate: 15/03/2026\nAmount: 45.00 THB'),
          engineId: 'fixture',
          engineVersion: '1',
        ),
      ],
    );
    late final AutomaticSlipImport scanner;
    var pauseBeforePosting = false;
    final capture = CaptureService(
      store: harness.lifecycle,
      ledger: harness.service,
      ocr: fixtureOcr,
      templates: SlipTemplateRegistry([syntheticB]),
      clock: harness.clock,
      ids: SecureIdGenerator(),
      onStep: (step) async {
        if (pauseBeforePosting && step == CaptureStep.confirmingPersisted) {
          scanner.pause();
        }
      },
    );
    const cash = AccountId('cash');
    scanner = AutomaticSlipImport(
      folder: folder,
      capture: capture,
      ledger: harness.service,
      clock: harness.clock,
      validatedRoute: (item) =>
          item.templateId == syntheticB.id &&
              item.templateVersion == 1 &&
              item.ocrEngineId == 'fixture'
          ? ConfirmationChoices(
              direction: CaptureDirection.spending,
              accountId: cash,
              confirmedDate: DateCandidate(
                date: CalendarDate(2026, 3, 15),
                interpretation: const DateInterpretation(
                  calendar: DateCalendar.gregorian,
                  order: DateFieldOrder.dayMonthYear,
                  originalText: '15/03/2026',
                ),
              ),
            )
          : null,
    );
    addTearDown(scanner.dispose);
    Future<int> balance() async {
      final ledger = await harness.service.readLedgerView(
        asOf: harness.clock.today(),
      );
      return (ledger.account(cash)!.balance as KnownBalance).amount.minorUnits;
    }

    final before = await balance();
    await scanner.resume('fixture dataset');
    expect(scanner.posted, 1);
    expect(await balance(), before - 12500);
    final items = await capture.inbox();
    expect(
      items.where((row) => row.item.state == CaptureState.posted),
      hasLength(1),
    );
    expect(
      items.where((row) => row.item.state == CaptureState.awaitingReview),
      hasLength(1),
    );
    final expenses = await harness.service.queryHistory(
      HistoryFilter(types: const {EntryType.expense}),
    ) as HistoryPage;
    expect(
      expenses.entries.single.effectiveDate.date,
      CalendarDate(2026, 3, 15),
    );
    expect(
      expenses.entries.single.effectiveDate.source,
      DateEvidenceSource.template,
    );
    expect(expenses.entries.single.movements.single.accountId, cash);

    await scanner.setAutomatic(false);
    scanner.pause();
    folder.entries['pending choice'] = 3;
    await scanner.resume('fixture dataset');
    expect(scanner.discovered, 1);
    expect(fixtureOcr.recognizedBytes, hasLength(2));
    expect(await balance(), before - 12500);
    fixtureOcr.script([const OcrNotRecognized(OcrFailure.failed)]);
    await scanner.scan(force: true);
    expect(fixtureOcr.recognizedBytes, hasLength(3));
    expect(await balance(), before - 12500);

    await scanner.setAutomatic(true);
    pauseBeforePosting = true;
    folder.entries['interrupted'] = 4;
    fixtureOcr.script([
      OcrRecognized(
        ocr(
          'SYNTHETIC-B TEST RECEIPT\nDate: 15/03/2026\nAmount: 67.00 THB\nRef: TEST-REF2',
        ),
        engineId: 'fixture',
        engineVersion: '1',
      ),
    ]);
    await scanner.scan();
    expect(await balance(), before - 12500);
    expect(
      (await capture.inbox()).where(
        (row) => row.item.state == CaptureState.confirming,
      ),
      hasLength(1),
    );
    pauseBeforePosting = false;
    await scanner.resume('fixture dataset');
    expect(await balance(), before - 12500 - 6700);
    await scanner.resume('fixture dataset');
    expect(await balance(), before - 12500 - 6700);
  });
}
