import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/reports/domain/csv_writer.dart';

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;
final Currency _jpy = CurrencyRegistry.bundled.lookup('JPY')!;

const String _encryption = 'none — this file is not an encrypted backup';
const String _prototypeNotice =
    'synthetic-data prototype; not a Zakat determination';

ExportMeta _meta({String scope = 'Based on user-selected inputs.'}) =>
    ExportMeta(
      scopeStatement: scope,
      selectionLabel: 'Based on the assets and amounts you selected.',
      generatedAtUtc: DateTime.utc(2026, 10, 17, 9, 30, 5, 123),
      asOf: CalendarDate(2026, 10, 17),
      language: 'th',
      appVersion: '0.1.0+1',
      prototype: true,
      prototypeNotice: _prototypeNotice,
      encryptionNotice: _encryption,
    );

const List<String> _columns = ['effective_date', 'amount', 'amount_status'];

Uint8List _encode(Iterable<CsvRecord> records, {ExportMeta? meta}) =>
    encodeCsv(columns: _columns, meta: meta ?? _meta(), records: records);

/// Strict RFC 4180 parser for verification: CRLF record separators, quoted
/// fields with doubled quotes, and no bare CR, LF or quote outside quotes.
List<List<String>> _parse(Uint8List bytes) {
  expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF], reason: 'UTF-8 BOM');
  final text = utf8.decode(bytes.sublist(3));
  final records = <List<String>>[];
  var record = <String>[];
  final field = StringBuffer();
  var i = 0;
  var quoted = false;
  var fieldStart = true;
  while (i < text.length) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        quoted = false;
        i++;
        if (i < text.length && text[i] != ',' && text[i] != '\r') {
          fail('Text after closing quote at $i');
        }
        continue;
      }
      field.write(c);
      i++;
      continue;
    }
    if (c == '"') {
      if (!fieldStart) fail('Quote inside unquoted field at $i');
      quoted = true;
      fieldStart = false;
      i++;
    } else if (c == ',') {
      record.add(field.toString());
      field.clear();
      fieldStart = true;
      i++;
    } else if (c == '\r') {
      if (i + 1 >= text.length || text[i + 1] != '\n') fail('Bare CR at $i');
      record.add(field.toString());
      field.clear();
      records.add(record);
      record = <String>[];
      fieldStart = true;
      i += 2;
    } else if (c == '\n') {
      fail('Bare LF at $i');
    } else {
      field.write(c);
      fieldStart = false;
      i++;
    }
  }
  expect(quoted, isFalse, reason: 'unterminated quote');
  expect(record, isEmpty, reason: 'last record must end with CRLF');
  expect(field.toString(), isEmpty);
  return records;
}

List<String> _dataRow(Uint8List bytes, [int index = 0]) =>
    _parse(bytes).where((r) => r.first != 'meta').skip(1).elementAt(index);

final class _RecordingSink implements Sink<List<int>> {
  final List<List<int>> chunks = [];
  bool closed = false;

  @override
  void add(List<int> data) => chunks.add(data);

  @override
  void close() => closed = true;
}

