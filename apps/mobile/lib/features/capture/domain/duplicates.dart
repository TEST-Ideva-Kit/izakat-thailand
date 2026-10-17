/// Exact-reimport fingerprints and probable-duplicate rules (FR-006, FR-007).
///
/// The fingerprint is SHA-256 of the exact image bytes. An exact reimport
/// reopens the existing non-deleted item (dismissed items included); a
/// deleted item no longer exists and so never matches.
///
/// Probable duplicates are evidence only. They are flagged on the candidate
/// with links and never merge, dismiss or block anything. A flag is settled
/// only by an explicit user decision:
///
/// - `amountDate`: same currency and minor units, with an effective date
///   within ±1 calendar day. Amounts must be settled (`read`, `userEntered`
///   or `userCorrected`); a date may be settled or `ambiguous`, in which case
///   any offered reading counts. Audit time is never used.
/// - `reference`: an identical non-empty reference, whatever the amount.
///
/// Candidates are compared with other non-deleted, non-posted items and with
/// active confirmed operations. A posted item is represented by its
/// operation, so a voided operation stops matching.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/crypto/sha256.dart';
import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../ledger/domain/ledger_models.dart';
import 'capture_item.dart';
import 'slip_fields.dart';

/// The fingerprint of an imported image: SHA-256 hex of the exact bytes.
String captureFingerprint(List<int> imageBytes) => sha256Hex(imageBytes);

/// Whether imported bytes are new or an exact reimport.
sealed class ImportCheck {
  const ImportCheck(this.fingerprint);

  final String fingerprint;
}

/// No non-deleted item has these bytes.
final class ImportNew extends ImportCheck {
  const ImportNew(super.fingerprint);
}

/// The same bytes belong to [existingId]; reopen it and write nothing.
final class ImportExactDuplicate extends ImportCheck {
  const ImportExactDuplicate(super.fingerprint, this.existingId);

  final CaptureItemId existingId;
}

/// Checks [imageBytes] against the non-deleted items (any state, dismissed
/// included).
ImportCheck checkImport(
  List<int> imageBytes,
  Iterable<CaptureItem> nonDeletedItems,
) {
  final fingerprint = captureFingerprint(imageBytes);
  for (final item in nonDeletedItems) {
    if (item.fingerprint == fingerprint) {
      return ImportExactDuplicate(fingerprint, item.id);
    }
  }
  return ImportNew(fingerprint);
}

/// What the flagged candidate resembles (`capture_duplicate_flags.kind`).
enum DuplicateKind { probableCandidate, probableOperation }

/// Which rule matched (`capture_duplicate_flags.rule`).
enum DuplicateRule { amountDate, reference }

/// The user's decision on a flag (`capture_duplicate_flags.resolved`).
enum DuplicateResolution { open, confirmedDistinct, dismissedAsDuplicate }

/// One probable-duplicate link. Exactly one of [otherItemId] and
/// [otherOperationId] is set, matching [kind].
final class DuplicateFlag {
  const DuplicateFlag._({
    required this.itemId,
    required this.kind,
    required this.rule,
    required this.resolution,
    this.otherItemId,
    this.otherOperationId,
  });

  /// Restores a persisted flag; returns null when the counterpart does not
  /// match [kind] (exactly one of [otherItemId] and [otherOperationId]).
  static DuplicateFlag? restore({
    required CaptureItemId itemId,
    required DuplicateKind kind,
    required DuplicateRule rule,
    required DuplicateResolution resolution,
    CaptureItemId? otherItemId,
    OperationId? otherOperationId,
  }) {
    final candidate = kind == DuplicateKind.probableCandidate;
    if (candidate != (otherItemId != null) ||
        candidate == (otherOperationId != null) ||
        otherItemId == itemId) {
      return null;
    }
    return DuplicateFlag._(
      itemId: itemId,
      kind: kind,
      rule: rule,
      resolution: resolution,
      otherItemId: otherItemId,
      otherOperationId: otherOperationId,
    );
  }

  final CaptureItemId itemId;
  final DuplicateKind kind;
  final DuplicateRule rule;
  final DuplicateResolution resolution;
  final CaptureItemId? otherItemId;
  final OperationId? otherOperationId;

  /// True when [other] links the same counterpart by the same rule.
  bool sameLink(DuplicateFlag other) =>
      other.kind == kind &&
      other.rule == rule &&
      other.otherItemId == otherItemId &&
      other.otherOperationId == otherOperationId;

