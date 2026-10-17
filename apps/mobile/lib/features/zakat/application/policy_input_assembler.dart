/// The ledger-to-policy input assembler (004 T004, data model "Ledger-to-
/// policy adapter").
///
/// Builds the 003 [PolicyInput] for an as-of date from one revision-stamped
/// [LedgerHistorySnapshot] plus planning inputs (benchmark prices, the
/// active exact-date start assertion and payment-linked expenses). It is
/// pure and deterministic: input order and opaque IDs never change the
/// result. It never writes and never reads today's balance for an earlier
/// date. Unknown balances stay unknown; nothing becomes zero. Anything the
/// 003 input cannot express is reported as a planning input issue, which
/// makes the displayed result Needs review.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/application/ledger_history.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/selections.dart';
import '../domain/benchmark.dart';
import '../domain/hijri_calendar.dart';
import '../domain/policy_input.dart';
import 'planning_models.dart';

/// How an operation's originating 002 command maps to the policy input.
enum OperationMapping {
  /// Account, selection, aggregation and FX-evidence commands: they feed
  /// the input through their own records, never as movements.
  notAMovement,
  opening,
  income,
  expense,
  refund,
  transfer,
  observation,
  ownershipChange,

  /// Valuation, transfer and fee expense components.
  sale,

  /// No 003 movement kind: `unsupportedTransition` on its date (D-11).
  unsupported,

  /// A correction or void: the operation's originating command decides.
  ofOrigin,
}

/// The fixed operation-kind table. Total over [OperationKind]: a new 002
/// kind does not compile here until it is mapped explicitly.
OperationMapping mapOperationKind(OperationKind kind) => switch (kind) {
  OperationKind.createAccount ||
  OperationKind.updateAccount ||
  OperationKind.archiveAccount ||
  OperationKind.confirmSelection ||
  OperationKind.configureAggregation ||
  OperationKind.recordFxEvidence ||
  OperationKind.retireFxEvidence => OperationMapping.notAMovement,
  OperationKind.recordOpening ||
  OperationKind.confirmOwnership => OperationMapping.opening,
  OperationKind.postIncome => OperationMapping.income,
  OperationKind.postExpense => OperationMapping.expense,
  OperationKind.postRefund => OperationMapping.refund,
  OperationKind.transfer ||
  OperationKind.resolveTransfer => OperationMapping.transfer,
  OperationKind.confirmObservation => OperationMapping.observation,
  OperationKind.adjustOwnership => OperationMapping.ownershipChange,
  OperationKind.recordSale => OperationMapping.sale,
  // The explained adjustment a switch posts has no 003 kind (D-11).
  OperationKind.postReversal ||
  OperationKind.switchAggregation ||
  OperationKind.reviseRepresentation => OperationMapping.unsupported,
  OperationKind.reviseOperation ||
  OperationKind.voidOperation => OperationMapping.ofOrigin,
};

/// The movement kinds of the data-model mapping table, as reported per
/// operation for explanations.
enum PolicyMovementKind {
  opening,
  income,
  refund,
  expense,
  payment,
  transfer,
  untrackedTransfer,
  valuation,
  reconciliation,
  ownershipChange,
  unsupportedTransition,
}

/// Planning-owned inputs of one evaluation.
final class PlanningInputs {
  const PlanningInputs({
    this.benchmarks = const [],
    this.assertion,
    this.paymentLinkedExpenses = const {},
  });

  /// Active benchmark prices (neither replaced nor retired).
  final List<BenchmarkPrice> benchmarks;

  /// The active exact-date start assertion, if any (FR-010).
  final StartAssertion? assertion;

  /// Expense operations linked to a confirmed payment: mapped to the 003
  /// kind `payment`, never counted again.
  final Set<OperationId> paymentLinkedExpenses;
}

