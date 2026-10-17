// 004 T009: the snapshot builder, the canonical inputs encoding, its
// SHA-256 digest and the revision causes (ACC-07, ACC-08; RES-03, DEB-04).
// Synthetic data; the policy is UNAPPROVED. A snapshot is a provisional
// planning record, never a certified obligation.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/crypto/sha256.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/anniversary_review.dart';
import 'package:mobile/features/zakat/application/planning_models.dart';
import 'package:mobile/features/zakat/application/policy_input_assembler.dart';
import 'package:mobile/features/zakat/application/snapshots.dart';
import 'package:mobile/features/zakat/domain/benchmark.dart';
import 'package:mobile/features/zakat/domain/policy_input.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import 'support/fixture_loader.dart' as fx;
import 'support/planning_ledger.dart';

final CalendarDate a = d('2026-01-21');

AnniversaryReview review(
  fx.Json document,
  LedgerBuilder ledger, {
  String fixture = 'FX-03',
  CalendarDate? on,
  List<BenchmarkPrice> extraPrices = const [],
  StartAssertion? assertion,
  PolicyVersion? policy,
  int? seed,
  String readAt = '2026-01-21',
}) => openAnniversaryReview(
  history: ledger.history(readAt, seed: seed),
  anniversary: on ?? a,
  planning: PlanningInputs(
    benchmarks: [
      ...fixturePrices(document, fx.fixtureById(document, fixture)),
      ...extraPrices,
    ],
    assertion: assertion,
  ),
  policy: policy,
  planningRevision: 3,
);

LedgerBuilder fx03(fx.Json document) =>
    fixtureLedger(fx.fixtureById(document, 'FX-03'));

/// An unapproved synthetic version with the same parameters and another ID.
final PolicyVersion otherPolicy = PolicyVersion.unapproved(
  id: 'synthetic-2099.1',
  parameters: provisional2026_1.parameters,
  calendarConvention: provisional2026_1.calendarConvention,
);