  /// Records the user's explicit decision. Only an open flag can be resolved,
  /// and only to a decision.
  CaptureOutcome<DuplicateFlag> resolve(DuplicateResolution decision) {
    if (resolution != DuplicateResolution.open ||
        decision == DuplicateResolution.open) {
      return const CaptureRejected(CaptureError.invalidTransition);
    }
    return CaptureOk(
      DuplicateFlag._(
        itemId: itemId,
        kind: kind,
        rule: rule,
        resolution: decision,
        otherItemId: otherItemId,
        otherOperationId: otherOperationId,
      ),
    );
  }

  @override
  String toString() =>
      'DuplicateFlag(${kind.name}, ${rule.name}, ${resolution.name})';
}

/// The comparable facts of an active confirmed ledger operation, built by
/// the repository. [reference] is the slip reference linked to it, if any.
final class PostedOperationFacts {
  const PostedOperationFacts({
    required this.id,
    required this.amount,
    required this.effectiveDate,
    this.reference,
  });

  final OperationId id;
  final Money amount;
  final CalendarDate effectiveDate;
  final String? reference;
}

/// Whether any flag still awaits the user's explicit decision. Posting an
/// intentional duplicate is allowed once each flag is `confirmedDistinct`.
bool needsDuplicateDecision(Iterable<DuplicateFlag> flags) =>
    flags.any((f) => f.resolution == DuplicateResolution.open);

/// Open probable-duplicate flags for [item], one per matching rule and
/// counterpart. Changes nothing.
List<DuplicateFlag> probableDuplicates(
  CaptureItem item, {
  required Iterable<CaptureItem> otherItems,
  required Iterable<PostedOperationFacts> activeOperations,
  required CurrencyRegistry registry,
}) {
  final subject = _Facts.of(item, registry);
  final flags = <DuplicateFlag>[];

  void add(
    DuplicateRule rule, {
    CaptureItemId? otherItemId,
    OperationId? otherOperationId,
  }) => flags.add(
    DuplicateFlag._(
      itemId: item.id,
      kind: otherItemId != null
          ? DuplicateKind.probableCandidate
          : DuplicateKind.probableOperation,
      rule: rule,
      resolution: DuplicateResolution.open,
      otherItemId: otherItemId,
      otherOperationId: otherOperationId,
    ),
  );

  for (final other in otherItems) {
    if (other.id == item.id || other.state == CaptureState.posted) continue;
    final facts = _Facts.of(other, registry);
    if (subject.amountDateMatches(facts)) {
      add(DuplicateRule.amountDate, otherItemId: other.id);
    }
    if (subject.referenceMatches(facts.reference)) {
      add(DuplicateRule.reference, otherItemId: other.id);
    }
  }
  for (final operation in activeOperations) {
    final facts = _Facts(
      amount: operation.amount,
      dayNumbers: {_dayNumber(operation.effectiveDate)},
      reference: _reference(operation.reference),
    );
    if (subject.amountDateMatches(facts)) {
      add(DuplicateRule.amountDate, otherOperationId: operation.id);
    }
    if (subject.referenceMatches(facts.reference)) {
      add(DuplicateRule.reference, otherOperationId: operation.id);
    }
  }
  return List.unmodifiable(flags);
}

final class _Facts {
  const _Facts({
    required this.amount,
    required this.dayNumbers,
    required this.reference,
  });

  factory _Facts.of(CaptureItem item, CurrencyRegistry registry) {
    Money? amount;
    final code = item.fields[SlipField.currency]!.value;
    final text = item.fields[SlipField.amount]!.value;
    final currency = code == null ? null : registry.lookup(code);
    if (currency != null && text != null) {
      final parsed = Money.parseMagnitude(text, currency);
      if (parsed is MoneyOk<Money>) amount = parsed.value;
    }
    final date = item.fields[SlipField.date]!;
    final readings = switch (date) {
      FieldAmbiguous(:final candidates) => candidates,
      _ => [?date.value],
    };
    return _Facts(
      amount: amount,
      dayNumbers: {
        for (final iso in readings)
          if (CalendarDate.tryParseIso(iso) case final parsed?)
            _dayNumber(parsed),
      },
      reference: _reference(item.fields[SlipField.reference]!.value),
    );
  }

  final Money? amount;
  final Set<int> dayNumbers;
  final String? reference;

  bool amountDateMatches(_Facts other) {
    if (amount == null || amount != other.amount) return false;
    for (final day in dayNumbers) {
      for (final otherDay in other.dayNumbers) {
        if ((day - otherDay).abs() <= 1) return true;
      }
    }
    return false;
  }

  bool referenceMatches(String? other) =>
      reference != null && reference == other;
}

String? _reference(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

/// Days since the epoch for a proleptic Gregorian date (UTC, so no DST).
int _dayNumber(CalendarDate date) =>
    DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;
