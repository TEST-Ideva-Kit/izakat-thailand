/// The deterministic evaluation procedure (EVAL steps 1–7) of the UNAPPROVED
/// policy `provisional-2026.1`.
///
/// Points, closing bases, the worst-case same-day minimum (CHR-01), the
/// cause test, the start/interruption/review state machine with sticky
/// review, anniversaries feeding the next hawl, and assessments that later
/// events never remove. The same input always yields the same result,
/// whatever the order of its lists. Results are provisional planning
/// output, never certified obligations.
library;

import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/selections.dart';
import 'benchmark.dart';
import 'hijri_calendar.dart';
import 'policy_input.dart';
import 'policy_result.dart';
import 'policy_version.dart';
import 'selected_base.dart';
import 'zakat_estimate.dart';

enum PolicyEvaluationError { overflow, dateOutOfRange }

sealed class PolicyEvaluation {
  const PolicyEvaluation();
}

final class PolicyEvaluated extends PolicyEvaluation {
  const PolicyEvaluated(this.result);

  final PolicyResult result;
}

final class PolicyEvaluationFailed extends PolicyEvaluation {
  const PolicyEvaluationFailed(this.error);

  final PolicyEvaluationError error;
}

/// Evaluates [input] under [policy] (default `provisional-2026.1`).
PolicyEvaluation evaluatePolicy(PolicyInput input, {PolicyVersion? policy}) {
  try {
    return PolicyEvaluated(
      _Evaluator(input, policy ?? provisional2026_1).run(),
    );
  } on _Abort catch (abort) {
    return PolicyEvaluationFailed(abort.error);
  }
}

final class _Abort implements Exception {
  const _Abort(this.error);

  final PolicyEvaluationError error;
}

enum _Mode { unknownPrior, below, running, review }

/// What the cause test needs from the previous point.
final class _Previous {
  const _Previous({
    required this.date,
    required this.balances,
    required this.selections,
    required this.threshold,
  });

  final CalendarDate date;
  final Map<String, BigInt> balances;
  final Map<String, PolicySelection?> selections;
  final NisabThreshold threshold;
}

final class _Evaluator {
  _Evaluator(this.input, this.policy)
    : params = policy.parameters,
      rates = RateTable(input.fxRates),
      accounts = {for (final a in input.accounts) a.id: a} {
    for (final m in input.movements) {
      movementsByDate.putIfAbsent(m.date, () => []).add(m);
    }
    for (final list in movementsByDate.values) {
      list.sort(compareWithinDay);
    }
    for (final s in input.selections) {
      selectionsByAccount.putIfAbsent(s.accountId, () => []).add(s);
    }
    for (final list in selectionsByAccount.values) {
      list.sort((a, b) => a.effective.compareTo(b.effective));
    }
  }

  final PolicyInput input;
  final PolicyVersion policy;
  final PolicyParameters params;
  final RateTable rates;
  final Map<String, PolicyAccount> accounts;
  final Map<CalendarDate, List<MovementFact>> movementsByDate = {};
  final Map<String, List<PolicySelection>> selectionsByAccount = {};

  /// Closing owned balances of tracked accounts after the last point.
  final Map<String, BigInt> balances = {};

  _Mode mode = _Mode.unknownPrior;
  DualDate? start;
  bool attested = false;

  /// HWL-09: the first point was below nisab and before the asserted date,
  /// so the assertion is checked against later points until records start
  /// a hawl.
  bool assertionPending = false;
  DualDate? carriedStart;
  final Set<ReviewReason> reviewReasons = {};
  DualDate? interruptedOn;
  DualDate? interruptedHawlStart;
  DualDate? abandonedAnniversary;
  final List<Assessment> assessments = [];
  Assessment? assessmentAtAsOf;
  final List<TimelinePoint> timeline = [];
  _Previous? previous;

  T _money<T>(MoneyResult<T> result) => switch (result) {
    MoneyOk(:final value) => value,
    MoneyFailure() => throw const _Abort(PolicyEvaluationError.overflow),
  };

  DualDate _dual(CalendarDate date) => switch (dualDateOf(date)) {
    CalendarOk(:final value) => value,
    CalendarOutOfRange() => throw const _Abort(
      PolicyEvaluationError.dateOutOfRange,
    ),
  };

