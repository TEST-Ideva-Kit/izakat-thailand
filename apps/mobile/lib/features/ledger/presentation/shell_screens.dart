/// Startup, recovery and home screens of the app shell. They show storage
/// status codes as localized text only: no balances, amounts or record
/// content, and never an empty or zero ledger while data is unavailable.
library;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'issue_text.dart';
import 'language_controller.dart';
import 'storage_view_model.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class ShellKeys {
  static const languageMenu = ValueKey<String>('shell-language-menu');
  static const about = ValueKey<String>('shell-about');
  static const primaryAction = ValueKey<String>('shell-primary-action');
  static const resetAction = ValueKey<String>('shell-reset-action');
  static const restoreAction = ValueKey<String>('shell-restore-action');
  static const notice = ValueKey<String>('shell-notice');
}

/// App bar with the language switch and the about page, over a scrollable
/// body that reflows for large text.
class ShellScaffold extends StatelessWidget {
  const ShellScaffold({
    super.key,
    required this.language,
    required this.body,
    this.onAbout,
    this.title,
    this.bottomBar,
  });

  final LanguageController language;
  final Widget body;
  final VoidCallback? onAbout;
  final String? title;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: bottomBar,
      appBar: AppBar(
        title: Text(title ?? l10n.appTitle),
        actions: [
          ListenableBuilder(
            listenable: language,
            builder: (context, _) => PopupMenuButton<AppLanguage>(
              key: ShellKeys.languageMenu,
              icon: const Icon(Icons.translate),
              tooltip: l10n.languageMenuTooltip,
              initialValue: language.language,
              onSelected: language.select,
              itemBuilder: (context) => [
                for (final option in AppLanguage.values)
                  CheckedPopupMenuItem<AppLanguage>(
                    value: option,
                    checked: option == language.language,
                    child: Text(_languageName(l10n, option)),
                  ),
              ],
            ),
          ),
          if (onAbout != null)
            IconButton(
              key: ShellKeys.about,
              icon: const Icon(Icons.info_outline),
              tooltip: l10n.aboutTooltip,
              onPressed: onAbout,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: body,
            ),
          ),
        ),
      ),
    );
  }

  static String _languageName(AppLocalizations l10n, AppLanguage language) =>
      switch (language) {
        AppLanguage.system => l10n.languageSystem,
        AppLanguage.english => l10n.languageEnglish,
        AppLanguage.thai => l10n.languageThai,
      };
}

/// The prototype and scope disclaimer shown on every shell screen.
class PrototypeNotice extends StatelessWidget {
  const PrototypeNotice({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: scheme.onTertiaryContainer);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer.withValues(alpha: compact ? .55 : 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.info_outline,
                size: 20,
                color: scheme.onTertiaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.prototypeNotice,
                      style: text?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 4),
                      Text(l10n.noCalculationNotice, style: text),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chooses the screen for the current storage state.
class StorageGate extends StatelessWidget {
  const StorageGate({
    super.key,
    required this.storage,
    required this.language,
    required this.onAbout,
    required this.openBuilder,
    this.onQuickEntry,
    this.onRestore,
  });

  final StorageViewModel storage;
  final LanguageController language;
  final VoidCallback onAbout;

  /// Opens restore from a backup kept in the app (005); offered on the
  /// unavailable screen when the dataset could be reset.
  final VoidCallback? onRestore;

  /// Builds the ledger home; called only while a session is open.
  final WidgetBuilder openBuilder;
  final VoidCallback? onQuickEntry;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: storage,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final Widget body = switch (storage.view) {
        StorageView.opening => _Progress(l10n.statusOpening),
        StorageView.creating => _Progress(l10n.statusCreating),
        StorageView.resuming => _Progress(l10n.statusResuming),
        StorageView.recovering => _Progress(l10n.statusRecovering),
        StorageView.closed => _ClosedView(storage),
        StorageView.welcome => _WelcomeView(storage),
        // Keyed by session: a reopened dataset always gets a fresh home,
        // even when no frame ran while it was closed (frames do not run
        // while the app is paused), so no view of a closed session stays.
        StorageView.open => KeyedSubtree(
          key: ObjectKey(storage.openSession),
          child: openBuilder(context),
        ),
        StorageView.unavailable => _UnavailableView(
          storage,
          onRestore: onRestore,
        ),
        StorageView.deletionPending => _DeletionPendingView(storage),
      };
      return ShellScaffold(
        language: language,
        onAbout: onAbout,
        bottomBar: storage.view == StorageView.open && onQuickEntry != null
            ? SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const ValueKey('home-quick-entry'),
                          onPressed: onQuickEntry,
                          icon: const Icon(Icons.add),
                          label: Text(l10n.dailyAddRecord),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : null,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (storage.view != StorageView.welcome) ...[
              PrototypeNotice(compact: storage.view == StorageView.open),
              const SizedBox(height: 16),
            ],
            body,
            _Notice(storage),
          ],
        ),
      );
    },
  );
}

/// About page: storage and scope explanation.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.language});

  final LanguageController language;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ShellScaffold(
      language: language,
      title: l10n.aboutTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.appSubtitle, style: text.headlineSmall),
          ),
          const SizedBox(height: 16),
          const PrototypeNotice(),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(l10n.aboutStorageHeading, style: text.titleMedium),
          ),
          const SizedBox(height: 8),
          Text(l10n.localStorageNotice),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(l10n.aboutScopeHeading, style: text.titleMedium),
          ),
          const SizedBox(height: 8),
          Text(l10n.noCalculationNotice),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 24),
      CircularProgressIndicator(semanticsLabel: label),
      const SizedBox(height: 16),
      ExcludeSemantics(child: Text(label, textAlign: TextAlign.center)),
    ],
  );
}

