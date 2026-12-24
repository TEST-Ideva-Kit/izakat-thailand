/// Platform ports of backup, restore and export delivery (plan "Backup
/// container and procedure", "Reports and export design").
///
/// Results are typed and carry no platform message text, path or file
/// name (FR-015, FR-027). The approved `share_plus` and `file_selector`
/// adapters live in `recovery/adapters/` (T029); see
/// `specs/005-capture-recovery/package-proposals.md`.
/// Pure Dart: no Flutter, IO or network dependency.
library;

import 'dart:typed_data';

/// What is handed to the delivery port.
enum ExportMediaType {
  /// A plaintext CSV report, generated in memory.
  csv('text/csv'),

  /// A verified `.izkbak` backup container.
  backup('application/octet-stream');

  const ExportMediaType(this.mimeType);

  final String mimeType;
}

/// Delivery outcome, stored as the `export_history.outcome` code.
enum DeliveryOutcome {
  delivered,
  cancelled,

  /// No delivery adapter is approved; nothing left the app.
  notAvailableInThisBuild,
  failed,
}

final RegExp _deliverableName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$');

/// Whether [name] is a plain file name: no path separator, no leading dot,
/// at most 128 ASCII characters. Names hold no financial content.
bool isDeliverableName(String name) => _deliverableName.hasMatch(name);

/// Hands bytes out of the app after an explicit user action (proposal
/// `share_plus`, D-04). JaiZakat writes no plaintext file; an adapter that
/// needs one uses `izakat_dataset/outbox/tmp/` and deletes it on return.
abstract interface class ExportDeliveryPort {
  Future<DeliveryOutcome> deliver({
    required String name,
    required ExportMediaType mediaType,
    required Uint8List bytes,
  });
}

/// Why no backup file was imported.
enum DocumentImportOutcome {
  cancelled,
  permissionDenied,

  /// No import adapter is approved in this build.
  unavailable,
  failed,
}

/// Result of [DocumentImportPort.pickBackup].
sealed class DocumentImportResult {
  const DocumentImportResult();
}

/// The chosen file's bytes, as a single-subscription stream that the
/// restore stager copies into `staging/` before validation.
final class DocumentPicked extends DocumentImportResult {
  const DocumentPicked(this.bytes);

  final Stream<List<int>> bytes;

  @override
  String toString() => 'DocumentPicked';
}

/// No file, for a typed reason.
final class DocumentImportRefused extends DocumentImportResult {
  const DocumentImportRefused(this.outcome);

  final DocumentImportOutcome outcome;

  @override
  String toString() => 'DocumentImportRefused(${outcome.name})';
}

/// Chooses a backup file from outside the app (proposal `file_selector`,
/// D-04).
abstract interface class DocumentImportPort {
  Future<DocumentImportResult> pickBackup();
}
