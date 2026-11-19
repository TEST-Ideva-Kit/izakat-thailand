// Slip-once check (verify-slip-once skill): whatever the user does with
// slip images, the money on one real slip reaches the ledger at most once
// unless the user explicitly marks a duplicate flag as distinct (no action
// here ever does that).
//
// Runs the real CaptureService and LedgerService on SQLite3MultipleCiphers
// files (RecoveryHarness) with FakeOcr. Part 1 tries every sequence of up
// to [_depth] actions; part 2 runs seeded random longer sequences. After
// every action the cash balance drop must be a sum of distinct slips' amounts,
// each counted at most once. Synthetic data only.
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/application/capture_service.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/slip_parsing.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';

import '../fixtures/capture_cases.dart';
import '../fixtures/ledger_cases.dart';
import '../support/fake_capture_ports.dart';
import '../support/recovery_harness.dart';

/// Slip A: 1,250.00 THB, reference REF-A. Slip B: 300.00 THB, REF-B.
OcrText _slip(String amount, String reference) => ocr('''
SYNTHETIC-A TEST SLIP
15 มี.ค. 69 09:10 น.
จำนวนเงิน $amount บาท
เลขที่รายการ: $reference
''');

final OcrText _slipA = _slip('1,250.00', 'SYN-ONCE-REF-A');
final OcrText _slipB = _slip('300.00', 'SYN-ONCE-REF-B');
const int _amountA = 125000;
const int _amountB = 30000;

Uint8List _bytes(int seed) =>
    Uint8List.fromList(List<int>.generate(96, (i) => (i * 13 + seed) & 0xff));

/// The user's actions. Images 1 and 2 are two saved copies of slip A (the
/// bank app saved it twice, or the user screenshotted it); image 3 is B.
enum _Action {
  /// Import image 1 (slip A). Repeating it is an exact reimport.
  importA1,

  /// Import image 2: different bytes, same slip A.
  importA2,

  /// Import image 3 (slip B).
  importB,

  /// Confirm every item not yet posted, oldest first, as cash spending.
  confirmAll,

  /// Confirm the oldest unposted item, crash at ledgerCommitted, relaunch
  /// and run recoverOnLaunch.
  crashConfirm,

  /// Void the oldest active slip operation in the ledger.
  voidOldest,

  /// Delete the newest item that is not posted.
  deleteNewest,
}

const int _depth = 3;

final class _Crash implements Exception {
  const _Crash();
}