  /// Gregorian date of the anniversary of [hawlStart], or null beyond the
  /// supported calendar range.
  DualDate? _anniversary(DualDate hawlStart) =>
      switch (dualDateOfHijri(anniversaryOf(hawlStart.hijri))) {
        CalendarOk(:final value) => value,
        CalendarOutOfRange() => null,
      };

  PolicySelection? _selectionOn(String account, CalendarDate date) {
    PolicySelection? current;
    for (final s in selectionsByAccount[account] ?? const <PolicySelection>[]) {
      if (s.effective.isAfter(date)) break;
      current = s;
    }
    return current;
  }

  /// A specified amount is bound to the balance it was confirmed against:
  /// any movement of the account dated after the selection makes it stale,
  /// even if the balance later returns to the same number.
  bool _isStale(PolicySelection selection, CalendarDate date) =>
      input.movements.any(
        (m) =>
            m.accounts.contains(selection.accountId) &&
            m.date.isAfter(selection.effective) &&
            !m.date.isAfter(date),
      );

  List<AccountPosition> _positions(
    Map<String, BigInt> owned,
    Map<String, PolicySelection?> selections,
    CalendarDate? staleOn, {
    bool allFull = false,
  }) {
    final positions = <AccountPosition>[];
    for (final id in owned.keys) {
      final account = accounts[id]!;
      final selection = selections[id];
      final stale =
          staleOn != null &&
          selection != null &&
          selection.mode == SelectionMode.specified &&
          _isStale(selection, staleOn);
      positions.add(
        AccountPosition(
          accountId: id,
          currency: account.currency,
          owned: _money(Money.fromMinor(account.currency, owned[id]!)),
          mode: allFull ? SelectionMode.full : selection?.mode,
          specified: selection?.specifiedAmount,
          specifiedStale: stale,
          isInvestment: account.isInvestment,
          restrictedOrDisputed: account.restrictedOrDisputed,
        ),
      );
    }
    return positions;
  }

  SelectedBase _assemble(
    Map<String, BigInt> owned,
    Map<String, PolicySelection?> selections,
    CalendarDate? staleOn,
    List<CalendarDate> rateDates, {
    bool allFull = false,
  }) => _money(
    assembleSelectedBase(
      positions: _positions(owned, selections, staleOn, allFull: allFull),
      reporting: input.reportingCurrency,
      rates: rates,
      rateDates: rateDates,
    ),
  );

  Money? _knownTotal(SelectedBase base) => switch (base) {
    KnownBase(:final total) => total,
    UnknownBase() => null,
  };

  bool _included(PolicySelection? selection) =>
      selection != null && selection.mode != SelectionMode.excluded;

  PolicyResult run() {
    final firstMovement = input.movements
        .map((m) => m.date)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final dates =
        {
              ...input.movements.map((m) => m.date),
              ...input.selections.map((s) => s.effective),
              ...input.benchmarks.map((b) => b.date),
              input.asOf,
            }
            .where((d) => !d.isBefore(firstMovement) && !d.isAfter(input.asOf))
            .toList()
          ..sort();

    var index = 0;
    CalendarDate? last;
    while (true) {
      final next = index < dates.length ? dates[index] : null;
      CalendarDate? anniversary;
      if (mode == _Mode.running) {
        final due = _anniversary(start!)?.gregorian;
        if (due != null && !due.isAfter(input.asOf)) anniversary = due;
      }
      if (next == null && anniversary == null) break;
      final CalendarDate point;
      if (anniversary != null &&
          (next == null || !next.isBefore(anniversary))) {
        point = anniversary;
        if (next == anniversary) index++;
      } else {
        point = next!;
        index++;
      }
      // Each date is evaluated once, in order: replaying a date again would
      // apply its movements twice.
      if (last != null && !point.isAfter(last)) {
        throw StateError('evaluation point $point is not after $last');
      }
      last = point;
      _process(point);
    }
    return _result();
  }

  void _enterReview(Iterable<ReviewReason> reasons, DualDate? carried) {
    mode = _Mode.review;
    carriedStart = carried;
    reviewReasons.addAll(reasons);
    start = null;
  }

