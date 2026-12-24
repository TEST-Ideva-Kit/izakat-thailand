// The generic label-based Thai slip template and template precedence (005
// D-02 as changed by the product-owner decision of 2026-10-24). Synthetic
// OCR text only; see test/fixtures/generic_slip_cases.dart.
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
import '../fixtures/generic_slip_cases.dart';

final GenericThaiSlipTemplate generic = GenericThaiSlipTemplate(thb);

Map<SlipField, SlipFieldValue> read(OcrText text) {
  expect(generic.matches(text), isTrue, reason: 'generic template matches');
  return generic.extract(text);
}

void main() {
  group('generic template identity', () {
    test('is versioned, bank-agnostic and reads Thai baht', () {
      expect(generic.id, genericThaiSlipTemplateId);
      expect(generic.id, isNot(startsWith('SYNTHETIC-')));
      expect(generic.version, 2);
      expect(generic.displayName, isNotEmpty);
      expect(generic.currency.code, 'THB');
    });

    test('every extraction has every field', () {
      for (final text in [styleNextLine, amountOnly, unreadableValues]) {
        expect(read(text).keys.toSet(), SlipField.values.toSet());
      }
    });
  });

  group('OCR fragments', () {
    test('currency must belong to a recognized payment amount', () {
      for (final sample in [
        'Amount (THB)\n125.00',
        'จำนวนเงิน (บาท) 125.00',
        'Amount\nTHB\n125.00',
        'Amount: 125.00\nบาท',
        'จำนวนเงิน\n125.00\n฿',
        'Amount: thb 125.00',
        'จำนวนเงิน 125.00 ฿',
        'Amount THB\n125.00',
      ]) {
        final fields = read(OcrText.fromText(sample));
        expect(fields[SlipField.amount]!.value, '125.00', reason: sample);
        expect(fields[SlipField.currency]!.value, 'THB', reason: sample);
      }
    });

    test(
      'no implicit baht from language, fees, unrelated or conflicting lines',
      () {
        for (final sample in [
          'จำนวนเงิน 125.00',
          'Amount 125.00\nFee\n0.00\nTHB',
          'Amount 125.00\nOther\nTHB',
          'Amount 125.00\nUSD',
          'Amount (THB) 125.00\nAmount 130.00',
          'Amount (THB)\nFee 0.00',
        ]) {
          expect(
            read(OcrText.fromText(sample))[SlipField.currency],
            const FieldNotRead(),
            reason: sample,
          );
        }
      },
    );

    test('fragmented payment dates reach review with the correct calendar', () {
      for (final sample in [
        '17 ต ค 69',
        '17 ต.ค 69',
        '๑๗ ตค ๒๕๖๙',
        '17 ต. ค.\n69 14:35',
        '17\nต.ค.\n2569',
        '17 / 10 / 2569',
        '17/10/\n69',
        '17 Oct 2026',
        '17 OCT. 26',
        '17 October 2026',
      ]) {
        final field = read(
          OcrText.fromText('Amount 125.00\n$sample'),
        )[SlipField.date];
        expect(field, isA<FieldAmbiguous>(), reason: sample);
        final parsed = parseSlipDate(
          (field as FieldAmbiguous).sourceText!,
        ) as DateRequiresConfirmation;
        expect(
          paymentDateOptions(
            parsed.candidates,
            CalendarDate(2026, 12, 22),
          ).single.date,
          CalendarDate(2026, 10, 17),
          reason: sample,
        );
      }
    });

    test('reject invalid, reference and inconsistent dates', () {
      for (final sample in [
        '31 ก พ 69',
        'Ref: 17/10/2569',
        '17 ตค 69\n18 ตค 69',
        '17\nFee 0.00\nOct 2026',
        '12.50\n17.00',
        '125.17\nOct 2026',
      ]) {
        expect(
          read(OcrText.fromText('Amount 125.00\n$sample'))[SlipField.date],
          const FieldNotRead(),
          reason: sample,
        );
      }
    });
  });

  group('label layouts', () {
    test('style 1: colon labels with each value on the next line', () {
      final fields = read(styleNextLine);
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
        const FieldRead('SYNREF0000000001', sourceText: 'SYNREF0000000001'),
      );
      expect(
        fields[SlipField.date],
        const FieldAmbiguous([
          '2026-10-17',
          '2069-10-17',
        ], sourceText: '17 ต.ค. 69'),
      );
      expect(fields[SlipField.counterpartyText], const FieldNotRead());
      expect(fields[SlipField.time], const FieldNotRead());
    });

    test('style 2: values on the label line; spaces leave the reference', () {
      final fields = read(styleSameLine);
      expect(
        fields[SlipField.amount],
        const FieldRead('1250.00', sourceText: '1,250.00'),
      );
      expect(fields[SlipField.currency], const FieldNotRead());
      expect(
        fields[SlipField.reference],
        const FieldRead('SYN202610170001', sourceText: 'SYN 2026 1017 0001'),
      );
      expect(
        fields[SlipField.counterpartyText],
        const FieldRead('ผู้รับ สังเคราะห์', sourceText: 'ผู้รับ สังเคราะห์'),
      );
      // A single Buddhist Era reading still needs confirmation.
      expect(
        fields[SlipField.date],
        const FieldAmbiguous(['2026-10-17'], sourceText: '17 ต.ค. 2569'),
      );
      expect(fields[SlipField.fee], const FieldNotRead());
    });

    test('style 3: English labels, a currency label and a payee line', () {
      final fields = read(styleEnglishLabels);
      expect(
        fields[SlipField.amount],
        const FieldRead('1250.00', sourceText: '1,250.00'),
      );
      expect(
        fields[SlipField.fee],
        const FieldRead('0.00', sourceText: '0.00'),
      );
      expect(
        fields[SlipField.reference],
        const FieldRead('SYNK00000001', sourceText: 'SYNK00000001'),
      );
      expect(
        fields[SlipField.counterpartyText],
        const FieldRead('SYNTHETIC PAYEE', sourceText: 'SYNTHETIC PAYEE'),
      );
      expect(
        fields[SlipField.date],
        const FieldAmbiguous(['2026-10-17'], sourceText: '17/10/2569'),
      );
    });

    test('style 4: Thai digits are read; the reference stays verbatim', () {
      final fields = read(styleThaiDigits);
      expect(
        fields[SlipField.amount],
        const FieldRead('1250.00', sourceText: '๑,๒๕๐.๐๐ บาท'),
      );
      expect(
        fields[SlipField.reference],
        const FieldRead('๐๑๒๓๔๕๖๗๘๙', sourceText: '๐๑๒๓๔๕๖๗๘๙'),
      );
      expect(
        fields[SlipField.date],
        const FieldAmbiguous([
          '2026-10-17',
          '2069-10-17',
        ], sourceText: '๑๗ ต.ค. ๖๙'),
      );
    });

    test('style 5: a ฿ prefix names baht; a two-digit year is never '
        'guessed', () {
      final fields = read(styleWallet);
      expect(
        fields[SlipField.amount],
        const FieldRead('1250.00', sourceText: '฿1,250.00'),
      );
      expect(
        fields[SlipField.currency],
        const FieldRead('THB', sourceText: '฿'),
      );
      expect(fields[SlipField.counterpartyText]!.value, 'ร้านค้าสังเคราะห์');
      expect(fields[SlipField.reference]!.value, '26101714350000');
      // BE 2569 and CE 2069; never resolved, and no date is taken from the
      // reference.
      expect(
        fields[SlipField.date],
        const FieldAmbiguous([
          '2026-10-17',
          '2069-10-17',
        ], sourceText: '17/10/69'),
      );
    });

    test('style 6: an English-only slip keeps both day/month orders', () {
      final fields = read(styleEnglishOnly);
      expect(
        fields[SlipField.amount],
        const FieldRead('1250.00', sourceText: 'THB 1,250.00'),
      );
      expect(
        fields[SlipField.currency],
        const FieldRead('THB', sourceText: 'THB'),
      );
      expect(
        fields[SlipField.fee],
        const FieldRead('0.00', sourceText: 'THB 0.00'),
      );
      expect(
        fields[SlipField.counterpartyText],
        const FieldRead('Synthetic Payee', sourceText: 'Synthetic Payee'),
      );
      expect(
        fields[SlipField.reference],
        const FieldRead('SYNE-000001', sourceText: 'SYNE-000001'),
      );
      expect(
        fields[SlipField.date],
        const FieldAmbiguous([
          '2026-04-03',
          '2026-03-04',
        ], sourceText: '03/04/2026'),
      );
    });

    test('OCR variants: decomposed SARA AM and a dropped MAI THO', () {
      final fields = read(styleOcrVariants);
      expect(fields[SlipField.amount]!.value, '1250.00');
      final decomposedOnly = read(OcrText(['จํานวนเงิน 1,250.00 บาท']));
      expect(decomposedOnly[SlipField.amount]!.value, '1250.00');
    });
  });

  group('exclusions and conflicts', () {
    test('a fee line is never the amount, even right after the label', () {
      final fields = read(feeBeforeValue);
      expect(fields[SlipField.amount], const FieldNotRead());
      expect(fields[SlipField.currency], const FieldNotRead());
      expect(
        fields[SlipField.fee],
        const FieldRead('10.00', sourceText: '10.00 บาท'),
      );
    });

    test('conflicting amounts give notRead; agreeing ones are read', () {
      final conflict = read(conflictingAmounts);
      expect(conflict[SlipField.amount], const FieldNotRead());
      expect(conflict[SlipField.currency], const FieldNotRead());
      final agree = read(agreeingAmounts);
      expect(
        agree[SlipField.amount],
        const FieldRead('1250.00', sourceText: '1,250.00 บาท'),
      );
      expect(agree[SlipField.currency]!.value, 'THB');
    });

    test('conflicting references or dates give notRead', () {
      final fields = read(conflictingReferencesAndDates);
      expect(fields[SlipField.reference], const FieldNotRead());
      expect(fields[SlipField.date], const FieldNotRead());
      expect(fields[SlipField.amount]!.value, '1250.00');
    });

    test(
      'reference identifiers require inner, rather than trailing, hyphens',
      () {
        final fields = read(OcrText(['Amount: 1250.00', 'Reference: ABC123-']));

        expect(fields[SlipField.reference], const FieldNotRead());
      },
    );

    test('reference identifiers accept permitted sizes, inner hyphens and Thai digits', () {
      for (final value in ['A12345', 'AB-12-34', 'A${'1' * 59}', 'A๑๒๓๔๕']) {
        final fields = read(OcrText(['Amount: 1250.00', 'Reference: $value']));
        expect(
          fields[SlipField.reference],
          FieldRead(value, sourceText: value),
          reason: value,
        );
      }
    });

    test(
      'reference identifiers reject fewer than six or more than 60 characters',
      () {
        for (final value in ['A1234', 'A${'1' * 60}']) {
          final fields = read(
            OcrText(['Amount: 1250.00', 'Reference: $value']),
          );
          expect(
            fields[SlipField.reference],
            const FieldNotRead(),
            reason: value,
          );
        }
      },
    );

    test('balance lines are dropped before any label is read', () {
      final fields = read(balanceLines);
      expect(
        fields[SlipField.amount],
        const FieldRead('1250.00', sourceText: '1,250.00 บาท'),
      );
      expect(generic.matches(balanceOnly), isFalse);
      expect(
        generic.extract(balanceOnly).values,
        everyElement(const FieldNotRead()),
      );
    });

    test('missing labels give notRead; no label at all does not match', () {
      final fields = read(amountOnly);
      expect(fields[SlipField.amount]!.value, '1250.00');
      for (final field in [
        SlipField.reference,
        SlipField.counterpartyText,
        SlipField.fee,
        SlipField.date,
        SlipField.time,
      ]) {
        expect(fields[field], const FieldNotRead(), reason: field.name);
      }
      expect(generic.matches(noLabels), isFalse);
      expect(
        SlipTemplateRegistry(
          const [],
          fallback: generic,
        ).extract(noLabels).fields.values,
        everyElement(const FieldNotRead()),
      );
    });

    test('labelled values that do not parse are never guessed', () {
      final fields = read(unreadableValues);
      expect(fields.values, everyElement(const FieldNotRead()));
      final count = read(countThenAmount);
      expect(count[SlipField.amount], const FieldNotRead());
    });

    test('the generic template reads no balance field and never a value '
        'without a label', () {
      expect(
        SlipField.values.map((f) => f.storageName),
        isNot(contains(contains('balance'))),
      );
      final fields = read(OcrText(['จำนวนเงิน', 'สำเร็จ', 'ข้อความ']));
      expect(fields.values, everyElement(const FieldNotRead()));
    });
  });

  group('template precedence', () {
    final twin = RuleSlipTemplate(
      id: 'SYNTHETIC-A-TWIN',
      version: 1,
      displayName: 'Synthetic twin',
      currency: thb,
      signature: [RegExp(r'^SYNTHETIC-A TEST SLIP$')],
      rules: const {},
    );

    test('the production registry has no bank-specific template and the '
        'generic template as its fallback', () {
      final production = SlipTemplateRegistry.production;
      expect(production.templates, isEmpty);
      expect(production.fallback, isA<GenericThaiSlipTemplate>());
      expect(production.fallback!.id, genericThaiSlipTemplateId);
      final extraction = production.extract(styleNextLine);
      expect(extraction.templateId, genericThaiSlipTemplateId);
      expect(extraction.templateVersion, 2);
      expect(extraction.fields[SlipField.amount]!.value, '1250.00');
    });

    test('a bank-specific template wins over the generic one', () {
      final registry = SlipTemplateRegistry([syntheticA], fallback: generic);
      expect(generic.matches(slipA), isTrue);
      expect(registry.extract(slipA).templateId, 'SYNTHETIC-A');
    });

    test('the generic template applies only when no specific one matches', () {
      final registry = SlipTemplateRegistry([syntheticA], fallback: generic);
      final extraction = registry.extract(unsupportedSlip);
      expect(extraction.templateId, genericThaiSlipTemplateId);
      expect(extraction.fields[SlipField.amount]!.value, '1250.00');
    });

    test('two matching specific templates stay unmatched; the generic '
        'template does not settle the conflict', () {
      final registry = SlipTemplateRegistry([
        syntheticA,
        twin,
      ], fallback: generic);
      final extraction = registry.extract(slipA);
      expect(extraction.matched, isFalse);
      expect(extraction.fields.values, everyElement(const FieldNotRead()));
    });

    test('text the generic template does not match stays unmatched', () {
      final extraction = SlipTemplateRegistry.production.extract(noLabels);
      expect(extraction.matched, isFalse);
      expect(extraction.fields.values, everyElement(const FieldNotRead()));
    });

    test('a fallback sharing an ID with a template is refused', () {
      final clash = RuleSlipTemplate(
        id: genericThaiSlipTemplateId,
        version: 1,
        displayName: 'Clash',
        currency: thb,
        signature: [RegExp('x')],
        rules: const {},
      );
      expect(
        () => SlipTemplateRegistry([clash], fallback: generic),
        throwsArgumentError,
      );
    });
  });

  test('generic reads still need explicit confirmation of every choice', () {
    final extraction = SlipTemplateRegistry.production.extract(styleWallet);
    final item = CaptureItem.create(
      id: const CaptureItemId('cap-generic'),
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
    // No direction, account or confirmed date: never ready.
    expect(
      validateConfirmation(
        recognized,
        const ConfirmationChoices(),
        CurrencyRegistry.bundled,
      ),
      isNot(isA<ConfirmationReady>()),
    );
    final dateField = recognized.fields[SlipField.date] as FieldAmbiguous;
    final pending =
        parseSlipDate(dateField.sourceText!) as DateRequiresConfirmation;
    final ready = validateConfirmation(
      recognized,
      ConfirmationChoices(
        direction: CaptureDirection.spending,
        accountId: const AccountId('acc-cash'),
        confirmedDate: pending.candidates.first,
      ),
      CurrencyRegistry.bundled,
    );
    expect((ready as ConfirmationReady).confirmed.amount.minorUnits, 125000);
  });
}