void main() {
  final document = fx.loadFixtureDocument();

  group('fields', () {
    test('the snapshot carries every data-model field', () {
      final s = buildSnapshot(review(document, fx03(document)), id: 'snap1');
      expect(s.id, 'snap1');
      expect(s.supersedesId, isNull);
      expect(s.asOfDate, a);
      expect(s.anniversary.gregorian, a);
      expect(s.anniversary.hijri.toIso(), '1447-08-02');
      expect(s.hawlStart!.gregorian, d('2025-02-01'));
      expect(s.hawlStart!.hijri.toIso(), '1446-08-02');
      expect(s.hawlStartEvidence, EvidenceQuality.supportedByRecords);
      expect(s.conventionId, 'tabular-civil-2026.1');
      expect(s.policyId, 'provisional-2026.1');
      expect(s.policyStatus, PolicyStatus.unapproved);
      expect(s.isCertified, isFalse);
      expect(s.policyStatusCode, ZakatStatus.dueProvisional);
      expect(s.displayStatus, ZakatStatus.dueProvisional);
      expect(s.evidence, EvidenceQuality.supportedByRecords);
      expect(s.reasons, isEmpty);
      expect(s.inputIssues, isEmpty);
      expect(s.baseKind, SnapshotBaseKind.complete);
      expect(s.baseMinor, 40000000);
      expect(s.knownSubtotalMinor, isNull);
      expect(s.thresholdMinor, 34000000);
      expect(s.thresholdExact, Ratio.ints(34000000, 1));
      expect(s.amountKind, AmountKind.provisional);
      expect(s.zakatMinor, 1000000);
      expect(s.zakatExact, Ratio.ints(1000000, 1));
      expect(s.wasRounded, isFalse);
      expect(s.formulaKey, 'zakatPlanningFormulaBaseTimesRate');
      expect(s.currency.code, 'THB');
      expect(s.ledgerRevision, LedgerRevision(1));
      expect(s.planningRevision, 3);
      expect(s.inputsEncoding, isNotEmpty);
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(s.inputsDigest), isTrue);
      expect(s.explanation, isNotEmpty);
      expect(s.labelKeys, planningLabelKeys);

      final bank = s.contributions.single;
      expect(bank.accountId, const AccountId('bank'));
      expect(bank.position, 0);
      expect(bank.accountNameAtSave, 'Synthetic bank');
      expect(bank.accountType, AccountType.bank);
      expect(bank.currency.code, 'THB');
      expect(bank.ownedMinor, 40000000);
      expect(bank.ownedKnown, isTrue);
      expect(bank.selectionMode, SelectionMode.full);
      expect(bank.specifiedMinor, isNull);
      expect(bank.selectionFreshness, SelectionFreshness.none);
      expect(bank.contributionMinor, 40000000);
      expect(bank.contributionStatus, ContributionStatus.included);
      expect(bank.fxEvidenceId, isNull);
      expect(bank.fxRate, isNull);
      expect(bank.wasRounded, isFalse);
      expect(bank.lastValuationDate, isNull);
      expect(bank.anniversaryConfirmation, AnniversaryConfirmation.notRequired);

      final used = s.benchmarksUsed.last;
      expect(used.pointDate, a);
      expect(used.priceDate, a);
      expect(used.price, satang(400000));
      expect(used.unitMassMg, 1000);
      expect(used.purity, Ratio.ints(1, 1));
      expect(used.source, isNotEmpty);
      expect(used.userSupplied, isTrue);

      expect(
        [
          for (final r in s.receipts)
            '${r.operationId.value} ${r.effectiveDate} ${r.amount.minorUnits}',
        ],
        isEmpty,
        reason: 'FX-03 has no receipt after the hawl start',
      );
    });

    test('RCP-01 receipts are itemised with their operations', () {
      final s = buildSnapshot(
        review(
          document,
          fixtureLedger(fx.fixtureById(document, 'FX-08')),
          fixture: 'FX-08',
        ),
        id: 'snap8',
      );
      expect(
        [
          for (final r in s.receipts)
            '${r.operationId.value} ${r.effectiveDate} ${r.amount.minorUnits}',
        ],
        [
          'FX-08-e2 2025-05-25 3000000',
          'FX-08-e3 2025-09-25 3000000',
          'FX-08-e4 2025-12-25 3000000',
        ],
      );
    });
  });

  group('inputs encoding and digest', () {
    test('the encoding is the 002 canonicalEncode of the exact 003 input '
        'plus the planning issues, and the digest is its SHA-256', () {
      final r = review(document, fx03(document));
      final s = buildSnapshot(r, id: 'snap1');
      final input = (r.assembled as AssembledPolicyInput).input;
      expect(
        s.inputsEncoding,
        canonicalEncode(canonicalInputs(input, r.assembled.issues, const {})),
      );
      expect(s.inputsDigest, sha256Hex(utf8.encode(s.inputsEncoding)));
      final decoded = decodeInputs(s.inputsEncoding);
      expect(
        canonicalEncode(
          canonicalInputs(
            decoded.input!,
            decoded.issues,
            decoded.unknownBalanceAccounts,
          ),
        ),
        s.inputsEncoding,
        reason: 'decoding and re-encoding is lossless',
      );
    });

    test('the digest is stable across runs and input order', () {
      final reference = buildSnapshot(
        review(document, fx03(document)),
        id: 'x',
      ).inputsDigest;
      expect(
        buildSnapshot(review(document, fx03(document)), id: 'y').inputsDigest,
        reference,
      );
      for (final seed in [1, 2, 3]) {
        expect(
          buildSnapshot(
            review(document, fx03(document), seed: seed),
            id: 'x',
          ).inputsDigest,
          reference,
        );
      }
    });

    test('instants, pasted-date evidence, FX and assertions round-trip', () {
      final ledger = fx03(document)
        ..account('usd', currency: 'USD')
        ..opening('ou', 'usd', 10000, dateOnlyOn('2025-01-05'))
        ..income('late', 'bank', 1, instantOn('2025-03-01', 23, 30))
        ..select('su', 'usd', '2025-01-05', SelectionMode.full)
        ..rate('fx1', '2026-01-21', 'USD', 'THB', Ratio.ints(355, 10));
      final r = review(
        document,
        ledger,
        assertion: StartAssertion(
          id: 'assert:a1',
          date: d('2025-02-01'),
          source: 'recordedEvidence',
          reason: 'Synthetic: bank letter',
        ),
      );
      final s = buildSnapshot(r, id: 'snap');
      final decoded = decodeInputs(s.inputsEncoding);
      final original = (r.assembled as AssembledPolicyInput).input;
      expect(decoded.input!.movements.length, original.movements.length);
      final late = decoded.input!.movements.singleWhere(
        (m) => m.id == 'op:late',
      );
      expect(late.effective.instantUtc, DateTime.utc(2025, 3, 1, 16, 30));
      expect(
        decoded.input!.fxRates.single.rate.quotePerBase,
        Ratio.ints(355, 10),
      );
      expect(decoded.input!.assertions.single.reason, 'Synthetic: bank letter');
      expect(reevaluateSnapshot(s), isA<Reproduced>());
    });
  });

  group('reproducibility', () {
    test('re-running the evaluator on the stored encoding gives the stored '
        'result, for every fixture', () {
      for (final f in fx.fixturesOf(document)) {
        final id = f['id']! as String;
        final asOf = (f['asOf']! as fx.Json)['gregorian']! as String;
        final s = buildSnapshot(
          review(
            document,
            fixtureLedger(f),
            fixture: id,
            on: d(asOf),
            readAt: asOf,
          ),
          id: 'snap-$id',
        );
        final again = reevaluateSnapshot(s);
        expect(again, isA<Reproduced>(), reason: '$id: $again');
      }
    });

    test('a tampered encoding or result is detected', () {
      final s = buildSnapshot(review(document, fx03(document)), id: 's');
      expect(s.inputsEncoding, contains('mTHB:2:20000000;'));
      final tampered = s.inputsEncoding.replaceFirst(
        'mTHB:2:20000000;',
        'mTHB:2:20000001;',
      );
      expect(
        reevaluateEncoding(
          policyId: s.policyId,
          encoding: tampered,
          digest: s.inputsDigest,
          anniversary: s.asOfDate,
          expected: s.result,
        ),
        isA<DigestMismatch>(),
      );
      expect(
        reevaluateEncoding(
          policyId: s.policyId,
          encoding: tampered,
          digest: sha256Hex(utf8.encode(tampered)),
          anniversary: s.asOfDate,
          expected: s.result,
        ),
        isA<Diverged>(),
      );
    });
  });

  group('amount kinds', () {
    test('provisional only for dueProvisional with no input issue', () {
      final s = buildSnapshot(review(document, fx03(document)), id: 's');
      expect(s.amountKind, AmountKind.provisional);
    });

    test('illustrative for needs review with an amount', () {
      final ledger = fx03(document)
        ..reversal('rev', 'bank', -100, dateOnlyOn('2025-03-01'));
      final s = buildSnapshot(review(document, ledger), id: 's');
      expect(s.policyStatusCode, ZakatStatus.dueProvisional);
      expect(s.displayStatus, ZakatStatus.needsReview);
      expect(s.amountKind, AmountKind.illustrative);
      expect(s.zakatMinor, 1000000);
    });

    test('none otherwise, with no amount fields', () {
      final f = fx.fixtureById(document, 'FX-01');
      final s = buildSnapshot(
        review(
          document,
          fixtureLedger(f),
          fixture: 'FX-01',
          on: d('2026-03-01'),
          readAt: '2026-03-01',
        ),
        id: 's',
      );
      expect(s.policyStatusCode, ZakatStatus.belowNisab);
      expect(s.amountKind, AmountKind.none);
      expect(s.zakatMinor, isNull);
      expect(s.zakatExact, isNull);
      expect(s.wasRounded, isFalse);
    });
  });

  group('revision notices', () {
    late final saved = buildSnapshot(
      review(document, fx03(document)),
      id: 'orig',
    );

    RevisionNotice notice(AnniversaryReview fresh) =>
        readRevisionNotice(saved, fresh, previewId: 'rev1');

    List<RevisionCause> causes(RevisionNotice n) => switch (n) {
      RevisedEstimate(:final causes) => causes,
      final other => fail('expected a revision, got $other'),
    };

    test('identical inputs give no notice', () {
      expect(notice(review(document, fx03(document))), isA<NoRevision>());
      expect(
        notice(review(document, fx03(document), readAt: '2026-03-01')),
        isA<NoRevision>(),
        reason: 'later-dated history never revises a saved anniversary',
      );
    });

    test('a backdated correction gives ledgerCorrection and a linked '
        'preview', () {
      final ledger = fx03(document);
      ledger.revise(
        'FX-03-e1',
        (prior) => ledger.successorOf(
          prior,
          movements: [ledger.move('bank', 21000000, MovementRole.income)],
        ),
      );
      final n = notice(review(document, ledger));
      expect(causes(n), [RevisionCause.ledgerCorrection]);
      final preview = (n as RevisedEstimate).preview;
      expect(preview.id, 'rev1');
      expect(preview.supersedesId, 'orig');
      expect(preview.zakatMinor, 1025000);
      expect(saved.zakatMinor, 1000000, reason: 'the original is unchanged');
    });

    test('a new price gives benchmarkChange', () {
      final n = notice(
        review(
          document,
          fx03(document),
          extraPrices: [
            BenchmarkPrice.tryCreate(
              date: d('2025-06-01'),
              price: satang(410000),
              unit: BenchmarkUnit.fineGram,
              source: 'Synthetic board',
              userSupplied: true,
            )!,
          ],
        ),
      );
      expect(causes(n), [RevisionCause.benchmarkChange]);
    });

    test('a selection change gives selectionChange', () {
      final ledger = fx03(document)
        ..select(
          's2',
          'bank',
          '2025-12-01',
          SelectionMode.specified,
          specified: 39000000,
        );
      expect(causes(notice(review(document, ledger))), [
        RevisionCause.selectionChange,
      ]);
    });

    test('an FX change gives fxChange', () {
      final ledger = fx03(document)
        ..rate('fx1', '2025-06-01', 'USD', 'THB', Ratio.ints(35, 1));
      expect(causes(notice(review(document, ledger))), [
        RevisionCause.fxChange,
      ]);
    });

    test('an assertion change gives assertionChange', () {
      final n = notice(
        review(
          document,
          fx03(document),
          assertion: StartAssertion(
            id: 'assert:a1',
            date: d('2025-01-01'),
            source: 'recollection',
            reason: 'Synthetic recollection',
          ),
        ),
      );
      expect(causes(n), [RevisionCause.assertionChange]);
    });

    test('a different policy ID gives policyVersion', () {
      final n = notice(review(document, fx03(document), policy: otherPolicy));
      expect(causes(n), [RevisionCause.policyVersion]);
      expect((n as RevisedEstimate).preview.policyId, 'synthetic-2099.1');
    });

    test('an unknown policy ID gives notReevaluable(policyUnknownToBuild)', () {
      final foreign = buildSnapshot(
        review(document, fx03(document), policy: otherPolicy),
        id: 'foreign',
      );
      final n = readRevisionNotice(
        foreign,
        review(document, fx03(document)),
        previewId: 'p',
      );
      expect(n, isA<NotReevaluable>());
      expect(
        (n as NotReevaluable).issue,
        PlanningInputIssueCode.policyUnknownToBuild,
      );
      expect(reevaluateSnapshot(foreign), isA<NotReevaluableSnapshot>());
    });
  });
}