  List<ReviewReason> _ordered(Iterable<ReviewReason> reasons) {
    final set = reasons.toSet();
    return ReviewReason.values.where(set.contains).toList();
  }

  void _process(CalendarDate p) {
    final pDual = _dual(p);
    final day = movementsByDate[p] ?? const <MovementFact>[];
    final startOfDay = Map<String, BigInt>.of(balances);

    final selections = <String, PolicySelection?>{};
    for (final id in {...balances.keys, for (final m in day) ...m.accounts}) {
      selections[id] = _selectionOn(id, p);
    }

    // Replay the day; keep every intraday base when the order is known.
    final allInstants =
        day.isNotEmpty && day.every((m) => m.effective.instantUtc != null);
    final steps = <SelectedBase>[
      if (allInstants) _assemble(balances, selections, p, [p]),
    ];
    for (final m in day) {
      applyMovement(balances, m);
      if (allInstants) steps.add(_assemble(balances, selections, p, [p]));
    }
    final intraday = allInstants && steps.every((b) => b is KnownBase)
        ? List<Money>.unmodifiable([for (final b in steps) _knownTotal(b)!])
        : null;

    final base = _assemble(balances, selections, p, [p]);
    final lookup = thresholdOn(p, input.benchmarks, params);
    final threshold = switch (lookup) {
      ThresholdFound(:final threshold) => threshold,
      ThresholdMissing() => null,
      ThresholdOverflow() => throw const _Abort(PolicyEvaluationError.overflow),
    };
    final owned = _knownTotal(
      _assemble(balances, selections, null, [p], allFull: true),
    );

    final pointReasons = <ReviewReason>{
      if (base is UnknownBase) ...base.reasons,
      if (threshold == null) ReviewReason.missingBenchmark,
    };

    // Classification (EVAL step 4). B_min matters only for continuity.
    Classification classification;
    Money? baseMin;
    var minReasons = const <ReviewReason>[];
    if (base is! KnownBase || threshold == null) {
      classification = Classification.unknown;
    } else {
      final meets = meetsNisab(base.total, threshold);
      if (mode == _Mode.running &&
          day.length >= 2 &&
          day.any((m) => m.effective.instantUtc == null)) {
        (baseMin, minReasons) = _worstCase(
          startOfDay,
          day,
          selections,
          p,
          base.total,
        );
      }
      classification = !meets
          ? Classification.below
          : minReasons.isNotEmpty ||
                (baseMin != null && !meetsNisab(baseMin, threshold))
          ? Classification.ambiguous
          : Classification.meets;
    }

    PointTransition? transition;
    CauseTest? causeTest;
    final assertion = input.assertions.isEmpty ? null : input.assertions.first;

    switch (mode) {
      case _Mode.unknownPrior:
        if (classification == Classification.unknown) {
          _enterReview(pointReasons, null);
          transition = PointTransition.review;
        } else if (classification == Classification.below) {
          if (assertion != null && !assertion.date.isAfter(p)) {
            // HWL-09: a known below-nisab point on or after the assertion.
            pointReasons.add(ReviewReason.assertionConflict);
            _enterReview(pointReasons, null);
            transition = PointTransition.review;
          } else {
            mode = _Mode.below;
            assertionPending = assertion != null;
          }
        } else {
          final sensitive = (base as KnownBase).sensitivityReasons(
            threshold!.ceiling,
          );
          final asserted = assertion != null && !assertion.date.isAfter(p)
              ? _dual(assertion.date)
              : null;
          final assertedAnniversary = asserted == null
              ? null
              : _anniversary(asserted)?.gregorian;
          if (asserted != null &&
              assertedAnniversary != null &&
              !assertedAnniversary.isAfter(p)) {
            // HWL-09: the attested hawl would complete on or before the
            // first record; it is never evaluated back in time.
            pointReasons
              ..add(ReviewReason.anniversaryBeforeRecords)
              ..addAll(sensitive);
            _enterReview(pointReasons, asserted);
            transition = PointTransition.review;
          } else if (asserted != null) {
            start = asserted;
            attested = true;
            mode = _Mode.running;
            if (sensitive.isNotEmpty) {
              pointReasons.addAll(sensitive);
              _enterReview(pointReasons, start);
              transition = PointTransition.review;
            }
          } else {
            pointReasons
              ..add(ReviewReason.startUnknown)
              ..addAll(sensitive);
            if (assertion != null) {
              pointReasons.add(ReviewReason.assertionConflict);
            }
            _enterReview(pointReasons, null);
            transition = PointTransition.review;
          }
        }
      case _Mode.below:
        if (classification == Classification.unknown) {
          _enterReview(pointReasons, null);
          transition = PointTransition.review;
        } else if (classification == Classification.below) {
          if (assertionPending && !assertion!.date.isAfter(p)) {
            pointReasons.add(ReviewReason.assertionConflict);
            _enterReview(pointReasons, _dual(assertion.date));
            transition = PointTransition.review;
          }
        } else {
          causeTest = _causeTest(
            p,
            day,
            startOfDay,
            selections,
            threshold!,
            classification,
          );
          final sensitive = (base as KnownBase).sensitivityReasons(
            threshold.ceiling,
          );
          if (!causeTest.supported || sensitive.isNotEmpty) {
            pointReasons
              ..addAll(causeTest.causes)
              ..addAll(sensitive);
            _enterReview(pointReasons, null);
            transition = PointTransition.review;
          } else if (assertionPending && assertion!.date != p) {
            // HWL-09: records start the hawl on another date.
            pointReasons.add(ReviewReason.assertionConflict);
            _enterReview(pointReasons, _dual(assertion.date));
            transition = PointTransition.review;
          } else {
            start = pDual;
            attested = false;
            assertionPending = false;
            mode = _Mode.running;
            transition = PointTransition.start;
          }
        }
      case _Mode.running:
        if (classification == Classification.unknown) {
          _enterReview(pointReasons, start);
          transition = PointTransition.review;
        } else if (classification == Classification.ambiguous) {
          pointReasons
            ..add(ReviewReason.chronologyUnknown)
            ..addAll(minReasons);
          _enterReview(pointReasons, start);
          transition = PointTransition.review;
        } else if (classification == Classification.below) {
          if (attested) {
            pointReasons.add(ReviewReason.assertionConflict);
            _enterReview(pointReasons, start);
            transition = PointTransition.review;
          } else {
            causeTest = _causeTest(
              p,
              day,
              startOfDay,
              selections,
              threshold!,
              classification,
            );
            if (causeTest.supported) {
              _interrupt(pDual);
              start = null;
              mode = _Mode.below;
              transition = PointTransition.interrupted;
            } else {
              pointReasons.addAll(causeTest.causes);
              _enterReview(pointReasons, start);
              transition = PointTransition.review;
            }
          }
        } else {
          final dip = allInstants
              ? _intradayDip(p, day, steps, startOfDay, selections, threshold!)
              : null;
          if (dip != null && dip.isNotEmpty) {
            pointReasons.addAll(dip);
            _enterReview(pointReasons, start);
            transition = PointTransition.review;
          } else {
            if (dip != null) {
              // Interrupted by spending during the day, restarted by a
              // later receipt on the same day (HWL-04, HWL-01).
              _interrupt(pDual);
              start = pDual;
              transition = PointTransition.interrupted;
            }
            final sensitive = (base as KnownBase).sensitivityReasons(
              threshold!.ceiling,
            );
            if (sensitive.isNotEmpty) {
              pointReasons.addAll(sensitive);
              _enterReview(pointReasons, start);
              transition = PointTransition.review;
            } else if (_anniversary(start!)?.gregorian == p) {
              transition = PointTransition.anniversary;
              _assess(pDual, base, threshold, pointReasons);
            }
          }
        }
      case _Mode.review:
        reviewReasons.addAll(pointReasons);
    }

    timeline.add(
      TimelinePoint(
        date: pDual,
        base: base is KnownBase ? base.total : null,
        knownSubtotal: base is UnknownBase ? base.knownSubtotal : null,
        unconverted: base is UnknownBase ? base.unconverted : const [],
        baseMin: baseMin,
        intradaySequence: intraday,
        baseWithoutInvestments: base is KnownBase
            ? base.withoutInvestments
            : null,
        ownedWealth: owned,
        threshold: threshold,
        classification: classification,
        transition: transition,
        causeTest: causeTest,
        contributions: base.contributions,
        reasons: _ordered(pointReasons),
      ),
    );

    if (base is KnownBase && threshold != null) {
      previous = _Previous(
        date: p,
        balances: Map.unmodifiable(balances),
        selections: Map.unmodifiable(selections),
        threshold: threshold,
      );
    }
  }

