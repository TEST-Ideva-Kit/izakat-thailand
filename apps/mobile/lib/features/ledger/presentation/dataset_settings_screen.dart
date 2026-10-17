/// Settings for the local dataset: where the data lives, encrypted backup
/// and restore (005, offered when wired), and the explicit, confirmed
/// deletion of everything this app stored on the device. Deleting
/// is distinct from voiding a record or archiving an account (both keep
/// history) and from the recovery reset, which is offered without opening
/// the database on the unavailable screen. Backups or exports saved or
/// shared elsewhere, and original photos, are separate and are not removed.
library;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import 'ledger_format.dart';
import 'storage_view_model.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class DatasetSettingsKeys {
  static const delete = ValueKey<String>('settings-delete');
  static const understand = ValueKey<String>('settings-delete-understand');
  static const confirm = ValueKey<String>('settings-delete-confirm');
  static const backup = ValueKey<String>('settings-backup');
  static const restore = ValueKey<String>('settings-restore');
}

class DatasetSettingsScreen extends StatelessWidget {
  const DatasetSettingsScreen({
    super.key,
    required this.storage,
    this.onBackup,
    this.onRestore,
  });

  final StorageViewModel storage;

  /// Opens the encrypted backup screen (005); hidden when not wired.
  final VoidCallback? onBackup;

  /// Opens the restore screen (005); hidden when not wired.
  final VoidCallback? onRestore;

  Future<void> _delete(BuildContext context) async {
    if (!PrivacyCover.allowsSubmission(context)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteDialog(),
    );
    if (confirmed != true || !context.mounted) return;
    // The app may have been backgrounded while the dialog was open.
    if (!PrivacyCover.allowsSubmission(context)) return;
    await storage.deleteDataset();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListenableBuilder(
                listenable: storage,
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.settingsStorage),
                    if (onBackup != null || onRestore != null) ...[
                      const SizedBox(height: 24),
                      SectionHeading(l10n.settingsBackupHeading),
                      Text(l10n.backupSameInstallLimitation),
                      if (onBackup case final open?) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: DatasetSettingsKeys.backup,
                          onPressed: storage.busy ? null : open,
                          icon: const Icon(Icons.lock_outline),
                          label: Text(l10n.backupCreateAction),
                        ),
                      ],
                      if (onRestore case final open?) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: DatasetSettingsKeys.restore,
                          onPressed: storage.busy ? null : open,
                          icon: const Icon(Icons.settings_backup_restore),
                          label: Text(l10n.restoreBackupTitle),
                        ),
                      ],
                    ],
                    const SizedBox(height: 24),
                    SectionHeading(l10n.deleteDataHeading),
                    Text(l10n.deleteDataExplanation),
                    const SizedBox(height: 8),
                    Text(l10n.deletionSeparateCopies),
                    const SizedBox(height: 8),
                    Text(l10n.deleteDataDistinct),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      key: DatasetSettingsKeys.delete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: storage.busy || storage.status.identity == null
                          ? null
                          : () => _delete(context),
                      icon: const Icon(Icons.delete_forever_outlined),
                      label: Text(l10n.deleteDataAction),
                    ),
                    if (storage.actionFailed) ...[
                      const SizedBox(height: 8),
                      ErrorLine(l10n.actionFailed),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks for an explicit acknowledgement before the destructive step.
class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  bool _understood = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.deleteDataConfirmTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.deleteDataExplanation),
            const SizedBox(height: 8),
            Text(l10n.deletionSeparateCopies),
            CheckboxListTile(
              key: DatasetSettingsKeys.understand,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _understood,
              onChanged: (v) => setState(() => _understood = v ?? false),
              title: Text(l10n.deleteDataUnderstand),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelAction),
        ),
        FilledButton(
          key: DatasetSettingsKeys.confirm,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: _understood ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.deleteDataAction),
        ),
      ],
    );
  }
}