class _StatusBody extends StatelessWidget {
  const _StatusBody({
    required this.icon,
    required this.title,
    required this.body,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final List<String> body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 48)),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            title,
            style: text.headlineSmall,
            textAlign: TextAlign.center,
          ),
        ),
        for (final paragraph in body) ...[
          const SizedBox(height: 12),
          Text(paragraph, textAlign: TextAlign.center),
        ],
        for (final action in actions) ...[const SizedBox(height: 12), action],
      ],
    );
  }
}

class _ClosedView extends StatelessWidget {
  const _ClosedView(this.storage);

  final StorageViewModel storage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _StatusBody(
      icon: Icons.lock_outline,
      title: l10n.closedTitle,
      body: [l10n.closedBody],
      actions: [
        FilledButton(
          key: ShellKeys.primaryAction,
          onPressed: storage.start,
          child: Text(l10n.reopenAction),
        ),
      ],
    );
  }
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView(this.storage);

  final StorageViewModel storage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.inverseSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 34,
                    color: colors.inversePrimary,
                  ),
                ),
                const SizedBox(height: 24),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.welcomeTitle,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: colors.onInverseSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.appSubtitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.inversePrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.localStorageNotice,
                  style: TextStyle(color: colors.onInverseSurface),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(l10n.welcomeBody),
        const SizedBox(height: 16),
        const PrototypeNotice(),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: ShellKeys.primaryAction,
          onPressed: storage.createDataset,
          icon: const Icon(Icons.arrow_forward),
          iconAlignment: IconAlignment.end,
          label: Text(l10n.createDatasetAction),
        ),
      ],
    );
  }
}

class _UnavailableView extends StatelessWidget {
  const _UnavailableView(this.storage, {this.onRestore});

  final StorageViewModel storage;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = storage.recoveryActions;
    return _StatusBody(
      icon: Icons.error_outline,
      title: l10n.unavailableTitle,
      body: [
        unavailableReasonText(l10n, storage.status),
        l10n.unavailablePreserved,
        if (actions.needsAssistance) l10n.unavailableAssistance,
      ],
      actions: [
        FilledButton(
          key: ShellKeys.primaryAction,
          onPressed: actions.resumeSetup ? storage.resumeSetup : storage.retry,
          child: Text(
            actions.resumeSetup ? l10n.resumeSetupAction : l10n.retryAction,
          ),
        ),
        if (actions.resumeSetup)
          OutlinedButton(
            onPressed: storage.retry,
            child: Text(l10n.retryAction),
          ),
        if (actions.resetDataset || actions.resetOrphanKeys)
          OutlinedButton(
            key: ShellKeys.resetAction,
            onPressed: () => _confirmRecovery(context, storage),
            child: Text(
              actions.resetOrphanKeys
                  ? l10n.removeKeysAction
                  : l10n.resetAction,
            ),
          ),
        // Restoring over an unreadable dataset needs the same reset
        // confirmation, given on the restore screen (005 FR-019).
        if (actions.resetDataset && onRestore != null)
          OutlinedButton(
            key: ShellKeys.restoreAction,
            onPressed: onRestore,
            child: Text(l10n.restoreBackupTitle),
          ),
      ],
    );
  }
}

class _DeletionPendingView extends StatelessWidget {
  const _DeletionPendingView(this.storage);

  final StorageViewModel storage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _StatusBody(
      icon: Icons.delete_outline,
      title: l10n.deletionPendingTitle,
      body: [l10n.deletionPendingBody],
      actions: [
        FilledButton(
          key: ShellKeys.primaryAction,
          onPressed: () => _confirmRecovery(context, storage),
          child: Text(l10n.finishDeletionAction),
        ),
      ],
    );
  }
}

/// Shows the latest recovery outcome or action failure to screen readers.
class _Notice extends StatelessWidget {
  const _Notice(this.storage);

  final StorageViewModel storage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final outcome = storage.lastOutcome;
    final String? message = storage.actionFailed
        ? l10n.actionFailed
        : outcome == null
        ? null
        : deletionOutcomeText(l10n, outcome);
    if (message == null || storage.busy) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        key: ShellKeys.notice,
        liveRegion: true,
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Inspects without decrypting, asks for explicit confirmation, then runs
/// the destructive recovery step.
Future<void> _confirmRecovery(
  BuildContext context,
  StorageViewModel storage,
) async {
  final plan = await storage.planRecovery();
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context);
  final String body;
  final String confirm;
  switch (plan) {
    // Irreversible local removal; photos and exports are separate copies.
    case ResetDatasetPlan():
      (body, confirm) = (
        '${l10n.resetConfirmBody}\n\n${l10n.deletionSeparateCopies}',
        l10n.confirmDeleteAction,
      );
    case FinishDeletionPlan():
      (body, confirm) = (
        '${l10n.finishDeletionConfirmBody}\n\n${l10n.deletionSeparateCopies}',
        l10n.finishDeletionAction,
      );
    case ResetOrphanKeysPlan(:final keyCount):
      (body, confirm) = (
        l10n.orphanKeysConfirmBody(keyCount),
        l10n.removeKeysAction,
      );
    case NoSafeRecovery():
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: SingleChildScrollView(
            child: Text(l10n.unavailableAssistance),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancelAction),
            ),
          ],
        ),
      );
      return;
  }
  if (!context.mounted) return;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.resetConfirmTitle),
      content: SingleChildScrollView(child: Text(body)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelAction),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  if (confirmed == true) await storage.confirmRecovery(plan);
}
