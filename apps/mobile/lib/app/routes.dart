import 'package:flutter/material.dart';

import '../core/time/effective_date.dart';
import '../features/capture/adapters/unavailable_image_source.dart';
import '../features/capture/application/automatic_slip_import.dart';
import '../features/capture/application/capture_service.dart';
import '../features/capture/application/ports.dart';
import '../features/capture/domain/capture_item.dart';
import '../features/capture/presentation/capture_review_screen.dart';
import '../features/capture/presentation/inbox_screen.dart';
import '../features/daily/presentation/quick_entry_screen.dart';
import '../features/ledger/application/ledger_service.dart';
import '../features/ledger/application/ports.dart';
import '../features/ledger/data/draft_repository.dart';
import '../features/ledger/domain/observations.dart';
import '../features/ledger/domain/sales.dart';
import '../features/ledger/domain/ledger_models.dart';
import '../features/ledger/presentation/account_screen.dart';
import '../features/ledger/domain/revisions.dart';
import '../features/ledger/domain/templates.dart';
import '../features/ledger/domain/transfers.dart';
import '../features/ledger/presentation/aggregation_editor.dart';
import '../features/ledger/presentation/audit_screen.dart';
import '../features/ledger/presentation/correction_screen.dart';
import '../features/ledger/presentation/dataset_settings_screen.dart';
import '../features/ledger/presentation/entry_screen.dart';
import '../features/ledger/presentation/fx_editor.dart';
import '../features/ledger/presentation/history_screen.dart';
import '../features/ledger/presentation/observation_screen.dart';
import '../features/ledger/presentation/open_editors.dart';
import '../features/ledger/presentation/language_controller.dart';
import '../features/ledger/presentation/overview_screen.dart';
import '../features/ledger/presentation/refund_editor.dart';
import '../features/ledger/presentation/sale_screen.dart';
import '../features/ledger/presentation/selection_editor.dart';
import '../features/ledger/presentation/selection_review.dart';
import '../features/ledger/presentation/setup_screen.dart';
import '../features/ledger/presentation/shell_screens.dart';
import '../features/ledger/presentation/storage_view_model.dart';
import '../features/ledger/presentation/templates_screen.dart';
import '../features/ledger/presentation/transfer_screen.dart';
import '../features/ledger/presentation/untracked_transfer_review.dart';
import '../features/recovery/adapters/app_private_delivery.dart';
import '../features/recovery/adapters/unavailable_document_import.dart';
import '../features/recovery/application/backup_service.dart';
import '../features/recovery/application/ports.dart';
import '../features/recovery/application/restore_service.dart';
import '../features/recovery/data/outbox_store.dart';
import '../features/recovery/presentation/backup_screen.dart';
import '../features/recovery/presentation/restore_screen.dart';
import '../features/reports/application/report_service.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/zakat/application/planning_service.dart';
import '../features/zakat/presentation/anniversary_review_screen.dart';
import '../features/zakat/presentation/benchmark_screen.dart';
import '../features/zakat/presentation/payments_screen.dart';
import '../features/zakat/presentation/planning_home_screen.dart';
import '../features/zakat/presentation/scope_history_screen.dart';
import '../features/zakat/presentation/snapshots_screen.dart';
import '../features/zakat/presentation/start_date_screen.dart';
import '../features/zakat/presentation/timeline_screen.dart';
import 'dependencies.dart' show appBuildVersion;

/// Named routes of the shell.
abstract final class AppRoutes {
  static const home = '/';
  static const about = '/about';
  static const accounts = '/accounts';
  static const newAccount = '/accounts/new';

  /// Arguments: the [AccountId] whose selection is edited.
  static const selection = '/accounts/selection';
  static const groups = '/groups';

  /// Arguments: the draft ID to resume, or null for a new entry.
  static const quickEntry = '/quick-entry';
  static const entry = '/entry';
  static const history = '/history';

  /// Arguments: the original entry's [OperationId].
  static const offset = '/history/offset';
  static const templates = '/templates';

  /// Arguments: the [EntryTemplate] to edit, or null for a new one.
  static const templateEditor = '/templates/edit';
  static const transfer = '/transfer';
  static const fx = '/fx';
  static const untracked = '/transfers/untracked';

  /// Arguments: the draft ID to resume, an [ObservationPrefill], or null.
  static const observation = '/observation';

