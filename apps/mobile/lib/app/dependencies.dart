/// Explicit constructor-injected wiring of the app. No service locator and
/// no state-management package: the composition root builds every object
/// once and passes it down.
library;

import '../features/capture/adapters/android_slip_folder.dart';
import '../features/capture/adapters/image_picker_source.dart';
import '../features/capture/adapters/manual_entry_ocr.dart';
import '../features/capture/adapters/paddle_ocr.dart';
import '../features/capture/adapters/unavailable_image_source.dart';
import '../features/capture/application/capture_service.dart';
import '../features/capture/application/automatic_slip_import.dart';
import '../features/capture/application/ports.dart';
import '../features/capture/domain/slip_templates.dart';
import '../features/ledger/application/ledger_service.dart';
import '../features/ledger/application/ports.dart';
import '../features/ledger/presentation/language_controller.dart';
import '../features/ledger/presentation/open_editors.dart';
import '../features/recovery/adapters/app_private_delivery.dart';
import '../features/recovery/adapters/file_selector_import.dart';
import '../features/recovery/adapters/share_sheet_delivery.dart';
import '../features/recovery/adapters/unavailable_document_import.dart';
import '../features/recovery/application/backup_service.dart';
import '../features/recovery/application/ports.dart';
import '../features/recovery/application/restore_service.dart';
import '../features/recovery/data/backup_history_store.dart';
import '../features/recovery/data/outbox_store.dart';
import '../features/recovery/data/restore_stager.dart';
import '../features/recovery/data/restore_swap.dart';
import '../features/reports/application/report_service.dart';
import '../features/reports/data/export_history_store.dart';
import '../features/ledger/data/migrations.dart';
import '../features/zakat/application/policy_evaluator.dart' show knownPolicies;
import '../features/zakat/application/planning_availability.dart';
import '../features/zakat/application/planning_service.dart';
import '../platform/dataset_bootstrap.dart';
import '../platform/dataset_deletion.dart';
import '../platform/key_store.dart';
import 'storage_lifecycle.dart';

/// The build name and number written into backup manifests. Keep equal to
/// `version:` in pubspec.yaml (a host test checks it).
const String appBuildVersion = '1.0.0+2';

final class AppDependencies {
  AppDependencies({
    required this.lifecycle,
    required this.service,
    required this.language,
    required this.clock,
    required this.editors,
    required this.planning,
    required this.capture,
    required this.reports,
    this.automaticSlipImport,
    this.imageSource = const UnavailableImageSource(),
    this.camera = const UnavailableImageSource(),
    this.delivery = const AppPrivateDelivery(),
    this.documentImport = const UnavailableDocumentImport(),
    this.backup,
    this.restore,
    this.outbox,
  });

  /// Everything above the storage lifecycle, built from explicit ports.
  /// Backup and restore need the dataset directory and key store ([files],
  /// [keyStore]) and the bootstrap's [swap]; without them they stay
  /// unwired and their entry points are hidden. The platform ports
  /// default to the placeholders; [production] passes the approved
  /// adapters, and one [delivery] port serves reports and backups.
  /// [ocr] defaults to manual entry (every field "not read").
  factory AppDependencies.compose({
    required StorageLifecycle lifecycle,
    required Clock clock,
    required IdGenerator ids,
    DatasetFileSystem? files,
    KeyStore? keyStore,
    RestoreSwap? swap,
    ImageSourcePort imageSource = const UnavailableImageSource(),
    ImageSourcePort camera = const UnavailableImageSource(),
    ExportDeliveryPort delivery = const AppPrivateDelivery(),
    DocumentImportPort documentImport = const UnavailableDocumentImport(),
    OcrPort ocr = const ManualEntryOcr(),
    SlipFolder? slipFolder,
  }) {
    final service = LedgerService(store: lifecycle, clock: clock, ids: ids);
    final capture = CaptureService(
      store: lifecycle,
      ledger: service,
      ocr: ocr,
      templates: SlipTemplateRegistry.production,
      clock: clock,
      ids: ids,
    );
    final recovery = files != null && keyStore != null && swap != null;
    return AppDependencies(
      lifecycle: lifecycle,
      service: service,
      language: LanguageController(service: service),
      clock: clock,
      editors: OpenEditors(),
      // Every build of this increment is the synthetic-data prototype
      // (004 validation/prerequisites.md); results stay provisional under
      // the unapproved policy.
      planning: ZakatPlanningService(
        store: lifecycle,
        clock: clock,
        ids: ids,
        build: PlanningBuild.syntheticPrototype,
      ),
      capture: capture,
      // The production registry has no validated bank-specific posting routes.
      automaticSlipImport: slipFolder == null
          ? null
          : AutomaticSlipImport(
              folder: slipFolder,
              capture: capture,
              ledger: service,
              clock: clock,
            ),
      // Reports read 004 through its own adapters; plaintext CSV goes only
      // to the delivery port, after the user's acknowledgement.
      reports: ReportService.withPlanningSources(
        ledger: service,
        store: lifecycle,
        clock: clock,
        delivery: delivery,
        exportHistory: LedgerExportHistoryLog(lifecycle),
      ),
      backup: recovery
          ? BackupService(
              store: lifecycle,
              files: files,
              keyStore: keyStore,
              clock: clock,
              appVersion: appBuildVersion,
              history: LedgerBackupHistoryLog(lifecycle),
            )
          : null,
      restore: recovery
          ? RestoreService(
              host: lifecycle,
              stager: RestoreStager(
                datasetDirectory: files.directoryPath,
                currentSchemaVersion: LedgerMigrationPlan.current.targetVersion,
                // Saved estimates under these policies stay re-evaluable;
                // any other ID is reported read-only (004 D-09).
                knownPolicyIds: knownPolicies.keys.toSet(),
              ),
              swap: swap,
              outbox: OutboxStore(files.directoryPath),
            )
          : null,
      outbox: recovery ? OutboxStore(files.directoryPath) : null,
      imageSource: imageSource,
      camera: camera,
      delivery: delivery,
      documentImport: documentImport,
    );
  }

