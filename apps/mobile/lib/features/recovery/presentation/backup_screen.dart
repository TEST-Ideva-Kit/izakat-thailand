/// Encrypted backup (005 T017; FR-011 to FR-015).
///
/// The backup passphrase is typed twice into obscured fields that never
/// suggest, correct or learn, and both fields are cleared as soon as they
/// are read. The screen states, before creation, that a forgotten
/// passphrase cannot be recovered, that it is separate from biometrics and
/// the screen lock, and that backups are kept inside the app on this phone
/// until the user saves or shares a copy elsewhere. Progress is shown and
/// the backup can be cancelled. A result shows "Created and verified" with
/// the date and record counts only; "Save or share" hands the verified,
/// encrypted container to the delivery port (the system share sheet, T029).
/// Passphrases are never stored, logged or shown; the key bytes are
/// zero-filled after use.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../../ledger/presentation/private_text_field.dart';
import '../application/backup_service.dart';
import '../application/ports.dart';
import '../data/outbox_store.dart';
import '../domain/backup_manifest.dart';
import '../domain/passphrase_policy.dart';

/// Keys for tests and accessibility checks (non-secret).
abstract final class BackupKeys {
  static const passphrase = ValueKey<String>('backup-passphrase');
  static const confirmation = ValueKey<String>('backup-confirmation');
  static const understood = ValueKey<String>('backup-understood');
  static const replaceOldest = ValueKey<String>('backup-replace-oldest');
  static const create = ValueKey<String>('backup-create');
  static const cancel = ValueKey<String>('backup-cancel');
  static const progress = ValueKey<String>('backup-progress');
  static const result = ValueKey<String>('backup-result');
  static const share = ValueKey<String>('backup-share');
}

String passphraseIssueText(
  AppLocalizations l10n,
  PassphraseIssue issue,
) => switch (issue) {
  PassphraseIssue.tooShort => l10n.backupIssueTooShort,
  PassphraseIssue.tooLong => l10n.backupIssueTooLong,
  PassphraseIssue.disallowedCharacter => l10n.backupIssueDisallowedCharacter,
  PassphraseIssue.rawKeySyntax => l10n.backupIssueRawKeySyntax,
  PassphraseIssue.confirmationMismatch => l10n.backupIssueConfirmationMismatch,
};

String backupOutcomeText(AppLocalizations l10n, BackupOutcome outcome) =>
    switch (outcome) {
      BackupOutcome.verified => l10n.backupCreatedVerified,
      BackupOutcome.cancelled => l10n.backupOutcomeCancelled,
      BackupOutcome.retentionLimit => l10n.backupOutcomeRetentionLimit(
        '$maxVerifiedBackups',
      ),
      BackupOutcome.storageUnavailable => l10n.backupOutcomeStorageUnavailable,
      BackupOutcome.storageFull => l10n.backupOutcomeStorageFull,
      BackupOutcome.ioFailure => l10n.backupOutcomeIoFailure,
      BackupOutcome.verificationFailed => l10n.backupOutcomeVerificationFailed,
    };

String deliveryOutcomeText(AppLocalizations l10n, DeliveryOutcome outcome) =>
    switch (outcome) {
      DeliveryOutcome.delivered => l10n.deliveryDelivered,
      DeliveryOutcome.cancelled => l10n.deliveryCancelled,
      DeliveryOutcome.notAvailableInThisBuild => l10n.deliveryNotAvailable,
      DeliveryOutcome.failed => l10n.deliveryFailed,
    };

String _stageText(AppLocalizations l10n, BackupStage? stage) => switch (stage) {
  null || BackupStage.snapshot => l10n.backupStageSnapshot,
  BackupStage.container => l10n.backupStageContainer,
  BackupStage.verifying => l10n.backupStageVerifying,
  BackupStage.done => l10n.backupStageDone,
};

/// Record counts of a manifest, one localized line each (no amounts).
List<String> manifestCountLines(
  AppLocalizations l10n,
  BackupManifest manifest,
) {
  final counts = manifest.recordCounts;
  String? line(String key, String Function(String count) text) =>
      counts[key] == null ? null : text('${counts[key]}');
  return [
    ?line('accounts', l10n.backupCountAccounts),
    ?line('operations', l10n.backupCountOperations),
    ?line('operation_revisions', l10n.backupCountRevisions),
    ?line('attachments', l10n.backupCountAttachments),
    ?line('capture_items', l10n.backupCountCaptureItems),
    ?line('templates', l10n.backupCountTemplates),
    ?line('assessments', l10n.backupCountAssessments),
    ?line('payments', l10n.backupCountPayments),
  ];
}