  /// Arguments: the draft ID to resume, or null.
  static const sale = '/sale';
  static const review = '/selections/review';

  /// Arguments: a [CorrectionArgs], or the draft ID to resume.
  static const correction = '/history/correct';

  /// Arguments: the record's [OperationId].
  static const operationAudit = '/history/details';

  /// Arguments: the [AccountId].
  static const accountAudit = '/accounts/details';
  static const settings = '/settings';

  // Capture and recovery (005).
  static const inbox = '/inbox';

  /// Arguments: the [CaptureItemId] to review.
  static const inboxReview = '/inbox/review';
  static const backup = '/settings/backup';
  static const restore = '/settings/restore';

  // Reports and CSV export (005).
  static const reports = '/reports';
  static const reportsSummary = '/reports/summary';
  static const reportsHistory = '/reports/history';
  static const reportsPayments = '/reports/payments';
  static const reportsEstimates = '/reports/estimates';

  // Zakat planning (004). Every route renders the provisional banner
  // (release-scope rules 6 and 7); no route name uses planning terms.
  static const planningHome = '/zakat-planning';
  static const planningTimeline = '/zakat-planning/timeline';
  static const planningPrices = '/zakat-planning/prices';
  static const planningScope = '/zakat-planning/scope';
  static const planningStartDate = '/zakat-planning/start-date';

  /// Arguments: the reached anniversary's [CalendarDate].
  static const planningReview = '/zakat-planning/review';
  static const planningEstimates = '/zakat-planning/estimates';
  static const planningPayments = '/zakat-planning/payments';
}

/// Opens the 002 observation screen on one account with a date prefilled
/// (the Zakat planning anniversary review's "Record a value for this
/// date").
final class ObservationPrefill {
  const ObservationPrefill({required this.accountId, required this.date});

  final AccountId accountId;
  final CalendarDate date;
}

/// Builds routes from explicitly injected view-model dependencies. Ledger
/// routes are dropped by the app when the session closes.
final class AppRouter {
  const AppRouter({
    required this.storage,
    required this.language,
    required this.service,
    required this.clock,
    required this.editors,
    required this.planning,
    this.capture,
    this.automaticSlipImport,
    this.imageSource = const UnavailableImageSource(),
    this.camera = const UnavailableImageSource(),
    this.backup,
    this.restore,
    this.outbox,
    this.delivery = const AppPrivateDelivery(),
    this.documentImport = const UnavailableDocumentImport(),
    this.reports,
  });

  final StorageViewModel storage;
  final LanguageController language;
  final LedgerService service;
  final Clock clock;
  final OpenEditors editors;
  final ZakatPlanningService planning;

  /// The slip inbox (005); its routes fall back home when not wired.
  final CaptureService? capture;
  final AutomaticSlipImport? automaticSlipImport;
  final ImageSourcePort imageSource;
  final ImageSourcePort camera;

  /// Backup and restore (005); their routes fall back home when not wired.
  final BackupService? backup;
  final RestoreService? restore;
  final OutboxStore? outbox;
  final ExportDeliveryPort delivery;
  final DocumentImportPort documentImport;

  /// Reports and CSV export (005); their routes fall back home when not
  /// wired.
  final ReportService? reports;

  /// The screen that edits a draft of this kind.
  Future<String> _draftRoute(String draftId) async {
    try {
      if (await service.lookupDraft(draftId) case DraftFound(
        draft: LedgerDraft(body: CommandDraftBody(:final payload)),
      )) {
        if (payload is ObservationPayload) return AppRoutes.observation;
        if (payload is SalePayload) return AppRoutes.sale;
        if (payload is TransferPayload) return AppRoutes.transfer;
        if (payload is ResolveTransferPayload) return AppRoutes.untracked;
        if (payload is ReviseOperationPayload ||
            payload is VoidOperationPayload) {
          return AppRoutes.correction;
        }
      }
      if (await service.lookupDraft(draftId) case DraftFound(
        draft: LedgerDraft(body: FormDraftBody(:final editor)),
      )) {
        return switch (editor) {
          FormEditorKind.transfer => AppRoutes.transfer,
          FormEditorKind.fxEvidence => AppRoutes.fx,
          FormEditorKind.untrackedLink => AppRoutes.untracked,
          FormEditorKind.sale => AppRoutes.sale,
          FormEditorKind.observation => AppRoutes.observation,
        };
      }
    } on LedgerStoreUnavailable {
      // The entry screen explains an unavailable dataset.
    }
    return AppRoutes.entry;
  }

