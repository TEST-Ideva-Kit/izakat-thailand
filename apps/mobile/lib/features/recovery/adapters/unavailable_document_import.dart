/// The production [DocumentImportPort] until an import adapter is approved
/// (D-04). Restore is offered only from the app-private outbox. It performs
/// no IO and opens no socket.
library;

import '../application/ports.dart';

final class UnavailableDocumentImport implements DocumentImportPort {
  const UnavailableDocumentImport();

  @override
  Future<DocumentImportResult> pickBackup() async =>
      const DocumentImportRefused(DocumentImportOutcome.unavailable);
}
