/// The backup manifest: the `backup_manifest(key, value)` rows inside a
/// backup payload (data-model "Backup manifest").
///
/// Only allowlisted keys exist, and every value has a strict non-financial
/// shape: versions, counts, an instant, an opaque dataset ID, policy IDs and
/// a flag. Anything else, including any amount, name, note or OCR text, is
/// refused. `policy_ids` is a plain list of 004 policy identifiers; this
/// model does not depend on 004 code.
/// Pure Dart: no Flutter, IO or network dependency.
library;

import 'dart:convert';

import 'recovery_outcomes.dart';

/// The manifest format version this build writes and reads.
const int backupFormatVersion = 1;

/// Why a manifest was refused, with its V5/V6 outcome.
enum ManifestError implements RecoveryFailure {
  unknownKey(RecoveryOutcome.damaged),
  missingKey(RecoveryOutcome.damaged),
  malformedValue(RecoveryOutcome.damaged),
  newerFormat(RecoveryOutcome.incompatibleNewer);

  const ManifestError(this.outcome);

  @override
  final RecoveryOutcome outcome;
}

final RegExp _formatVersion = RegExp(r'^[1-9][0-9]{0,4}$');
final RegExp _appVersion = RegExp(
  r'^[0-9]{1,5}\.[0-9]{1,5}\.[0-9]{1,5}\+[0-9]{1,9}$',
);
final RegExp _positive = RegExp(r'^[1-9][0-9]{0,8}$');
final RegExp _nonNegative = RegExp(r'^(0|[1-9][0-9]{0,17})$');
final RegExp _instant = RegExp(
  r'^([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})'
  r'(\.[0-9]{1,6})?Z$',
);
final RegExp _datasetId = RegExp(r'^[0-9a-f]{32}$');
final RegExp _policyId = RegExp(r'^[a-z][a-z0-9.-]{0,63}$');
const int _maxPolicyIds = 64;
const int _maxCount = 0x7fffffffffffffff;

/// Backup manifest values. Holds no financial content by construction.
final class BackupManifest {
  BackupManifest({
    required this.appVersion,
    required this.schemaVersion,
    required this.ledgerRevision,
    required this.createdAtUtc,
    required this.originDatasetId,
    required List<String> policyIds,
    required Map<String, int> recordCounts,
    required this.prototype,
  }) : policyIds = List.unmodifiable(policyIds),
       recordCounts = Map.unmodifiable(recordCounts) {
    if (_parse(toRows()) is! RecoveryOk) {
      throw ArgumentError('manifest values outside the allowed shapes');
    }
  }

  BackupManifest._unchecked({
    required this.appVersion,
    required this.schemaVersion,
    required this.ledgerRevision,
    required this.createdAtUtc,
    required this.originDatasetId,
    required this.policyIds,
    required this.recordCounts,
    required this.prototype,
  });

  /// Every key, in write order. Restore requires exactly these.
  static const List<String> allowedKeys = [
    'backup_format_version',
    'app_version',
    'schema_version',
    'ledger_revision',
    'created_at_utc',
    'origin_dataset_id',
    'policy_ids',
    'record_counts',
    'prototype',
  ];

  /// Keys allowed inside `record_counts`. Any subset may be present.
  static const Set<String> recordCountKeys = {
    'accounts',
    'operations',
    'operation_revisions',
    'attachments',
    'capture_items',
    'templates',
    'assessments',
    'payments',
  };

  int get formatVersion => backupFormatVersion;

  /// Build name and number, such as `1.0.0+1`.
  final String appVersion;

  /// `dataset_meta.schema_version` at snapshot.
  final int schemaVersion;

  /// `dataset_meta.ledger_revision` at snapshot.
  final int ledgerRevision;

  final DateTime createdAtUtc;

  /// Random 32-hex dataset ID; not a device or user identifier.
  final String originDatasetId;

  /// 004 policy identifiers referenced by stored assessments.
  final List<String> policyIds;

  /// Row counts by [recordCountKeys] entry.
  final Map<String, int> recordCounts;

  /// True while the app is a synthetic-data prototype.
  final bool prototype;

