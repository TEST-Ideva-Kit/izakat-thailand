/// Each investment account's last valuation date, and whether a fresh
/// valuation is due at a given anniversary.
///
/// The caller supplies the anniversary; none is derived here. As in the
/// anniversary review, only a valuation or reconciliation dated on the
/// anniversary observes the value on that date. An earlier or later snapshot
/// does not, and no snapshot proves continuous nisab status. No amounts are
/// read or filled in. Pure Dart.
library;

import '../../../core/time/effective_date.dart';
import 'accounts.dart';
import 'ledger_models.dart';

enum ValuationPrompt {
  /// No anniversary is known, so nothing can be said about being due.
  anniversaryUnknown,

  /// The anniversary has not been reached.
  notYetDue,

  /// The value was observed on the anniversary itself.
  observedOnAnniversary,

  /// The anniversary is reached and its value has not been observed.
  due,
}

final class InvestmentValuationStatus {
  const InvestmentValuationStatus({
    required this.accountId,
    required this.lastValuationDate,
    required this.prompt,
  });

  final AccountId accountId;

  /// Date of the latest active valuation up to today; null when there is
  /// none. Openings and reconciliations are not valuations.
  final CalendarDate? lastValuationDate;
  final ValuationPrompt prompt;

  /// Always false: snapshots say nothing about the days between them.
  bool get provesContinuousNisab => false;
}

/// The status of every investment account, archived ones included, in the
/// order of [accounts]. [history] may hold superseded revisions.
List<InvestmentValuationStatus> investmentValuationStatuses({
  required Iterable<Account> accounts,
  required Iterable<OperationRevision> history,
  required CalendarDate today,
  required CalendarDate? anniversary,
}) {
  final active = currentRevisions([...history])
      .where((r) => r.isActive)
      .toList();
  return [
    for (final account in accounts)
      if (account.type == AccountType.investment)
        _statusOf(account.id, active, today, anniversary),
  ];
}

InvestmentValuationStatus _statusOf(
  AccountId accountId,
  List<OperationRevision> active,
  CalendarDate today,
  CalendarDate? anniversary,
) {
  CalendarDate? last;
  var observed = false;
  for (final revision in active) {
    final observation = revision.observation;
    final date = revision.effectiveDate.date;
    if (observation == null ||
        observation.accountId != accountId ||
        date.isAfter(today)) {
      continue;
    }
    if (date == anniversary) observed = true;
    if (observation.kind == ObservationKind.valuation &&
        (last == null || date.isAfter(last))) {
      last = date;
    }
  }
  final ValuationPrompt prompt;
  if (anniversary == null) {
    prompt = ValuationPrompt.anniversaryUnknown;
  } else if (today.isBefore(anniversary)) {
    prompt = ValuationPrompt.notYetDue;
  } else if (observed) {
    prompt = ValuationPrompt.observedOnAnniversary;
  } else {
    prompt = ValuationPrompt.due;
  }
  return InvestmentValuationStatus(
    accountId: accountId,
    lastValuationDate: last,
    prompt: prompt,
  );
}
