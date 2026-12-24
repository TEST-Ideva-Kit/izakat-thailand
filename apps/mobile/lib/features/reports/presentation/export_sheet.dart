/// The plaintext CSV export sheet (005 T021; FR-021, plan "Reports and
/// export design").
///
/// CSV is the only format. The sheet states first that the file is not
/// encrypted, and nothing is generated until the user ticks "I understand
/// this file is not encrypted". The tick is consumed by each export, so
/// every export needs a fresh acknowledgement. Bytes are built in memory by
/// [ReportService.exportCsv] and handed to the delivery port; JaiZakat writes
/// no file. The delivery outcome (or why nothing was generated) is shown as
/// a localized code message. Nothing is logged.
library;

import 'package:flutter/material.dart';

import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../../recovery/application/ports.dart';
import '../application/report_service.dart';
import '../domain/csv_writer.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class ExportSheetKeys {
  static const acknowledge = ValueKey<String>('export-acknowledge');
  static const confirm = ValueKey<String>('export-confirm');
  static const close = ValueKey<String>('export-close');
  static const working = ValueKey<String>('export-working');
  static const outcome = ValueKey<String>('export-outcome');
}

String exportOutcomeText(AppLocalizations l10n, DeliveryOutcome outcome) =>
    switch (outcome) {
      DeliveryOutcome.delivered => l10n.reportsExportDelivered,
      DeliveryOutcome.cancelled => l10n.deliveryCancelled,
      DeliveryOutcome.notAvailableInThisBuild => l10n.reportsExportNotAvailable,
      DeliveryOutcome.failed => l10n.reportsExportFailed,
    };

String exportRefusalText(AppLocalizations l10n, ExportRefusal refusal) =>
    switch (refusal) {
      ExportRefusal.warningNotAcknowledged =>
        l10n.reportsExportNeedsAcknowledgement,
      ExportRefusal.storageUnavailable => l10n.storageReadFailed,
      ExportRefusal.revisionChanged => l10n.reportsUnavailableChanged,
      ExportRefusal.planningNotWired => l10n.reportsPlanningNotWired,
      ExportRefusal.planningNotInstalled => l10n.reportsPlanningNotInstalled,
    };

/// Opens the export sheet for [request]; [asOf] is the report date written
/// to the file's `meta` rows.
Future<void> showExportSheet(
  BuildContext context, {
  required ReportService reports,
  required ExportRequest request,
  required CalendarDate asOf,
  required Clock clock,
  required String appVersion,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => ExportSheet(
    reports: reports,
    request: request,
    asOf: asOf,
    clock: clock,
    appVersion: appVersion,
  ),
);

class ExportSheet extends StatefulWidget {
  const ExportSheet({
    super.key,
    required this.reports,
    required this.request,
    required this.asOf,
    required this.clock,
    required this.appVersion,
  });

  final ReportService reports;
  final ExportRequest request;
  final CalendarDate asOf;
  final Clock clock;
  final String appVersion;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  /// When the user ticked the acknowledgement; null until then and again
  /// after every export.
  DateTime? _acknowledgedAtUtc;
  bool _running = false;
  String? _outcome;

  Future<void> _export() async {
    final acknowledged = _acknowledgedAtUtc;
    if (acknowledged == null || _running) return;
    final l10n = AppLocalizations.of(context);
    final meta = ExportMeta(
      scopeStatement: l10n.reportsExportScope,
      selectionLabel: l10n.selectedLabel,
      generatedAtUtc: widget.clock.nowUtc(),
      asOf: widget.asOf,
      language: Localizations.localeOf(context).languageCode,
      appVersion: widget.appVersion,
      prototype: true,
      prototypeNotice: l10n.prototypeNotice,
      encryptionNotice: l10n.reportsExportWarningTitle,
    );
    setState(() {
      _running = true;
      _outcome = null;
      // Consumed: the next export needs a new acknowledgement.
      _acknowledgedAtUtc = null;
    });
    String outcome;
    try {
      outcome = switch (await widget.reports.exportCsv(
        widget.request,
        meta: meta,
        warningAcknowledgedAtUtc: acknowledged,
      )) {
        ExportAttempted(outcome: final o) => exportOutcomeText(l10n, o),
        ExportNotGenerated(:final reason) => exportRefusalText(l10n, reason),
      };
    } on Object {
      outcome = l10n.reportsExportFailed;
    }
    if (!mounted) return;
    setState(() {
      _running = false;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final outcome = _outcome;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.reportsExportAction),
            Semantics(
              container: true,
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(child: Icon(Icons.lock_open)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.reportsExportWarningTitle,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(l10n.reportsExportWarning),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            CheckboxListTile(
              key: ExportSheetKeys.acknowledge,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _acknowledgedAtUtc != null,
              onChanged: _running
                  ? null
                  : (v) => setState(
                      () => _acknowledgedAtUtc = v == true
                          ? widget.clock.nowUtc()
                          : null,
                    ),
              title: Text(l10n.reportsExportAcknowledge),
            ),
            if (_running)
              Semantics(
                key: ExportSheetKeys.working,
                liveRegion: true,
                child: Row(
                  children: [
                    const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(l10n.reportsExportWorking)),
                  ],
                ),
              ),
            if (outcome != null)
              Semantics(
                key: ExportSheetKeys.outcome,
                liveRegion: true,
                child: Text(outcome),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                  key: ExportSheetKeys.close,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.reportsExportClose),
                ),
                FilledButton(
                  key: ExportSheetKeys.confirm,
                  onPressed: _acknowledgedAtUtc == null || _running
                      ? null
                      : _export,
                  child: Text(l10n.reportsExportConfirm),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
