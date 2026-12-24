/// A generic, bank-agnostic slip template that reads Thai and English field
/// labels (spec D-02, product-owner decision 2026-10-24).
///
/// The registry uses it only when no bank-specific template matches. A value
/// is read from the text after its label on the same line or, when nothing
/// follows the label, from the first of the next two lines that parses,
/// stopping at a fee line or another label. Rules:
/// - Balance lines are dropped first ([OcrText.fieldLines]); a fee line is
///   never the amount.
/// - A field is `read` only when every labelled value agrees; no label, an
///   unparseable value or disagreeing values give `notRead`.
/// - Dates are found anywhere and always need confirmation: every valid
///   reading is offered (BE and CE for two-digit years, both day/month
///   orders) and none is suggested. Nothing ever defaults to the current
///   date or time, and no date is decoded from a reference.
/// - The time field is not read.
///
/// The label sets and the "label line or the next two lines, stopping at a
/// fee line" idea are adapted from thai-slip-ocr
/// (https://github.com/wutthiwatth/thai-slip-ocr, MIT, Copyright (c) 2026
/// Wutthiwat); its notice ships on the licence page. Its current-time
/// fallback, two-digit-year guessing and image crop regions are not used.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/time/effective_date.dart';
import 'slip_fields.dart';
import 'slip_parsing.dart';
import 'slip_templates.dart';

/// The stable ID of [GenericThaiSlipTemplate].
const String genericThaiSlipTemplateId = 'GENERIC-TH-LABELS';

/// Leading OCR noise before a label.
const String _lead = r'''^[\s|"'“”•*]*''';

/// A currency named in parentheses after an amount label, such as
/// `Amount (THB)`. Only a matched payment amount can use this marker.
const String _labelCurrency = r'(?:\s*\((?:บาท|THB|฿)\))?';

final RegExp _feeLine = RegExp(r'ค่าธรรมเนียม|\bfees?\b', caseSensitive: false);

final RegExp _feeLabel = RegExp(
  '$_lead(?:ค่าธรรมเนียม|fees?(?![a-z]))$_labelCurrency',
  caseSensitive: false,
);

/// Longer Thai labels come first; `ยอดชำระทังหมด` is a common OCR reading of
/// `ยอดชำระทั้งหมด` without MAI THO.
final RegExp _amountLabel = RegExp(
  '$_lead(?:จำนวนเงิน|จำนวน|ยอดรวมทั้งหมด|ยอดชำระทั้งหมด|ยอดชำระทังหมด|'
  'ยอดเงิน|(?:(?:total|transfer|payment|paid|net)\\s+)?amount(?![a-z])|'
  'total(?![a-z]))$_labelCurrency',
  caseSensitive: false,
);

final RegExp _referenceLabel = RegExp(
  '$_lead(?:เลขที่รายการ|เลขอ้างอิง|รหัสอ้างอิง|'
  r'ref(?:erence)?\.?(?:\s*(?:no|number)\.?)?(?![a-z]))',
  caseSensitive: false,
);

final RegExp _payeeLabel = RegExp(
  '$_lead(?:โอนไปยัง|ไปยัง|ผู้รับเงิน|ผู้รับ|to(?![a-z]))',
  caseSensitive: false,
);

/// Separators between a label and its value.
final RegExp _separator = RegExp(r'^[\s:：#\-–]*');

/// 6–60 letters, digits or inner hyphens after whitespace is removed, with
/// at least one digit.
final RegExp _referenceValue = RegExp(
  r'^[A-Za-z0-9๐-๙][A-Za-z0-9๐-๙\-]{5,59}$',
);
final RegExp _digit = RegExp('[0-9๐-๙]');
final RegExp _whitespace = RegExp(r'\s+');
final RegExp _payeeDecoration = RegExp(r'^[@©®()]+\s*');
final RegExp _letter = RegExp('[A-Za-zก-ฮ]');

final _standaloneBaht = RegExp(r'^(?:บาท|THB|฿)$', caseSensitive: false);
final _labelBaht = RegExp(r'\((บาท|THB|฿)\)$', caseSensitive: false);

bool _isLabelLine(String line) =>
    _feeLine.hasMatch(line) ||
    _amountLabel.hasMatch(line) ||
    _referenceLabel.hasMatch(line) ||
    _payeeLabel.hasMatch(line);

/// The generic label-based Thai slip template.
final class GenericThaiSlipTemplate implements SlipTemplate {
  const GenericThaiSlipTemplate(this.currency);

  /// The currency every amount is read in (Thai baht).
  final Currency currency;

  @override
  String get id => genericThaiSlipTemplateId;

  @override
  int get version => 2;

  @override
  String get displayName => 'Thai slip (generic labels)';

  /// True when the text has an amount or a reference label.
  @override
  bool matches(OcrText text) => _lines(text).any(
    (line) =>
        (!_feeLine.hasMatch(line) && _amountLabel.hasMatch(line)) ||
        _referenceLabel.hasMatch(line),
  );