void main() {
  group('encoding', () {
    test('starts with a UTF-8 BOM and ends every record with CRLF', () {
      final bytes = _encode([
        CsvRecord(CsvRecordType.entry, {
          'amount': CsvCell.amount(Money(_thb, minorUnits: 1)),
        }),
      ]);
      expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text.endsWith('\r\n'), isTrue);
      expect(RegExp(r'(?<!\r)\n').hasMatch(text), isFalse);
      // Every record has the same number of fields.
      final rows = _parse(bytes);
      expect(rows.map((r) => r.length).toSet(), {3 + _columns.length});
    });

    test('the header row holds stable column IDs', () {
      final rows = _parse(_encode(const []));
      expect(rows.first, [
        'record_type',
        'key',
        'value',
        'effective_date',
        'amount',
        'amount_status',
      ]);
    });

    test('the summary and history column IDs follow the data model', () {
      expect(csvLeadingColumns, ['record_type', 'key', 'value']);
      expect(csvSummaryColumns, [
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
      ]);
      expect(csvHistoryColumns, [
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
      ]);
      for (final columns in [csvSummaryColumns, csvHistoryColumns]) {
        expect(
          () => encodeCsv(columns: columns, meta: _meta(), records: const []),
          returnsNormally,
        );
      }
    });

    test('meta rows come first with every required statement', () {
      final rows = _parse(
        _encode([
          CsvRecord(CsvRecordType.entry, {
            'amount_status': CsvCell.text('unknown'),
          }),
        ]),
      );
      final meta = rows.skip(1).takeWhile((r) => r.first == 'meta').toList();
      expect(meta.map((r) => r[1]), csvMetaKeys);
      expect(csvMetaKeys, [
        'scope_statement',
        'selection_label',
        'generated_at',
        'as_of',
        'language',
        'app_version',
        'prototype',
        'prototype_notice',
        'encryption',
      ]);
      final values = {for (final r in meta) r[1]: r[2]};
      expect(values['scope_statement'], 'Based on user-selected inputs.');
      expect(
        values['selection_label'],
        'Based on the assets and amounts you selected.',
      );
      expect(values['generated_at'], '2026-10-17T09:30:05Z');
      expect(values['as_of'], '2026-10-17');
      expect(values['language'], 'th');
      expect(values['app_version'], '0.1.0+1');
      expect(values['prototype'], 'true');
      expect(values['prototype_notice'], _prototypeNotice);
      expect(values['encryption'], _encryption);
      expect(values['encryption'], contains('not an encrypted'));
      // Meta rows leave the report columns empty.
      for (final r in meta) {
        expect(r.skip(3), everyElement(isEmpty));
      }
      expect(rows.length, 1 + meta.length + 1);
      expect(rows.last.first, 'entry');
    });

    test('meta is validated', () {
      ExportMeta build({
        String scope = 'Scope',
        String encryption = _encryption,
        DateTime? generated,
        String language = 'en',
        bool prototype = true,
        String? notice = _prototypeNotice,
      }) => ExportMeta(
        scopeStatement: scope,
        selectionLabel: 'Label',
        generatedAtUtc: generated ?? DateTime.utc(2026, 10, 17),
        asOf: CalendarDate(2026, 10, 17),
        language: language,
        appVersion: '0.1.0+1',
        prototype: prototype,
        prototypeNotice: notice,
        encryptionNotice: encryption,
      );
      expect(() => build(scope: ' '), throwsArgumentError);
      expect(() => build(encryption: ''), throwsArgumentError);
      expect(
        () => build(generated: DateTime(2026, 10, 17)),
        throwsArgumentError,
      );
      expect(() => build(language: 'thai'), throwsArgumentError);
      expect(() => build(notice: null), throwsArgumentError);
      final released = build(prototype: false, notice: null);
      final rows = _parse(
        encodeCsv(columns: _columns, meta: released, records: const []),
      );
      final keys = rows.where((r) => r.first == 'meta').map((r) => r[1]);
      expect(keys, isNot(contains('prototype_notice')));
      expect(rows.firstWhere((r) => r[1] == 'prototype')[2], 'false');
    });
  });

  group('RFC 4180 quoting', () {
    test('commas, quotes, CR, LF and CRLF round-trip exactly', () {
      const samples = [
        'plain',
        'a,b',
        'say "hi"',
        '"',
        'line1\nline2',
        'line1\r\nline2',
        'cr\ronly',
        ' padded ',
        '',
        ',,,',
        '""',
      ];
      final bytes = _encode([
        for (final s in samples)
          CsvRecord(CsvRecordType.entry, {'amount_status': CsvCell.text(s)}),
      ]);
      final rows = _parse(bytes).where((r) => r.first == 'entry').toList();
      expect(rows.map((r) => r[5]), samples);
    });

    test('only fields that need it are quoted', () {
      final text = utf8.decode(
        _encode([
          CsvRecord(CsvRecordType.entry, {
            'effective_date': CsvCell.text('plain'),
            'amount_status': CsvCell.text('a,b'),
          }),
        ]).sublist(3),
      );
      expect(text, contains('\r\nentry,,,plain,,"a,b"\r\n'));
    });
  });

  group('amounts and dates', () {
    test('THB and 0-decimal JPY render exact decimal strings', () {
      String amount(Money m) => CsvCell.amount(m).value;
      expect(amount(Money(_thb, minorUnits: 125000)), '1250.00');
      expect(amount(Money(_thb, minorUnits: 5)), '0.05');
      expect(amount(Money(_thb, minorUnits: 0)), '0.00');
      expect(amount(Money(_jpy, minorUnits: 1250)), '1250');
      expect(amount(Money(_jpy, minorUnits: 0)), '0');
    });

    test('the largest amounts render exactly, without grouping', () {
      const max = 9223372036854775807;
      expect(
        CsvCell.amount(Money(_thb, minorUnits: max)).value,
        '92233720368547758.07',
      );
      expect(
        CsvCell.amount(Money(_jpy, minorUnits: max)).value,
        '9223372036854775807',
      );
      expect(
        CsvCell.amount(Money(_thb, minorUnits: 100000000000001)).value,
        '1000000000000.01',
      );
    });

    test('amounts are positive magnitudes with a separate direction', () {
      expect(
        () => CsvCell.amount(Money(_thb, minorUnits: -1)),
        throwsArgumentError,
      );
    });

    test('dates are ISO calendar dates', () {
      expect(CsvCell.date(CalendarDate(2026, 1, 7)).value, '2026-01-07');
    });

    test('an unknown amount is an empty cell plus a status, never 0', () {
      final row = _dataRow(
        _encode([
          CsvRecord(CsvRecordType.entry, {
            'effective_date': CsvCell.date(CalendarDate(2026, 10, 17)),
            'amount': CsvCell.empty,
            'amount_status': CsvCell.text('unknown'),
          }),
        ]),
      );
      expect(row, ['entry', '', '', '2026-10-17', '', 'unknown']);
    });

    test('an omitted column is empty', () {
      final row = _dataRow(
        _encode([
          CsvRecord(CsvRecordType.issue, {'key': CsvCell.text('stale')}),
        ]),
      );
      expect(row, ['issue', 'stale', '', '', '', '']);
    });
  });

  group('formula-injection guard', () {
    test('cells starting with = + - @ TAB or CR get a leading quote', () {
      const risky = ['=1+1', '+1', '-1', '@SUM(A1)', '\tx', '\rx', '-'];
      for (final s in risky) {
        expect(CsvCell.text(s).value, "'$s", reason: s);
      }
      final rows = _parse(
        _encode([
          for (final s in risky)
            CsvRecord(CsvRecordType.entry, {'amount_status': CsvCell.text(s)}),
        ]),
      ).where((r) => r.first == 'entry');
      expect(rows.map((r) => r[5]), [for (final s in risky) "'$s"]);
    });

    test('other cells are unchanged', () {
      const safe = ['a=1', ' =1', "'=1", '1-1', 'ค่าอาหาร -50', '', '０'];
      for (final s in safe) {
        expect(CsvCell.text(s).value, s, reason: s);
      }
    });

    test('meta text passes the guard too', () {
      final rows = _parse(
        _encode(const [], meta: _meta(scope: '=HYPERLINK("x")')),
      );
      expect(
        rows.firstWhere((r) => r[1] == 'scope_statement')[2],
        "'=HYPERLINK(\"x\")",
      );
    });
  });

  test('Thai text is preserved byte for byte', () {
    const thai = 'เงินสด บัญชีออมทรัพย์ ค่ำ ๑๒๓ ธ.ค. "อาหาร", น้ำ';
    final bytes = _encode([
      CsvRecord(CsvRecordType.entry, {'amount_status': CsvCell.text(thai)}),
    ]);
    expect(_dataRow(bytes)[5], thai);
    final body = utf8.decode(bytes.sublist(3));
    expect(body, contains('"${thai.replaceAll('"', '""')}"'));
  });

  group('streaming writer', () {
    test('writes header and meta at once, then one chunk per record', () {
      final sink = _RecordingSink();
      final writer = CsvWriter(sink, columns: _columns, meta: _meta());
      final initial = sink.chunks.length;
      expect(initial, greaterThan(0));
      for (var i = 0; i < 3; i++) {
        writer.write(
          CsvRecord(CsvRecordType.entry, {
            'amount': CsvCell.amount(Money(_thb, minorUnits: i)),
          }),
        );
        expect(sink.chunks.length, initial + i + 1);
      }
      expect(sink.closed, isFalse);
      writer.close();
      expect(sink.closed, isTrue);
      expect(
        () => writer.write(CsvRecord(CsvRecordType.entry, const {})),
        throwsStateError,
      );
      final bytes = Uint8List.fromList([for (final c in sink.chunks) ...c]);
      expect(
        bytes,
        _encode([
          for (var i = 0; i < 3; i++)
            CsvRecord(CsvRecordType.entry, {
              'amount': CsvCell.amount(Money(_thb, minorUnits: i)),
            }),
        ]),
      );
    });

    test('rejects meta records, unknown columns and bad column IDs', () {
      final writer = CsvWriter(
        _RecordingSink(),
        columns: _columns,
        meta: _meta(),
      );
      expect(
        () => writer.write(CsvRecord(CsvRecordType.meta, const {})),
        throwsArgumentError,
      );
      expect(
        () => writer.write(
          CsvRecord(CsvRecordType.entry, {'nope': CsvCell.empty}),
        ),
        throwsArgumentError,
      );
      expect(
        () => writer.write(
          CsvRecord(CsvRecordType.entry, {'record_type': CsvCell.empty}),
        ),
        throwsArgumentError,
      );
      for (final bad in [
        ['Amount'],
        ['amount', 'amount'],
        ['key'],
        ['1st'],
        ['a-b'],
      ]) {
        expect(
          () => CsvWriter(_RecordingSink(), columns: bad, meta: _meta()),
          throwsArgumentError,
          reason: '$bad',
        );
      }
    });
  });

  test('reports domain is pure Dart and never uses double', () {
    final files = Directory('lib/features/reports/domain')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    final forbidden = RegExp(
      r'\bdouble\b|\bnum\.parse|\.toDouble\(|double\.parse|'
      r"package:flutter/|dart:io|dart:ui|package:drift|package:sqlite3|"
      r'dart:_http|package:http',
    );
    for (final file in files) {
      final code = file
          .readAsLinesSync()
          .where((line) => !line.trimLeft().startsWith('//'))
          .join('\n');
      expect(forbidden.hasMatch(code), isFalse, reason: file.path);
    }
  });
}
