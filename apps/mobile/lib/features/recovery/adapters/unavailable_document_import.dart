/// The default [DocumentImportPort] when the approved `FileSelectorImport`
/// is not wired (host tests). Every pick reports `unavailable`. It performs
/// no IO and opens no socket.
library;

import '../application/ports.dart';

final class UnavailableDocumentImport implements DocumentImportPort {
  const UnavailableDocumentImport();

  @override
  Future<DocumentImportResult> pickBackup() async =>
      const DocumentImportRefused(DocumentImportOutcome.unavailable);
}
