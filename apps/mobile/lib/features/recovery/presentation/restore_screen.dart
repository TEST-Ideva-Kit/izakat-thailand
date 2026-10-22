/// Restore from a backup (005 T017; FR-016 to FR-019).
///
/// A backup kept in the app-private outbox, or a backup file imported
/// through the document import port (T029: another phone's backup), is
/// validated on a staged copy with the passphrase. For an import, the file
/// is chosen after the passphrase is entered and streamed straight into
/// staging, so nothing is held open in between; each check picks it again.
/// Each failure has its own plain message with "nothing changed". A valid backup shows its summary (date, app and
/// data versions, record counts; no amounts) and policy IDs this build does
/// not know, which are restored read-only. Replacing needs an explicit
/// confirmation, and over an unreadable dataset also the reset
/// confirmation; "Back up current records first" is offered. The
/// passphrase field is obscured and cleared as soon as it is read; the key
/// bytes are zero-filled after use.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/storage_lifecycle.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/dataset_deletion.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../../ledger/presentation/storage_view_model.dart';
import '../application/ports.dart';
import '../application/restore_service.dart';
import '../data/outbox_store.dart';
import '../data/restore_stager.dart';
import '../domain/backup_manifest.dart';
import '../domain/passphrase_policy.dart';
import '../domain/recovery_outcomes.dart';
import 'backup_screen.dart';

/// Keys for tests and accessibility checks (non-secret).
abstract final class RestoreKeys {
  static const passphrase = ValueKey<String>('restore-passphrase');
  static const check = ValueKey<String>('restore-check');
  static const summary = ValueKey<String>('restore-summary');
  static const replaceUnderstood = ValueKey<String>(
    'restore-replace-understood',
  );
  static const resetUnderstood = ValueKey<String>('restore-reset-understood');
  static const replace = ValueKey<String>('restore-replace');
  static const backupFirst = ValueKey<String>('restore-backup-first');
  static const done = ValueKey<String>('restore-done');
  static const importFile = ValueKey<String>('restore-import-file');

  static ValueKey<String> entry(String name) =>
      ValueKey<String>('restore-entry-$name');
}

/// One message per validation outcome; a damaged file and a file that is
/// not a backup read the same (spec Story 4).
String recoveryOutcomeText(AppLocalizations l10n, RecoveryOutcome outcome) =>
    switch (outcome) {
      RecoveryOutcome.notABackup ||
      RecoveryOutcome.damaged => l10n.restoreOutcomeDamaged,
      RecoveryOutcome.wrongPassword => l10n.restoreOutcomeWrongPassphrase,
      RecoveryOutcome.incompatibleNewer => l10n.restoreOutcomeIncompatibleNewer,
      RecoveryOutcome.incompatibleOlder => l10n.restoreOutcomeIncompatibleOlder,
      RecoveryOutcome.incompatibleFormat =>
        l10n.restoreOutcomeIncompatibleFormat,
      RecoveryOutcome.storageFull => l10n.restoreOutcomeStorageFull,
      RecoveryOutcome.ioFailure => l10n.restoreOutcomeIoFailure,
    };

String documentImportOutcomeText(
  AppLocalizations l10n,
  DocumentImportOutcome outcome,
) => switch (outcome) {
  DocumentImportOutcome.cancelled => l10n.restoreImportCancelled,
  DocumentImportOutcome.permissionDenied => l10n.restoreImportPermissionDenied,
  DocumentImportOutcome.unavailable => l10n.restoreImportUnavailable,
  DocumentImportOutcome.failed => l10n.restoreImportFailed,
};

String restoreRefusalText(AppLocalizations l10n, RestoreRefusal refusal) =>
    switch (refusal) {
      RestoreRefusal.notConfirmed => l10n.restoreRefusalNotConfirmed,
      RestoreRefusal.resetConfirmationRequired =>
        l10n.restoreRefusalResetRequired,
      RestoreRefusal.identityConflict => l10n.restoreRefusalIdentityConflict,
      RestoreRefusal.datasetNotReplaceable => l10n.restoreRefusalNotReplaceable,
      RestoreRefusal.cancelled => l10n.restoreRefusalCancelled,
    };