/// The outcome of assembling one as-of date.
sealed class AssembledInput {
  AssembledInput({
    required this.ledgerRevision,
    required this.asOf,
    required List<PlanningInputIssue> issues,
    required Map<AccountId, AccountBalance> balances,
    required Set<AccountId> unknownBalanceAccounts,
    required List<OperationId> correctedOperations,
    required Map<OperationId, List<PolicyMovementKind>> mappings,
  }) : issues = orderedIssues(issues),
       balances = Map.unmodifiable(balances),
       unknownBalanceAccounts = Set.unmodifiable(unknownBalanceAccounts),
       correctedOperations = List.unmodifiable(correctedOperations),
       mappings = Map.unmodifiable(mappings);

  final LedgerRevision ledgerRevision;
  final CalendarDate asOf;

  /// Planning input issues, ordered and without duplicates.
  final List<PlanningInputIssue> issues;

  /// Every included account's 002 owned balance at [asOf]; an unknown
  /// balance stays [UnknownBalance].
  final Map<AccountId, AccountBalance> balances;

  /// Counted, not excluded accounts whose 002 balance at [asOf] is unknown:
  /// the base cannot be known even if the policy input computes a number.
  final Set<AccountId> unknownBalanceAccounts;

  /// Operations with more than one revision (the 003 correction marker).
  final List<OperationId> correctedOperations;

  /// The movement kinds each included operation was mapped to.
  final Map<OperationId, List<PolicyMovementKind>> mappings;

  /// The same assembly with [extra] planning issues added (for example
  /// the anniversary review's `anniversaryValueUnconfirmed`).
  AssembledInput withIssues(Iterable<PlanningInputIssue> extra) {
    final all = [...issues, ...extra];
    return switch (this) {
      AssembledPolicyInput(:final input) => AssembledPolicyInput(
        input: input,
        ledgerRevision: ledgerRevision,
        asOf: asOf,
        issues: all,
        balances: balances,
        unknownBalanceAccounts: unknownBalanceAccounts,
        correctedOperations: correctedOperations,
        mappings: mappings,
      ),
      PolicyInputUnavailable(:final errors) => PolicyInputUnavailable(
        errors: errors,
        ledgerRevision: ledgerRevision,
        asOf: asOf,
        issues: all,
        balances: balances,
        unknownBalanceAccounts: unknownBalanceAccounts,
        correctedOperations: correctedOperations,
        mappings: mappings,
      ),
    };
  }
}

final class AssembledPolicyInput extends AssembledInput {
  AssembledPolicyInput({
    required this.input,
    required super.ledgerRevision,
    required super.asOf,
    required super.issues,
    required super.balances,
    required super.unknownBalanceAccounts,
    required super.correctedOperations,
    required super.mappings,
  });

  final PolicyInput input;
}

/// The 003 input cannot be built (for example no confirmed history on or
/// before the as-of date, or an as-of date outside the calendar range).
final class PolicyInputUnavailable extends AssembledInput {
  PolicyInputUnavailable({
    required List<PolicyInputError> errors,
    required super.ledgerRevision,
    required super.asOf,
    required super.issues,
    required super.balances,
    required super.unknownBalanceAccounts,
    required super.correctedOperations,
    required super.mappings,
  }) : errors = List.unmodifiable(errors);

  final List<PolicyInputError> errors;
}

/// 002 review codes that affect a balance and raise `ledgerReviewOpen`.
/// Selection freshness, missing FX and untracked transfers are evaluated by
/// the 003 policy itself and are not repeated here.
const Set<ReviewIssueCode> _ledgerReviewCodes = {
  ReviewIssueCode.unknownBalance,
  ReviewIssueCode.conflictingSelection,
  ReviewIssueCode.negativeBalance,
  ReviewIssueCode.chronologyUncertain,
  ReviewIssueCode.unresolvedCoverage,
  ReviewIssueCode.coverageCycle,
  ReviewIssueCode.coverageContradiction,
  ReviewIssueCode.conflictingOpening,
  ReviewIssueCode.ownershipBasisChanged,
  ReviewIssueCode.amountOverflow,
  ReviewIssueCode.conflictingFx,
};

/// 002 review codes that raise `representationUnresolved`.
const Set<ReviewIssueCode> _representationCodes = {
  ReviewIssueCode.representationNotChosen,
  ReviewIssueCode.representationSwitchUnreconciled,
  ReviewIssueCode.conflictingRepresentation,
  ReviewIssueCode.conflictingMembership,
  ReviewIssueCode.representationCurrencyMismatch,
  ReviewIssueCode.inactiveRepresentation,
};

