// Capture item, field-state and state-machine rules (005 T005). All values are
// synthetic; nothing here is a real slip, account or person.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';

const CaptureItemId itemId = CaptureItemId('cap-1');
const AccountId cash = AccountId('acc-cash');
const AccountId bank = AccountId('acc-bank');
const CommandId commandId = CommandId('cmd-1');
const OperationId operationId = OperationId('op-1');
const String snapshot = 'synthetic-command-snapshot';
final CurrencyRegistry registry = CurrencyRegistry.bundled;

DateCandidate candidate(int y, int m, int d, [String text = '17/10/2569']) =>
    DateCandidate(
      date: CalendarDate(y, m, d),
      interpretation: DateInterpretation(
        calendar: DateCalendar.buddhistEra,
        order: DateFieldOrder.dayMonthYear,
        originalText: text,
      ),
    );

/// A reviewed candidate as a matched synthetic template would leave it.
CaptureItem reviewed({
  SlipFieldValue? amount,
  SlipFieldValue? currency,
  SlipFieldValue? date,
}) {
  final fresh = CaptureItem.create(id: itemId, source: CaptureSource.manual);
  final recognized = fresh.applyRecognition(
    ocrStatus: OcrStatus.recognized,
    engineId: 'fake-ocr',
    engineVersion: '1',
    ocrText: 'SYNTHETIC',
    templateId: 'SYNTHETIC-A',
    templateVersion: 1,
    fields: {
      SlipField.amount:
          amount ?? const FieldRead('1250.00', sourceText: '1,250.00 บาท'),
      SlipField.currency: currency ?? const FieldRead('THB', sourceText: 'บาท'),
      SlipField.date:
          date ??
          const FieldAmbiguous([
            '2026-10-17',
            '2069-10-17',
          ], sourceText: '17 ต.ค. 69'),
    },
  );
  return (recognized as CaptureOk<CaptureItem>).value;
}

ConfirmationChoices spendFromCash({DateCandidate? date}) => ConfirmationChoices(
  direction: CaptureDirection.spending,
  accountId: cash,
  confirmedDate: date ?? candidate(2026, 10, 17),
  categoryId: 'food',
);

ConfirmedCapture ready(CaptureItem item, [ConfirmationChoices? choices]) {
  final result = validateConfirmation(
    item,
    choices ?? spendFromCash(),
    registry,
  );
  return (result as ConfirmationReady).confirmed;
}

CaptureItem okItem(CaptureOutcome<CaptureItem> outcome) =>
    (outcome as CaptureOk<CaptureItem>).value;

CaptureError rejected(CaptureOutcome<Object?> outcome) =>
    (outcome as CaptureRejected<Object?>).error;

List<ConfirmationIssue> issues(ConfirmationValidation result) =>
    (result as ConfirmationRejected).issues;

/// The same item restored in [state] with whatever pending/posted data the
/// state requires.
CaptureItem inState(CaptureItem base, CaptureState state) =>
    CaptureItem.restore(
      id: base.id,
      source: base.source,
      state: state,
      ocrStatus: base.ocrStatus,
      ocrEngineId: base.ocrEngineId,
      ocrEngineVersion: base.ocrEngineVersion,
      ocrText: base.ocrText,
      templateId: base.templateId,
      templateVersion: base.templateVersion,
      fields: base.fields,
      pendingCommandId: state == CaptureState.confirming ? commandId : null,
      pendingCommand: state == CaptureState.confirming ? snapshot : null,
      postedOperationId: state == CaptureState.posted ? operationId : null,
    )!;

