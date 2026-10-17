/// Explicit, validated inputs to the policy evaluator.
///
/// In this increment inputs are built by tests and the fixture loader; the
/// adapter from 002 ledger replay is PRD step 3. Effective dates are 002
/// [EffectiveDate] values: the captured civil date is authoritative, so a
/// device time-zone change never re-dates an event (CAL-02, FR-004).
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/selections.dart';
import 'benchmark.dart';
import 'hijri_calendar.dart';

/// Supported account types (OWN-01). Everything else is outside this
/// assessment.
enum PolicyAccountType { cash, bank, eWallet, investment }

final class PolicyAccount {
  const PolicyAccount({
    required this.id,
    required this.type,
    required this.currency,
    this.restrictedOrDisputed = false,
  });

  final String id;
  final PolicyAccountType type;
  final Currency currency;

  /// OWN-05 flag; outcomes depending on it need review.
  final bool restrictedOrDisputed;

  bool get isInvestment => type == PolicyAccountType.investment;
}

/// Dated movement kinds. Corrections are already applied in the input
/// (HWL-05); only their resulting history is evaluated.
enum MovementKind {
  /// Establishes a balance at its date; not a supported crossing cause.
  opening,
  income,
  refund,
  expense,
  payment,

  /// An actual ownership reduction (OWN-02), never a correction.
  ownershipChange,

  /// Linked transfer between two tracked accounts (MIX-02).
  transfer,

  /// Declared investment valuation; the target replaces the balance.
  valuation,

  /// Reconciliation adjustment; the target replaces the balance.
  reconciliation,

  /// Transfers to or from an untracked owned account (MIX-03).
  untrackedTransferIn,
  untrackedTransferOut;

  bool get isDecrease =>
      this == expense ||
      this == payment ||
      this == ownershipChange ||
      this == untrackedTransferOut;

  bool get isTarget => this == valuation || this == reconciliation;

  /// Income, refund and receipts (EVAL step 5, increases).
  bool get isReceipt => this == income || this == refund;

  /// Supported ledger events for the cause test (EVAL step 5). Transfers are
  /// supported only between accounts of the same inclusion.
  bool get isSupportedFlow =>
      isReceipt ||
      this == expense ||
      this == payment ||
      this == ownershipChange;
}

/// One confirmed, dated ledger fact.
final class MovementFact {
  const MovementFact._({
    required this.id,
    required this.effective,
    required this.kind,
    this.accountId,
    this.amount,
    this.fromAccountId,
    this.toAccountId,
    this.toAmount,
    this.target,
    this.category,
  });

  /// Opening, income, refund, expense, payment, ownership change or an
  /// untracked transfer: a non-negative [amount] in the account currency.
  factory MovementFact.flow({
    required String id,
    required EffectiveDate effective,
    required MovementKind kind,
    required String accountId,
    required Money amount,
    String? category,
  }) {
    if (kind == MovementKind.transfer || kind.isTarget) {
      throw ArgumentError.value(kind, 'kind', 'not a flow');
    }
    return MovementFact._(
      id: id,
      effective: effective,
      kind: kind,
      accountId: accountId,
      amount: amount,
      category: category,
    );
  }

  /// A linked transfer. [toAmount] defaults to [amount] (same currency).
  factory MovementFact.transfer({
    required String id,
    required EffectiveDate effective,
    required String fromAccountId,
    required String toAccountId,
    required Money amount,
    Money? toAmount,
  }) => MovementFact._(
    id: id,
    effective: effective,
    kind: MovementKind.transfer,
    fromAccountId: fromAccountId,
    toAccountId: toAccountId,
    amount: amount,
    toAmount: toAmount ?? amount,
  );

  /// A valuation or reconciliation whose [target] replaces the balance.
  factory MovementFact.target({
    required String id,
    required EffectiveDate effective,
    required MovementKind kind,
    required String accountId,
    required Money target,
  }) {
    if (!kind.isTarget) {
      throw ArgumentError.value(kind, 'kind', 'not a target kind');
    }
    return MovementFact._(
      id: id,
      effective: effective,
      kind: kind,
      accountId: accountId,
      target: target,
    );
  }

  final String id;
  final EffectiveDate effective;
  final MovementKind kind;
  final String? accountId;
  final Money? amount;
  final String? fromAccountId;
  final String? toAccountId;
  final Money? toAmount;
  final Money? target;

  /// Optional label such as salary or gift, for itemisation only.
  final String? category;

  CalendarDate get date => effective.date;

  /// Accounts whose balance this fact changes.
  List<String> get accounts => kind == MovementKind.transfer
      ? [fromAccountId!, toAccountId!]
      : [accountId!];
}