  /// The rows to insert into `backup_manifest`.
  Map<String, String> toRows() => {
    'backup_format_version': '$backupFormatVersion',
    'app_version': appVersion,
    'schema_version': '$schemaVersion',
    'ledger_revision': '$ledgerRevision',
    'created_at_utc': createdAtUtc.isUtc ? createdAtUtc.toIso8601String() : '',
    'origin_dataset_id': originDatasetId,
    'policy_ids': jsonEncode(policyIds),
    'record_counts': jsonEncode({
      for (final key in recordCounts.keys.toList()..sort())
        key: recordCounts[key],
    }),
    'prototype': '$prototype',
  };

  /// Validates rows read from a backup payload (V5, and the format part of
  /// V6). Schema and policy compatibility are checked by the restore stager.
  static RecoveryResult<BackupManifest> fromRows(Map<String, String> rows) =>
      _parse(rows);

  @override
  String toString() => 'BackupManifest(v$backupFormatVersion)';
}

RecoveryResult<BackupManifest> _parse(Map<String, String> rows) {
  RecoveryResult<BackupManifest> reject(ManifestError error) =>
      RecoveryRejected(error);
  const malformed = RecoveryRejected<BackupManifest>(
    ManifestError.malformedValue,
  );

  if (rows.keys.any((k) => !BackupManifest.allowedKeys.contains(k))) {
    return reject(ManifestError.unknownKey);
  }
  if (BackupManifest.allowedKeys.any((k) => !rows.containsKey(k))) {
    return reject(ManifestError.missingKey);
  }

  final format = rows['backup_format_version']!;
  if (!_formatVersion.hasMatch(format)) return malformed;
  if (int.parse(format) > backupFormatVersion) {
    return reject(ManifestError.newerFormat);
  }

  final appVersion = rows['app_version']!;
  final schema = rows['schema_version']!;
  final revision = rows['ledger_revision']!;
  final datasetId = rows['origin_dataset_id']!;
  if (!_appVersion.hasMatch(appVersion) ||
      !_positive.hasMatch(schema) ||
      !_nonNegative.hasMatch(revision) ||
      !_datasetId.hasMatch(datasetId)) {
    return malformed;
  }
  final ledgerRevision = int.tryParse(revision);
  if (ledgerRevision == null) return malformed;

  final createdAt = _parseInstant(rows['created_at_utc']!);
  if (createdAt == null) return malformed;

  final policyIds = _parsePolicyIds(rows['policy_ids']!);
  if (policyIds == null) return malformed;

  final counts = _parseCounts(rows['record_counts']!);
  if (counts == null) return malformed;

  final prototype = switch (rows['prototype']!) {
    'true' => true,
    'false' => false,
    _ => null,
  };
  if (prototype == null) return malformed;

  return RecoveryOk(
    BackupManifest._unchecked(
      appVersion: appVersion,
      schemaVersion: int.parse(schema),
      ledgerRevision: ledgerRevision,
      createdAtUtc: createdAt,
      originDatasetId: datasetId,
      policyIds: List.unmodifiable(policyIds),
      recordCounts: Map.unmodifiable(counts),
      prototype: prototype,
    ),
  );
}

DateTime? _parseInstant(String text) {
  final match = _instant.firstMatch(text);
  if (match == null) return null;
  final parsed = DateTime.tryParse(text);
  if (parsed == null || !parsed.isUtc) return null;
  // Reject normalised overflow such as 30 February.
  final parts = [for (var g = 1; g <= 6; g++) int.parse(match.group(g)!)];
  final actual = [
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
  ];
  for (var i = 0; i < parts.length; i++) {
    if (parts[i] != actual[i]) return null;
  }
  return parsed;
}

List<String>? _parsePolicyIds(String text) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (decoded is! List || decoded.length > _maxPolicyIds) return null;
  final ids = <String>[];
  for (final id in decoded) {
    if (id is! String || !_policyId.hasMatch(id) || ids.contains(id)) {
      return null;
    }
    ids.add(id);
  }
  return ids;
}

Map<String, int>? _parseCounts(String text) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (decoded is! Map<String, Object?>) return null;
  final counts = <String, int>{};
  for (final MapEntry(:key, :value) in decoded.entries) {
    if (!BackupManifest.recordCountKeys.contains(key) ||
        value is! int ||
        value < 0 ||
        value > _maxCount) {
      return null;
    }
    counts[key] = value;
  }
  return counts;
}