/// Assembles the 003 input for [asOf] (default: the history's as-of date;
/// an earlier date narrows the same read).
AssembledInput assemblePolicyInput(
  LedgerHistorySnapshot history, {
  CalendarDate? asOf,
  PlanningInputs planning = const PlanningInputs(),
}) => _Assembler(
  asOf == null || asOf == history.asOf ? history : history.atDate(asOf),
  planning,
).run();

bool _inRange(CalendarDate date) => toHijri(date) is CalendarOk<HijriDate>;

Money _magnitude(Money amount) =>
    Money(amount.currency, minorUnits: amount.minorUnits.abs());

typedef _Fact = (PolicyMovementKind, MovementFact);

final class _Assembler {
  _Assembler(this.h, this.planning);

  final LedgerHistorySnapshot h;
  final PlanningInputs planning;
  final Set<PlanningInputIssue> issues = {};
  final List<MovementFact> facts = [];
  final Map<OperationId, List<PolicyMovementKind>> mappings = {};
  final List<PolicySelection> selections = [];

  CalendarDate get e => h.asOf;

  void _issue(PlanningInputIssueCode code, List<String> subjects) =>
      issues.add(PlanningInputIssue(code, List.unmodifiable(subjects)));

  AssembledInput run() {
    for (final op in h.operations) {
      _mapOperation(op);
    }
    _dropConflictingTargets();
    facts.sort(_byDateThenId);
    _assembleSelections();
    _representationIssues();
    _ledgerReviewIssues();
    _checkBalances();

    final balances = {for (final a in h.accounts) a.id: h.balanceAt(a.id, e)};
    final counted = h.countedOn(e);
    final unknown = {
      for (final a in h.accounts)
        if (balances[a.id] is UnknownBalance &&
            counted.contains(a.id) &&
            !_excludedOn(a.id.value, e))
          a.id,
    };
    final corrected = [
      for (final op in h.operations)
        if (op.isCorrected) op.id,
    ]..sort((a, b) => a.value.compareTo(b.value));

    final List<PolicyInputError> errors;
    PolicyInput? input;
    if (!_inRange(e)) {
      _issue(PlanningInputIssueCode.dateOutOfRange, ['asOf', e.toIso()]);
      errors = [
        PolicyInputError(PolicyInputErrorCode.dateOutOfRange, e.toIso()),
      ];
    } else {
      switch (PolicyInput.validate(
        asOf: e,
        reportingCurrency: _reporting,
        accounts: [
          for (final a in h.accounts)
            PolicyAccount(
              id: a.id.value,
              type: PolicyAccountType.values.byName(a.type.name),
              currency: a.currency,
            ),
        ],
        movements: facts,
        selections: selections,
        benchmarks: _benchmarks(),
        fxRates: [
          for (final r in h.fxEvidence)
            RateEvidence(
              id: 'fx:${r.id}',
              rate: r.rate,
              asOf: r.asOf,
              origin: r.origin,
              source: r.source,
              recordedAtUtc: r.recordedAtUtc,
            ),
        ],
        assertions: _assertions(),
      )) {
        case PolicyInputOk(input: final ok):
          input = ok;
          errors = const [];
        case PolicyInputRejected(errors: final rejected):
          errors = rejected;
      }
    }

    if (input != null) {
      return AssembledPolicyInput(
        input: input,
        ledgerRevision: h.revision,
        asOf: e,
        issues: issues.toList(),
        balances: balances,
        unknownBalanceAccounts: unknown,
        correctedOperations: corrected,
        mappings: mappings,
      );
    }
    return PolicyInputUnavailable(
      errors: errors,
      ledgerRevision: h.revision,
      asOf: e,
      issues: issues.toList(),
      balances: balances,
      unknownBalanceAccounts: unknown,
      correctedOperations: corrected,
      mappings: mappings,
    );
  }

  /// THB is the only reporting currency in this increment.
  static final Currency _reporting = CurrencyRegistry.bundled.lookup('THB')!;

