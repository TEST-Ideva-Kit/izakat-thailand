/// Persistent export history (005 data-model `export_history`, schema v3).
///
/// Rows hold the report kind, the warning-acknowledgement instant, the
/// delivery outcome code and the creation instant only: never the
/// exported content, a file name or an amount (table CHECKs back the
/// codes up). The table is append-only. Writes run on the 002 DB owner's
/// serial queue as local state, outside the ledger revision. History is
/// advisory: while no dataset is open, or if the write fails, the entry is
/// dropped and the export's own outcome stands. Nothing is logged.
library;

import 'dart:math';

import 'package:drift/drift.dart';

import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_database.dart';
import '../../ledger/data/ledger_mapping.dart';
import '../../recovery/application/ports.dart';
import '../application/report_service.dart';
import '../domain/report_models.dart';

final class LedgerExportHistoryLog implements ExportHistoryLog {
  LedgerExportHistoryLog(this._store, {Random? random})
    : _random = random ?? Random.secure();

  final LedgerStoreAccess _store;
  final Random _random;

  @override
  Future<void> record(ExportHistoryEntry entry) async {
    final session = _store.session;
    if (session == null || !session.isOpen) return;
    try {
      await session.repository.exclusiveLocal(
        (db) => db
            .into(db.exportHistory)
            .insert(
              ExportHistoryCompanion.insert(
                id: _randomHex(),
                kind: entry.kind.name,
                warningAcknowledgedAtUtc: encodeInstant(
                  entry.warningAcknowledgedAtUtc,
                ),
                outcome: entry.outcome.name,
                createdAtUtc: encodeInstant(entry.createdAtUtc),
              ),
            ),
      );
    } on Object {
      // Advisory: the export outcome is reported either way.
    }
  }

  /// Every recorded entry, oldest first; empty while no dataset is open.
  Future<List<ExportHistoryEntry>> entries() async {
    final session = _store.session;
    if (session == null || !session.isOpen) return const [];
    final rows = await session.repository.exclusiveLocal(
      (db) =>
          (db.select(db.exportHistory)..orderBy([
                (h) => OrderingTerm.asc(h.createdAtUtc),
                (h) => OrderingTerm.asc(h.id),
              ]))
              .get(),
    );
    return [
      for (final row in rows)
        ExportHistoryEntry(
          kind: decodeEnum(ExportKind.values, row.kind),
          outcome: decodeEnum(DeliveryOutcome.values, row.outcome),
          warningAcknowledgedAtUtc: decodeInstant(row.warningAcknowledgedAtUtc),
          createdAtUtc: decodeInstant(row.createdAtUtc),
        ),
    ];
  }

  String _randomHex() {
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
