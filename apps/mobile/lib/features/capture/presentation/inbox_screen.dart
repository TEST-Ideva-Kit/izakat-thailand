/// The slip confirmation inbox (005 T010; FR-001, FR-006, FR-008).
///
/// Lists every candidate with its state in words and an icon. A candidate
/// left `confirming` by a termination is settled first ([CaptureService.
/// recoverOnLaunch]) before the list is shown. New candidates come from the
/// photo picker or camera ports or, always, from "Enter manually". Every
/// port outcome is a localized message; nothing here posts, and no slip
/// value is logged.
library;

import 'package:flutter/material.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../application/automatic_slip_import.dart';
import '../application/capture_service.dart';
import '../application/ports.dart';
import '../domain/capture_item.dart';
import '../domain/duplicates.dart';
import '../domain/slip_fields.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class InboxKeys {
  static const addPhoto = ValueKey<String>('inbox-add-photo');
  static const takePhoto = ValueKey<String>('inbox-take-photo');
  static const enterManually = ValueKey<String>('inbox-enter-manually');
  static const message = ValueKey<String>('inbox-message');

  static ValueKey<String> item(CaptureItemId id) =>
      ValueKey<String>('inbox-item-${id.value}');
}

/// The words for a field's provenance state (never colour alone).
String captureFieldStateText(AppLocalizations l10n, FieldState state) =>
    switch (state) {
      FieldState.read => l10n.captureFieldRead,
      FieldState.notRead => l10n.captureFieldNotRead,
      FieldState.ambiguous => l10n.captureFieldAmbiguous,
      FieldState.userEntered => l10n.captureFieldUserEntered,
      FieldState.userCorrected => l10n.captureFieldUserCorrected,
    };

IconData captureFieldStateIcon(FieldState state) => switch (state) {
  FieldState.read => Icons.document_scanner_outlined,
  FieldState.notRead => Icons.help_outline,
  FieldState.ambiguous => Icons.rule,
  FieldState.userEntered => Icons.edit_outlined,
  FieldState.userCorrected => Icons.edit_note,
};

String captureStateText(AppLocalizations l10n, CaptureState state) =>
    switch (state) {
      CaptureState.awaitingReview => l10n.captureStateAwaitingReview,
      CaptureState.confirming => l10n.captureStateConfirming,
      CaptureState.posted => l10n.captureStatePosted,
      CaptureState.dismissed => l10n.captureStateDismissed,
    };

IconData captureStateIcon(CaptureState state) => switch (state) {
  CaptureState.awaitingReview => Icons.pending_actions,
  CaptureState.confirming => Icons.sync,
  CaptureState.posted => Icons.check_circle_outline,
  CaptureState.dismissed => Icons.do_not_disturb_on_outlined,
};

String imageSourceOutcomeText(
  AppLocalizations l10n,
  ImageSourceOutcome outcome,
) => switch (outcome) {
  ImageSourceOutcome.cancelled => l10n.captureImageCancelled,
  ImageSourceOutcome.permissionDenied => l10n.captureImagePermissionDenied,
  ImageSourceOutcome.permissionLimited => l10n.captureImagePermissionLimited,
  ImageSourceOutcome.permissionRevoked => l10n.captureImagePermissionRevoked,
  ImageSourceOutcome.unavailable => l10n.captureImageUnavailable,
  ImageSourceOutcome.tooLarge => l10n.captureImageTooLarge,
  ImageSourceOutcome.failed => l10n.captureImageFailed,
};

String captureFieldLabel(AppLocalizations l10n, SlipField field) =>
    switch (field) {
      SlipField.amount => l10n.captureFieldAmount,
      SlipField.currency => l10n.captureFieldCurrency,
      SlipField.date => l10n.captureFieldDate,
      SlipField.time => l10n.captureFieldTime,
      SlipField.reference => l10n.captureFieldReference,
      SlipField.counterpartyText => l10n.captureFieldCounterparty,
      SlipField.fee => l10n.captureFieldFee,
    };

/// A settled field value for display: amounts with the locale's grouping
/// when the currency is known, dates in the 002 format, other text as is.
/// Null for `notRead` and `ambiguous` fields (shown as their state).
String? captureValueText(
  BuildContext context,
  CaptureItem item,
  SlipField field,
) {
  final value = item.fields[field]!.value;
  if (value == null) return null;
  switch (field) {
    case SlipField.amount || SlipField.fee:
      final code = item.fields[SlipField.currency]!.value;
      final currency = code == null
          ? null
          : CurrencyRegistry.bundled.lookup(code);
      if (currency != null) {
        if (Money.parseMagnitude(value, currency) case MoneyOk(
          value: final money,
        )) {
          return formatMoney(context, money);
        }
      }
      return value;
    case SlipField.date:
      final date = CalendarDate.tryParseIso(value);
      return date == null ? value : formatDate(context, date);
    case SlipField.currency ||
        SlipField.time ||
        SlipField.reference ||
        SlipField.counterpartyText:
      return value;
  }
}