  List<BenchmarkPrice> _benchmarks() {
    final kept = <BenchmarkPrice>[];
    for (final price in planning.benchmarks) {
      if (price.date.isAfter(e)) continue;
      if (!_inRange(price.date)) {
        _issue(PlanningInputIssueCode.dateOutOfRange, [
          'benchmark',
          price.date.toIso(),
        ]);
        continue;
      }
      kept.add(price);
    }
    return kept..sort((a, b) => a.date.compareTo(b.date));
  }

  List<StartAssertion> _assertions() {
    final assertion = planning.assertion;
    if (assertion == null || assertion.date.isAfter(e)) return const [];
    if (!_inRange(assertion.date)) {
      _issue(PlanningInputIssueCode.dateOutOfRange, [
        assertion.id,
        assertion.date.toIso(),
      ]);
      return const [];
    }
    return [assertion];
  }

  // -------------------------------------------------------------------------
  // Operations

  void _mapOperation(HistoryOperation op) {
    final date = op.effectiveDate.date;
    if (!_inRange(date)) {
      _issue(PlanningInputIssueCode.dateOutOfRange, [
        op.id.value,
        date.toIso(),
      ]);
      return;
    }
    final origin = op.originKind;
    var mapping = origin == null
        ? OperationMapping.unsupported
        : mapOperationKind(origin);
    if (mapping == OperationMapping.notAMovement ||
        mapping == OperationMapping.ofOrigin) {
      mapping = OperationMapping.unsupported;
    }
    final produced = _facts(op, mapping);
    if (produced == null) {
      mappings[op.id] = const [PolicyMovementKind.unsupportedTransition];
      _issue(PlanningInputIssueCode.unmappedOperation, [
        op.id.value,
        date.toIso(),
      ]);
      return;
    }
    mappings[op.id] = List.unmodifiable([for (final (k, _) in produced) k]);
    facts.addAll([for (final (_, f) in produced) f]);
  }

  /// The facts of [op], or null when it has no 003 movement kind.
  List<_Fact>? _facts(HistoryOperation op, OperationMapping mapping) {
    final r = op.active;
    final id = 'op:${r.operationId.value}';
    final single = r.movements.length == 1 ? r.movements.single : null;

    _Fact flow(PolicyMovementKind label, MovementKind kind, Movement m) => (
      label,
      MovementFact.flow(
        id: id,
        effective: r.effectiveDate,
        kind: kind,
        accountId: m.accountId.value,
        amount: _magnitude(m.amount),
        category: r.categoryId,
      ),
    );

    switch (mapping) {
      case OperationMapping.opening:
        if (single == null ||
            single.role != MovementRole.opening ||
            single.amount.isNegative ||
            r.observation != null) {
          return null;
        }
        return [flow(PolicyMovementKind.opening, MovementKind.opening, single)];
      case OperationMapping.income:
        if (single == null ||
            single.role != MovementRole.income ||
            single.amount.isNegative) {
          return null;
        }
        return [flow(PolicyMovementKind.income, MovementKind.income, single)];
      case OperationMapping.expense:
        if (single == null ||
            single.role != MovementRole.expense ||
            single.amount.isPositive) {
          return null;
        }
        return planning.paymentLinkedExpenses.contains(r.operationId)
            ? [flow(PolicyMovementKind.payment, MovementKind.payment, single)]
            : [flow(PolicyMovementKind.expense, MovementKind.expense, single)];
      case OperationMapping.refund:
        if (single == null ||
            single.role != MovementRole.refund ||
            single.amount.isNegative) {
          return null;
        }
        return [flow(PolicyMovementKind.refund, MovementKind.refund, single)];
      case OperationMapping.ownershipChange:
        if (single == null ||
            single.role != MovementRole.adjustment ||
            single.amount.isPositive) {
          return null;
        }
        return [
          flow(
            PolicyMovementKind.ownershipChange,
            MovementKind.ownershipChange,
            single,
          ),
        ];
      case OperationMapping.observation:
        final observation = r.observation;
        if (observation == null || r.movements.isNotEmpty) return null;
        return [_target(id, r, observation, observation.target)];
      case OperationMapping.transfer || OperationMapping.sale:
        return _transfer(op, id, sale: mapping == OperationMapping.sale);
      case OperationMapping.unsupported ||
          OperationMapping.notAMovement ||
          OperationMapping.ofOrigin:
        return null;
    }
  }

