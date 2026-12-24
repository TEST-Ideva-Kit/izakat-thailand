import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';

import '../../tool/golden/editor.dart';
import '../../tool/golden/evaluation.dart';

Data read(String text) => prediction(
  OcrRecognized(OcrText.fromText(text), engineId: 'test', engineVersion: '1'),
  CalendarDate(2026, 12, 22),
);
void main() {
  test('fresh scans compare against independent labels, including misses', () {
    final truth = {
      'Amount': '125.00',
      'Currency': 'THB',
      'Payment date': '2026-10-17',
    };
    final original = read('Amount (THB)\n125.00\n17 ต.ค. 69');
    final row = {'slip': true, 'truth': truth, 'scan': original};
    expect(passed(row), isTrue);
    final next = {...row, 'scan': read('Amount 125.00')};
    expect(passed(next), isFalse);
    expect(scores([row, next])['Currency'], '1 / 2');
    expect(scores([row, next])['Amount'], '2 / 2');
    expect(truth['Currency'], 'THB');
    expect(passed({'slip': false, 'scan': read('grass')}), isTrue);
    expect(passed({'slip': false, 'scan': original}), isFalse);
    expect(
      passed({
        'slip': false,
        'scan': {'stage': 'OCR unavailable'},
      }),
      isFalse,
    );
    expect(read('Amount 12\n04/05/69')['Payment date'], isNull);
  });
  test('SCB hints remain distinguishable from direct OCR and require layout evidence', () {
    const sample =
        'SCB\nโอนเงินสำเร็จ\nจาก\nไปยัง\nรหัสอ้างอิง ABC12345\nจำนวนเงิน 125.00\n17 ต.ค. 69';
    final scan = read(sample);
    expect(scan['Currency'], 'THB');
    expect(scan['currencySuggested'], isTrue);
    final row = {
      'scan': scan,
      'slip': true,
      'truth': {
        'Amount': '125.00',
        'Payment date': '2026-10-17',
        'Currency': 'THB',
      },
    };
    expect(scores([row])['Currency from OCR alone'], '0 / 1');
    expect(passed(row), isTrue);
    expect(
      read(sample.replaceFirst('125.00', '125.00 บาท'))['currencySuggested'],
      isNull,
    );
    for (final text in [
      sample.replaceFirst('SCB', 'KBank'),
      sample.replaceFirst('SCB', 'XSCBANK'),
      sample.replaceFirst('สำเร็จ', ''),
      sample.replaceFirst('จาก', ''),
      sample.replaceFirst('รหัสอ้างอิง', ''),
      '$sample\nUSD',
      '$sample\nต่างประเทศ',
      '$sample\nจำนวนเงิน 250.00',
    ]) {
      expect(read(text)['Currency'], isNull);
    }
  });
  test('decimal input is exact', () {
    expect(decimal('1,250', 'thb'), '1250.00');
    expect(decimal('1.251', 'THB'), isNull);
    expect(decimal('0', 'THB'), isNull);
    expect(decimal('12', 'XYZ'), isNull);
  });
  for (final group in groups) {
    testWidgets('labeling in $group', (tester) async {
      final bytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
      );
      final row = {
        'scan': read('Amount 125.00 THB\n17 ต.ค. 69'),
        'group': group,
        'queueBank': 'SCB',
        'slip': true,
      };
      Data? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () async {
                saved = await Navigator.push<Data>(
                  c,
                  MaterialPageRoute(
                    builder: (_) => Editor(row, bytes, isNew: true),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Open'));
      expect(find.text('SCB'), findsOneWidget);
      expect(
        find.text('125.00'),
        group == groups.first ? findsWidgets : findsNothing,
      );
      if (group == groups.first) {
        await tap(find.byType(DropdownButtonFormField<String>).first);
        await tap(find.text('KBank').last);
        await tap(find.byType(DropdownButtonFormField<String>).last);
        await tap(find.text('Transfer').last);
      } else {
        await tap(find.text('Other photo'));
      }
      await tap(find.text('Save verified sample'));
      expect(saved, isNull);
      await tap(find.byType(CheckboxListTile));
      await tap(find.text('Save verified sample'));
      expect(saved?['slip'], group == groups.first);
      if (group == groups.first) {
        expect(passed(saved!), isTrue);
        expect(saved!['truth']['Bank'], 'KBank');
      }
    });
  }
}