/// Order of one day's movements: instants first in time order, then
/// date-only flows, then date-only targets (end-of-day values); ties by ID.
/// Closing balances do not depend on this order except where a target is
/// involved.
int compareWithinDay(MovementFact a, MovementFact b) {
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

/// Applies [m] to the owned [balances] (minor units, keyed by account ID).
/// A valuation or reconciliation target replaces the balance.
void applyMovement(Map<String, BigInt> balances, MovementFact m) {
  switch (m.kind) {
    case MovementKind.transfer:
      balances[m.fromAccountId!] =
          (balances[m.fromAccountId!] ?? BigInt.zero) -
          m.amount!.wideMinorUnits;
      balances[m.toAccountId!] =
          (balances[m.toAccountId!] ?? BigInt.zero) +
          m.toAmount!.wideMinorUnits;
    case MovementKind.valuation || MovementKind.reconciliation:
      balances[m.accountId!] = m.target!.wideMinorUnits;
    default:
      final amount = m.amount!.wideMinorUnits;
      final current = balances[m.accountId!] ?? BigInt.zero;
      balances[m.accountId!] = m.kind.isDecrease
          ? current - amount
          : current + amount;
  }
}

/// A dated selection (FR-01). Applies from [effective] only (SCO-03).
final class PolicySelection {
  const PolicySelection({
    required this.id,
    required this.accountId,
    required this.effective,
    required this.mode,
    this.specifiedAmount,
    this.reason,
  });

  final String id;
  final String accountId;
  final CalendarDate effective;
  final SelectionMode mode;
  final Money? specifiedAmount;
  final String? reason;
}

/// A user-asserted hawl start (HWL-09). Evidence is `userAttested`.
final class StartAssertion {
  const StartAssertion({
    required this.id,
    required this.date,
    required this.source,
    required this.reason,
  });

  final String id;
  final CalendarDate date;
  final String source;
  final String reason;
}

enum PolicyInputErrorCode {
  unknownAccount,
  currencyMismatch,
  eventAfterAsOf,
  duplicateId,
  duplicateBenchmarkDate,
  duplicateSelectionDate,
  conflictingTargets,
  multipleAssertions,
  invalidMovement,

  /// A specified selection without an amount, with a negative amount, or
  /// above the owned balance at its effective date; or an amount on a
  /// selection that is not specified.
  invalidSelection,

  /// A start assertion with a blank source or reason (HWL-09).
  invalidAssertion,
  dateOutOfRange,
  noMovements,
}

final class PolicyInputError {
  const PolicyInputError(this.code, this.id);

  final PolicyInputErrorCode code;

  /// The offending record ID, or a date for date-keyed records.
  final String id;

  @override
  String toString() => '${code.name}($id)';
}

sealed class PolicyInputResult {
  const PolicyInputResult();
}

final class PolicyInputOk extends PolicyInputResult {
  const PolicyInputOk(this.input);

  final PolicyInput input;
}

final class PolicyInputRejected extends PolicyInputResult {
  const PolicyInputRejected(this.errors);

  final List<PolicyInputError> errors;
}

/// Validated input. Construct only through [validate].
final class PolicyInput {
  PolicyInput._({
    required this.asOf,
    required this.reportingCurrency,
    required List<PolicyAccount> accounts,
    required List<MovementFact> movements,
    required List<PolicySelection> selections,
    required List<BenchmarkPrice> benchmarks,
    required List<RateEvidence> fxRates,
    required List<StartAssertion> assertions,
  }) : accounts = List.unmodifiable(accounts),
       movements = List.unmodifiable(movements),
       selections = List.unmodifiable(selections),
       benchmarks = List.unmodifiable(benchmarks),
       fxRates = List.unmodifiable(fxRates),
       assertions = List.unmodifiable(assertions);

  final CalendarDate asOf;
  final Currency reportingCurrency;
  final List<PolicyAccount> accounts;
  final List<MovementFact> movements;
  final List<PolicySelection> selections;
  final List<BenchmarkPrice> benchmarks;
  final List<RateEvidence> fxRates;
  final List<StartAssertion> assertions;

  /// Rejects unknown accounts, currency mismatches, movements after
  /// [asOf], duplicate IDs, several prices or selections on one date,
  /// several targets for one account and date, negative amounts, invalid
  /// specified amounts (missing, negative, above the owned balance at the
  /// effective date, or on another mode), more than one assertion, a blank
  /// assertion source or reason, dates outside the calendar range, and an
  /// empty history.
  static PolicyInputResult validate({
    required CalendarDate asOf,
    required Currency reportingCurrency,
    required List<PolicyAccount> accounts,
    required List<MovementFact> movements,
    required List<PolicySelection> selections,
    required List<BenchmarkPrice> benchmarks,
    required List<RateEvidence> fxRates,
    required List<StartAssertion> assertions,
  }) {
    final errors = <PolicyInputError>[];
    void reject(PolicyInputErrorCode code, String id) =>
        errors.add(PolicyInputError(code, id));

    final ids = <String>{};
    for (final id in [
      ...accounts.map((a) => a.id),
      ...movements.map((m) => m.id),
      ...selections.map((s) => s.id),
      ...fxRates.map((r) => r.id),
      ...assertions.map((a) => a.id),
    ]) {
      if (!ids.add(id)) reject(PolicyInputErrorCode.duplicateId, id);
    }

    final byId = {for (final a in accounts) a.id: a};
    bool inRange(CalendarDate date) => toHijri(date) is CalendarOk<HijriDate>;
    if (!inRange(asOf)) {
      reject(PolicyInputErrorCode.dateOutOfRange, asOf.toIso());
    }

    final targets = <String>{};
    for (final m in movements) {
      if (m.date.isAfter(asOf)) {
        reject(PolicyInputErrorCode.eventAfterAsOf, m.id);
      }
      if (!inRange(m.date)) reject(PolicyInputErrorCode.dateOutOfRange, m.id);
      final unknown = m.accounts.where((a) => !byId.containsKey(a));
      if (unknown.isNotEmpty) {
        reject(PolicyInputErrorCode.unknownAccount, m.id);
        continue;
      }
      if (m.kind == MovementKind.transfer) {
        if (m.fromAccountId == m.toAccountId ||
            m.amount!.isNegative ||
            m.toAmount!.isNegative) {
          reject(PolicyInputErrorCode.invalidMovement, m.id);
        }
        if (m.amount!.currency != byId[m.fromAccountId]!.currency ||
            m.toAmount!.currency != byId[m.toAccountId]!.currency) {
          reject(PolicyInputErrorCode.currencyMismatch, m.id);
        }
      } else if (m.kind.isTarget) {
        if (m.target!.isNegative) {
          reject(PolicyInputErrorCode.invalidMovement, m.id);
        }
        if (m.target!.currency != byId[m.accountId]!.currency) {
          reject(PolicyInputErrorCode.currencyMismatch, m.id);
        }
        if (!targets.add('${m.accountId}|${m.date.toIso()}')) {
          reject(PolicyInputErrorCode.conflictingTargets, m.id);
        }
      } else {
        if (m.amount!.isNegative) {
          reject(PolicyInputErrorCode.invalidMovement, m.id);
        }
        if (m.amount!.currency != byId[m.accountId]!.currency) {
          reject(PolicyInputErrorCode.currencyMismatch, m.id);
        }
      }
    }
    if (!movements.any((m) => !m.date.isAfter(asOf))) {
      reject(PolicyInputErrorCode.noMovements, asOf.toIso());
    }

    // Closing owned balance of [account] at the end of [day].
    final ordered = movements.toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : compareWithinDay(a, b);
      });
    BigInt ownedOn(String account, CalendarDate day) {
      final balances = <String, BigInt>{};
      for (final m in ordered) {
        if (m.date.isAfter(day)) break;
        if (m.accounts.contains(account)) applyMovement(balances, m);
      }
      return balances[account] ?? BigInt.zero;
    }

    final selectionDays = <String>{};
    for (final s in selections) {
      final account = byId[s.accountId];
      if (account == null) {
        reject(PolicyInputErrorCode.unknownAccount, s.id);
        continue;
      }
      final specified = s.specifiedAmount;
      if (specified != null && specified.currency != account.currency) {
        reject(PolicyInputErrorCode.currencyMismatch, s.id);
      } else if ((s.mode == SelectionMode.specified) != (specified != null) ||
          (specified != null &&
              (specified.isNegative ||
                  specified.wideMinorUnits >
                      ownedOn(s.accountId, s.effective)))) {
        reject(PolicyInputErrorCode.invalidSelection, s.id);
      }
      if (!selectionDays.add('${s.accountId}|${s.effective.toIso()}')) {
        reject(PolicyInputErrorCode.duplicateSelectionDate, s.id);
      }
    }

    final priceDays = <CalendarDate>{};
    for (final price in benchmarks) {
      if (price.price.currency != reportingCurrency) {
        reject(PolicyInputErrorCode.currencyMismatch, price.date.toIso());
      }
      if (!priceDays.add(price.date)) {
        reject(PolicyInputErrorCode.duplicateBenchmarkDate, price.date.toIso());
      }
    }

    if (assertions.length > 1) {
      reject(PolicyInputErrorCode.multipleAssertions, assertions[1].id);
    }
    for (final a in assertions) {
      if (!inRange(a.date) || a.date.isAfter(asOf)) {
        reject(PolicyInputErrorCode.dateOutOfRange, a.id);
      }
      if (a.source.trim().isEmpty || a.reason.trim().isEmpty) {
        reject(PolicyInputErrorCode.invalidAssertion, a.id);
      }
    }

    if (errors.isNotEmpty) {
      return PolicyInputRejected(List.unmodifiable(errors));
    }
    return PolicyInputOk(
      PolicyInput._(
        asOf: asOf,
        reportingCurrency: reportingCurrency,
        accounts: accounts,
        movements: movements,
        selections: selections,
        benchmarks: benchmarks,
        fxRates: fxRates,
        assertions: assertions,
      ),
    );
  }
}
