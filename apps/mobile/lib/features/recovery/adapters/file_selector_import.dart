/// The approved `file_selector` adapter (005 T029; user decision
/// 2026-10-22): the system document picker chooses a backup file to
/// restore, which enables recovery on another phone.
///
/// Any file may be chosen: the restore stager copies the stream into
/// `staging/` under a size cap and validates it (V1–V7), so a foreign file
/// is reported as "not a backup". The pickers hand over their own copy
/// (Android cache directory, iOS temporary directory); it is deleted once
/// the stream is read or cancelled. Plugin errors map to typed outcomes
/// without their messages. The Android plugin reads the whole file into
/// memory before returning, and returns nothing for a file whose size the
/// provider does not report, which reads as "cancelled".
///
/// No network: a cloud document is fetched by its provider app, outside
/// JaiZakat.
library;

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

import '../application/ports.dart';

final class FileSelectorImport implements DocumentImportPort {
  const FileSelectorImport();

  @override
  Future<DocumentImportResult> pickBackup() async {
    final XFile? file;
    try {
      file = await openFile();
    } on MissingPluginException {
      return const DocumentImportRefused(DocumentImportOutcome.unavailable);
    } on Object {
      return const DocumentImportRefused(DocumentImportOutcome.failed);
    }
    if (file == null) {
      return const DocumentImportRefused(DocumentImportOutcome.cancelled);
    }
    return DocumentPicked(_readThenDelete(file));
  }

  /// The file's bytes; the picker copy is deleted when the stream is done,
  /// fails or is cancelled.
  static Stream<List<int>> _readThenDelete(XFile file) async* {
    try {
      yield* file.openRead();
    } finally {
      if (file.path.isNotEmpty) {
        try {
          await File(file.path).delete();
        } on FileSystemException {
          // Already gone.
        }
      }
    }
  }
}
