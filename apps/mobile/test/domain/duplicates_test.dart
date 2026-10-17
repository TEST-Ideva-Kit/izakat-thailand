// Fingerprint and probable-duplicate rules (005 T007). All values are
// synthetic; nothing here is a real slip, account or person.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/crypto/sha256.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/duplicates.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

final CurrencyRegistry registry = CurrencyRegistry.bundled;
final Currency thb = registry.lookup('THB')!;
final Currency usd = registry.lookup('USD')!;
const AccountId cash = AccountId('acc-cash');

final List<int> slipBytes = utf8.encode('SYNTHETIC-T007-IMAGE-BYTES-0001');

/// A reviewed candidate with settled (or ambiguous) synthetic fields.
CaptureItem item(
  String id, {
  SlipFieldValue amount = const FieldRead('1250.00'),
  SlipFieldValue currency = const FieldRead('THB'),
  SlipFieldValue date = const FieldRead('2026-10-17'),
  SlipFieldValue reference = const FieldNotRead(),
  List<int>? bytes,
}) {
  final fresh = CaptureItem.create(
    id: CaptureItemId(id),
    source: CaptureSource.manual,
    fingerprint: bytes == null ? null : captureFingerprint(bytes),
  );
  final recognized = fresh.applyRecognition(
    ocrStatus: OcrStatus.recognized,
    ocrText: 'SYNTHETIC',
    templateId: 'SYNTHETIC-A',
    templateVersion: 1,
    fields: {
      SlipField.amount: amount,
      SlipField.currency: currency,
      SlipField.date: date,
      SlipField.reference: reference,
    },
  );
  return (recognized as CaptureOk<CaptureItem>).value;
}

PostedOperationFacts operation(
  String id, {
  int minorUnits = 125000,
  Currency? currency,
  CalendarDate? date,
  String? reference,
}) => PostedOperationFacts(
  id: OperationId(id),
  amount: Money(currency ?? thb, minorUnits: minorUnits),
  effectiveDate: date ?? CalendarDate(2026, 10, 17),
  reference: reference,
);

List<DuplicateFlag> flagsFor(
  CaptureItem subject, {
  List<CaptureItem> others = const [],
  List<PostedOperationFacts> operations = const [],
}) => probableDuplicates(
  subject,
  otherItems: others,
  activeOperations: operations,
  registry: registry,
);

CaptureItem ok(CaptureOutcome<CaptureItem> outcome) =>
    (outcome as CaptureOk<CaptureItem>).value;