/// A message after an inbox action, as codes localized by the view.
sealed class InboxMessage {
  const InboxMessage();
}

final class InboxSourceMessage extends InboxMessage {
  const InboxSourceMessage(this.outcome);

  final ImageSourceOutcome outcome;
}

final class InboxRefusedMessage extends InboxMessage {
  const InboxRefusedMessage(this.reason);

  final CaptureImportRefusal reason;
}

final class InboxExistingMessage extends InboxMessage {
  const InboxExistingMessage();
}

final class InboxUnavailableMessage extends InboxMessage {
  const InboxUnavailableMessage();
}

class InboxViewModel extends ChangeNotifier {
  InboxViewModel({
    required this._capture,
    required this._imageSource,
    this._camera,
    this._canSubmit,
  });

  final CaptureService _capture;
  final ImageSourcePort _imageSource;
  final ImageSourcePort? _camera;
  final bool Function()? _canSubmit;

  bool loading = true;
  bool busy = false;
  List<CaptureRecord> items = const [];
  InboxMessage? message;
  bool _recovered = false;
  bool _disposed = false;

  /// Settles `confirming` items once, then lists the inbox.
  Future<void> load() async {
    if (!_recovered && _canSubmit?.call() != false) {
      _recovered = true;
      final recovered = await _capture.recoverOnLaunch(canSubmit: _canSubmit);
      _recovered = recovered.pending == 0 && !recovered.unavailable;
    }
    items = _ordered(await _capture.inbox());
    loading = false;
    _notify();
  }

