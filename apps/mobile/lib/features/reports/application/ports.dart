/// Ports of the reports feature.
///
/// `PaymentHistorySource` and `AssessmentReportSource` are owned by 004
/// (`specs/004-zakat-planning/contracts/planning.md`, 004 T014): the types
/// live in `zakat/application/planning_ports.dart` and the adapters in
/// `zakat/data/planning_sources.dart`. They are deliberately not declared
/// here, so 005 assumes no 004 schema (D-10). `ReportService` consumes
/// them; while none is wired the reports show "available after Zakat
/// planning" for those sections.
/// Pure Dart: no Flutter, IO or network dependency.
library;

import 'dart:typed_data';

import '../domain/csv_writer.dart';

/// Why no PDF was produced.
enum PdfRenderOutcome {
  /// No renderer is approved in this build (proposal `pdf`, D-09).
  notAvailableInThisBuild,
  failed,
}

/// Result of [PdfRendererPort.render].
sealed class PdfRenderResult {
  const PdfRenderResult();
}

/// PDF bytes held in memory, handed to the delivery port.
final class PdfRendered extends PdfRenderResult {
  const PdfRendered(this.bytes);

  final Uint8List bytes;

  @override
  String toString() => 'PdfRendered';
}

final class PdfNotRendered extends PdfRenderResult {
  const PdfNotRendered(this.outcome);

  final PdfRenderOutcome outcome;

  @override
  String toString() => 'PdfNotRendered(${outcome.name})';
}

/// Renders a report in memory with the same `meta` statements and typed
/// cells as its CSV (T030). Declared only: no adapter exists until D-09 is
/// approved and Thai shaping is verified.
abstract interface class PdfRendererPort {
  Future<PdfRenderResult> render({
    required ExportMeta meta,
    required List<String> columns,
    required Iterable<CsvRecord> records,
  });
}
