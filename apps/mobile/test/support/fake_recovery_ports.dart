import 'dart:typed_data';

import 'package:mobile/features/recovery/application/ports.dart';

/// One hand-off recorded by [FakeDelivery].
final class RecordedDelivery {
  const RecordedDelivery(this.name, this.mediaType, this.bytes);

  final String name;
  final ExportMediaType mediaType;
  final Uint8List bytes;
}

/// Scripted delivery port for tests. Keeps a copy of every hand-off and
/// writes no file; an exhausted script reports `delivered`.
final class FakeDelivery implements ExportDeliveryPort {
  FakeDelivery({Iterable<DeliveryOutcome> outcomes = const []})
    : _outcomes = List.of(outcomes);

  final List<DeliveryOutcome> _outcomes;

  final List<RecordedDelivery> deliveries = [];

  /// Appends outcomes to the script.
  void script(Iterable<DeliveryOutcome> outcomes) => _outcomes.addAll(outcomes);

  @override
  Future<DeliveryOutcome> deliver({
    required String name,
    required ExportMediaType mediaType,
    required Uint8List bytes,
  }) async {
    deliveries.add(
      RecordedDelivery(name, mediaType, Uint8List.fromList(bytes)),
    );
    if (_outcomes.isEmpty) return DeliveryOutcome.delivered;
    return _outcomes.removeAt(0);
  }
}

/// Scripted backup-file import for tests; an exhausted script reports
/// `unavailable`.
final class FakeDocumentImport implements DocumentImportPort {
  FakeDocumentImport([Iterable<DocumentImportResult> results = const []])
    : _results = List.of(results);

  final List<DocumentImportResult> _results;

  int calls = 0;

  /// Appends results to the script.
  void script(Iterable<DocumentImportResult> results) =>
      _results.addAll(results);

  @override
  Future<DocumentImportResult> pickBackup() async {
    calls++;
    if (_results.isEmpty) {
      return const DocumentImportRefused(DocumentImportOutcome.unavailable);
    }
    return _results.removeAt(0);
  }
}