  @override
  Map<SlipField, SlipFieldValue> extract(OcrText text) {
    final lines = _lines(text);
    final fields = <SlipField, SlipFieldValue>{
      for (final field in SlipField.values) field: const FieldNotRead(),
    };
    SlipAmount? amount(String source) => parseSlipAmount(source, currency);

    String? baht;
    final amounts = _labelled(
      lines,
      _amountLabel,
      amount,
      skipFeeLines: true,
      onAmount: (label, start, end) {
        baht ??= _labelBaht.firstMatch(label)?.group(1);
        final rest = lines[start]
            .substring(label.length)
            .replaceFirst(_separator, '')
            .trim();
        if (_standaloneBaht.hasMatch(rest)) baht ??= rest;
        // A separate OCR box may be directly before or after the number.
        for (final i in [if (end > start) end - 1, end + 1]) {
          if (i < lines.length && _standaloneBaht.hasMatch(lines[i])) {
            baht ??= lines[i];
          }
        }
      },
    );
    if (_agreed(amounts, (a) => a.amount.toDecimalString())
        case (final source, final value)?) {
      fields[SlipField.amount] = FieldRead(
        value.amount.toDecimalString(),
        sourceText: source,
      );
      for (final (_, candidate) in amounts) {
        baht ??= candidate.currencyMarker;
      }
      if (baht != null && currency.code == 'THB') {
        fields[SlipField.currency] = FieldRead(currency.code, sourceText: baht);
      }
    }

    final fees = _labelled(lines, _feeLabel, amount);
    if (_agreed(fees, (f) => f.amount.toDecimalString())
        case (final source, final value)?) {
      fields[SlipField.fee] = FieldRead(
        value.amount.toDecimalString(),
        sourceText: source,
      );
    }

    final references = _labelled(lines, _referenceLabel, _reference);
    if (_agreed(references, (r) => r) case (final source, final value)?) {
      fields[SlipField.reference] = FieldRead(value, sourceText: source);
    }

    final payees = _labelled(lines, _payeeLabel, _payee);
    if (_agreed(payees, (p) => p) case (final source, final value)?) {
      fields[SlipField.counterpartyText] = FieldRead(value, sourceText: source);
    }

    if (_date(lines) case final date?) fields[SlipField.date] = date;
    return Map.unmodifiable(fields);
  }

  List<String> _lines(OcrText text) => [
    for (final line in text.fieldLines) composeSaraAm(line),
  ];
}

/// Every value [read] accepts after a line matching [label], paired with
/// its source text.
List<(String, T)> _labelled<T extends Object>(
  List<String> lines,
  RegExp label,
  T? Function(String source) read, {
  bool skipFeeLines = false,
  void Function(String label, int start, int end)? onAmount,
}) {
  final found = <(String, T)>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (skipFeeLines && _feeLine.hasMatch(line)) continue;
    final match = label.firstMatch(line);
    if (match == null) continue;
    final rest = line.substring(match.end).replaceFirst(_separator, '').trim();
    final markerOnly = onAmount != null && _standaloneBaht.hasMatch(rest);
    if (rest.isNotEmpty && !markerOnly) {
      // A value after the label is the only candidate for this label.
      if (read(rest) case final value?) {
        found.add((rest, value));
        onAmount?.call(match[0]!, i, i);
      }
      continue;
    }
    for (var j = i + 1; j < lines.length && j <= i + 2; j++) {
      if (_isLabelLine(lines[j])) break;
      if (read(lines[j]) case final value?) {
        found.add((lines[j], value));
        onAmount?.call(match[0]!, i, j);
        break;
      }
    }
  }
  return found;
}

/// The first value when every value has the same [key]; otherwise null.
(String, T)? _agreed<T>(List<(String, T)> values, String Function(T) key) {
  if (values.isEmpty) return null;
  final keys = {for (final (_, value) in values) key(value)};
  return keys.length == 1 ? values.first : null;
}

String? _reference(String source) {
  final value = source.replaceAll(_whitespace, '');
  return _referenceValue.hasMatch(value) &&
          _digit.hasMatch(value) &&
          !value.endsWith('-')
      ? value
      : null;
}

String? _payee(String source) {
  final value = source.replaceFirst(_payeeDecoration, '').trim();
  return value.length >= 2 && value.length <= 100 && _letter.hasMatch(value)
      ? value
      : null;
}

/// The date field: `ambiguous` when every date-shaped text on the slip
/// offers the same readings, `notRead` when none does or they disagree.
SlipFieldValue? _date(List<String> lines) {
  final readings = <(String, List<String>)>[];
  // Keep line breaks as whitespace only inside a structured date. Block
  // references and labelled money rows so they cannot supply a day or year.
  final text = lines.map((line) => _isLabelLine(line) ? '|' : line).join('\n');
  for (final source in slipDateFragments(text)) {
    final candidates = switch (parseSlipDate(source)) {
      DateRequiresConfirmation(:final candidates) => candidates,
      DateResolved(:final candidate) => [candidate],
      DateInvalid() => const <DateCandidate>[],
    };
    if (candidates.isNotEmpty) {
      readings.add((source, [for (final c in candidates) c.date.toIso()]));
    }
  }
  final agreed = _agreed(readings, (r) => r.join(','));
  if (agreed == null) return null;
  final (source, candidates) = agreed;
  return FieldAmbiguous(List.unmodifiable(candidates), sourceText: source);
}