/// The creation time of a backup in the user's local time.
String backupTimeText(BuildContext context, DateTime createdAtUtc) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
        .add_Hm()
        .format(createdAtUtc.toLocal());

class BackupViewModel extends ChangeNotifier {
  BackupViewModel({
    required this._backup,
    required this._delivery,
    required this._outbox,
  });

  final BackupService _backup;
  final ExportDeliveryPort _delivery;
  final OutboxStore _outbox;

  bool loading = true;

  /// Verified backups kept in the outbox.
  int kept = 0;
  bool understood = false;
  bool replaceOldest = false;
  bool running = false;
  bool sharing = false;
  BackupStage? stage;
  List<PassphraseIssue> issues = const [];
  BackupResult? result;
  DeliveryOutcome? delivery;
  bool _cancelRequested = false;
  bool _disposed = false;

  bool get mustReplace => kept >= maxVerifiedBackups;

  bool get canCreate =>
      !loading && !running && understood && (!mustReplace || replaceOldest);

  Future<void> load() async {
    await _count();
    loading = false;
    _notify();
  }

  Future<void> _count() async {
    try {
      kept = (await _outbox.list()).length;
    } on Object {
      kept = 0;
    }
  }

  void setUnderstood(bool value) {
    understood = value;
    _notify();
  }

  void setReplaceOldest(bool value) {
    replaceOldest = value;
    _notify();
  }

  /// Validates both entries and, if accepted, creates and verifies a
  /// backup. The caller has already cleared its copies of the text.
  Future<void> create(String passphrase, String confirmation) async {
    if (!canCreate) return;
    result = null;
    delivery = null;
    final PassphraseKey key;
    switch (validateNewPassphrase(passphrase, confirmation: confirmation)) {
      case PassphraseRejected(issues: final found):
        issues = found;
        _notify();
        return;
      case PassphraseAccepted(key: final accepted):
        key = accepted;
    }
    issues = const [];
    running = true;
    stage = null;
    _cancelRequested = false;
    _notify();
    try {
      result = await _backup.createBackup(
        key,
        replaceOldest: replaceOldest,
        onProgress: (s) {
          stage = s;
          _notify();
        },
        isCancelled: () => _cancelRequested,
      );
    } finally {
      key.dispose();
      running = false;
      replaceOldest = false;
      await _count();
      _notify();
    }
  }

  /// The user's cancel; the backup stops at its next step.
  void cancel() {
    if (!running) return;
    _cancelRequested = true;
    _notify();
  }

  /// Hands the verified container to the delivery port.
  Future<void> share() async {
    final name = result?.name;
    if (name == null || sharing) return;
    sharing = true;
    delivery = null;
    _notify();
    try {
      final bytes = await _outbox.fileFor(name).readAsBytes();
      delivery = await _delivery.deliver(
        name: name,
        mediaType: ExportMediaType.backup,
        bytes: bytes,
      );
    } on Object {
      delivery = DeliveryOutcome.failed;
    } finally {
      sharing = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    // Leaving the screen cancels a running backup at its next step.
    _cancelRequested = true;
    super.dispose();
  }
}

/// An obscured passphrase input that never suggests, corrects or learns.
class SecretTextField extends StatelessWidget {
  const SecretTextField({
    super.key,
    required this.controller,
    required this.label,
    this.enabled = true,
    this.helperText,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final String? helperText;

  @override
  Widget build(BuildContext context) => PrivateTextField(
    controller: controller,
    enabled: enabled,
    obscureText: true,
    maxLength: maxPassphraseLength,
    decoration: InputDecoration(labelText: label, helperText: helperText),
  );
}

class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    required this.backup,
    required this.delivery,
    required this.outbox,
  });

  final BackupService backup;
  final ExportDeliveryPort delivery;
  final OutboxStore outbox;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  late final BackupViewModel _model = BackupViewModel(
    backup: widget.backup,
    delivery: widget.delivery,
    outbox: widget.outbox,
  )..load();
  final TextEditingController _passphrase = TextEditingController();
  final TextEditingController _confirmation = TextEditingController();