  /// HWL-04: the running hawl ends on [on]; its anniversary is abandoned.
  void _interrupt(DualDate on) {
    interruptedOn = on;
    interruptedHawlStart = start;
    abandonedAnniversary = _anniversary(start!);
  }

  /// CHR-01: the lowest candidate of the day. The candidates are the
  /// start-of-day base with every movement that lowers the selected base
  /// applied first (a linked transfer counts by its net effect; valuation
  /// and reconciliation targets are end-of-day values and are not moved
  /// earlier), and the closing base. When a candidate is unknown, for
  /// example because an account would be negative, B_min is unknown and
  /// its reasons are returned.
  (Money?, List<ReviewReason>) _worstCase(
    Map<String, BigInt> startOfDay,
    List<MovementFact> day,
    Map<String, PolicySelection?> selections,
    CalendarDate p,
    Money closing,
  ) {
    final initial = _assemble(startOfDay, selections, p, [p]);
    if (initial is! KnownBase) return (null, (initial as UnknownBase).reasons);
    final worst = Map<String, BigInt>.of(startOfDay);
    for (final m in day) {
      if (m.kind.isTarget) continue;
      final alone = Map<String, BigInt>.of(startOfDay);
      applyMovement(alone, m);
      final after = _assemble(alone, selections, p, [p]);
      if (after is! KnownBase) return (null, (after as UnknownBase).reasons);
      if (after.total.minorUnits < initial.total.minorUnits) {
        applyMovement(worst, m);
      }
    }
    final lowest = _assemble(worst, selections, p, [p]);
    if (lowest is! KnownBase) return (null, (lowest as UnknownBase).reasons);
    return (
      lowest.total.minorUnits < closing.minorUnits ? lowest.total : closing,
      const [],
    );
  }

