/// Explicit constructor-injected wiring of the app. No service locator and
/// no state-management package: the composition root builds every object
/// once and passes it down.
library;

import '../features/ledger/application/ledger_service.dart';
import '../features/ledger/application/ports.dart';
import '../features/ledger/presentation/language_controller.dart';
import '../features/ledger/presentation/open_editors.dart';
import '../features/recovery/data/restore_swap.dart';
import '../features/zakat/application/planning_availability.dart';
import '../features/zakat/application/planning_service.dart';
import '../platform/dataset_bootstrap.dart';
import '../platform/dataset_deletion.dart';
import '../platform/key_store.dart';
import 'storage_lifecycle.dart';

final class AppDependencies {
  AppDependencies({
    required this.lifecycle,
    required this.service,
    required this.language,
    required this.clock,
    required this.editors,
    required this.planning,
  });

  /// Everything above the storage lifecycle, built from explicit ports.
  factory AppDependencies.compose({
    required StorageLifecycle lifecycle,
    required Clock clock,
    required IdGenerator ids,
  }) {
    final service = LedgerService(store: lifecycle, clock: clock, ids: ids);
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
    );
  }

  /// The production graph: app-private dataset directory, platform secure
  /// storage for the key, device clock and secure random IDs. Nothing here
  /// opens, creates or touches the network.
  static Future<AppDependencies> production() async {
    final files = await IoDatasetFileSystem.appPrivate();
    final keyStore = SecureKeyStore();
    final clock = SystemClock(timeZoneId: deviceTimeZoneId(DateTime.now()));
    final lifecycle = StorageLifecycle(
      bootstrap: DatasetBootstrap(
        files: files,
        keyStore: keyStore,
        // Resumes an interrupted restore and sweeps transient files before
        // the first normal open (005 T015/T016).
        maintenance: RestoreSwap(files: files, keyStore: keyStore),
      ),
      deletion: DatasetDeletion(files: files, keyStore: keyStore),
      clock: clock,
    );
    return AppDependencies.compose(
      lifecycle: lifecycle,
      clock: clock,
      ids: SecureIdGenerator(),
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
