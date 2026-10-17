/// Localized display of ledger values and results. Amounts are formatted
/// from their exact minor units (never through a double); unknown values
/// are explained, never shown as zero.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../domain/accounts.dart';
import '../domain/aggregation.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/selections.dart';
import 'issue_text.dart';

/// `40,000.00 THB` with the locale's grouping and decimal symbols.
String formatMoney(BuildContext context, Money money) {
  final symbols = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  ).symbols;
  final text = money.toDecimalString();
  final negative = text.startsWith('-');
  final unsigned = negative ? text.substring(1) : text;
  final dot = unsigned.indexOf('.');
  final whole = dot < 0 ? unsigned : unsigned.substring(0, dot);
  final fraction = dot < 0 ? '' : unsigned.substring(dot + 1);
  final grouped = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) grouped.write(symbols.GROUP_SEP);
    grouped.write(whole[i]);
  }
  final sign = negative ? symbols.MINUS_SIGN : '';
  final decimals = fraction.isEmpty ? '' : '${symbols.DECIMAL_SEP}$fraction';
  return '$sign$grouped$decimals ${money.currency.code}';
}

/// An exact rate as decimal text when it terminates (`35`, `0.0285`),
/// otherwise as an exact fraction (`1/3`). Never rounded.
String ratioText(BuildContext context, Ratio ratio) {
  var d = ratio.denominator;
  var places = 0;
  final two = BigInt.two;
  final five = BigInt.from(5);
  var scale = BigInt.one;
  while (d % two == BigInt.zero || d % five == BigInt.zero) {
    if (d % two == BigInt.zero) d = d ~/ two;
    if (d % five == BigInt.zero) d = d ~/ five;
    places++;
    scale *= BigInt.from(10);
  }
  if (d != BigInt.one) return '${ratio.numerator}/${ratio.denominator}';
  final scaled = ratio.numerator * (scale ~/ ratio.denominator);
  final symbols = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  ).symbols;
  final digits = scaled.abs().toString().padLeft(places + 1, '0');
  final whole = digits.substring(0, digits.length - places);
  var fraction = digits.substring(digits.length - places);
  fraction = fraction.replaceFirst(RegExp(r'0+$'), '');
  final sign = scaled.isNegative ? symbols.MINUS_SIGN : '';
  return fraction.isEmpty
      ? '$sign$whole'
      : '$sign$whole${symbols.DECIMAL_SEP}$fraction';
}

/// `35 THB per 1 USD` for a rate of quote per one base unit.
String fxRateText(BuildContext context, FxRate rate) =>
    AppLocalizations.of(context).fxRateLine(
      ratioText(context, rate.quotePerBase),
      rate.quote.code,
      rate.base.code,
    );

/// `Apr 1, 2026` / `1 เม.ย. 2026` (Gregorian year in both languages).
String formatDate(BuildContext context, CalendarDate date) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
        .format(DateTime(date.year, date.month, date.day));

String accountTypeText(AppLocalizations l10n, AccountType type) =>
    switch (type) {
      AccountType.cash => l10n.accountTypeCash,
      AccountType.bank => l10n.accountTypeBank,
      AccountType.eWallet => l10n.accountTypeEWallet,
      AccountType.investment => l10n.accountTypeInvestment,
    };

String selectionModeText(AppLocalizations l10n, SelectionMode mode) =>
    switch (mode) {
      SelectionMode.full => l10n.selectionModeFull,
      SelectionMode.specified => l10n.selectionModeSpecified,
      SelectionMode.excluded => l10n.selectionModeExcluded,
      SelectionMode.undecided => l10n.selectionModeUndecided,
    };

String representationText(AppLocalizations l10n, Representation r) =>
    switch (r) {
      Representation.total => l10n.representationTotal,
      Representation.holdings => l10n.representationHoldings,
    };

/// An owned balance, or why it is unknown.
String balanceText(BuildContext context, AccountBalance balance) {
  final l10n = AppLocalizations.of(context);
  return switch (balance) {
    KnownBalance(:final amount) => formatMoney(context, amount),
    UnknownBalance(:final reason) => switch (reason) {
      UnknownBalanceReason.noOpeningValue => l10n.balanceUnknownNoOpening,
      UnknownBalanceReason.overflow => l10n.balanceUnknownOverflow,
      UnknownBalanceReason.currencyMismatch => l10n.balanceUnknownCurrency,
      UnknownBalanceReason.unresolvedCoverage => l10n.balanceUnknownCoverage,
      UnknownBalanceReason.conflictingOpening =>
        l10n.balanceUnknownConflictingOpening,
    },
  };
}

/// What a selection contributes, in words.
String selectionValueText(BuildContext context, SelectionValue value) {
  final l10n = AppLocalizations.of(context);
  return switch (value) {
    SelectedAmount(:final amount, mode: SelectionMode.specified) =>
      l10n.selectionStatusSpecified(formatMoney(context, amount)),
    SelectedAmount(:final amount) => l10n.selectionStatusFull(
      formatMoney(context, amount),
    ),
    ExcludedByUser() => l10n.selectionStatusExcluded,
    UndecidedSelection() => l10n.selectionStatusUndecided,
    StaleSpecified(:final lastConfirmed) => l10n.selectionStatusStale(
      formatMoney(context, lastConfirmed),
    ),
    SelectionBalanceUnknown() => l10n.selectionStatusUnknownBalance,
    NoSelection() => l10n.selectionStatusNone,
    ConflictingSelections() => l10n.selectionStatusConflicting,
  };
}