class RestoreViewModel extends ChangeNotifier {
  RestoreViewModel({
    required this._restore,
    required this._storage,
    DocumentImportPort? documentImport,
  }) : _import = documentImport;

  /// The [selected] value of "Import a backup file"; never an outbox name.
  static const String importChoice = 'import-file';

  final RestoreService _restore;
  final StorageViewModel _storage;
  final DocumentImportPort? _import;

  bool loading = true;
  List<OutboxEntry> backups = const [];
  String? selected;
  bool checking = false;
  bool replacing = false;
  bool completed = false;

  /// The last failure, as a message code.
  RecoveryOutcome? failure;
  PassphraseIssue? issue;
  RestoreRefusal? refusal;
  DocumentImportOutcome? importOutcome;

  StagedRestore? staged;
  PassphraseKey? _key;
  bool replaceUnderstood = false;
  bool resetUnderstood = false;
  bool _disposed = false;

  /// The current dataset cannot be read: replacing it is a reset too.
  bool get datasetUnavailable =>
      _storage.status.phase == StoragePhase.unavailable;

  bool get canReplace =>
      staged != null &&
      !replacing &&
      replaceUnderstood &&
      (!datasetUnavailable || resetUnderstood);

  Future<void> load() async {
    try {
      backups = (await _restore.backups()).reversed.toList();
    } on Object {
      backups = const [];
      failure = RecoveryOutcome.ioFailure;
    }
    loading = false;
    _notify();
  }

  /// Chooses another backup; any staged one is discarded.
  Future<void> select(String name) async {
    if (checking || replacing || name == selected) return;
    await _discardStaged();
    selected = name;
    _clearMessages();
    _notify();
  }

  /// Validates the selected backup with [passphrase] on a staged copy. For
  /// [importChoice] the file is chosen now and streamed into staging.
  Future<void> check(String passphrase) async {
    final name = selected;
    if (name == null || checking || replacing) return;
    await _discardStaged();
    _clearMessages();
    final PassphraseKey key;
    switch (restorePassphraseKey(passphrase)) {
      case PassphraseRejected(:final issues):
        issue = issues.first;
        _notify();
        return;
      case PassphraseAccepted(key: final accepted):
        key = accepted;
    }
    checking = true;
    _notify();
    try {
      final StageResult result;
      if (name == importChoice) {
        switch (await _pickImport()) {
          case DocumentImportRefused(:final outcome):
            importOutcome = outcome;
            key.dispose();
            return;
          case DocumentPicked(:final bytes):
            result = await _restore.stageFromStream(bytes, key);
        }
      } else {
        result = await _restore.stageFromOutbox(name, key);
      }
      switch (result) {
        case StageOk(staged: final ok):
          if (_disposed) {
            key.dispose();
            await _restore.discard(ok);
            return;
          }
          staged = ok;
          _key = key;
        case StageFailed(:final outcome):
          failure = outcome;
          key.dispose();
      }
    } on Object {
      failure = RecoveryOutcome.ioFailure;
      key.dispose();
    } finally {
      checking = false;
      _notify();
    }
  }

  Future<DocumentImportResult> _pickImport() async =>
      await _import?.pickBackup() ??
      const DocumentImportRefused(DocumentImportOutcome.unavailable);

  void setReplaceUnderstood(bool value) {
    replaceUnderstood = value;
    _notify();
  }

  void setResetUnderstood(bool value) {
    resetUnderstood = value;
    _notify();
  }

