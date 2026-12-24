import 'package:flutter/foundation.dart';

import '../../ledger/application/ledger_service.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_queries.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_models.dart';
import '../domain/capture_item.dart';
import '../domain/slip_fields.dart';
import 'capture_service.dart';
import 'ports.dart';

typedef FolderSlip = ({String id, int modified, int size});

abstract interface class SlipFolder {
  Future<bool> choose();
  Future<bool> readAutomatic();
  Future<void> writeAutomatic(bool enabled);
  Future<List<FolderSlip>> candidates();
  Future<ImagePicked?> read(FolderSlip slip);
}

/// Returns a route only for a validated layout with evidence of the owned
/// account and direction. The generic OCR template cannot supply this.
typedef ValidatedSlipRoute = ConfirmationChoices? Function(CaptureItem);

final class AutomaticSlipImport extends ChangeNotifier {
  AutomaticSlipImport({
    required this.folder,
    required this.capture,
    required this.ledger,
    required this.clock,
    this.validatedRoute,
  });

  final SlipFolder folder;
  final CaptureService capture;
  final LedgerService ledger;
  final Clock clock;
  final ValidatedSlipRoute? validatedRoute;

  final _seen = <FolderSlip>{};
  Object? _dataset;
  bool _active = false;
  bool _busy = false;
  bool _selecting = false;
  bool _scanRequested = false;
  int _generation = 0;

  bool get busy => _busy;
  bool automatic = true;
  int remaining = 0;
  int discovered = 0;
  int posted = 0;
  int pending = 0;
  bool unavailable = false;

  Future<void> resume(Object dataset) async {
    if (_dataset != dataset) {
      _seen.clear();
      _dataset = dataset;
    }
    _active = true;
    await scan();
  }

  void pause() {
    _active = false;
    _generation++;
  }

  Future<bool> chooseFolder() async {
    if (_busy || _selecting) return false;
    _selecting = true;
    try {
      if (!await folder.choose()) return false;
    } on Exception {
      unavailable = true;
      notifyListeners();
      return false;
    } finally {
      _selecting = false;
    }
    _seen.clear();
    await scan();
    return true;
  }

  void dismissPrompt() {
    discovered = 0;
    notifyListeners();
  }

  Future<void> setAutomatic(bool value) async {
    try {
      await folder.writeAutomatic(value);
    } on Exception {
      unavailable = true;
      notifyListeners();
      return;
    }
    automatic = value;
    if (!value) _generation++;
    notifyListeners();
    await scan();
  }

  Future<void> scan({bool force = false}) async {
    if (!_active || _selecting) return;
    if (_busy) {
      _scanRequested = true;
      return;
    }
    _busy = true;
    notifyListeners();
    final generation = _generation;
    bool active() => _active && generation == _generation;
    unavailable = false;
    try {
      automatic = await folder.readAutomatic();
      final candidates = (await folder.candidates())
          .where((candidate) => !_seen.contains(candidate))
          .toList();
      if (!active()) return;
      discovered = candidates.length;
      if (candidates.isEmpty || (!automatic && !force)) return;
      posted = 0;
      pending = 0;
      remaining = candidates.length;
      notifyListeners();
      await capture.recoverOnLaunch(canSubmit: active);
      for (final candidate in candidates) {
        if (!active()) break;
        final image = await folder.read(candidate);
        if (!active()) break;
        if (image == null) {
          unavailable = true;
        } else if (await _import(image, active)) {
          _seen.add(candidate);
        }
        remaining--;
        notifyListeners();
        // Give the UI a frame between images.
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
      discovered = remaining;
    } on Exception {
      unavailable = true;
    } finally {
      remaining = 0;
      _busy = false;
      final again = _scanRequested;
      _scanRequested = false;
      notifyListeners();
      if (again && _active) await scan();
    }
  }

  Future<bool> _import(ImagePicked image, bool Function() active) async {
    final result = await capture.importImage(
      image,
      source: CaptureSource.discovery,
      canRecognize: active,
    );
    if (!active() || result is CaptureImportUnavailable) return false;
    var record = switch (result) {
      CaptureImportCreated(:final record) => record,
      CaptureImportExisting(:final existingId) =>
        await capture.pendingDiscovery(existingId),
      _ => null,
    };
    if (record == null || !active()) return active();
    if (result is CaptureImportExisting) {
      if (record.item.ocrStatus == OcrStatus.notRun) {
        final reread = await capture.readAgain(record.item.id);
        if (reread is! CaptureUpdated || !active()) return false;
        record = reread.record;
      } else if (validatedRoute == null) {
        return true;
      }
    }
    if (await _post(record.item, active)) {
      posted++;
    } else {
      pending++;
    }
    return active();
  }

  Future<bool> _post(CaptureItem item, bool Function() active) async {
    final route = validatedRoute?.call(item);
    if (route == null ||
        (route.direction != CaptureDirection.spending &&
            route.direction != CaptureDirection.income) ||
        [
          SlipField.amount,
          SlipField.date,
          SlipField.currency,
          SlipField.reference,
        ].any((field) => item.fields[field] is! FieldRead)) {
      return false;
    }
    final account = route.accountId;
    final date = route.confirmedDate?.date;
    if (account == null || date == null || date.isAfter(clock.today())) {
      return false;
    }
    final view = await ledger.readLedgerView(asOf: clock.today());
    final owned = view.account(account);
    final opening = owned?.opening;
    if (owned == null ||
        owned.account.archived ||
        owned.account.currency.code != item.fields[SlipField.currency]?.value ||
        owned.balance is! KnownBalance ||
        opening == null ||
        !date.isAfter(opening.effectiveDate.date)) {
      return false;
    }
    final history = await ledger.queryHistory(
      HistoryFilter(from: date, accountIds: {account}),
    );
    // A later balance observation can already include the slip. On the same
    // day a manual entry or transfer may represent the same payment.
    if (history is! HistoryPage ||
        history.revision != view.revision ||
        history.next != null ||
        history.entries.any(
          (entry) =>
              entry.effectiveDate.date == date &&
                  entry.source != EntrySource.slip ||
              const {
                EntryType.opening,
                EntryType.reconciliation,
                EntryType.valuation,
              }.contains(entry.type),
        ) ||
        !active()) {
      return false;
    }
    return await capture.confirm(
      item.id,
      route,
      automaticAtRevision: view.revision,
      canPost: active,
    ) is CapturePosted;
  }
}
