// Template-free field candidates for the on-device OCR evaluation kit
// (ocr_slip_eval_test.dart, 005 validation/ocr-spike.md). They show the
// evaluator what the engine read; the evaluator says whether one candidate
// matches the slip exactly. Pure Dart; nothing is printed or stored.
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/domain/slip_parsing.dart';

/// Fields the evaluator judges for each slip.
enum EvalField { amount, date, reference }

final RegExp _amount = RegExp(r'[0-9][0-9,]*\.[0-9]{2}(?![0-9])');
final RegExp _numericDate = RegExp(
  r'(?<![0-9])[0-9]{1,2}[/.\-][0-9]{1,2}[/.\-](?:[0-9]{4}|[0-9]{2})(?![0-9])',
);
final RegExp _namedDate = RegExp(
  r'(?<![0-9])[0-9]{1,2}\s*[ก-ฮะ-์.]+\s*(?:[0-9]{4}|[0-9]{2})(?![0-9])',
);
final RegExp _reference = RegExp(r'(?<![A-Za-z0-9])[A-Za-z0-9]{8,}');

/// Distinct candidates for [field] in [lines], in reading order. Thai
/// digits are read as Arabic digits first (as the slip parser does).
List<String> evalCandidates(EvalField field, List<String> lines) {
  final seen = <String>{};
  for (final raw in lines) {
    final line = normalizeThaiDigits(raw);
    final matches = switch (field) {
      EvalField.amount => _amount.allMatches(line).map((m) => m.group(0)!),
      EvalField.date => [
        ..._numericDate.allMatches(line).map((m) => m.group(0)!),
        ..._namedDate
            .allMatches(line)
            .map((m) => m.group(0)!)
            .where((t) => parseSlipDate(t) is! DateInvalid),
      ],
      EvalField.reference =>
        _reference
            .allMatches(line)
            .map((m) => m.group(0)!)
            .where((t) => t.contains(RegExp('[0-9]'))),
    };
    seen.addAll(matches.map((t) => t.trim()));
  }
  return seen.toList();
}