  /// Items to review first, then posted, then dismissed.
  static List<CaptureRecord> _ordered(List<CaptureRecord> records) {
    int rank(CaptureRecord r) => switch (r.item.state) {
      CaptureState.awaitingReview || CaptureState.confirming => 0,
      CaptureState.posted => 1,
      CaptureState.dismissed => 2,
    };
    return [...records]..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : b.createdAtUtc.compareTo(a.createdAtUtc);
    });
  }

  /// Asks the photo picker for a slip. Returns the item to open, if any.
  Future<CaptureItemId?> addFromPhoto() => _addFrom(_imageSource);

  /// Asks the camera for a slip. Returns the item to open, if any.
  Future<CaptureItemId?> addFromCamera() => switch (_camera) {
    final camera? => _addFrom(camera),
    null => Future.value(),
  };

  Future<CaptureItemId?> _addFrom(ImageSourcePort port) => _busy(() async {
    final outcome = await _capture.pickAndImport(port);
    switch (outcome) {
      case CaptureImportCreated(:final record):
        return record.item.id;
      case CaptureImportExisting(:final existingId):
        message = const InboxExistingMessage();
        return existingId;
      case CaptureImportNoImage(outcome: final source):
        message = InboxSourceMessage(source);
      case CaptureImportRejected(:final reason):
        message = InboxRefusedMessage(reason);
      case CaptureImportUnavailable():
        message = const InboxUnavailableMessage();
    }
    return null;
  });

  /// A new image-less candidate. Returns the item to open, if any.
  Future<CaptureItemId?> enterManually() => _busy(() async {
    switch (await _capture.createManual()) {
      case CaptureUpdated(:final record):
        return record.item.id;
      case CaptureUpdateRejected() || CaptureUnavailable():
        message = const InboxUnavailableMessage();
        return null;
    }
  });

  Future<CaptureItemId?> _busy(Future<CaptureItemId?> Function() body) async {
    if (busy) return null;
    busy = true;
    message = null;
    _notify();
    try {
      return await body();
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class InboxScreen extends StatefulWidget {
  const InboxScreen({
    super.key,
    required this.capture,
    required this.imageSource,
    this.camera,
    this.automaticSlipImport,
    required this.onReview,
  });

  final CaptureService capture;
  final ImageSourcePort imageSource;

  /// The camera; without it only the photo picker is offered.
  final ImageSourcePort? camera;
  final AutomaticSlipImport? automaticSlipImport;

  /// Opens the review of one item; the inbox reloads when it returns.
  final Future<void> Function(CaptureItemId id) onReview;

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  late final InboxViewModel _inbox = InboxViewModel(
    capture: widget.capture,
    imageSource: widget.imageSource,
    camera: widget.camera,
    canSubmit: () {
      final state = WidgetsBinding.instance.lifecycleState;
      return mounted &&
          (state == null || state == AppLifecycleState.resumed) &&
          PrivacyCover.allowsSubmission(context);
    },
  )..load();

  bool _scanWasBusy = false;

  @override
  void initState() {
    super.initState();
    widget.automaticSlipImport?.addListener(_scanChanged);
    _scanWasBusy = widget.automaticSlipImport?.busy ?? false;
  }

  void _scanChanged() {
    final busy = widget.automaticSlipImport!.busy;
    if (_scanWasBusy && !busy) _inbox.load();
    _scanWasBusy = busy;
    setState(() {});
  }

  @override
  void dispose() {
    widget.automaticSlipImport?.removeListener(_scanChanged);
    _inbox.dispose();
    super.dispose();
  }

  Future<void> _open(Future<CaptureItemId?> Function() action) async {
    // Nothing is written while content is concealed (backgrounding).
    await whenSubmissionAllowed(context, () async {
      final id = await action();
      if (id != null && mounted) await _review(id);
      return null;
    });
  }

  Future<void> _review(CaptureItemId id) async {
    await widget.onReview(id);
    if (mounted) await _inbox.load();
  }

  String _messageText(AppLocalizations l10n, InboxMessage message) =>
      switch (message) {
        InboxSourceMessage(:final outcome) => imageSourceOutcomeText(
          l10n,
          outcome,
        ),
        InboxRefusedMessage(:final reason) => switch (reason) {
          CaptureImportRefusal.empty => l10n.captureImportEmpty,
          CaptureImportRefusal.tooLarge => l10n.captureImageTooLarge,
          CaptureImportRefusal.unsupportedMediaType =>
            l10n.captureImportUnsupportedType,
        },
        InboxExistingMessage() => l10n.captureImportExisting,
        InboxUnavailableMessage() => l10n.commandStorageUnavailable,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.captureInboxTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _inbox,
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
    final inbox = _inbox;
    final message = inbox.message;
    final pending = inbox.items
        .where(
          (record) =>
              record.item.state == CaptureState.awaitingReview ||
              record.item.state == CaptureState.confirming,
        )
        .toList();
    final earlier = inbox.items.where(
      (record) =>
          record.item.state == CaptureState.posted ||
          record.item.state == CaptureState.dismissed,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pending.isNotEmpty) ...[
          Semantics(
            header: true,
            child: Text(
              l10n.captureNeedsReviewCount(pending.length),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          for (final record in pending)
            _ItemTile(record: record, onTap: () => _review(record.item.id)),
          const Divider(),
        ],
        if (widget.automaticSlipImport case final scanner?) ...[
          Text(l10n.slipFolderHelp),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.slipAutomaticSetting),
            value: scanner.automatic,
            onChanged: PrivacyCover.allowsSubmission(context)
                ? scanner.setAutomatic
                : null,
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: scanner.busy ? null : scanner.chooseFolder,
                child: Text(l10n.slipChooseFolder),
              ),
              OutlinedButton(
                onPressed: scanner.busy
                    ? null
                    : () => scanner.scan(force: true),
                child: Text(l10n.slipScanNow),
              ),
            ],
          ),
          if (scanner.unavailable) Text(l10n.slipFolderUnavailable),
          if (scanner.posted + scanner.pending > 0)
            Text(l10n.slipScanResult(scanner.posted, scanner.pending)),
        ] else
          Text(l10n.captureInboxIntro),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: InboxKeys.addPhoto,
          onPressed: inbox.busy ? null : () => _open(inbox.addFromPhoto),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(l10n.captureAddPhotoAction),
        ),
        if (widget.camera != null) ...[
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: InboxKeys.takePhoto,
            onPressed: inbox.busy ? null : () => _open(inbox.addFromCamera),
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(l10n.captureTakePhotoAction),
          ),
        ],
        const SizedBox(height: 8),
        // Manual entry stays available whatever the image source did.
        OutlinedButton.icon(
          key: InboxKeys.enterManually,
          onPressed: inbox.busy ? null : () => _open(inbox.enterManually),
          icon: const Icon(Icons.edit_outlined),
          label: Text(l10n.captureEnterManuallyAction),
        ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Row(
              key: InboxKeys.message,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(child: Icon(Icons.info_outline)),
                const SizedBox(width: 8),
                Expanded(child: Text(_messageText(l10n, message))),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (inbox.loading)
          Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading))
        else if (inbox.items.isEmpty)
          Text(l10n.captureInboxEmpty)
        else if (earlier.isNotEmpty) ...[
          Semantics(
            header: true,
            child: Text(
              l10n.captureEarlierSlips,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final record in earlier)
            _ItemTile(record: record, onTap: () => _review(record.item.id)),
        ],
      ],
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.record, required this.onTap});

  final CaptureRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = record.item;
    String line(SlipField field) => l10n.captureItemLine(
      captureFieldLabel(l10n, field),
      captureValueText(context, item, field) ??
          captureFieldStateText(l10n, item.fields[field]!.state),
    );
    final duplicate = needsDuplicateDecision(record.flags);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        key: InboxKeys.item(item.id),
        leading: ExcludeSemantics(child: Icon(captureStateIcon(item.state))),
        title: Text(captureStateText(l10n, item.state)),
        subtitle: Text(
          [
            line(SlipField.amount),
            line(SlipField.date),
            if (duplicate) l10n.captureItemPossibleDuplicate,
          ].join('\n'),
        ),
        trailing: const ExcludeSemantics(child: Icon(Icons.chevron_right)),
        onTap: onTap,
      ),
    );
  }
}
