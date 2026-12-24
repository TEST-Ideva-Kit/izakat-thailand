// On Android, select a disposable folder with one synthetic slip in the
// system folder picker. The test uses an isolated ledger and bundled OCR.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/features/capture/adapters/android_slip_folder.dart';
import 'package:mobile/features/capture/adapters/paddle_ocr.dart';
import 'package:mobile/features/capture/application/automatic_slip_import.dart';
import 'package:mobile/features/capture/application/capture_service.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/ledger/application/ports.dart';

import '../test/support/recovery_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android folder grant imports an unverified slip to review', (
    tester,
  ) async {
    final harness = await RecoveryHarness.create();
    addTearDown(harness.dispose);
    await harness.seed(entries: 0);
    const folder = AndroidSlipFolder();
    final capture = CaptureService(
      store: harness.lifecycle,
      ledger: harness.service,
      ocr: PaddleOcr.bundled(),
      templates: SlipTemplateRegistry.production,
      clock: harness.clock,
      ids: SecureIdGenerator(),
    );
    final scanner = AutomaticSlipImport(
      folder: folder,
      capture: capture,
      ledger: harness.service,
      clock: harness.clock,
    );
    addTearDown(scanner.dispose);
    final revision = await harness.service.currentRevision();
    expect(await folder.choose(), isTrue);
    final images = await folder.candidates();
    expect(images.length, 1);
    expect(images.single.id.endsWith('iZakat synthetic slip.png'), isTrue);

    await scanner.resume('folder verification');
    final items = await capture.inbox();
    expect(items.length, 1);
    expect(items.single.item.source, CaptureSource.discovery);
    expect(items.single.item.ocrStatus, OcrStatus.recognized);
    expect(items.single.item.state, CaptureState.awaitingReview);
    expect(await harness.service.currentRevision(), revision);
    await scanner.resume('folder verification');
    expect((await capture.inbox()).length, 1);
  });
}