  @override
  void dispose() {
    _model.dispose();
    _passphrase.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    // Read once and clear at once; nothing keeps the text.
    final passphrase = _passphrase.text;
    final confirmation = _confirmation.text;
    _passphrase.clear();
    _confirmation.clear();
    await whenSubmissionAllowed(
      context,
      () => _model.create(passphrase, confirmation),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _model,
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
    final result = model.result;
    final idle = !model.running;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.backupIntro),
        const SizedBox(height: 12),
        _Notice(icon: Icons.warning_amber, text: l10n.backupForgottenWarning),
        _Notice(
          icon: Icons.fingerprint,
          text: l10n.backupSeparateFromDeviceLock,
        ),
        _Notice(icon: Icons.phone_android, text: l10n.backupKeepCopyElsewhere),
        const SizedBox(height: 8),
        Text(l10n.backupKeptCount('${model.kept}', '$maxVerifiedBackups')),
        const SizedBox(height: 16),
        Text(l10n.backupPolicyRules),
        const SizedBox(height: 8),
        KeyedSubtree(
          key: BackupKeys.passphrase,
          child: SecretTextField(
            controller: _passphrase,
            enabled: idle,
            label: l10n.backupPassphraseLabel,
          ),
        ),
        KeyedSubtree(
          key: BackupKeys.confirmation,
          child: SecretTextField(
            controller: _confirmation,
            enabled: idle,
            label: l10n.backupPassphraseConfirmLabel,
          ),
        ),
        for (final issue in model.issues)
          ErrorLine(passphraseIssueText(l10n, issue)),
        CheckboxListTile(
          key: BackupKeys.understood,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: model.understood,
          onChanged: idle ? (v) => model.setUnderstood(v ?? false) : null,
          title: Text(l10n.backupUnderstand),
        ),
        if (model.mustReplace) ...[
          Text(l10n.backupReplaceOldestNotice('$maxVerifiedBackups')),
          CheckboxListTile(
            key: BackupKeys.replaceOldest,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: model.replaceOldest,
            onChanged: idle ? (v) => model.setReplaceOldest(v ?? false) : null,
            title: Text(l10n.backupReplaceOldest),
          ),
        ],
        const SizedBox(height: 8),
        FilledButton.icon(
          key: BackupKeys.create,
          onPressed: model.canCreate ? _create : null,
          icon: const Icon(Icons.lock_outline),
          label: Text(l10n.backupCreateAction),
        ),
        if (model.running) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(_stageText(l10n, model.stage)),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            key: BackupKeys.progress,
            value: switch (model.stage) {
              null || BackupStage.snapshot => 0.1,
              BackupStage.container => 0.4,
              BackupStage.verifying => 0.7,
              BackupStage.done => 1,
            },
            semanticsLabel: _stageText(l10n, model.stage),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: BackupKeys.cancel,
            onPressed: model.cancel,
            child: Text(l10n.cancelAction),
          ),
        ],
        if (result != null && !model.running) ...[
          const SizedBox(height: 16),
          if (result.outcome == BackupOutcome.verified)
            _VerifiedCard(model: model, result: result)
          else
            ErrorLine(backupOutcomeText(l10n, result.outcome)),
        ],
      ],
    );
  }
}

class _VerifiedCard extends StatelessWidget {
  const _VerifiedCard({required this.model, required this.result});

  final BackupViewModel model;
  final BackupResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final manifest = result.manifest!;
    final delivery = model.delivery;
    return Card(
      key: BackupKeys.result,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  const ExcludeSemantics(child: Icon(Icons.verified_outlined)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.backupCreatedVerified,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              l10n.backupCreatedAt(
                backupTimeText(context, manifest.createdAtUtc),
              ),
            ),
            for (final line in manifestCountLines(l10n, manifest)) Text(line),
            const SizedBox(height: 8),
            Text(l10n.backupKeepCopyElsewhere),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: BackupKeys.share,
              onPressed: model.sharing
                  ? null
                  : () =>
                        unawaited(whenSubmissionAllowed(context, model.share)),
              icon: const Icon(Icons.ios_share),
              label: Text(l10n.backupShareAction),
            ),
            if (delivery != null)
              Semantics(
                liveRegion: true,
                child: Text(deliveryOutcomeText(l10n, delivery)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Icon(icon)),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