  /// HWL-03/HWL-04 with every instant of the day confirmed: the intraday
  /// minimum counts for continuity, not only the closing base. [steps] is
  /// the start-of-day base, then the base after each movement of [day].
  /// Returns null when the base never fell below nisab during the day; an
  /// empty list when a supported spending event interrupted the hawl and a
  /// later receipt of the same day restarted it; otherwise the review
  /// reasons.
  List<ReviewReason>? _intradayDip(
    CalendarDate p,
    List<MovementFact> day,
    List<SelectedBase> steps,
    Map<String, BigInt> startOfDay,
    Map<String, PolicySelection?> selections,
    NisabThreshold threshold,
  ) {
    final first = steps.first;
    if (first is! KnownBase) return (first as UnknownBase).reasons;
    if (!meetsNisab(first.total, threshold)) {
      // Below before the day's first movement: a change of benchmark,
      // selection or FX since the previous point, never a supported event.
      return _causeTest(
        p,
        const [],
        startOfDay,
        selections,
        threshold,
        Classification.below,
      ).causes;
    }
    var running = true;
    var dipped = false;
    for (var i = 1; i < steps.length; i++) {
      final step = steps[i];
      if (step is! KnownBase) return (step as UnknownBase).reasons;
      final meets = meetsNisab(step.total, threshold);
      if (meets == running) continue;
      final m = day[i - 1];
      if (running) {
        if (attested) return const [ReviewReason.assertionConflict];
        if (!(m.kind.isSupportedFlow && m.kind.isDecrease)) {
          return [_causeOf(m, startOfDay, selections)];
        }
        dipped = true;
      } else if (!m.kind.isReceipt) {
        return [_causeOf(m, startOfDay, selections)];
      }
      running = meets;
    }
    return dipped ? const [] : null;
  }