void main() {
  DateCandidate reading() =>
      (parseSlipDate('15 มี.ค. 69') as DateRequiresConfirmation).candidates
          .singleWhere((c) => c.date.year == 2026);

  final choices = ConfirmationChoices(
    direction: CaptureDirection.spending,
    accountId: const AccountId('cash'),
    confirmedDate: reading(),
  );

  /// Runs [actions] on a fresh dataset; returns a failure message or null.
  Future<String?> run(List<_Action> actions, {required List<int> postedOut}) async {
    final h = await RecoveryHarness.create();
    try {
      await h.seed(entries: 0);
      final ocrPort = FakeOcr();
      CaptureService capture({Future<void> Function(CaptureStep)? onStep}) =>
          CaptureService(
            store: h.lifecycle,
            ledger: h.service,
            ocr: ocrPort,
            templates: SlipTemplateRegistry([syntheticA]),
            clock: h.clock,
            ids: SecureIdGenerator(),
            onStep: onStep,
          );
      Future<int> cash() async {
        final view = await h.service.readLedgerView(asOf: day(12, 31));
        final balance = view.accounts
            .singleWhere((a) => a.account.id == const AccountId('cash'))
            .balance;
        return (balance as KnownBalance).amount.minorUnits;
      }

      final base = await cash();
      final voided = <OperationId>{};
      var voids = 0;

      Future<void> import(int seed, OcrText text) async {
        ocrPort.script([
          OcrRecognized(text, engineId: 'fake-ocr', engineVersion: '1'),
        ]);
        await capture().pickAndImport(
          FakeImageSource([ImagePicked(_bytes(seed), ImageMediaType.jpeg)]),
        );
      }

      Future<List<CaptureRecord>> unposted() async => [
        for (final r in await capture().inbox())
          if (r.item.state != CaptureState.posted &&
              r.item.state != CaptureState.dismissed)
            r,
      ];

      for (var step = 0; step < actions.length; step++) {
        final action = actions[step];
        switch (action) {
          case _Action.importA1:
            await import(1, _slipA);
          case _Action.importA2:
            await import(2, _slipA);
          case _Action.importB:
            await import(3, _slipB);
          case _Action.confirmAll:
            for (final r in await unposted()) {
              await capture().confirm(r.item.id, choices);
            }
          case _Action.crashConfirm:
            final open = await unposted();
            if (open.isNotEmpty) {
              try {
                await capture(
                  onStep: (s) async {
                    if (s == CaptureStep.ledgerCommitted) throw const _Crash();
                  },
                ).confirm(open.first.item.id, choices);
              } on _Crash {
                // Process death after the ledger commit.
              }
              await h.lifecycle.background();
              h.launch();
              if ((await h.lifecycle.start()).phase != StoragePhase.open) {
                return 'step $step: dataset did not reopen';
              }
              await capture().recoverOnLaunch();
            }
          case _Action.voidOldest:
            final posted = [
              for (final r in await capture().inbox())
                if (r.item.postedOperationId case final id?)
                  if (!voided.contains(id)) id,
            ];
            if (posted.isNotEmpty) {
              voided.add(posted.first);
              await h.ok(
                VoidOperationPayload(
                  operationId: posted.first,
                  baseRevision: 1,
                  reason: 'Synthetic',
                ),
                id: 'void_${voids++}',
              );
            }
          case _Action.deleteNewest:
            final open = await unposted();
            if (open.isNotEmpty) await capture().delete(open.last.item.id);
        }
        final drop = base - await cash();
        // Each slip's amount at most once: the only allowed drops.
        const allowed = {0, _amountA, _amountB, _amountA + _amountB};
        if (!allowed.contains(drop)) {
          return 'cash fell by $drop satang after step $step '
              '(${actions.take(step + 1).map((a) => a.name).join(' → ')}); '
              'slip A is $_amountA, slip B is $_amountB, each at most once';
        }
        if (drop != 0) postedOut[0]++;
      }
      return null;
    } finally {
      await h.dispose();
    }
  }

  test('every sequence of up to $_depth actions posts each slip at most '
      'once', () async {
    final actions = _Action.values;
    final posted = [0];
    var cases = 0;
    final failures = <String>[];
    Future<void> walk(List<_Action> prefix) async {
      if (prefix.isNotEmpty) {
        cases++;
        final failure = await run(prefix, postedOut: posted);
        if (failure != null) failures.add('case $cases: $failure');
      }
      if (prefix.length == _depth) return;
      for (final a in actions) {
        await walk([...prefix, a]);
      }
    }

    await walk([]);
    expect(failures, isEmpty, reason: failures.take(5).join('\n'));
    // Guard against a check that never posts anything.
    expect(posted[0], greaterThan(50), reason: 'too few postings: $posted');
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('seeded random sequences of 4 to 8 actions post each slip at most '
      'once', () async {
    final posted = [0];
    final failures = <String>[];
    for (var seed = 0; seed < 120; seed++) {
      final random = Random(seed);
      final length = 4 + random.nextInt(5);
      final actions = [
        for (var i = 0; i < length; i++)
          _Action.values[random.nextInt(_Action.values.length)],
      ];
      final failure = await run(actions, postedOut: posted);
      if (failure != null) failures.add('seed $seed: $failure');
    }
    expect(failures, isEmpty, reason: failures.take(5).join('\n'));
    expect(posted[0], greaterThan(50), reason: 'too few postings: $posted');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