  /// The production graph: app-private dataset directory, platform secure
  /// storage for the key, device clock and secure random IDs, and the
  /// approved picker, share and document adapters (005 T028/T029, user
  /// decision 2026-10-22), and the on-device PaddleOCR spike, which loads
  /// its bundled models on first use and behaves as manual entry if they
  /// do not load (005 T027 spike, decision 2026-10-22). Nothing here
  /// opens, creates or touches the network.
  static Future<AppDependencies> production() async {
    final files = await IoDatasetFileSystem.appPrivate();
    final delivery = await ShareSheetDelivery.forPlatform(
      outboxTmpDirectory: OutboxStore(files.directoryPath).tmpPath,
    );
    final keyStore = SecureKeyStore();
    final clock = SystemClock(timeZoneId: deviceTimeZoneId(DateTime.now()));
    final swap = RestoreSwap(files: files, keyStore: keyStore);
    final lifecycle = StorageLifecycle(
      bootstrap: DatasetBootstrap(
        files: files,
        keyStore: keyStore,
        // Resumes an interrupted restore and sweeps transient files before
        // the first normal open (005 T015/T016).
        maintenance: swap,
      ),
      deletion: DatasetDeletion(files: files, keyStore: keyStore),
      clock: clock,
    );
    return AppDependencies.compose(
      lifecycle: lifecycle,
      clock: clock,
      ids: SecureIdGenerator(),
      files: files,
      keyStore: keyStore,
      swap: swap,
      imageSource: const ImagePickerSource.gallery(),
      camera: const ImagePickerSource.camera(),
      delivery: delivery,
      documentImport: const FileSelectorImport(),
      ocr: PaddleOcr.bundled(),
      slipFolder: AndroidSlipFolder.ifSupported,
    );
  }

  final StorageLifecycle lifecycle;
  final LedgerService service;
  final LanguageController language;

  /// The user's local date and time zone for dated defaults.
  final Clock clock;

  /// Editors to save before the dataset closes and reopen afterwards.
  final OpenEditors editors;

  /// The Zakat planning service on the same dataset (004).
  final ZakatPlanningService planning;

  /// The slip inbox (005) with the given OCR port.
  final CaptureService capture;
  final AutomaticSlipImport? automaticSlipImport;

  /// On-device reports and the CSV export (005).
  final ReportService reports;

  /// The system photo picker port.
  final ImageSourcePort imageSource;

  /// The camera port.
  final ImageSourcePort camera;

  /// Hands backups and CSV reports to the system share sheet.
  final ExportDeliveryPort delivery;

  /// Chooses a backup file to restore, which enables recovery on another
  /// phone.
  final DocumentImportPort documentImport;

  /// Encrypted backup and restore (005); null when not wired.
  final BackupService? backup;
  final RestoreService? restore;

  /// The app-private backup outbox; null when recovery is not wired.
  final OutboxStore? outbox;
}

/// The device-reported time-zone name. Dart exposes no IANA identifier
/// without a platform channel or package, so this records what the device
/// reports, falling back to the UTC offset when the name is empty.
String deviceTimeZoneId(DateTime now) {
  final name = now.timeZoneName.trim();
  if (name.isNotEmpty) return name;
  final offset = now.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final minutes = offset.inMinutes.abs();
  final hh = (minutes ~/ 60).toString().padLeft(2, '0');
  final mm = (minutes % 60).toString().padLeft(2, '0');
  return 'UTC$sign$hh:$mm';
}