  /// HWL-06: the review reason for an unsupported movement that moved the
  /// base across the threshold during the day.
  ReviewReason _causeOf(
    MovementFact m,
    Map<String, BigInt> startOfDay,
    Map<String, PolicySelection?> selections,
  ) => switch (m.kind) {
    MovementKind.transfer =>
      _included(selections[m.fromAccountId]) !=
              _included(selections[m.toAccountId])
          ? ReviewReason.scopeChangeOnly
          : ReviewReason.unsupportedTransition,
    MovementKind.opening => ReviewReason.startUnknown,
    MovementKind.valuation => ReviewReason.declaredInvestment,
    MovementKind.reconciliation =>
      m.target!.wideMinorUnits < (startOfDay[m.accountId] ?? BigInt.zero)
          ? ReviewReason.adjustmentTiming
          : ReviewReason.unsupportedTransition,
    MovementKind.untrackedTransferIn ||
    MovementKind.untrackedTransferOut => ReviewReason.incompleteTransfer,
    _ => ReviewReason.unsupportedTransition,
  };

  /// EVAL step 5. The previous point exists whenever the state is `below`
  /// or `running`, because those states are entered only from known points.
  CauseTest _causeTest(
    CalendarDate p,
    List<MovementFact> day,
    Map<String, BigInt> startOfDay,
    Map<String, PolicySelection?> selections,
    NisabThreshold threshold,
    Classification classification,
  ) {
    final q = previous!;
    final held = Map<String, BigInt>.of(q.balances);
    final causes = <ReviewReason>{};
    for (final m in day) {
      if (m.kind.isSupportedFlow && held.containsKey(m.accountId)) {
        applyMovement(held, m);
        continue;
      }
      switch (m.kind) {
        case MovementKind.transfer:
          final from = q.selections[m.fromAccountId];
          final to = q.selections[m.toAccountId];
          if (held.containsKey(m.fromAccountId) &&
              held.containsKey(m.toAccountId) &&
              _included(from) == _included(to)) {
            applyMovement(held, m);
          } else {
            causes.add(ReviewReason.scopeChangeOnly);
          }
        case MovementKind.opening:
          causes.add(ReviewReason.startUnknown);
        case MovementKind.valuation:
          causes.add(ReviewReason.declaredInvestment);
        case MovementKind.reconciliation:
          final before = startOfDay[m.accountId] ?? BigInt.zero;
          causes.add(
            m.target!.wideMinorUnits < before
                ? ReviewReason.adjustmentTiming
                : ReviewReason.unsupportedTransition,
          );
        case MovementKind.untrackedTransferIn ||
            MovementKind.untrackedTransferOut:
          causes.add(ReviewReason.incompleteTransfer);
        default:
          causes.add(ReviewReason.unsupportedTransition);
      }
    }

    for (final id in q.selections.keys) {
      final before = q.selections[id];
      final after = selections[id];
      if (before != null &&
          (after == null ||
              after.mode != before.mode ||
              after.specifiedAmount != before.specifiedAmount)) {
        causes.add(ReviewReason.scopeChangeOnly);
      }
    }
    if (threshold.exact != q.threshold.exact) {
      causes.add(ReviewReason.benchmarkOnlyCrossing);
    }
    for (final id in q.balances.keys) {
      final currency = accounts[id]!.currency;
      if (currency == input.reportingCurrency) continue;
      final before = rates.lookup(currency, input.reportingCurrency, q.date);
      final after = rates.lookup(currency, input.reportingCurrency, p);
      if (before is RateFound &&
          after is RateFound &&
          before.rate != after.rate) {
        causes.add(ReviewReason.fxOnlyCrossing);
      }
    }

    final heldBase = _assemble(held, q.selections, null, [q.date, p]);
    final heldTotal = switch (heldBase) {
      KnownBase(:final total) => total,
      UnknownBase() => null,
    };
    final heldClassification = heldTotal == null
        ? Classification.unknown
        : meetsNisab(heldTotal, q.threshold)
        ? Classification.meets
        : Classification.below;
    final supported = heldClassification == classification;
    if (!supported && causes.isEmpty) {
      causes.add(ReviewReason.unsupportedTransition);
    }
    return CauseTest(
      heldBase: heldTotal ?? Money.zero(input.reportingCurrency),
      heldThreshold: q.threshold,
      heldClassification: heldClassification,
      supported: supported,
      causes: supported ? const [] : _ordered(causes),
    );
  }