  /// Replaces the current dataset with the staged backup.
  Future<void> replace() async {
    final ready = staged;
    final key = _key;
    if (!canReplace || ready == null || key == null) return;
    final identity = _storage.status.identity;
    final reset = datasetUnavailable && identity != null
        ? DeletionConfirmation(identity)
        : null;
    replacing = true;
    _clearMessages();
    _notify();
    try {
      switch (await _restore.replace(
        ready,
        key,
        ReplaceConfirmation(ready),
        reset: reset,
      )) {
        case RestoreCompleted():
          completed = true;
        case RestoreRefused(:final reason):
          refusal = reason;
          await _restore.discard(ready);
        case RestoreFailed(:final outcome, :final beforeS0):
          failure = outcome;
          // After S0 the journal owns staging; before it nothing else
          // removes the staged copy.
          if (beforeS0) await _restore.discard(ready);
      }
    } on Object {
      failure = RecoveryOutcome.ioFailure;
    } finally {
      key.dispose();
      _key = null;
      staged = null;
      replacing = false;
      replaceUnderstood = false;
      resetUnderstood = false;
      _notify();
    }
  }

  Future<void> _discardStaged() async {
    final old = staged;
    staged = null;
    _key?.dispose();
    _key = null;
    replaceUnderstood = false;
    resetUnderstood = false;
    if (old != null) await _restore.discard(old);
  }

  void _clearMessages() {
    failure = null;
    issue = null;
    refusal = null;
    importOutcome = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    // A running replacement owns the key and staging until it settles.
    if (!replacing) unawaited(_discardStaged());
    super.dispose();
  }
}

class RestoreScreen extends StatefulWidget {
  const RestoreScreen({
    super.key,
    required this.restore,
    required this.storage,
    this.documentImport,
    this.onBackupFirst,
  });

  final RestoreService restore;
  final StorageViewModel storage;

  /// Imports a backup file; without it only outbox backups are offered.
  final DocumentImportPort? documentImport;

  /// Opens the backup screen (offered before replacing).
  final VoidCallback? onBackupFirst;

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  late final RestoreViewModel _model = RestoreViewModel(
    restore: widget.restore,
    storage: widget.storage,
    documentImport: widget.documentImport,
  )..load();
  final TextEditingController _passphrase = TextEditingController();

  @override
  void dispose() {
    _model.dispose();
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final passphrase = _passphrase.text;
    _passphrase.clear();
    await whenSubmissionAllowed(context, () => _model.check(passphrase));
  }

