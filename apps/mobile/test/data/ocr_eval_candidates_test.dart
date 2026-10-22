// The OCR evaluation kit's template-free candidates
// (integration_test/support/ocr_eval_candidates.dart, 005
// validation/ocr-spike.md), on the synthetic slip text fixtures.
import 'package:flutter_test/flutter_test.dart';

import '../../integration_test/support/ocr_eval_candidates.dart';
import '../fixtures/capture_cases.dart';

void main() {
  test('amounts, dates and references of synthetic slip A', () {
    final lines = slipA.lines;
    expect(evalCandidates(EvalField.amount, lines), [
      '1,250.00',
      '0.00',
      '99,999.00',
    ]);
    expect(evalCandidates(EvalField.date, lines), ['17 ต.ค. 69']);
    expect(evalCandidates(EvalField.reference, lines), ['SYN000000001']);
  });

  test('Thai digits are read as Arabic digits', () {
    final lines = slipAThaiDigits.lines;
    expect(evalCandidates(EvalField.amount, lines), ['1,250.00']);
    expect(evalCandidates(EvalField.date, lines), ['17 ต.ค. 2569']);
    expect(evalCandidates(EvalField.reference, lines), ['SYN000000002']);
  });

  test('numeric dates, and nothing from text without candidates', () {
    expect(evalCandidates(EvalField.date, slipB.lines), ['17/10/2569']);
    expect(evalCandidates(EvalField.reference, slipB.lines), isEmpty);
    expect(evalCandidates(EvalField.amount, ['no digits here']), isEmpty);
    expect(evalCandidates(EvalField.date, ['99 xyz 12']), isEmpty);
  });
}