  _Fact _target(
    String id,
    OperationRevision r,
    ObservationDetails observation,
    Money target,
  ) {
    final valuation = observation.kind == ObservationKind.valuation;
    return (
      valuation
          ? PolicyMovementKind.valuation
          : PolicyMovementKind.reconciliation,
      MovementFact.target(
        id: id,
        effective: r.effectiveDate,
        kind: valuation ? MovementKind.valuation : MovementKind.reconciliation,
        accountId: observation.accountId.value,
        target: target,
      ),
    );
  }

  List<_Fact>? _transfer(HistoryOperation op, String id, {required bool sale}) {
    final r = op.active;
    final details = r.transfer;
    if (details == null) return null;
    if (sale != (r.observation != null)) return null;
    final principals = [
      for (final m in r.movements)
        if (m.role == MovementRole.principal) m,
    ];
    final fees = [
      for (final m in r.movements)
        if (m.role == MovementRole.fee) m,
    ];
    if (principals.length + fees.length != r.movements.length) return null;
    if (fees.any((m) => m.amount.isPositive)) return null;

    final result = <_Fact>[];
    final observation = r.observation;
    if (observation != null) {
      // The pre-sale value is observed first and the sale's own movements
      // follow it; the 003 target is the end-of-day value after them.
      var after = observation.target.wideMinorUnits;
      for (final m in r.movements) {
        if (m.accountId == observation.accountId) {
          after += m.amount.wideMinorUnits;
        }
      }
      final value = Money.fromMinor(observation.target.currency, after);
      if (value is! MoneyOk<Money> || value.value.isNegative) return null;
      result.add(_target('$id#valuation', r, observation, value.value));
    }

    final source = details.source;
    final destination = details.destination;
    if (source is TrackedEndpoint && destination is TrackedEndpoint) {
      final out = principals.where((m) => m.accountId == source.accountId);
      final into = principals.where(
        (m) => m.accountId == destination.accountId,
      );
      if (principals.length != 2 || out.length != 1 || into.length != 1) {
        return null;
      }
      if (out.single.amount.isPositive || into.single.amount.isNegative) {
        return null;
      }
      result.add((
        PolicyMovementKind.transfer,
        MovementFact.transfer(
          id: id,
          effective: r.effectiveDate,
          fromAccountId: source.accountId.value,
          toAccountId: destination.accountId.value,
          amount: _magnitude(out.single.amount),
          toAmount: into.single.amount,
        ),
      ));
    } else {
      if (principals.length != 1 || observation != null) return null;
      final m = principals.single;
      final outgoing = source is TrackedEndpoint;
      if (outgoing != m.amount.isNegative && !m.amount.isZero) return null;
      result.add((
        PolicyMovementKind.untrackedTransfer,
        MovementFact.flow(
          id: id,
          effective: r.effectiveDate,
          kind: outgoing
              ? MovementKind.untrackedTransferOut
              : MovementKind.untrackedTransferIn,
          accountId: m.accountId.value,
          amount: _magnitude(m.amount),
        ),
      ));
    }
    for (final (index, fee) in fees.indexed) {
      result.add((
        PolicyMovementKind.expense,
        MovementFact.flow(
          id: index == 0 ? '$id#fee' : '$id#fee$index',
          effective: r.effectiveDate,
          kind: MovementKind.expense,
          accountId: fee.accountId.value,
          amount: _magnitude(fee.amount),
          category: r.categoryId,
        ),
      ));
    }
    return result;
  }

