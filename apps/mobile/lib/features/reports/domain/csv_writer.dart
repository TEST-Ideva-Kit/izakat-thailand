/// Plaintext CSV report encoding (plan "Reports and export design",
/// data-model "CSV export columns", FR-021).
///
/// - UTF-8 with a byte-order mark. Excel on Windows, including Thai
///   locales, otherwise opens UTF-8 CSV in the ANSI code page
///   (Windows-874) and garbles Thai text.
/// - RFC 4180: CRLF after every record, including the last; a field is
///   quoted only when it holds a comma, a double quote, CR or LF, and a
///   quote inside it is doubled.
/// - A header row of stable snake_case column IDs, then `meta` rows, then
///   data rows. Display-language text appears only in values.
/// - Amounts are non-negative decimal strings from integer minor units at
///   the currency's precision, with no grouping; direction is a separate
///   column. Dates are ISO `YYYY-MM-DD`. Unknown values are an empty cell
///   plus a `*_status` value, never `0`.
/// - Formula-injection guard (OWASP CSV injection): a text cell starting
///   with `=`, `+`, `-`, `@`, TAB or CR gets a leading `'`, so spreadsheet
///   apps show it as text. The apostrophe stays visible in the value; a
///   leading space or a full-width sign is left unchanged.
///
/// Records are encoded one at a time into a byte sink, so a caller can
/// stream rows without building the whole file. Nothing here writes a
/// file. Pure Dart: no Flutter, IO or network dependency, and no `double`.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';

/// Columns that lead every report.
const List<String> csvLeadingColumns = ['record_type', 'key', 'value'];

/// Report columns of `csvSummary`.
const List<String> csvSummaryColumns = [
  'account_id_short',
  'account_name',
  'account_type',
  'currency',
  'recorded_amount',
  'recorded_status',
  'selection_mode',
  'selected_amount',
  'selected_status',
  'as_of',
  'last_valuation_date',
  'issues',
];

/// Report columns of `csvHistory`.
const List<String> csvHistoryColumns = [
  'effective_date',
  'date_precision',
  'entry_type',
  'direction',
  'account_name',
  'counterpart_account_name',
  'currency',
  'amount',
  'fee_amount',
  'category',
  'note',
  'source',
  'revision_state',
  'operation_id_short',
];

/// Report columns of `csvPayments`, from 004's `PaymentRecordView` (T022):
/// the PRD FR-09 minimum plus the payment state, ledger link and review
/// flag. No column holds an amount still to be paid (FR-023).
const List<String> csvPaymentsColumns = [
  'payment_id_short',
  'effective_date',
  'date_precision',
  'currency',
  'amount',
  'payment_state',
  'linked_assessment_short',
  'receipt_attached',
  'also_recorded_as_spending',
  'linked_expense_voided',
  'ledger_link',
  'operation_id_short',
  'advance_payment_review',
  'note',
];

/// `meta` row keys, in output order. `prototype_notice` is present only
/// while [ExportMeta.prototype] is true.
const List<String> csvMetaKeys = [
  'scope_statement',
  'selection_label',
  'generated_at',
  'as_of',
  'language',
  'app_version',
  'prototype',
  'prototype_notice',
  'encryption',
];

/// The `record_type` of a row.
enum CsvRecordType { meta, account, selection, entry, payment, issue }

const List<int> _bom = [0xEF, 0xBB, 0xBF];
const String _crlf = '\r\n';
final RegExp _columnId = RegExp(r'^[a-z][a-z0-9_]*$');
final RegExp _language = RegExp(r'^[a-z]{2}$');
final RegExp _needsQuotes = RegExp('[,"\r\n]');
const Set<String> _formulaStarts = {'=', '+', '-', '@', '\t', '\r'};

/// Prefixes [text] with `'` when it starts with a formula trigger.
String guardFormula(String text) =>
    text.isNotEmpty && _formulaStarts.contains(text[0]) ? "'$text" : text;

/// One cell value, rendered before RFC 4180 escaping.
final class CsvCell {
  const CsvCell._(this.value);

  /// An unknown or missing value. Pair it with a status column.
  static const CsvCell empty = CsvCell._('');

  /// Display or user text, passed through [guardFormula].
  factory CsvCell.text(String text) => CsvCell._(guardFormula(text));

  /// A non-negative amount as an exact decimal string; throws
  /// [ArgumentError] for a negative amount.
  factory CsvCell.amount(Money amount) {
    if (amount.isNegative) {
      throw ArgumentError.value(amount.currency.code, 'amount', 'Negative');
    }
    return CsvCell._(amount.toDecimalString());
  }

  factory CsvCell.date(CalendarDate date) => CsvCell._(date.toIso());

  final String value;

  @override
  String toString() => 'CsvCell';
}

/// One data row. [cells] are keyed by column ID; omitted columns are empty.
final class CsvRecord {
  const CsvRecord(this.type, this.cells);

  final CsvRecordType type;
  final Map<String, CsvCell> cells;
}

