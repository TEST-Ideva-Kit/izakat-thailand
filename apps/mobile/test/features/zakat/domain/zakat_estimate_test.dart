import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';
import 'package:mobile/features/zakat/domain/selected_base.dart';
import 'package:mobile/features/zakat/domain/zakat_estimate.dart';

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;

Money _m(String text) => (Money.parse(text, _thb) as MoneyOk<Money>).value;

KnownBase _known(String text) => KnownBase(
  total: _m(text),
  investmentPart: Money.zero(_thb),
  flaggedPart: Money.zero(_thb),
  contributions: const [],
);

EstimateResult _accepted(EstimateOutcome outcome) =>
    (outcome as EstimateAccepted).result;

EstimateOutcome _build(
  SelectedBase base, {
  EvidenceQuality evidence = EvidenceQuality.supportedByRecords,
  bool confirmed = true,
  List<EstimateAdjustment> adjustments = const [],
}) => buildZakatEstimate(
  base: base,
  policy: provisional2026_1,
  evidence: evidence,
  anniversaryConfirmed: confirmed,
  adjustments: adjustments,
);

void main() {
  test('exact 2.5 percent with formula, policy and rate recorded', () {
    final r = _accepted(_build(_known('120,000.00')));
    expect(r.kind, EstimateKind.provisional);
    expect(r.estimate!.amount.toDecimalString(), '3000.00');
    expect(r.estimate!.wasRounded, isFalse);
    expect(r.formulaId, estimateFormulaId);
    expect(r.policyId, provisionalPolicyId);
    expect(r.rate, Ratio.ints(1, 40));
    expect(r.policyApproved, isFalse);
    expect(r.isDefinitivelyDue, isFalse);
    expect(r.adjustedBase, r.selectedBase);
  });

  test('rounds once half-up at the boundary', () {
    final below = _accepted(_build(_known('0.19')));
    expect(below.estimate!.amount.toDecimalString(), '0.00');
    final at = _accepted(_build(_known('0.20')));
    expect(at.estimate!.amount.toDecimalString(), '0.01');
    expect(at.estimate!.wasRounded, isTrue);
  });

  test('deduction only with an itemised justified adjustment', () {
    final adj = EstimateAdjustment(
      id: 'adj-1',
      amount: _m('20,000.00'),
      policyJustification: 'policy ref 1',
    );
    final r = _accepted(_build(_known('120,000.00'), adjustments: [adj]));
    expect(r.adjustedBase!.toDecimalString(), '100000.00');
    expect(r.estimate!.amount.toDecimalString(), '2500.00');
    expect(r.adjustments, hasLength(1));
  });

  test('duplicate, unjustified and excessive adjustments are rejected', () {
    final adj = EstimateAdjustment(
      id: 'adj-1',
      amount: _m('10.00'),
      policyJustification: 'policy ref 1',
    );
    final dup = _build(_known('100.00'), adjustments: [adj, adj]);
    expect((dup as EstimateRejected).reason, AdjustmentRejection.duplicate);
    final bare = EstimateAdjustment(
      id: 'adj-2',
      amount: _m('10.00'),
      policyJustification: ' ',
    );
    final unj = _build(_known('100.00'), adjustments: [bare]);
    expect((unj as EstimateRejected).reason, AdjustmentRejection.unjustified);
    final big = EstimateAdjustment(
      id: 'adj-3',
      amount: _m('200.00'),
      policyJustification: 'policy ref 3',
    );
    final over = _build(_known('100.00'), adjustments: [big]);
    expect((over as EstimateRejected).reason, AdjustmentRejection.exceedsBase);
  });

  test('incomplete evidence or unconfirmed anniversary needs review', () {
    final inc = _accepted(
      _build(_known('1000.00'), evidence: EvidenceQuality.incomplete),
    );
    expect(inc.kind, EstimateKind.needsReview);
    expect(inc.openItems, contains(EstimateOpenItem.evidenceIncomplete));
    expect(inc.estimate, isNotNull);
    expect(inc.isDefinitivelyDue, isFalse);
    final unc = _accepted(_build(_known('1000.00'), confirmed: false));
    expect(unc.kind, EstimateKind.needsReview);
    expect(unc.openItems, contains(EstimateOpenItem.anniversaryUnconfirmed));
  });

  test('unknown amount gives a labelled subtotal or no estimate', () {
    final contribution = BaseContribution(
      accountId: 'A-1',
      mode: SelectionMode.full,
      original: _m('500.00'),
      converted: _m('500.00'),
      rate: null,
      wasRounded: false,
      isInvestment: false,
      restrictedOrDisputed: false,
    );
    final partial = UnknownBase(
      knownSubtotal: _m('500.00'),
      unconverted: const [],
      reasons: const [ReviewReason.undecidedSelection],
      contributions: [contribution],
    );
    final s = _accepted(_build(partial));
    expect(s.kind, EstimateKind.labelledSubtotal);
    expect(s.estimate, isNull);
    expect(s.knownSubtotal!.toDecimalString(), '500.00');
    expect(s.reasons, [ReviewReason.undecidedSelection]);
    final none = UnknownBase(
      knownSubtotal: Money.zero(_thb),
      unconverted: const [],
      reasons: const [ReviewReason.undecidedSelection],
      contributions: const [],
    );
    final n = _accepted(_build(none));
    expect(n.kind, EstimateKind.noEstimate);
    expect(n.knownSubtotal, isNull);
    expect(n.estimate, isNull);
  });
}
