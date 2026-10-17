import 'package:flutter/material.dart';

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

  /// Arguments: the draft ID to resume, or null.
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
  });

  final StorageViewModel storage;
  final LanguageController language;
  final LedgerService service;
  final Clock clock;
  final OpenEditors editors;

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
        (_) => DatasetSettingsScreen(storage: storage),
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
      // Unknown names fall back to the storage-gated home.
      _ => MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.home),
        builder: (context) => StorageGate(
          storage: storage,
          language: language,
          onAbout: () => Navigator.of(context).pushNamed(AppRoutes.about),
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
          ),
        ),
      ),
    };
  }
}