void main() {
  group('fingerprint and exact duplicates', () {
    test('the fingerprint is SHA-256 hex of the exact bytes', () {
      expect(captureFingerprint(slipBytes), sha256Hex(slipBytes));
      expect(captureFingerprint(slipBytes), matches(RegExp(r'^[0-9a-f]{64}$')));
    });

    test('identical bytes give exactDuplicate of the existing item', () {
      final existing = item('cap-1', bytes: slipBytes);
      final check = checkImport(List.of(slipBytes), [existing]);
      expect(check, isA<ImportExactDuplicate>());
      check as ImportExactDuplicate;
      expect(check.existingId, const CaptureItemId('cap-1'));
      expect(check.fingerprint, captureFingerprint(slipBytes));
    });

    test('a single changed byte is not an exact duplicate', () {
      final existing = item('cap-1', bytes: slipBytes);
      for (final position in [0, slipBytes.length ~/ 2, slipBytes.length - 1]) {
        final changed = List.of(slipBytes);
        changed[position] ^= 0x01;
        final check = checkImport(changed, [existing]);
        expect(check, isA<ImportNew>(), reason: 'byte $position');
        expect(
          (check as ImportNew).fingerprint,
          isNot(captureFingerprint(slipBytes)),
        );
      }
    });

    test('items without a fingerprint never match', () {
      final manual = item('cap-1');
      expect(checkImport(slipBytes, [manual]), isA<ImportNew>());
    });

    test('a dismissed fingerprint still matches; a deleted one does not', () {
      final dismissed = ok(item('cap-1', bytes: slipBytes).dismiss());
      expect(checkImport(slipBytes, [dismissed]), isA<ImportExactDuplicate>());

      // Deletion removes the row and its fingerprint, so the repository no
      // longer returns it among the non-deleted items.
      final deletion = dismissed.delete(postedOperationVoided: false);
      final removed = (deletion as CaptureOk<CaptureDeletion>).value;
      expect(removed.fingerprint, captureFingerprint(slipBytes));
      final remaining = [dismissed].where((i) => i.id != removed.itemId);
      expect(checkImport(slipBytes, remaining), isA<ImportNew>());
    });
  });

  group('probable duplicates: amount, currency and date', () {
    final subject = item('cap-new');

    test('same amount and currency on the same date matches a candidate', () {
      final flags = flagsFor(subject, others: [item('cap-other')]);
      expect(flags, hasLength(1));
      expect(flags.single.kind, DuplicateKind.probableCandidate);
      expect(flags.single.rule, DuplicateRule.amountDate);
      expect(flags.single.otherItemId, const CaptureItemId('cap-other'));
      expect(flags.single.otherOperationId, isNull);
      expect(flags.single.resolution, DuplicateResolution.open);
      expect(flags.single.itemId, subject.id);
    });

    test('date within ±1 day matches, ±2 days does not', () {
      for (final (iso, expected) in [
        ('2026-10-16', 1),
        ('2026-10-18', 1),
        ('2026-10-15', 0),
        ('2026-10-19', 0),
      ]) {
        final other = item('cap-other', date: FieldRead(iso));
        expect(
          flagsFor(subject, others: [other]),
          hasLength(expected),
          reason: iso,
        );
      }
    });

    test('±1 day is a calendar day across month and year ends', () {
      final endOfYear = item('cap-a', date: const FieldRead('2026-12-31'));
      final newYear = item('cap-b', date: const FieldRead('2027-01-01'));
      expect(flagsFor(endOfYear, others: [newYear]), hasLength(1));
      final leap = item('cap-c', date: const FieldRead('2028-02-29'));
      final march = item('cap-d', date: const FieldRead('2028-03-01'));
      final march2 = item('cap-e', date: const FieldRead('2028-03-02'));
      expect(flagsFor(leap, others: [march]), hasLength(1));
      expect(flagsFor(leap, others: [march2]), isEmpty);
    });

    test('a different currency or amount does not match', () {
      expect(
        flagsFor(
          subject,
          others: [item('x', currency: const FieldRead('USD'))],
        ),
        isEmpty,
      );
      expect(
        flagsFor(
          subject,
          others: [item('y', amount: const FieldRead('1250.01'))],
        ),
        isEmpty,
      );
      expect(
        flagsFor(subject, operations: [operation('op-1', currency: usd)]),
        isEmpty,
      );
    });

    test('amounts compare in minor units, not text', () {
      final typed = ok(
        item(
          'cap-typed',
          amount: const FieldNotRead(),
        ).editField(SlipField.amount, '1,250'),
      );
      expect(typed.fields[SlipField.amount], isA<FieldUserEntered>());
      expect(flagsFor(subject, others: [typed]), hasLength(1));
    });

    test('an active confirmed operation is matched as probableOperation', () {
      final flags = flagsFor(
        subject,
        operations: [
          operation('op-1', date: CalendarDate(2026, 10, 18)),
          operation('op-far', date: CalendarDate(2026, 10, 19)),
        ],
      );
      expect(flags, hasLength(1));
      expect(flags.single.kind, DuplicateKind.probableOperation);
      expect(flags.single.otherOperationId, const OperationId('op-1'));
      expect(flags.single.otherItemId, isNull);
    });

    test(
      'unsettled amounts never match; ambiguous dates match any reading',
      () {
        final unread = item('cap-unread', amount: const FieldNotRead());
        expect(flagsFor(unread, others: [item('cap-other')]), isEmpty);
        expect(flagsFor(item('cap-other'), others: [unread]), isEmpty);

        final ambiguousAmount = item(
          'cap-amb',
          amount: const FieldAmbiguous(['1250.00', '1520.00']),
        );
        expect(flagsFor(ambiguousAmount, others: [item('cap-other')]), isEmpty);

        final ambiguousDate = item(
          'cap-date',
          date: const FieldAmbiguous(['2026-10-17', '2069-10-17']),
        );
        expect(
          flagsFor(ambiguousDate, operations: [operation('op-1')]),
          hasLength(1),
        );
        final noDate = item('cap-nodate', date: const FieldNotRead());
        expect(flagsFor(noDate, operations: [operation('op-1')]), isEmpty);
      },
    );

    test('the subject and posted items are not compared as candidates', () {
      final posted = ok(
        ok(
          item('cap-posted').beginConfirming(
            (validateConfirmation(
              item('cap-posted'),
              ConfirmationChoices(
                direction: CaptureDirection.spending,
                accountId: cash,
                confirmedDate: DateCandidate(
                  date: CalendarDate(2026, 10, 17),
                  interpretation: const DateInterpretation(
                    calendar: DateCalendar.gregorian,
                    order: DateFieldOrder.yearMonthDay,
                    originalText: '2026-10-17',
                  ),
                ),
              ),
              registry,
            ) as ConfirmationReady).confirmed,
            commandId: const CommandId('cmd-posted'),
            commandSnapshot: 'synthetic-snapshot',
          ),
        ).settlePosted(const OperationId('op-posted')),
      );
      expect(posted.state, CaptureState.posted);
      // A posted item is represented by its operation, if still active.
      expect(flagsFor(subject, others: [subject, posted]), isEmpty);
    });
  });

  group('probable duplicates: reference', () {
    test('identical non-empty references match regardless of amount', () {
      final subject = item('cap-new', reference: const FieldRead('SYN-REF-77'));
      final other = item(
        'cap-other',
        amount: const FieldRead('9.00'),
        date: const FieldRead('2025-01-01'),
        reference: const FieldRead('SYN-REF-77'),
      );
      final flags = flagsFor(subject, others: [other]);
      expect(flags, hasLength(1));
      expect(flags.single.rule, DuplicateRule.reference);

      final opFlags = flagsFor(
        subject,
        operations: [
          operation(
            'op-1',
            minorUnits: 900,
            date: CalendarDate(2025, 1, 1),
            reference: 'SYN-REF-77',
          ),
        ],
      );
      expect(opFlags.single.rule, DuplicateRule.reference);
      expect(opFlags.single.kind, DuplicateKind.probableOperation);
    });

    test('empty or missing references never match', () {
      final blank = item('cap-a', reference: const FieldRead('   '));
      final blank2 = item(
        'cap-b',
        amount: const FieldRead('9.00'),
        reference: const FieldRead('   '),
      );
      expect(flagsFor(blank, others: [blank2]), isEmpty);
      final none = item('cap-c', amount: const FieldRead('9.00'));
      final none2 = item('cap-d');
      expect(
        flagsFor(
          none,
          others: [none2],
          operations: [operation('op-1', reference: '')],
        ),
        isEmpty,
      );
    });

    test('different references do not match', () {
      final a = item('cap-a', reference: const FieldRead('SYN-REF-1'));
      final b = item(
        'cap-b',
        amount: const FieldRead('9.00'),
        reference: const FieldRead('SYN-REF-2'),
      );
      expect(flagsFor(a, others: [b]), isEmpty);
    });

    test('both rules give one flag each', () {
      final a = item('cap-a', reference: const FieldRead('SYN-REF-1'));
      final b = item('cap-b', reference: const FieldRead('SYN-REF-1'));
      expect(
        flagsFor(a, others: [b]).map((f) => f.rule),
        unorderedEquals([DuplicateRule.amountDate, DuplicateRule.reference]),
      );
    });
  });

  group('flags are evidence only', () {
    test('computing flags changes no item and merges or dismisses nothing', () {
      final subject = item('cap-new');
      final other = item('cap-other');
      final flags = flagsFor(subject, others: [other]);
      expect(flags, isNotEmpty);
      expect(subject.state, CaptureState.awaitingReview);
      expect(other.state, CaptureState.awaitingReview);
      expect(
        flags.every((f) => f.resolution == DuplicateResolution.open),
        isTrue,
      );
    });

    test('resolution is an explicit user decision made once', () {
      final flag = flagsFor(
        item('cap-new'),
        others: [item('cap-other')],
      ).single;
      final distinct = flag.resolve(DuplicateResolution.confirmedDistinct);
      expect(distinct, isA<CaptureOk<DuplicateFlag>>());
      final settled = (distinct as CaptureOk<DuplicateFlag>).value;
      expect(settled.resolution, DuplicateResolution.confirmedDistinct);
      expect(
        settled.resolve(DuplicateResolution.dismissedAsDuplicate),
        isA<CaptureRejected<DuplicateFlag>>(),
      );
      expect(
        flag.resolve(DuplicateResolution.open),
        isA<CaptureRejected<DuplicateFlag>>(),
      );
    });

    test('two intentional identical purchases can both be confirmed after '
        'explicit confirmedDistinct', () {
      final first = item('cap-1');
      final second = item('cap-2');
      final flags = flagsFor(second, others: [first]);
      expect(needsDuplicateDecision(flags), isTrue);

      final resolved = [
        for (final f in flags)
          (f.resolve(
            DuplicateResolution.confirmedDistinct,
          ) as CaptureOk<DuplicateFlag>).value,
      ];
      expect(needsDuplicateDecision(resolved), isFalse);

      final choices = ConfirmationChoices(
        direction: CaptureDirection.spending,
        accountId: cash,
        confirmedDate: DateCandidate(
          date: CalendarDate(2026, 10, 17),
          interpretation: const DateInterpretation(
            calendar: DateCalendar.gregorian,
            order: DateFieldOrder.yearMonthDay,
            originalText: '2026-10-17',
          ),
        ),
      );
      for (final (candidate, command) in [
        (first, 'cmd-1'),
        (second, 'cmd-2'),
      ]) {
        final ready = validateConfirmation(candidate, choices, registry);
        expect(ready, isA<ConfirmationReady>());
        final confirming = candidate.beginConfirming(
          (ready as ConfirmationReady).confirmed,
          commandId: CommandId(command),
          commandSnapshot: 'synthetic-snapshot',
        );
        expect(ok(confirming).state, CaptureState.confirming);
      }
    });

    test('no flags means no decision is needed', () {
      expect(needsDuplicateDecision(const []), isFalse);
    });
  });

  test('duplicates.dart is pure Dart and never uses double', () {
    final source = File('lib/features/capture/domain/duplicates.dart')
        .readAsStringSync();
    final imports = source
        .split('\n')
        .where((l) => l.startsWith('import '))
        .join('\n');
    expect(imports, isNot(contains('package:flutter')));
    expect(imports, isNot(contains('dart:io')));
    expect(imports, isNot(contains('drift')));
    expect(imports, isNot(contains('http')));
    expect(source, isNot(contains('double')));
  });
}