  /// 003 admits one target per account and date: keep the last one in
  /// chronology and report the others.
  void _dropConflictingTargets() {
    final byKey = <String, List<MovementFact>>{};
    for (final f in facts) {
      if (!f.kind.isTarget) continue;
      byKey.putIfAbsent('${f.accountId}|${f.date.toIso()}', () => []).add(f);
    }
    for (final list in byKey.values) {
      if (list.length < 2) continue;
      list.sort((a, b) {
        final ia = a.effective.instantUtc;
        final ib = b.effective.instantUtc;
        if (ia != null && ib != null && ia != ib) return ia.compareTo(ib);
        if ((ia == null) != (ib == null)) return ia == null ? 1 : -1;
        return a.id.compareTo(b.id);
      });
      for (final dropped in list.sublist(0, list.length - 1)) {
        facts.remove(dropped);
        _issue(PlanningInputIssueCode.unmappedOperation, [
          _operationOf(dropped.id),
          dropped.date.toIso(),
        ]);
      }
    }
  }

  static String _operationOf(String factId) {
    final bare = factId.substring(3);
    final hash = bare.indexOf('#');
    return hash < 0 ? bare : bare.substring(0, hash);
  }

  static int _byDateThenId(MovementFact a, MovementFact b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }

  // -------------------------------------------------------------------------
  // Selections and representations

  void _assembleSelections() {
    final groupOf = {
      for (final g in h.groups)
        for (final m in g.members) m: g,
    };
    final firstFact = <String, CalendarDate>{};
    for (final f in facts) {
      for (final a in f.accounts) {
        final known = firstFact[a];
        if (known == null || f.date.isBefore(known)) firstFact[a] = f.date;
      }
    }
    for (final account in h.accounts) {
      final id = account.id;
      final history = h.selections[id] ?? const <SelectionRevision>[];
      final group = groupOf[id];
      final dates = <CalendarDate>{
        for (final s in history) s.effectiveDate.date,
        if (group != null) ...[
          for (final r in h.representations)
            if (r.groupId == group.id) r.effectiveDate,
          ?firstFact[id.value],
        ],
      }.toList()..sort();
      String? last;
      for (final date in dates) {
        final counted = group == null || h.countedOn(date).contains(id);
        final String key;
        final String selectionId;
        final SelectionMode mode;
        Money? specified;
        String? reason;
        if (!counted) {
          key = 'representation';
          selectionId = 'rep:${group.id}:${id.value}@${date.toIso()}';
          mode = SelectionMode.excluded;
        } else {
          final value = evaluateSelection(
            history: history,
            balance: const UnknownBalance(UnknownBalanceReason.noOpeningValue),
            asOf: date,
          );
          final governing = governingSelection(history: history, asOf: date);
          if (value is ConflictingSelections) {
            key = 'conflict:${value.revisionIds.join(',')}';
            selectionId = 'conflict:${id.value}@${date.toIso()}';
            mode = SelectionMode.undecided;
            _issue(PlanningInputIssueCode.ledgerReviewOpen, [
              ReviewIssueCode.conflictingSelection.name,
              id.value,
              date.toIso(),
            ]);
          } else if (governing == null) {
            if (last == null) continue;
            key = 'none';
            selectionId = 'none:${id.value}@${date.toIso()}';
            mode = SelectionMode.undecided;
          } else {
            key = 'sel:${governing.id}';
            selectionId = 'sel:${governing.id}@${date.toIso()}';
            mode = governing.mode;
            specified = governing.specifiedAmount;
            reason = governing.rationale;
          }
        }
        if (key == last) continue;
        last = key;
        selections.add(
          PolicySelection(
            id: selectionId,
            accountId: id.value,
            effective: date,
            mode: mode,
            specifiedAmount: specified,
            reason: reason,
          ),
        );
      }
    }
  }

  bool _excludedOn(String account, CalendarDate date) {
    PolicySelection? current;
    for (final s in selections) {
      if (s.accountId != account || s.effective.isAfter(date)) continue;
      if (current == null || s.effective.isAfter(current.effective)) {
        current = s;
      }
    }
    return current?.mode == SelectionMode.excluded;
  }