/// The statements every export carries in its `meta` rows.
final class ExportMeta {
  /// Throws [ArgumentError] for a blank statement, a non-UTC time, a
  /// language that is not a two-letter code, or a prototype without its
  /// notice.
  ExportMeta({
    required this.scopeStatement,
    required this.selectionLabel,
    required this.generatedAtUtc,
    required this.asOf,
    required this.language,
    required this.appVersion,
    required this.prototype,
    required this.prototypeNotice,
    required this.encryptionNotice,
  }) {
    for (final (name, text) in [
      ('scopeStatement', scopeStatement),
      ('selectionLabel', selectionLabel),
      ('appVersion', appVersion),
      ('encryptionNotice', encryptionNotice),
      if (prototype) ('prototypeNotice', prototypeNotice ?? ''),
    ]) {
      if (text.trim().isEmpty) throw ArgumentError.value(text, name, 'Blank');
    }
    if (!generatedAtUtc.isUtc) {
      throw ArgumentError.value(generatedAtUtc, 'generatedAtUtc', 'Not UTC');
    }
    if (!_language.hasMatch(language)) {
      throw ArgumentError.value(language, 'language', 'Not a language code');
    }
  }

  /// The "user-selected inputs" statement (PRD FR-09).
  final String scopeStatement;
  final String selectionLabel;
  final DateTime generatedAtUtc;
  final CalendarDate asOf;
  final String language;
  final String appVersion;

  /// True while the app is a synthetic-data prototype.
  final bool prototype;
  final String? prototypeNotice;

  /// States that the file is not encrypted.
  final String encryptionNotice;

  List<(String, CsvCell)> _rows() => [
    ('scope_statement', CsvCell.text(scopeStatement)),
    ('selection_label', CsvCell.text(selectionLabel)),
    ('generated_at', CsvCell._(_instant(generatedAtUtc))),
    ('as_of', CsvCell.date(asOf)),
    ('language', CsvCell.text(language)),
    ('app_version', CsvCell.text(appVersion)),
    ('prototype', CsvCell._('$prototype')),
    if (prototype) ('prototype_notice', CsvCell.text(prototypeNotice!)),
    ('encryption', CsvCell.text(encryptionNotice)),
  ];
}

String _two(int n) => n.toString().padLeft(2, '0');

/// ISO-8601 UTC instant to the second, such as `2026-10-17T09:30:05Z`.
String _instant(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${_two(t.month)}-${_two(t.day)}'
    'T${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}Z';

String _escape(String value) =>
    _needsQuotes.hasMatch(value) ? '"${value.replaceAll('"', '""')}"' : value;

/// Streams one report into [sink]: the BOM, header and `meta` rows on
/// construction, then one encoded chunk per [write].
final class CsvWriter {
  /// Throws [ArgumentError] unless [columns] are unique snake_case IDs
  /// distinct from [csvLeadingColumns].
  CsvWriter(
    this._sink, {
    required List<String> columns,
    required ExportMeta meta,
  }) : _columns = List.unmodifiable([...csvLeadingColumns, ...columns]) {
    final seen = <String>{};
    for (final id in columns) {
      if (!_columnId.hasMatch(id) ||
          csvLeadingColumns.contains(id) ||
          !seen.add(id)) {
        throw ArgumentError.value(id, 'columns', 'Invalid column ID');
      }
    }
    final head = StringBuffer();
    _line(head, _columns);
    for (final (key, cell) in meta._rows()) {
      _line(head, [
        CsvRecordType.meta.name,
        key,
        cell.value,
        for (var i = 0; i < columns.length; i++) '',
      ]);
    }
    _sink.add([..._bom, ...utf8.encode(head.toString())]);
  }

  final Sink<List<int>> _sink;
  final List<String> _columns;
  bool _closed = false;

  void _line(StringBuffer out, List<String> values) {
    out
      ..writeAll(values.map(_escape), ',')
      ..write(_crlf);
  }

  /// Encodes one data row. Throws [ArgumentError] for a `meta` record or an
  /// unknown column, and [StateError] after [close].
  void write(CsvRecord record) {
    if (_closed) throw StateError('CsvWriter is closed');
    if (record.type == CsvRecordType.meta) {
      throw ArgumentError.value(record.type, 'record', 'Meta rows are fixed');
    }
    for (final id in record.cells.keys) {
      if (id == csvLeadingColumns.first || !_columns.contains(id)) {
        throw ArgumentError.value(id, 'record', 'Unknown column');
      }
    }
    final out = StringBuffer();
    _line(out, [
      record.type.name,
      for (final id in _columns.skip(1)) record.cells[id]?.value ?? '',
    ]);
    _sink.add(utf8.encode(out.toString()));
  }

  /// Closes the sink. Further writes throw.
  void close() {
    if (_closed) return;
    _closed = true;
    _sink.close();
  }
}

final class _BytesSink implements Sink<List<int>> {
  final BytesBuilder builder = BytesBuilder(copy: false);

  @override
  void add(List<int> data) => builder.add(data);

  @override
  void close() {}
}

/// The whole report as bytes, held in memory only.
Uint8List encodeCsv({
  required List<String> columns,
  required ExportMeta meta,
  required Iterable<CsvRecord> records,
}) {
  final sink = _BytesSink();
  final writer = CsvWriter(sink, columns: columns, meta: meta);
  records.forEach(writer.write);
  writer.close();
  return sink.builder.takeBytes();
}
