// Template registry and Thai/Latin slip parsing (005 T006). Synthetic OCR
// text only; see test/fixtures/capture_cases.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/generic_slip_template.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/capture/domain/slip_parsing.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

import '../fixtures/capture_cases.dart';

final SlipTemplateRegistry synthetic = SlipTemplateRegistry([
  syntheticA,
  syntheticB,
]);

List<CalendarDate> dates(DateParseResult result) => switch (result) {
  DateRequiresConfirmation(:final candidates) =>
    candidates.map((c) => c.date).toList(),
  DateResolved(:final candidate) => [candidate.date],
  DateInvalid() => fail('expected candidates, got ${result.runtimeType}'),
};

void main() {
  group('amounts', () {
    test('1,250.00 บาท is 125000 minor units', () {
      final amount = parseSlipAmount('1,250.00 บาท', thb)!;
      expect(amount.amount.minorUnits, 125000);
      expect(amount.amount.currency, thb);
      expect(amount.currencyMarker, 'บาท');
      expect(parseSlipAmount('THB 1,250.00', thb)!.amount.minorUnits, 125000);
      expect(parseSlipAmount('1250.00THB', thb)!.currencyMarker, 'THB');
      final baht = parseSlipAmount('฿1,250.00', thb)!;
      expect(baht.amount.minorUnits, 125000);
      expect(baht.currencyMarker, '฿');
      expect(parseSlipAmount('฿ 1,250.00 บาท', thb), isNull);
      final bare = parseSlipAmount('1,250.5', thb)!;
      expect(bare.amount.minorUnits, 125050);
      expect(bare.currencyMarker, isNull);
    });

    test('a decomposed SARA AM is composed and nothing else changes', () {
      expect(composeSaraAm('จ\u0e4d\u0e32นวน'), 'จ\u0e33นวน');
      expect(composeSaraAm('\u0e4d'), '\u0e4d');
      expect(composeSaraAm('1,250.00 บาท'), '1,250.00 บาท');
    });

    test('Thai digits are read as Latin digits', () {
      expect(normalizeThaiDigits('๐๑๒๓๔๕๖๗๘๙'), '0123456789');
      expect(parseSlipAmount('๑,๒๕๐.๐๐ บาท', thb)!.amount.minorUnits, 125000);
    });

    test('excess decimals, unknown currency or bad grouping are not read', () {
      for (final text in [
        '1,250.005 บาท',
        'USD 1,250.00',
        '1,250.00 EUR',
        '1,25,0.00 บาท',
        '-1,250.00 บาท',
        '1.250,00',
        '',
        'บาท',
      ]) {
        expect(parseSlipAmount(text, thb), isNull, reason: text);
      }
    });

    test('a THB marker never reads into another template currency', () {
      final usd = CurrencyRegistry.bundled.lookup('USD')!;
      expect(parseSlipAmount('1,250.00 บาท', usd), isNull);
      expect(parseSlipAmount('1,250.00', usd)!.amount.currency, usd);
    });
  });

  group('dates', () {
    test('17 ต.ค. 69 gives ambiguous BE/CE candidates incl. 2026-10-17', () {
      final result = parseSlipDate('17 ต.ค. 69');
      expect(result, isA<DateRequiresConfirmation>());
      final pending = result as DateRequiresConfirmation;
      expect(dates(result), [
        CalendarDate(2026, 10, 17),
        CalendarDate(2069, 10, 17),
      ]);
      expect(pending.suggested, isNull, reason: 'never resolved from locale');
      expect(
        pending.candidates.first.interpretation.calendar,
        DateCalendar.buddhistEra,
      );
      expect(
        pending.candidates.first.interpretation.originalText,
        '17 ต.ค. 69',
      );
      // A template that marks its format unambiguous still cannot resolve it.
      expect(
        parseSlipDate('17 ต.ค. 69', unambiguousFormat: true),
        isA<DateRequiresConfirmation>(),
      );
    });

    test('17/10/2569 gives a Buddhist Era candidate', () {
      final result = parseSlipDate('17/10/2569');
      expect(result, isA<DateRequiresConfirmation>());
      final candidate = (result as DateRequiresConfirmation).candidates.single;
      expect(candidate.date, CalendarDate(2026, 10, 17));
      expect(candidate.interpretation.calendar, DateCalendar.buddhistEra);
      expect(candidate.interpretation.order, DateFieldOrder.dayMonthYear);
      // Resolved only when the template marks the format unambiguous.
      final resolved = parseSlipDate('17/10/2569', unambiguousFormat: true);
      expect(
        (resolved as DateResolved).candidate.date,
        CalendarDate(2026, 10, 17),
      );
    });

    test('03/04/26 gives both day/month orders and is never guessed', () {
      for (final flag in [false, true]) {
        final result = parseSlipDate('03/04/26', unambiguousFormat: flag);
        expect(result, isA<DateRequiresConfirmation>());
        expect(
          dates(result),
          containsAll([CalendarDate(2026, 4, 3), CalendarDate(2026, 3, 4)]),
        );
        expect((result as DateRequiresConfirmation).suggested, isNull);
      }
      final full = parseSlipDate('03/04/2026', unambiguousFormat: true);
      expect(dates(full), [CalendarDate(2026, 4, 3), CalendarDate(2026, 3, 4)]);
      expect(full, isA<DateRequiresConfirmation>());
    });

    test('Thai digits, full month names and every abbreviation parse', () {
      expect(dates(parseSlipDate('๑๗ ต.ค. ๒๕๖๙')), [
        CalendarDate(2026, 10, 17),
      ]);
      expect(dates(parseSlipDate('17 ตุลาคม 2569')), [
        CalendarDate(2026, 10, 17),
      ]);
      const abbreviations = [
        'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', //
        'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
      ];
      const names = [
        'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน', //
        'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม',
      ];
      for (var month = 1; month <= 12; month++) {
        for (final token in [abbreviations[month - 1], names[month - 1]]) {
          final result = parseSlipDate(
            '1 $token 2569',
            unambiguousFormat: true,
          );
          expect(
            (result as DateResolved).candidate.date,
            CalendarDate(2026, month, 1),
            reason: token,
          );
        }
      }
    });

    test('a four-digit Common Era year gives a Gregorian candidate', () {
      final result = parseSlipDate('17/10/2026', unambiguousFormat: true);
      final candidate = (result as DateResolved).candidate;
      expect(candidate.date, CalendarDate(2026, 10, 17));
      expect(candidate.interpretation.calendar, DateCalendar.gregorian);
    });

    test('unknown formats and impossible dates are invalid', () {
      expect(
        (parseSlipDate('17 Foo 2569') as DateInvalid).reason,
        DateInvalidReason.unrecognizedFormat,
      );
      expect(
        (parseSlipDate('2026-10-17 x') as DateInvalid).reason,
        DateInvalidReason.unrecognizedFormat,
      );
      expect(
        (parseSlipDate('31 ก.พ. 2569') as DateInvalid).reason,
        DateInvalidReason.notACalendarDate,
      );
    });
  });

  group('template registry', () {
    // D-02 as changed on 2026-10-24: no bank-specific template ships, only
    // the generic label-based fallback (generic_slip_template_test.dart).
    test('the production registry has no bank-specific template', () {
      expect(SlipTemplateRegistry.production.templates, isEmpty);
      expect(
        SlipTemplateRegistry.production.fallback?.id,
        genericThaiSlipTemplateId,
      );
      // Digits, a date and a baht amount, but no slip label.
      final extraction = SlipTemplateRegistry.production.extract(
        OcrText(['UNKNOWN SYNTHETIC LAYOUT', '17/10/2569', '1,250.00 บาท']),
      );
      expect(extraction.matched, isFalse);
      expect(extraction.fields.values, everyElement(const FieldNotRead()));
    });

    test('test templates are synthetic and versioned', () {
      for (final template in [syntheticA, syntheticB, syntheticLoose]) {
        expect(template.id, startsWith('SYNTHETIC-'));
        expect(template.version, greaterThan(0));
      }
      expect(
        () => SlipTemplateRegistry([syntheticA, syntheticA]),
        throwsArgumentError,
      );
    });

    test('SYNTHETIC-A extracts read and ambiguous fields', () {
      final extraction = synthetic.extract(slipA);
      expect(extraction.templateId, 'SYNTHETIC-A');
      expect(extraction.templateVersion, 1);
      final fields = extraction.fields;
      expect(
        fields[SlipField.amount],
        const FieldRead('1250.00', sourceText: '1,250.00 บาท'),
      );
      expect(
        fields[SlipField.currency],
        const FieldRead('THB', sourceText: 'บาท'),
      );
      expect(
        fields[SlipField.fee],
        const FieldRead('0.00', sourceText: '0.00 บาท'),
      );
      expect(
        fields[SlipField.reference],
        const FieldRead('SYN000000001', sourceText: 'SYN000000001'),
      );
      expect(fields[SlipField.counterpartyText]!.value, 'ผู้รับ สังเคราะห์');
      expect(
        fields[SlipField.date],
        const FieldAmbiguous([
          '2026-10-17',
          '2069-10-17',
        ], sourceText: '17 ต.ค. 69'),
      );
      expect(fields[SlipField.time], const FieldNotRead());
    });

    test('Thai-digit slips read the same values; reference stays verbatim', () {
      final fields = synthetic.extract(slipAThaiDigits).fields;
      expect(fields[SlipField.amount]!.value, '1250.00');
      expect(
        fields[SlipField.date],
        const FieldAmbiguous(['2026-10-17'], sourceText: '๑๗ ต.ค. ๒๕๖๙'),
      );
      expect(fields[SlipField.reference]!.value, 'SYN๐๐๐๐๐๐๐๐๒');
    });

    test('SYNTHETIC-B resolves an unambiguous date and ignores balances', () {
      final fields = synthetic.extract(slipB).fields;
      expect(
        fields[SlipField.date],
        const FieldRead('2026-10-17', sourceText: '17/10/2569'),
      );
      expect(fields[SlipField.amount]!.value, '1250.00');
      expect(fields[SlipField.currency]!.value, 'THB');
      expect(fields[SlipField.reference]!.value, 'SYNB-0001');

      final numeric = synthetic.extract(slipBNumericAmbiguous).fields;
      expect(numeric[SlipField.date], isA<FieldAmbiguous>());
      expect(
        (numeric[SlipField.date] as FieldAmbiguous).candidates,
        containsAll(['2026-04-03', '2026-03-04']),
      );
    });

    test('excess decimals and an unknown currency give notRead', () {
      final excess = synthetic.extract(slipAExcessDecimals).fields;
      expect(excess[SlipField.amount], const FieldNotRead());
      expect(excess[SlipField.currency], const FieldNotRead());
      final foreign = synthetic.extract(slipBUnknownCurrency).fields;
      expect(foreign[SlipField.amount], const FieldNotRead());
      expect(foreign[SlipField.currency], const FieldNotRead());
    });

    test('unmatched text with digits gives no values', () {
      final extraction = synthetic.extract(unsupportedSlip);
      expect(extraction.matched, isFalse);
      expect(extraction.templateId, isNull);
      expect(extraction.fields.keys.toSet(), SlipField.values.toSet());
      expect(extraction.fields.values, everyElement(const FieldNotRead()));
    });

    test('a slip matching two templates is treated as unmatched', () {
      final twin = RuleSlipTemplate(
        id: 'SYNTHETIC-A-TWIN',
        version: 1,
        displayName: 'Synthetic twin',
        currency: thb,
        signature: [RegExp(r'^SYNTHETIC-A TEST SLIP$')],
        rules: const {},
      );
      final extraction = SlipTemplateRegistry([syntheticA, twin])
          .extract(slipA);
      expect(extraction.matched, isFalse);
      expect(extraction.fields.values, everyElement(const FieldNotRead()));
    });

    test('balance-like text is never mapped, even by a loose rule', () {
      final registry = SlipTemplateRegistry([syntheticLoose]);
      final withAmount = registry.extract(looseWithAmount).fields;
      expect(withAmount[SlipField.amount]!.value, '1250.00');
      final balanceOnly = registry.extract(looseBalanceOnly);
      expect(balanceOnly.matched, isTrue);
      expect(balanceOnly.fields[SlipField.amount], const FieldNotRead());
    });

    test('incorrect OCR is editable to the slip value as userCorrected', () {
      final extraction = synthetic.extract(slipAMisread);
      expect(extraction.fields[SlipField.amount]!.value, '1520.00');
      final item = CaptureItem.create(
        id: const CaptureItemId('cap-misread'),
        source: CaptureSource.manual,
      );
      final recognized = (item.applyRecognition(
        ocrStatus: OcrStatus.recognized,
        engineId: 'fake-ocr',
        engineVersion: '1',
        templateId: extraction.templateId,
        templateVersion: extraction.templateVersion,
        fields: extraction.fields,
      ) as CaptureOk<CaptureItem>).value;
      final corrected = (recognized.editField(
        SlipField.amount,
        '1250.00',
      ) as CaptureOk<CaptureItem>).value;
      final field = corrected.fields[SlipField.amount] as FieldUserCorrected;
      expect(field.value, '1250.00');
      expect(field.originalReadValue, '1520.00');

      final dateField = corrected.fields[SlipField.date] as FieldAmbiguous;
      final pending =
          parseSlipDate(dateField.sourceText!) as DateRequiresConfirmation;
      final ready = validateConfirmation(
        corrected,
        ConfirmationChoices(
          direction: CaptureDirection.spending,
          accountId: const AccountId('acc-cash'),
          confirmedDate: pending.candidates.single,
        ),
        CurrencyRegistry.bundled,
      );
      final confirmed = (ready as ConfirmationReady).confirmed;
      expect(confirmed.amount.minorUnits, 125000);
      expect(confirmed.correctedFields, {SlipField.amount});
    });
  });

  test('capture domain is pure Dart and never uses double', () {
    final files = Directory('lib/features/capture/domain')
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
