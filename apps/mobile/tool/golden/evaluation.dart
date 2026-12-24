import 'dart:typed_data';

import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/capture/domain/slip_parsing.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';

typedef Data = Map<String, dynamic>;
const targets = ['Amount', 'Currency', 'Payment date'];
const groups = ['Development', 'Holdout'];
const banks = [
  'KBank',
  'SCB',
  'Krungthai',
  'Bangkok Bank',
  'Krungsri',
  'ttb',
  'GSB',
  'Other',
];
const types = ['Transfer', 'QR payment', 'Bill payment', 'Other'];

String? decimal(String raw, String currency) {
  final unit = CurrencyRegistry.bundled.lookup(currency.trim().toUpperCase());
  if (unit == null) return null;
  return switch (parseSlipAmount(raw, unit)) {
    SlipAmount(:final amount) when amount.isPositive =>
      amount.toDecimalString(),
    _ => null,
  };
}

Data prediction(OcrResult output, CalendarDate today) {
  if (output is! OcrRecognized) {
    return {'stage': 'OCR unavailable', 'matched': false};
  }
  final extracted = SlipTemplateRegistry.production.extract(output.text);
  final fields = extracted.fields;
  final date = fields[SlipField.date];
  String? iso = date?.value;
  if (date is FieldAmbiguous && date.sourceText != null) {
    final parsed = parseSlipDate(date.sourceText!);
    if (parsed is DateRequiresConfirmation) {
      iso = paymentDateOptions(
        parsed.candidates,
        today,
      ).singleOrNull?.date.toIso();
      if (!date.candidates.contains(iso)) iso = null;
    }
  }
  final hint = suggestedSlipCurrency(output.text, fields);
  final matched = extracted.templateId != null;
  return {
    'stage': output.text.fieldLines.isEmpty
        ? 'No readable text'
        : !matched
        ? 'No matching layout'
        : 'Layout matched',
    'matched': matched,
    'template': extracted.templateVersion,
    'Amount': fields[SlipField.amount]?.value,
    'Currency': fields[SlipField.currency]?.value ?? hint,
    if (hint != null) 'currencySuggested': true,
    'Payment date': iso,
    'Reference': fields[SlipField.reference]?.value,
  };
}

Future<Data> scan(OcrPort engine, Uint8List image) async {
  final timer = Stopwatch()..start();
  final output = await requireOnDeviceOcr(engine).recognize(image);
  final now = DateTime.now();
  return {
    ...prediction(output, CalendarDate(now.year, now.month, now.day)),
    'engine': engine.info.engineVersion,
    'ms': timer.elapsedMilliseconds,
    'time': now.toIso8601String(),
  };
}

bool exact(Data row, String key) =>
    row['scan'][key] != null && row['scan'][key] == row['truth'][key];
bool passed(Data row) => row['slip'] == true
    ? targets.every((k) => exact(row, k))
    : row['scan']['stage'] != 'OCR unavailable' &&
          row['scan']['matched'] == false;

Map<String, String> scores(List<Data> rows) {
  final slips = rows.where((r) => r['slip'] == true).toList();
  final photos = rows.where((r) => r['slip'] == false).toList();
  String rate(int n, int total) => total == 0 ? '—' : '$n / $total';
  return {
    for (final k in targets)
      k: rate(slips.where((r) => exact(r, k)).length, slips.length),
    if (slips.any((r) => r['scan']['currencySuggested'] == true))
      'Currency from OCR alone': rate(
        slips
            .where(
              (r) =>
                  r['scan']['currencySuggested'] != true &&
                  exact(r, 'Currency'),
            )
            .length,
        slips.length,
      ),
    'All three fields': rate(slips.where(passed).length, slips.length),
    'Photos rejected': rate(photos.where(passed).length, photos.length),
  };
}