void main() {
  group('field states', () {
    test('notRead never holds a value and restore rejects one', () {
      const notRead = FieldNotRead();
      expect(notRead.state, FieldState.notRead);
      expect(notRead.value, isNull);
      expect(
        SlipFieldValue.restore(state: FieldState.notRead, value: '1250.00'),
        isNull,
      );
      expect(
        SlipFieldValue.restore(state: FieldState.notRead),
        const FieldNotRead(),
      );
    });

    test('value-bearing states require a nonempty value', () {
      for (final state in [
        FieldState.read,
        FieldState.userEntered,
        FieldState.userCorrected,
      ]) {
        expect(SlipFieldValue.restore(state: state), isNull, reason: '$state');
        expect(
          SlipFieldValue.restore(state: state, value: ''),
          isNull,
          reason: '$state',
        );
      }
      expect(
        SlipFieldValue.restore(state: FieldState.read, value: '1250.00'),
        const FieldRead('1250.00'),
      );
    });

    test('ambiguous requires candidates and holds no single value', () {
      expect(SlipFieldValue.restore(state: FieldState.ambiguous), isNull);
      expect(
        SlipFieldValue.restore(state: FieldState.ambiguous, candidates: []),
        isNull,
      );
      expect(
        SlipFieldValue.restore(
          state: FieldState.ambiguous,
          value: '2026-10-17',
          candidates: ['2026-10-17'],
        ),
        isNull,
      );
      const ambiguous = FieldAmbiguous(['2026-04-03', '2026-03-04']);
      expect(ambiguous.value, isNull);
      expect(ambiguous.state, FieldState.ambiguous);
    });

    test('userCorrected keeps the original read value', () {
      const read = FieldRead('1520.00', sourceText: '1,520.00 บาท');
      final corrected = read.edit('1250.00');
      expect(corrected, isA<FieldUserCorrected>());
      corrected as FieldUserCorrected;
      expect(corrected.value, '1250.00');
      expect(corrected.originalReadValue, '1520.00');
      expect(corrected.sourceText, '1,520.00 บาท');

      // Editing again keeps the first read value; restoring it reverts to read.
      final again = corrected.edit('1300.00') as FieldUserCorrected;
      expect(again.originalReadValue, '1520.00');
      expect(corrected.edit('1520.00'), read);

      expect(
        SlipFieldValue.restore(state: FieldState.userCorrected, value: '1.00'),
        isNull,
        reason: 'a correction without its original read value',
      );
    });

    test('edits of unread, entered and ambiguous fields are user-entered', () {
      expect(
        const FieldNotRead().edit('1250.00'),
        const FieldUserEntered('1250.00'),
      );
      expect(
        const FieldUserEntered('1.00').edit('2.00'),
        const FieldUserEntered('2.00'),
      );
      expect(const FieldRead('THB').edit('THB'), const FieldRead('THB'));
      final chosen = const FieldAmbiguous([
        '2026-10-17',
        '2069-10-17',
      ], sourceText: '17 ต.ค. 69').edit('2026-10-17');
      expect(chosen.state, FieldState.userEntered);
      expect(chosen.value, '2026-10-17');
    });

    test('balance-like fields cannot be mapped', () {
      final names = SlipField.values.map((f) => f.storageName.toLowerCase());
      for (final name in names) {
        expect(name.contains('balance'), isFalse, reason: name);
        expect(name.contains('available'), isFalse, reason: name);
      }
      for (final name in [
        'balance',
        'available_balance',
        'availableBalance',
        'remaining_balance',
        'ledger_balance',
      ]) {
        expect(SlipField.fromStorageName(name), isNull, reason: name);
      }
      expect(
        SlipField.fromStorageName('counterparty_text'),
        SlipField.counterpartyText,
      );
      expect(SlipField.values.map((f) => f.storageName), [
        'amount',
        'currency',
        'date',
        'time',
        'reference',
        'counterparty_text',
        'fee',
      ]);
    });
  });

  group('creation and recognition', () {
    test('a new item awaits review with every field not read', () {
      final item = CaptureItem.create(id: itemId, source: CaptureSource.manual);
      expect(item.state, CaptureState.awaitingReview);
      expect(item.ocrStatus, OcrStatus.notRun);
      expect(item.fields.keys.toSet(), SlipField.values.toSet());
      expect(item.fields.values, everyElement(const FieldNotRead()));
      expect(item.pendingCommandId, isNull);
      expect(item.postedOperationId, isNull);
    });

    test('an unmatched template yields no extracted values', () {
      final item = CaptureItem.create(id: itemId, source: CaptureSource.share);
      final outcome = item.applyRecognition(
        ocrStatus: OcrStatus.recognized,
        engineId: 'fake-ocr',
        engineVersion: '1',
        ocrText: 'unsupported 1,250.00',
        fields: {SlipField.amount: const FieldRead('1250.00')},
      );
      expect(rejected(outcome), CaptureError.unmatchedTemplateValues);

      final none = okItem(
        item.applyRecognition(
          ocrStatus: OcrStatus.recognized,
          engineId: 'fake-ocr',
          engineVersion: '1',
          ocrText: 'unsupported 1,250.00',
          fields: const {},
        ),
      );
      expect(none.templateId, isNull);
      expect(none.fields.values, everyElement(const FieldNotRead()));
    });

    test('recognition cannot claim user-supplied states', () {
      final item = CaptureItem.create(id: itemId, source: CaptureSource.share);
      final outcome = item.applyRecognition(
        ocrStatus: OcrStatus.recognized,
        engineId: 'fake-ocr',
        engineVersion: '1',
        ocrText: 'SYNTHETIC',
        templateId: 'SYNTHETIC-A',
        templateVersion: 1,
        fields: {SlipField.amount: const FieldUserEntered('1.00')},
      );
      expect(rejected(outcome), CaptureError.extractedUserState);
    });

    test('reading again keeps the fields the user already edited', () {
      final item = okItem(reviewed().editField(SlipField.amount, '1250.50'));
      final reread = okItem(
        item.applyRecognition(
          ocrStatus: OcrStatus.recognized,
          engineId: 'fake-ocr',
          engineVersion: '2',
          ocrText: 'SYNTHETIC',
          templateId: 'SYNTHETIC-A',
          templateVersion: 2,
          fields: {
            SlipField.amount: const FieldRead('9.00'),
            SlipField.reference: const FieldRead('SYN-REF-1'),
          },
        ),
      );
      expect(reread.fields[SlipField.amount]!.value, '1250.50');
      expect(reread.fields[SlipField.amount]!.state, FieldState.userCorrected);
      expect(reread.fields[SlipField.reference], const FieldRead('SYN-REF-1'));
      expect(reread.templateVersion, 2);
    });

    test('the manual adapter leaves every field not read', () {
      final item = okItem(
        CaptureItem.create(
          id: itemId,
          source: CaptureSource.manual,
        ).applyRecognition(ocrStatus: OcrStatus.unavailable, fields: const {}),
      );
      expect(item.ocrStatus, OcrStatus.unavailable);
      expect(item.fields.values, everyElement(const FieldNotRead()));
    });
  });

  group('confirmation choices', () {
    test('a complete choice set is ready and carries the user values', () {
      final item = reviewed();
      final result = validateConfirmation(item, spendFromCash(), registry);
      final confirmed = (result as ConfirmationReady).confirmed;
      expect(confirmed.itemId, itemId);
      expect(confirmed.direction, CaptureDirection.spending);
      expect(confirmed.accountId, cash);
      expect(confirmed.amount.minorUnits, 125000);
      expect(confirmed.amount.currency.code, 'THB');
      expect(confirmed.date.date, CalendarDate(2026, 10, 17));
      expect(confirmed.categoryId, 'food');
      expect(confirmed.correctedFields, isEmpty);
    });

    test('is rejected without an account', () {
      final result = validateConfirmation(
        reviewed(),
        ConfirmationChoices(
          direction: CaptureDirection.income,
          confirmedDate: candidate(2026, 10, 17),
        ),
        registry,
      );
      expect(issues(result), [ConfirmationIssue.accountRequired]);
    });

    test('is rejected without a direction', () {
      final result = validateConfirmation(
        reviewed(),
        ConfirmationChoices(
          accountId: cash,
          confirmedDate: candidate(2026, 10, 17),
        ),
        registry,
      );
      expect(issues(result), [ConfirmationIssue.directionRequired]);
    });

    test('is rejected without a confirmed date, even when one was read', () {
      for (final date in <SlipFieldValue>[
        const FieldRead('2026-10-17', sourceText: '17/10/2026'),
        const FieldAmbiguous(['2026-10-17', '2069-10-17']),
        const FieldNotRead(),
      ]) {
        final result = validateConfirmation(
          reviewed(date: date),
          const ConfirmationChoices(
            direction: CaptureDirection.spending,
            accountId: cash,
          ),
          registry,
        );
        expect(
          issues(result),
          contains(ConfirmationIssue.dateRequired),
          reason: '$date',
        );
      }
    });

    test('the confirmed date must agree with the date field', () {
      // Not one of the offered candidates.
      final foreign = validateConfirmation(
        reviewed(),
        spendFromCash(date: candidate(2026, 10, 18)),
        registry,
      );
      expect(issues(foreign), [ConfirmationIssue.dateMismatch]);
      // The other offered candidate is acceptable: it is the user's choice.
      final other = validateConfirmation(
        reviewed(),
        spendFromCash(date: candidate(2069, 10, 17)),
        registry,
      );
      expect(other, isA<ConfirmationReady>());
      // A date the user typed into an unread field.
      final typed = okItem(
        reviewed(date: const FieldNotRead())
            .editField(SlipField.date, '2026-10-16'),
      );
      expect(
        validateConfirmation(
          typed,
          spendFromCash(date: candidate(2026, 10, 16)),
          registry,
        ),
        isA<ConfirmationReady>(),
      );
    });

    test('a missing, ambiguous or zero amount is never defaulted', () {
      for (final amount in <SlipFieldValue>[
        const FieldNotRead(),
        const FieldAmbiguous(['1250.00', '1520.00']),
        const FieldRead('0.00'),
        const FieldRead('-1250.00'),
        const FieldRead('12.345'),
      ]) {
        final result = validateConfirmation(
          reviewed(amount: amount),
          spendFromCash(),
          registry,
        );
        expect(result, isA<ConfirmationRejected>(), reason: '$amount');
        expect(
          issues(result).any(
            (i) =>
                i == ConfirmationIssue.amountRequired ||
                i == ConfirmationIssue.amountInvalid,
          ),
          isTrue,
          reason: '$amount',
        );
      }
    });

    test('an unread or unsupported currency blocks confirmation', () {
      expect(
        issues(
          validateConfirmation(
            reviewed(currency: const FieldNotRead()),
            spendFromCash(),
            registry,
          ),
        ),
        [ConfirmationIssue.currencyRequired],
      );
      expect(
        issues(
          validateConfirmation(
            reviewed(currency: const FieldRead('XYZ')),
            spendFromCash(),
            registry,
          ),
        ),
        [ConfirmationIssue.currencyUnsupported],
      );
    });

    test('no direction is ever derived from the amount sign or size', () {
      for (final amount in ['0.01', '1250.00', '999999999.99']) {
        final item = reviewed(amount: FieldRead(amount));
        final missing = validateConfirmation(
          item,
          ConfirmationChoices(
            accountId: cash,
            confirmedDate: candidate(2026, 10, 17),
          ),
          registry,
        );
        expect(issues(missing), [ConfirmationIssue.directionRequired]);
        for (final direction in [
          CaptureDirection.income,
          CaptureDirection.spending,
        ]) {
          final confirmed = ready(
            item,
            ConfirmationChoices(
              direction: direction,
              accountId: cash,
              confirmedDate: candidate(2026, 10, 17),
            ),
          );
          expect(confirmed.direction, direction, reason: amount);
          expect(confirmed.amount.isPositive, isTrue);
        }
      }
    });

    test('an own-account transfer needs two different accounts', () {
      final item = reviewed();
      expect(
        issues(
          validateConfirmation(
            item,
            ConfirmationChoices(
              direction: CaptureDirection.ownTransfer,
              fromAccountId: cash,
              confirmedDate: candidate(2026, 10, 17),
            ),
            registry,
          ),
        ),
        [ConfirmationIssue.transferAccountsRequired],
      );
      expect(
        issues(
          validateConfirmation(
            item,
            ConfirmationChoices(
              direction: CaptureDirection.ownTransfer,
              fromAccountId: cash,
              toAccountId: cash,
              confirmedDate: candidate(2026, 10, 17),
            ),
            registry,
          ),
        ),
        [ConfirmationIssue.transferAccountsSame],
      );
      final transfer = ready(
        item,
        ConfirmationChoices(
          direction: CaptureDirection.ownTransfer,
          fromAccountId: bank,
          toAccountId: cash,
          confirmedDate: candidate(2026, 10, 17),
        ),
      );
      expect(transfer.fromAccountId, bank);
      expect(transfer.toAccountId, cash);
    });

    test('a corrected amount is posted and recorded as user-corrected', () {
      final misread = reviewed(
        amount: const FieldRead('1520.00', sourceText: '1,520.00 บาท'),
      );
      final corrected = okItem(misread.editField(SlipField.amount, '1250.00'));
      final confirmed = ready(corrected);
      expect(confirmed.amount.minorUnits, 125000);
      expect(confirmed.correctedFields, {SlipField.amount});
      final field = corrected.fields[SlipField.amount] as FieldUserCorrected;
      expect(field.originalReadValue, '1520.00');
    });

    test('only an item awaiting review can be confirmed', () {
      final base = reviewed();
      for (final state in [
        CaptureState.confirming,
        CaptureState.posted,
        CaptureState.dismissed,
      ]) {
        final result = validateConfirmation(
          inState(base, state),
          spendFromCash(),
          registry,
        );
        expect(issues(result), [ConfirmationIssue.notAwaitingReview]);
      }
    });
  });

  group('state machine', () {
    test('awaitingReview -> confirming -> posted', () {
      final item = reviewed();
      final confirming = okItem(
        item.beginConfirming(
          ready(item),
          commandId: commandId,
          commandSnapshot: snapshot,
        ),
      );
      expect(confirming.state, CaptureState.confirming);
      expect(confirming.pendingCommandId, commandId);
      expect(confirming.pendingCommand, snapshot);

      final posted = okItem(confirming.settlePosted(operationId));
      expect(posted.state, CaptureState.posted);
      expect(posted.postedOperationId, operationId);
      expect(posted.pendingCommandId, isNull);
      expect(posted.pendingCommand, isNull);
    });

    test(
      'a definitive non-commit returns to review and clears the command',
      () {
        final item = reviewed();
        final confirming = okItem(
          item.beginConfirming(
            ready(item),
            commandId: commandId,
            commandSnapshot: snapshot,
          ),
        );
        final back = okItem(confirming.returnToReview());
        expect(back.state, CaptureState.awaitingReview);
        expect(back.pendingCommandId, isNull);
        expect(back.pendingCommand, isNull);
        expect(back.fields, item.fields);
      },
    );

    test('a stale confirmation cannot start confirming', () {
      final item = reviewed();
      final confirmed = ready(item);
      final edited = okItem(item.editField(SlipField.amount, '1300.00'));
      expect(
        rejected(
          edited.beginConfirming(
            confirmed,
            commandId: commandId,
            commandSnapshot: snapshot,
          ),
        ),
        CaptureError.staleConfirmation,
      );
      final other = CaptureItem.create(
        id: const CaptureItemId('cap-2'),
        source: CaptureSource.manual,
      );
      expect(
        rejected(
          other.beginConfirming(
            confirmed,
            commandId: commandId,
            commandSnapshot: snapshot,
          ),
        ),
        CaptureError.staleConfirmation,
      );
    });

    test('confirming needs a command ID and snapshot', () {
      final item = reviewed();
      expect(
        rejected(
          item.beginConfirming(
            ready(item),
            commandId: const CommandId(''),
            commandSnapshot: snapshot,
          ),
        ),
        CaptureError.missingCommand,
      );
      expect(
        rejected(
          item.beginConfirming(
            ready(item),
            commandId: commandId,
            commandSnapshot: '',
          ),
        ),
        CaptureError.missingCommand,
      );
    });

    test('awaitingReview -> dismissed keeps the fingerprint', () {
      final item = CaptureItem.create(
        id: itemId,
        source: CaptureSource.imagePick,
        attachmentId: const AttachmentId('att-1'),
        fingerprint: 'a' * 64,
      );
      final dismissed = okItem(item.dismiss());
      expect(dismissed.state, CaptureState.dismissed);
      expect(dismissed.fingerprint, 'a' * 64);
      expect(dismissed.attachmentId, const AttachmentId('att-1'));
    });

    test('every action is allowed or forbidden per state', () {
      final base = reviewed();
      final confirmed = ready(base);
      // Each action reports whether it succeeded from the given item.
      final actions = <String, bool Function(CaptureItem)>{
        'beginConfirming': (i) => i.beginConfirming(
          confirmed,
          commandId: commandId,
          commandSnapshot: snapshot,
        ) is CaptureOk,
        'settlePosted': (i) => i.settlePosted(operationId) is CaptureOk,
        'returnToReview': (i) => i.returnToReview() is CaptureOk,
        'dismiss': (i) => i.dismiss() is CaptureOk,
        'editField': (i) => i.editField(SlipField.reference, 'x') is CaptureOk,
        'applyRecognition': (i) =>
            i.applyRecognition(ocrStatus: OcrStatus.failed, fields: const {})
                is CaptureOk,
        'delete': (i) => i.delete(postedOperationVoided: false) is CaptureOk,
        'deleteAfterVoid': (i) =>
            i.delete(postedOperationVoided: true) is CaptureOk,
      };
      const allowed = <CaptureState, Set<String>>{
        CaptureState.awaitingReview: {
          'beginConfirming',
          'dismiss',
          'editField',
          'applyRecognition',
          'delete',
          'deleteAfterVoid',
        },
        CaptureState.confirming: {'settlePosted', 'returnToReview'},
        CaptureState.posted: {'deleteAfterVoid'},
        CaptureState.dismissed: {'delete', 'deleteAfterVoid'},
      };
      for (final state in CaptureState.values) {
        final item = inState(base, state);
        for (final MapEntry(key: name, value: run) in actions.entries) {
          expect(
            run(item),
            allowed[state]!.contains(name),
            reason: '$name from ${state.name}',
          );
        }
      }
    });

    test('a posted item cannot be deleted until its operation is voided', () {
      final posted = inState(reviewed(), CaptureState.posted);
      expect(
        rejected(posted.delete(postedOperationVoided: false)),
        CaptureError.postedOperationActive,
      );
      final deletion = (posted.delete(
        postedOperationVoided: true,
      ) as CaptureOk<CaptureDeletion>).value;
      expect(deletion.itemId, itemId);
    });

    test('deletion names the attachment and drops the fingerprint', () {
      final item = CaptureItem.create(
        id: itemId,
        source: CaptureSource.imagePick,
        attachmentId: const AttachmentId('att-1'),
        fingerprint: 'b' * 64,
      );
      final deletion = (item.delete(
        postedOperationVoided: false,
      ) as CaptureOk<CaptureDeletion>).value;
      expect(deletion.attachmentId, const AttachmentId('att-1'));
      expect(deletion.fingerprint, 'b' * 64);
    });

    test('restore enforces the persisted invariants', () {
      final base = reviewed();
      CaptureItem? restore({
        required CaptureState state,
        CommandId? command,
        String? pending,
        OperationId? operation,
        String? fingerprint,
      }) => CaptureItem.restore(
        id: base.id,
        source: base.source,
        state: state,
        ocrStatus: base.ocrStatus,
        fields: base.fields,
        templateId: base.templateId,
        templateVersion: base.templateVersion,
        pendingCommandId: command,
        pendingCommand: pending,
        postedOperationId: operation,
        fingerprint: fingerprint,
      );
      // confirming <=> both pending values.
      expect(restore(state: CaptureState.confirming), isNull);
      expect(
        restore(state: CaptureState.confirming, command: commandId),
        isNull,
      );
      expect(
        restore(
          state: CaptureState.confirming,
          command: commandId,
          pending: snapshot,
        ),
        isNotNull,
      );
      // pending values only while confirming.
      expect(
        restore(
          state: CaptureState.awaitingReview,
          command: commandId,
          pending: snapshot,
        ),
        isNull,
      );
      // posted <=> operation link.
      expect(restore(state: CaptureState.posted), isNull);
      expect(
        restore(state: CaptureState.dismissed, operation: operationId),
        isNull,
      );
      expect(
        restore(state: CaptureState.posted, operation: operationId),
        isNotNull,
      );
      // Fingerprint shape: 64 lowercase hex characters.
      expect(
        restore(state: CaptureState.awaitingReview, fingerprint: 'ABC'),
        isNull,
      );
      // Read values without a matched template cannot be restored.
      expect(
        CaptureItem.restore(
          id: base.id,
          source: base.source,
          state: CaptureState.awaitingReview,
          ocrStatus: base.ocrStatus,
          fields: base.fields,
        ),
        isNull,
      );
    });
  });
}
