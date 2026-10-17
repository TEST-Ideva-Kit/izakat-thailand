/// Persistent backup history (005 data-model `backup_history`, schema v3).
///
/// Rows hold codes, versions, the ledger revision, instants and the outbox
/// name only: never a path, the passphrase or an amount (table CHECKs back
/// this up). The table is append-only. Writes run on the 002 DB owner's
/// serial queue as local state, outside the ledger revision. History is
/// advisory: while no dataset is open, or if the write fails, the entry is
/// dropped and the backup's own outcome stands. Nothing is logged.
library;

import 'dart:math';

import 'package:drift/drift.dart';

import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_database.dart';
import '../../ledger/data/ledger_mapping.dart';
import '../application/backup_service.dart';

final class LedgerBackupHistoryLog implements BackupHistoryLog {
  LedgerBackupHistoryLog(this._store, {Random? random})
    : _random = random ?? Random.secure();

  final LedgerStoreAccess _store;
  final Random _random;

  @override
  Future<void> record(BackupHistoryEntry entry) async {
    final session = _store.session;
    if (session == null || !session.isOpen) return;
    try {
      await session.repository.exclusiveLocal(
        (db) => db
            .into(db.backupHistory)
            .insert(
              BackupHistoryCompanion.insert(
                id: _randomHex(),
                kind: entry.kind.name,
                outcome: entry.outcome.name,
                containerVersion: entry.containerVersion,
                schemaVersion: Value(entry.schemaVersion),
                ledgerRevision: Value(entry.ledgerRevision),
                createdAtUtc: encodeInstant(entry.createdAtUtc),
                verifiedAtUtc: Value(
                  entry.verifiedAtUtc == null
                      ? null
                      : encodeInstant(entry.verifiedAtUtc!),
                ),
                outboxName: Value(entry.outboxName),
              ),
            ),
      );
    } on Object {
      // Advisory: the backup outcome is reported either way.
    }
  }

  /// Every recorded entry, oldest first; empty while no dataset is open.
  Future<List<BackupHistoryEntry>> entries() async {
    final session = _store.session;
    if (session == null || !session.isOpen) return const [];
    final rows = await session.repository.exclusiveLocal(
      (db) =>
          (db.select(db.backupHistory)..orderBy([
                (h) => OrderingTerm.asc(h.createdAtUtc),
                (h) => OrderingTerm.asc(h.id),
              ]))
              .get(),
    );
    return [
      for (final row in rows)
        BackupHistoryEntry(
          kind: decodeEnum(BackupHistoryKind.values, row.kind),
          outcome: decodeEnum(BackupOutcome.values, row.outcome),
          containerVersion: row.containerVersion,
          schemaVersion: row.schemaVersion,
          ledgerRevision: row.ledgerRevision,
          createdAtUtc: decodeInstant(row.createdAtUtc),
          verifiedAtUtc: row.verifiedAtUtc == null
              ? null
              : decodeInstant(row.verifiedAtUtc!),
          outboxName: row.outboxName,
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
