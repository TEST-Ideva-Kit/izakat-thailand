/// Typed or pasted date text and its explicit confirmation. Text with more
/// than one reading (for example 03/04/2026, or a year that could be
/// Buddhist Era) lists every candidate and stays unconfirmed until the user
/// picks one; a language-based suggestion is marked but never chosen for
/// them. Invalid text is rejected.
library;

import 'package:flutter/material.dart';

import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import 'ledger_format.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class DateConfirmationKeys {
  static const text = ValueKey<String>('date-text');

  static ValueKey<String> candidate(DateCandidate c) => ValueKey<String>(
    'date-candidate-${c.date.toIso()}-${c.interpretation.calendar.name}-'
    '${c.interpretation.order.name}',
  );
}

/// The state of date text: none, read, needing a choice, or invalid.
final class DateTextState {
  const DateTextState({this.text = '', this.result, this.chosen});

  /// Reads [text] (a blank text clears it).
  factory DateTextState.read(String text, {DateFieldOrder? suggestion}) =>
      text.trim().isEmpty
      ? const DateTextState()
      : DateTextState(
          text: text,
          result: parseDateText(text, localeSuggestion: suggestion),
        );

  final String text;
  final DateParseResult? result;

  /// The user's explicit choice among the candidates.
  final DateCandidate? chosen;

  bool get isEmpty => result == null;

  /// The confirmed reading, or null while none is confirmed.
  DateCandidate? get confirmed => switch (result) {
    DateResolved(:final candidate) => candidate,
    DateRequiresConfirmation() => chosen,
    _ => null,
  };

  /// Text was entered but cannot be used yet (invalid or unconfirmed).
  bool get blocksPosting => !isEmpty && confirmed == null;

  DateTextState choose(DateCandidate candidate) {
    final pending = result;
    if (pending is! DateRequiresConfirmation) return this;
    // Only an offered candidate can be confirmed.
    return DateTextState(
      text: text,
      result: pending,
      chosen: confirmDateCandidate(pending, candidate).candidate,
    );
  }
}

/// The date-field order a language usually writes, used only to mark a
/// suggestion.
DateFieldOrder suggestedOrder(Locale locale) => locale.countryCode == 'US'
    ? DateFieldOrder.monthDayYear
    : DateFieldOrder.dayMonthYear;

String dateOrderText(AppLocalizations l10n, DateFieldOrder order) =>
    switch (order) {
      DateFieldOrder.dayMonthYear => l10n.dateOrderDayMonthYear,
      DateFieldOrder.monthDayYear => l10n.dateOrderMonthDayYear,
      DateFieldOrder.yearMonthDay => l10n.dateOrderYearMonthDay,
    };

String dateCalendarText(AppLocalizations l10n, DateCalendar calendar) =>
    switch (calendar) {
      DateCalendar.gregorian => l10n.dateCalendarGregorian,
      DateCalendar.buddhistEra => l10n.dateCalendarBuddhistEra,
    };

class DateTextField extends StatefulWidget {
  const DateTextField({
    super.key,
    required this.state,
    this.label,
    required this.onChanged,
    this.enabled = true,
  });

  final DateTextState state;
  final String? label;
  final ValueChanged<DateTextState> onChanged;
  final bool enabled;

  @override
  State<DateTextField> createState() => _DateTextFieldState();
}

class _DateTextFieldState extends State<DateTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.state.text,
  );

  @override
  void didUpdateWidget(DateTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.text != widget.state.text &&
        _controller.text != widget.state.text) {
      _controller.text = widget.state.text;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final result = state.result;
    final locale = Localizations.localeOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrivateTextField(
          key: DateConfirmationKeys.text,
          controller: _controller,
          enabled: widget.enabled,
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(
            labelText: widget.label ?? l10n.dateTextLabel,
            helperText: l10n.dateTextHelper,
            errorText: switch (result) {
              DateInvalid(reason: DateInvalidReason.unrecognizedFormat) =>
                l10n.dateUnrecognized,
              DateInvalid(reason: DateInvalidReason.notACalendarDate) =>
                l10n.fieldInvalidDate,
              _ => null,
            },
          ),
          onChanged: (text) => widget.onChanged(
            DateTextState.read(text, suggestion: suggestedOrder(locale)),
          ),
        ),
        if (result case DateResolved(:final candidate))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.dateReadsAs(
                formatDate(context, candidate.date),
                dateOrderText(l10n, candidate.interpretation.order),
                dateCalendarText(l10n, candidate.interpretation.calendar),
              ),
            ),
          ),
        if (result case DateRequiresConfirmation(
          :final candidates,
          :final suggested,
        )) ...[
          const SizedBox(height: 8),
          SectionHeading(l10n.dateCandidatesHeading),
          if (state.chosen == null) ErrorLine(l10n.dateNeedsChoice),
          RadioGroup<DateCandidate>(
            groupValue: state.chosen,
            onChanged: (c) {
              if (widget.enabled && c != null) {
                widget.onChanged(state.choose(c));
              }
            },
            child: Column(
              children: [
                for (final c in candidates)
                  RadioListTile<DateCandidate>(
                    key: DateConfirmationKeys.candidate(c),
                    value: c,
                    enabled: widget.enabled,
                    contentPadding: EdgeInsets.zero,
                    title: Text(formatDate(context, c.date)),
                    subtitle: Text(
                      [
                        l10n.dateCandidateReading(
                          dateOrderText(l10n, c.interpretation.order),
                          dateCalendarText(l10n, c.interpretation.calendar),
                        ),
                        if (c == suggested) l10n.dateSuggestedNotConfirmed,
                      ].join('\n'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