  Future<void> _replace() async {
    // Replacing closes the open dataset, and the app then leaves this
    // screen; the result is announced through the app's messenger.
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = AppLocalizations.of(context);
    await whenSubmissionAllowed(context, _model.replace);
    if (!mounted && _model.completed) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.restoreBackupCompleted)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.restoreBackupTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_model, widget.storage]),
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: _body(context, l10n),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final model = _model;
    if (model.loading) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (model.completed) {
      return Semantics(
        liveRegion: true,
        child: Row(
          key: RestoreKeys.done,
          children: [
            const ExcludeSemantics(child: Icon(Icons.check_circle_outline)),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.restoreBackupCompleted)),
          ],
        ),
      );
    }
    final busy = model.checking || model.replacing;
    final staged = model.staged;
    final messages = [
      if (model.issue case final i?) passphraseIssueText(l10n, i),
      if (model.failure case final f?) recoveryOutcomeText(l10n, f),
      if (model.refusal case final r?) restoreRefusalText(l10n, r),
      if (model.importOutcome case final o?) documentImportOutcomeText(l10n, o),
    ];
    final canImport = widget.documentImport != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.restoreBackupIntro),
        if (canImport) ...[
          const SizedBox(height: 8),
          Text(l10n.restoreBackupSources),
        ],
        const SizedBox(height: 16),
        if (model.backups.isEmpty) Text(l10n.restoreBackupNone),
        if (model.backups.isNotEmpty || canImport)
          RadioGroup<String>(
            groupValue: model.selected,
            onChanged: (name) {
              if (!busy && name != null) unawaited(model.select(name));
            },
            child: Column(
              children: [
                for (final entry in model.backups)
                  RadioListTile<String>(
                    key: RestoreKeys.entry(entry.name),
                    value: entry.name,
                    enabled: !busy,
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.name),
                  ),
                if (canImport)
                  RadioListTile<String>(
                    key: RestoreKeys.importFile,
                    value: RestoreViewModel.importChoice,
                    enabled: !busy,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.restoreImportFileOption),
                    subtitle: Text(l10n.restoreImportFileHint),
                  ),
              ],
            ),
          ),
        if (model.selected != null && staged == null) ...[
          const SizedBox(height: 8),
          KeyedSubtree(
            key: RestoreKeys.passphrase,
            child: SecretTextField(
              controller: _passphrase,
              enabled: !busy,
              label: l10n.restoreBackupPassphraseLabel,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: RestoreKeys.check,
            onPressed: busy ? null : _check,
            child: Text(l10n.restoreBackupCheckAction),
          ),
        ],
        if (model.checking) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(semanticsLabel: l10n.restoreBackupChecking),
          Text(l10n.restoreBackupChecking),
        ],
        FeedbackList(messages),
        if (staged != null) ...[
          const SizedBox(height: 16),
          RestoreSummary(
            key: RestoreKeys.summary,
            manifest: staged.manifest,
            unknownPolicyIds: staged.unknownPolicyIds,
          ),
          const SizedBox(height: 12),
          Text(l10n.restoreBackupReplaceWarning),
          if (widget.onBackupFirst case final backupFirst?
              when !model.datasetUnavailable)
            OutlinedButton.icon(
              key: RestoreKeys.backupFirst,
              onPressed: busy ? null : backupFirst,
              icon: const Icon(Icons.lock_outline),
              label: Text(l10n.restoreBackupFirstAction),
            ),
          CheckboxListTile(
            key: RestoreKeys.replaceUnderstood,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: model.replaceUnderstood,
            onChanged: busy
                ? null
                : (v) => model.setReplaceUnderstood(v ?? false),
            title: Text(l10n.restoreBackupReplaceUnderstand),
          ),
          if (model.datasetUnavailable) ...[
            Text(l10n.restoreBackupResetWarning),
            CheckboxListTile(
              key: RestoreKeys.resetUnderstood,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: model.resetUnderstood,
              onChanged: busy
                  ? null
                  : (v) => model.setResetUnderstood(v ?? false),
              title: Text(l10n.restoreBackupResetUnderstand),
            ),
          ],
          const SizedBox(height: 8),
          FilledButton(
            key: RestoreKeys.replace,
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: model.canReplace ? _replace : null,
            child: Text(l10n.restoreBackupReplaceAction),
          ),
        ],
        if (model.replacing) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(semanticsLabel: l10n.restoreBackupReplacing),
          Semantics(liveRegion: true, child: Text(l10n.restoreBackupReplacing)),
        ],
      ],
    );
  }
}

/// The manifest summary shown before a replacement: no amounts, names or
/// notes exist in a manifest.
class RestoreSummary extends StatelessWidget {
  const RestoreSummary({
    super.key,
    required this.manifest,
    required this.unknownPolicyIds,
  });

  final BackupManifest manifest;
  final List<String> unknownPolicyIds;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.restoreBackupSummaryHeading),
            Text(
              l10n.backupCreatedAt(
                backupTimeText(context, manifest.createdAtUtc),
              ),
            ),
            Text(l10n.restoreBackupAppVersion(manifest.appVersion)),
            Text(l10n.restoreBackupSchemaVersion('${manifest.schemaVersion}')),
            for (final line in manifestCountLines(l10n, manifest)) Text(line),
            if (unknownPolicyIds.isNotEmpty)
              Text(l10n.restoreBackupUnknownRules(unknownPolicyIds.join(', '))),
          ],
        ),
      ),
    );
  }
}