  List<Receipt> _receipts(DualDate from, CalendarDate to) {
    final receipts = <Receipt>[];
    final sorted = input.movements.toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : compareWithinDay(a, b);
      });
    for (final m in sorted) {
      if (!m.kind.isReceipt ||
          !m.date.isAfter(from.gregorian) ||
          m.date.isAfter(to) ||
          !_included(_selectionOn(m.accountId!, m.date))) {
        continue;
      }
      receipts.add(
        Receipt(
          date: _dual(m.date),
          accountId: m.accountId!,
          amount: m.amount!,
          category: m.category,
        ),
      );
    }
    return receipts;
  }

  /// HWL-08 / PRC-03: continuity held through the anniversary [a].
  void _assess(
    DualDate a,
    KnownBase base,
    NisabThreshold threshold,
    Set<ReviewReason> pointReasons,
  ) {
    final hawlStart = start!;
    final estimate = _money(estimateZakat(base.total, params.zakatRate));
    // INV-02 / OWN-05: an amount including these is illustrative only.
    final reasons = [
      if (!base.investmentPart.isZero) ReviewReason.declaredInvestment,
      if (!base.flaggedPart.isZero) ReviewReason.restrictedOrDisputed,
    ];
    final status = reasons.isEmpty
        ? ZakatStatus.dueProvisional
        : ZakatStatus.needsReview;
    final assessment = Assessment(
      policyId: policy.id,
      policyStatus: policy.status,
      calendarConvention: policy.calendarConvention,
      hawlStart: hawlStart,
      anniversary: a,
      status: status,
      evidence: attested
          ? EvidenceQuality.userAttested
          : EvidenceQuality.supportedByRecords,
      reasons: List.unmodifiable(reasons),
      base: base.total,
      threshold: threshold,
      estimate: estimate,
      outstanding: estimate.amount,
      receipts: List.unmodifiable(_receipts(hawlStart, a.gregorian)),
      contributions: base.contributions,
    );
    assessments.add(assessment);
    if (a.gregorian == input.asOf) assessmentAtAsOf = assessment;
    if (reasons.isEmpty) {
      // The next hawl starts on the anniversary (HWL-08).
      start = a;
    } else {
      pointReasons.addAll(reasons);
      _enterReview(reasons, hawlStart);
    }
  }

  PolicyResult _result() {
    final last = timeline.last;
    final atAsOf = assessmentAtAsOf;
    final ZakatStatus status;
    final EvidenceQuality evidence;
    DualDate? hawlStart;
    DualDate? anniversary;
    DualDate? nextHawlStart;
    var receipts = const <Receipt>[];
    switch (mode) {
      case _Mode.review:
        status = ZakatStatus.needsReview;
        evidence = EvidenceQuality.incomplete;
        hawlStart = atAsOf?.hawlStart ?? carriedStart;
        anniversary = atAsOf?.anniversary;
        receipts = atAsOf?.receipts ?? const [];
      case _Mode.running:
        evidence = attested
            ? EvidenceQuality.userAttested
            : EvidenceQuality.supportedByRecords;
        if (atAsOf != null) {
          status = ZakatStatus.dueProvisional;
          hawlStart = atAsOf.hawlStart;
          anniversary = atAsOf.anniversary;
          nextHawlStart = start;
          receipts = atAsOf.receipts;
        } else {
          status = ZakatStatus.hawlRunning;
          hawlStart = start;
          anniversary = _anniversary(start!);
          receipts = _receipts(start!, input.asOf);
        }
      case _Mode.below || _Mode.unknownPrior:
        status = ZakatStatus.belowNisab;
        evidence = EvidenceQuality.supportedByRecords;
    }
    return PolicyResult(
      policy: policy,
      asOf: last.date,
      status: status,
      evidence: evidence,
      reasons: mode == _Mode.review ? _ordered(reviewReasons) : const [],
      selectedBase: last.base,
      knownSubtotal: last.knownSubtotal,
      threshold: last.threshold,
      hawlStart: hawlStart,
      anniversary: anniversary,
      nextHawlStart: nextHawlStart,
      interruptedOn: interruptedOn,
      interruptedHawlStart: interruptedHawlStart,
      abandonedAnniversary: abandonedAnniversary,
      zakat: atAsOf?.estimate,
      receiptsDuringHawl: receipts,
      assessments: assessments,
      timeline: timeline,
    );
  }
}