  void _representationIssues() {
    if (h.groups.isEmpty) return;
    final members = {
      for (final g in h.groups) ...g.members.map((m) => m.value),
    };
    final dates = <CalendarDate>{
      e,
      for (final r in h.representations) r.effectiveDate,
      for (final f in facts)
        if (f.accounts.any(members.contains)) f.date,
    };
    for (final date in dates) {
      final items = date == e ? h.reviewItems : h.atDate(date).reviewItems;
      for (final item in items) {
        if (_representationCodes.contains(item.code)) {
          _issue(PlanningInputIssueCode.representationUnresolved, [
            item.code.name,
            ...item.subjects,
          ]);
        }
      }
    }
  }

  void _ledgerReviewIssues() {
    final accountIds = {for (final a in h.accounts) a.id.value};
    for (final item in h.reviewItems) {
      if (!_ledgerReviewCodes.contains(item.code)) continue;
      final affected = <String>{};
      for (final subject in item.subjects) {
        if (accountIds.contains(subject)) affected.add(subject);
        final op = h.operation(OperationId(subject));
        if (op != null) {
          affected.addAll([
            for (final m in op.active.movements) m.accountId.value,
            ?op.active.observation?.accountId.value,
          ]);
        }
      }
      if (affected.isNotEmpty && affected.every((a) => _excludedOn(a, e))) {
        continue;
      }
      _issue(PlanningInputIssueCode.ledgerReviewOpen, [
        item.code.name,
        ...item.subjects,
      ]);
    }
  }

  // -------------------------------------------------------------------------
  // Consistency with the 002 replay

  /// Replays the facts as 003 does (instants in time order, then date-only
  /// flows, then date-only targets) and compares each touched account's
  /// closing balance with the 002 replay of the same date. An unknown 002
  /// balance raises `ledgerReviewOpen`; a different known balance means the
  /// history could not be expressed exactly (`unmappedOperation`).
  void _checkBalances() {
    final byDate = <CalendarDate, List<MovementFact>>{};
    for (final f in facts) {
      byDate.putIfAbsent(f.date, () => []).add(f);
    }
    final running = <String, BigInt>{};
    final reportedUnknown = <String>{};
    final reportedMismatch = <String>{};
    for (final date in byDate.keys.toList()..sort()) {
      final day = byDate[date]!..sort(_dayOrder);
      final touched = <String>{};
      for (final f in day) {
        touched.addAll(f.accounts);
        switch (f.kind) {
          case MovementKind.transfer:
            running[f.fromAccountId!] =
                (running[f.fromAccountId!] ?? BigInt.zero) -
                f.amount!.wideMinorUnits;
            running[f.toAccountId!] =
                (running[f.toAccountId!] ?? BigInt.zero) +
                f.toAmount!.wideMinorUnits;
          case MovementKind.valuation || MovementKind.reconciliation:
            running[f.accountId!] = f.target!.wideMinorUnits;
          default:
            final current = running[f.accountId!] ?? BigInt.zero;
            running[f.accountId!] = f.kind.isDecrease
                ? current - f.amount!.wideMinorUnits
                : current + f.amount!.wideMinorUnits;
        }
      }
      for (final account in touched.toList()..sort()) {
        if (_excludedOn(account, date)) continue;
        final ledger = h.balanceAt(AccountId(account), date);
        switch (ledger) {
          case UnknownBalance():
            if (reportedUnknown.add(account)) {
              _issue(PlanningInputIssueCode.ledgerReviewOpen, [
                ReviewIssueCode.unknownBalance.name,
                account,
                date.toIso(),
              ]);
            }
          case KnownBalance(:final amount):
            if (amount.wideMinorUnits != running[account] &&
                reportedMismatch.add(account)) {
              _issue(PlanningInputIssueCode.unmappedOperation, [
                account,
                date.toIso(),
              ]);
            }
        }
      }
    }
  }

  /// The 003 evaluator's same-day order.
  static int _dayOrder(MovementFact a, MovementFact b) {
    int rank(MovementFact m) => m.effective.instantUtc != null
        ? 0
        : m.kind.isTarget
        ? 2
        : 1;
    final byRank = rank(a).compareTo(rank(b));
    if (byRank != 0) return byRank;
    final ia = a.effective.instantUtc;
    final ib = b.effective.instantUtc;
    if (ia != null && ib != null && ia != ib) return ia.compareTo(ib);
    return a.id.compareTo(b.id);
  }
}