/// A review issue, prefixed with the account or portfolio it concerns.
String issueText(
  AppLocalizations l10n,
  ReviewIssue issue,
  Map<String, String> subjectNames,
) {
  final text = reviewIssueText(l10n, issue.code);
  final names = [for (final s in issue.subjects) ?subjectNames[s]];
  return names.isEmpty
      ? text
      : l10n.issueForSubject(names.toSet().join(', '), text);
}

/// Error text for a money input that did not parse.
String moneyErrorText(AppLocalizations l10n, MoneyErrorCode code) =>
    fieldErrorText(l10n, fieldErrorFromMoney(code));

/// Why a form could not be saved, as stable codes; localized by the view.
final class FormFeedback {
  const FormFeedback({
    this.fields = const {},
    this.issues = const [],
    this.conflict,
    this.storageUnavailable = false,
  });

  /// Field errors from the command, keyed by the payload's field name.
  factory FormFeedback.fromResult(CommandResult result) => switch (result) {
    Committed() || AlreadyCommitted() => const FormFeedback(),
    ValidationFailed(:final errors) => FormFeedback(
      fields: {for (final e in errors.reversed) e.field: e.code},
    ),
    NeedsReview(:final issues) => FormFeedback(issues: issues),
    Conflict(:final reason) => FormFeedback(conflict: reason),
    StorageUnavailable() => const FormFeedback(storageUnavailable: true),
  };

  final Map<String, FieldErrorCode> fields;
  final List<ReviewIssue> issues;
  final ConflictReason? conflict;
  final bool storageUnavailable;

  bool get isEmpty =>
      fields.isEmpty &&
      issues.isEmpty &&
      conflict == null &&
      !storageUnavailable;

  /// Messages not tied to a visible field ([shownFields] are displayed
  /// under their inputs).
  List<String> generalMessages(
    AppLocalizations l10n, {
    Set<String> shownFields = const {},
    Map<String, String> subjectNames = const {},
  }) => [
    if (storageUnavailable) l10n.commandStorageUnavailable,
    if (conflict case final c?) conflictReasonText(l10n, c),
    for (final i in issues) issueText(l10n, i, subjectNames),
    for (final e in fields.entries)
      if (!shownFields.contains(e.key)) fieldErrorText(l10n, e.value),
  ];
}

/// A visible, editable date with a picker limited to today and earlier
/// (later dates would stay drafts).
class DateChoiceTile extends StatelessWidget {
  const DateChoiceTile({
    super.key,
    required this.label,
    required this.date,
    required this.today,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
  });

  final String label;
  final CalendarDate date;
  final CalendarDate today;
  final CalendarDate? firstDate;

  /// Defaults to [today]: later dates would stay drafts.
  final CalendarDate? lastDate;
  final ValueChanged<CalendarDate>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final first = firstDate ?? CalendarDate(today.year - 50, 1, 1);
    final last = lastDate ?? today;
    final shown = date.isAfter(last)
        ? last
        : date.isBefore(first)
        ? first
        : date;
    final tile = ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(formatDate(context, date)),
      trailing: const ExcludeSemantics(child: Icon(Icons.calendar_today)),
      onTap: onChanged == null
          ? null
          : () async {
              final picked = await showDatePicker(
                context: context,
                // A stored date outside the range (for example a future
                // draft) opens at the nearest allowed day.
                initialDate: DateTime(shown.year, shown.month, shown.day),
                firstDate: DateTime(first.year, first.month, first.day),
                lastDate: DateTime(last.year, last.month, last.day),
                helpText: label,
              );
              if (picked != null) {
                onChanged!(CalendarDate(picked.year, picked.month, picked.day));
              }
            },
      enabled: onChanged != null,
    );
    return Semantics(onTapHint: l10n.changeDateAction, child: tile);
  }
}

/// A list of messages announced to screen readers.
class FeedbackList extends StatelessWidget {
  const FeedbackList(this.messages, {super.key});

  final List<String> messages;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Card(
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final m in messages)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.error_outline,
                          color: scheme.onErrorContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          m,
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A section title announced as a heading.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

/// An error line announced to screen readers; marked by an icon as well as
/// colour.
class ErrorLine extends StatelessWidget {
  const ErrorLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(Icons.error_outline, color: color)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}

/// Runs [action] unless content is concealed for backgrounding; forms
/// never submit or write behind the privacy cover.
Future<void> whenSubmissionAllowed(
  BuildContext context,
  Future<Object?> Function() action,
) async {
  if (PrivacyCover.allowsSubmission(context)) await action();
}

/// The plain digits of [ratio] when it is a terminating decimal (for an
/// editable field), else null.
String? plainDecimal(Ratio ratio) {
  var d = ratio.denominator;
  var places = 0;
  while (d % BigInt.two == BigInt.zero || d % BigInt.from(5) == BigInt.zero) {
    if (d % BigInt.two == BigInt.zero) d = d ~/ BigInt.two;
    if (d % BigInt.from(5) == BigInt.zero) d = d ~/ BigInt.from(5);
    places++;
  }
  if (d != BigInt.one) return null;
  final scale = BigInt.from(10).pow(places);
  final scaled = (ratio.numerator * scale ~/ ratio.denominator).toString();
  if (places == 0) return scaled;
  final padded = scaled.padLeft(places + 1, '0');
  return '${padded.substring(0, padded.length - places)}.'
      '${padded.substring(padded.length - places)}';
}