  Route<void> onGenerateRoute(RouteSettings settings) {
    MaterialPageRoute<void> page(WidgetBuilder builder) =>
        MaterialPageRoute<void>(settings: settings, builder: builder);
    return switch (settings.name) {
      AppRoutes.about => page((_) => AboutScreen(language: language)),
      AppRoutes.accounts => page(
        (context) => SetupScreen(
          service: service,
          clock: clock,
          onAddAccount: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.newAccount),
          onEditSelection: (id) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.selection, arguments: id),
          onAccountDetails: (id) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.accountAudit, arguments: id),
        ),
      ),
      AppRoutes.accountAudit when settings.arguments is AccountId => page(
        (context) => AccountAuditScreen(
          service: service,
          clock: clock,
          accountId: settings.arguments! as AccountId,
          onEditSelection: (id) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.selection, arguments: id),
        ),
      ),
      AppRoutes.operationAudit when settings.arguments is OperationId => page(
        (context) => OperationAuditScreen(
          service: service,
          clock: clock,
          operationId: settings.arguments! as OperationId,
          onCorrect: (id) => Navigator.of(context).pushNamed<void>(
            AppRoutes.correction,
            arguments: CorrectionArgs(id),
          ),
          onVoid: (id) => Navigator.of(context).pushNamed<void>(
            AppRoutes.correction,
            arguments: CorrectionArgs(id, voiding: true),
          ),
        ),
      ),
      AppRoutes.correction => page(
        (_) => CorrectionScreen(
          service: service,
          clock: clock,
          editors: editors,
          editorRoute: AppRoutes.correction,
          operationId: switch (settings.arguments) {
            CorrectionArgs(:final operationId) => operationId,
            _ => null,
          },
          voiding: switch (settings.arguments) {
            CorrectionArgs(:final voiding) => voiding,
            _ => false,
          },
          draftId: settings.arguments is String
              ? settings.arguments! as String
              : null,
        ),
      ),
      AppRoutes.settings => page(
        (context) => DatasetSettingsScreen(
          storage: storage,
          onBackup: backup == null || outbox == null
              ? null
              : () => Navigator.of(context).pushNamed<void>(AppRoutes.backup),
          onRestore: restore == null
              ? null
              : () => Navigator.of(context).pushNamed<void>(AppRoutes.restore),
        ),
      ),
      AppRoutes.backup when backup != null && outbox != null => page(
        (_) =>
            BackupScreen(backup: backup!, delivery: delivery, outbox: outbox!),
      ),
      AppRoutes.restore when restore != null => page(
        (context) => RestoreScreen(
          restore: restore!,
          storage: storage,
          documentImport: documentImport,
          onBackupFirst: backup == null || outbox == null
              ? null
              : () => Navigator.of(context).pushNamed<void>(AppRoutes.backup),
        ),
      ),
      AppRoutes.inbox when capture != null => page(
        (context) => InboxScreen(
          capture: capture!,
          automaticSlipImport: automaticSlipImport,
          imageSource: imageSource,
          camera: camera,
          onReview: (id) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.inboxReview, arguments: id),
        ),
      ),
      AppRoutes.inboxReview
          when capture != null && settings.arguments is CaptureItemId =>
        page(
          (context) => CaptureReviewScreen(
            capture: capture!,
            service: service,
            clock: clock,
            itemId: settings.arguments! as CaptureItemId,
            onOpenCapture: (id) =>
                Navigator.of(context)
                    .pushNamed<void>(AppRoutes.inboxReview, arguments: id),
            onOpenEntry: (id) =>
                Navigator.of(context)
                    .pushNamed<void>(AppRoutes.operationAudit, arguments: id),
          ),
        ),
      AppRoutes.reports when reports != null => page(
        (context) => ReportsScreen(
          onSummary: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.reportsSummary),
          onHistory: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.reportsHistory),
          onPayments: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.reportsPayments),
          onAssessments: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.reportsEstimates),
        ),
      ),
      AppRoutes.reportsSummary when reports != null => page(
        (_) => SummaryReportScreen(
          reports: reports!,
          clock: clock,
          appVersion: appBuildVersion,
        ),
      ),
      AppRoutes.reportsHistory when reports != null => page(
        (_) => HistoryReportScreen(
          reports: reports!,
          clock: clock,
          appVersion: appBuildVersion,
        ),
      ),
      AppRoutes.reportsPayments when reports != null => page(
        (_) => PaymentReportScreen(
          reports: reports!,
          clock: clock,
          appVersion: appBuildVersion,
        ),
      ),
      AppRoutes.reportsEstimates when reports != null => page(
        (_) => AssessmentReportScreen(reports: reports!),
      ),
      AppRoutes.newAccount => page(
        (_) => AccountScreen(service: service, clock: clock),
      ),
      AppRoutes.selection when settings.arguments is AccountId => page(
        (_) => SelectionEditorScreen(
          service: service,
          clock: clock,
          accountId: settings.arguments! as AccountId,
        ),
      ),
      AppRoutes.groups => page(
        (_) => AggregationEditorScreen(service: service, clock: clock),
      ),
      AppRoutes.quickEntry => page(
        (context) => QuickEntryScreen(
          onAddAccount: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.newAccount),
          onDetailed: () => Navigator.of(context).pushNamed(AppRoutes.entry),
          service: service,
          clock: clock,
          onTransfer: () => Navigator.of(context).pushNamed(AppRoutes.transfer),
        ),
      ),
      AppRoutes.entry => page(
        (_) => EntryScreen(
          service: service,
          clock: clock,
          editors: editors,
          editorRoute: AppRoutes.entry,
          draftId: settings.arguments is String
              ? settings.arguments! as String
              : null,
        ),
      ),
      AppRoutes.transfer => page(
        (_) => TransferScreen(
          service: service,
          clock: clock,
          editors: editors,
          editorRoute: AppRoutes.transfer,
          draftId: settings.arguments is String
              ? settings.arguments! as String
              : null,
        ),
      ),
      AppRoutes.fx => page(
        (_) => FxEditorScreen(
          service: service,
          clock: clock,
          editors: editors,
          editorRoute: AppRoutes.fx,
          draftId: settings.arguments is String
              ? settings.arguments! as String
              : null,
        ),
      ),
      AppRoutes.untracked => page(
        (_) => UntrackedTransferReviewScreen(
          service: service,
          clock: clock,
          editors: editors,
          editorRoute: AppRoutes.untracked,
        ),
      ),
      AppRoutes.observation when settings.arguments is ObservationPrefill =>
        page(
          (_) => ObservationScreen(
            service: service,
            clock: clock,
            accountId: (settings.arguments! as ObservationPrefill).accountId,
            date: (settings.arguments! as ObservationPrefill).date,
          ),
        ),
      AppRoutes.observation => page(
        (_) => ObservationScreen(
          service: service,
          clock: clock,
          editors: editors,
          editorRoute: AppRoutes.observation,
          draftId: settings.arguments is String
              ? settings.arguments! as String
              : null,
        ),
      ),
      AppRoutes.sale => page(
        (_) => SaleScreen(
          service: service,
          clock: clock,
          editors: editors,
          editorRoute: AppRoutes.sale,
          draftId: settings.arguments is String
              ? settings.arguments! as String
              : null,
        ),
      ),
      AppRoutes.review => page(
        (context) => SelectionReviewScreen(
          service: service,
          clock: clock,
          onChange: (id) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.selection, arguments: id),
        ),
      ),
      AppRoutes.history => page(
        (context) => HistoryScreen(
          service: service,
          clock: clock,
          onOffset: (id) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.offset, arguments: id),
          onDetails: (id) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.operationAudit, arguments: id),
        ),
      ),
      AppRoutes.offset when settings.arguments is OperationId => page(
        (_) => RefundEditorScreen(
          service: service,
          clock: clock,
          original: settings.arguments! as OperationId,
        ),
      ),
      AppRoutes.templates => page(
        (context) => TemplatesScreen(
          service: service,
          clock: clock,
          onResumeDraft: (id) async =>
              Navigator.of(context)
                  .pushNamed<void>(await _draftRoute(id), arguments: id),
          onEditTemplate: (template) => Navigator.of(context)
              .pushNamed<void>(AppRoutes.templateEditor, arguments: template),
        ),
      ),
      AppRoutes.templateEditor => page(
        (_) => TemplateEditorScreen(
          service: service,
          clock: clock,
          template: settings.arguments is EntryTemplate
              ? settings.arguments! as EntryTemplate
              : null,
        ),
      ),
      AppRoutes.planningHome => page(
        (context) => PlanningHomeScreen(
          planning: planning,
          onTimeline: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.planningTimeline),
          onPrices: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.planningPrices),
          onScope: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.planningScope),
          onStartDate: () =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.planningStartDate),
          onEstimates: () =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.planningEstimates),
          onPayments: () =>
              Navigator.of(context).pushNamed<void>(AppRoutes.planningPayments),
          onReview: (date) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.planningReview, arguments: date),
        ),
      ),
      AppRoutes.planningTimeline => page(
        (context) => TimelineScreen(
          planning: planning,
          service: service,
          onReview: (date) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.planningReview, arguments: date),
          onFx: () => Navigator.of(context).pushNamed<void>(AppRoutes.fx),
        ),
      ),
      AppRoutes.planningPrices => page(
        (_) => BenchmarkScreen(planning: planning, clock: clock),
      ),
      AppRoutes.planningScope => page(
        (context) => ScopeHistoryScreen(
          planning: planning,
          service: service,
          clock: clock,
          onEditSelection: (id) =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.selection, arguments: id),
        ),
      ),
      AppRoutes.planningStartDate => page(
        (_) => StartDateScreen(planning: planning, clock: clock),
      ),
      AppRoutes.planningReview when settings.arguments is CalendarDate => page(
        (context) => AnniversaryReviewScreen(
          planning: planning,
          anniversary: settings.arguments! as CalendarDate,
          onRecordValue: (id, date) => Navigator.of(context).pushNamed<void>(
            AppRoutes.observation,
            arguments: ObservationPrefill(accountId: id, date: date),
          ),
          onEstimates: () =>
              Navigator.of(context)
                  .pushNamed<void>(AppRoutes.planningEstimates),
        ),
      ),
      AppRoutes.planningEstimates => page(
        (_) => SnapshotsScreen(planning: planning),
      ),
      AppRoutes.planningPayments => page(
        (_) =>
            PaymentsScreen(planning: planning, service: service, clock: clock),
      ),
      // Unknown names fall back to the storage-gated home.
      _ => MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.home),
        builder: (context) => StorageGate(
          storage: storage,
          language: language,
          onAbout: () => Navigator.of(context).pushNamed(AppRoutes.about),
          onRestore: restore == null
              ? null
              : () => Navigator.of(context).pushNamed(AppRoutes.restore),
          onQuickEntry: () =>
              Navigator.of(context).pushNamed(AppRoutes.quickEntry),
          openBuilder: (context) => OverviewScreen(
            service: service,
            clock: clock,
            onManageAccounts: () =>
                Navigator.of(context).pushNamed(AppRoutes.accounts),
            onPortfolioGroups: () =>
                Navigator.of(context).pushNamed(AppRoutes.groups),
            onNewEntry: () => Navigator.of(context).pushNamed(AppRoutes.entry),
            onHistory: () => Navigator.of(context).pushNamed(AppRoutes.history),
            onDrafts: () =>
                Navigator.of(context).pushNamed(AppRoutes.templates),
            onTransfer: () =>
                Navigator.of(context).pushNamed(AppRoutes.transfer),
            onFx: () => Navigator.of(context).pushNamed(AppRoutes.fx),
            onUntracked: () =>
                Navigator.of(context).pushNamed(AppRoutes.untracked),
            onObservation: () =>
                Navigator.of(context).pushNamed(AppRoutes.observation),
            onSale: () => Navigator.of(context).pushNamed(AppRoutes.sale),
            onReview: () => Navigator.of(context).pushNamed(AppRoutes.review),
            onSettings: () =>
                Navigator.of(context).pushNamed(AppRoutes.settings),
            onZakatPlanning: () =>
                Navigator.of(context).pushNamed(AppRoutes.planningHome),
            onInbox: capture == null
                ? null
                : () => Navigator.of(context).pushNamed(AppRoutes.inbox),
            onReports: reports == null
                ? null
                : () => Navigator.of(context).pushNamed(AppRoutes.reports),
          ),
        ),
      ),
    };
  }
}
