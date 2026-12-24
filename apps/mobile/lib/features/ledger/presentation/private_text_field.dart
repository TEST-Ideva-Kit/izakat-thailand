/// The one text input for financial screens (FR-020): the keyboard may not
/// learn from, suggest or autocorrect what is typed, and the length is
/// bounded so a kept form draft always fits its limits. The counter
/// appears near the limit, so input is never cut off silently.
library;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// Longest free text (names, notes, reasons, sources, labels).
const int maxFreeTextLength = 500;

/// Longest amount, rate or date text.
const int maxNumberTextLength = 40;

class PrivateTextField extends StatelessWidget {
  const PrivateTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.keyboardType,
    this.style,
    this.decoration = const InputDecoration(),
    this.onChanged,
    this.autofocus = false,
    this.enabled,
    this.textInputAction,
    this.maxLength,
    this.obscureText = false,
  }) : assert(controller == null || initialValue == null);

  final TextEditingController? controller;

  /// Text shown when the field first appears (no controller).
  final String? initialValue;
  final TextInputType? keyboardType;
  final TextStyle? style;
  final InputDecoration decoration;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final bool? enabled;
  final TextInputAction? textInputAction;

  /// Defaults to [maxNumberTextLength] for number keyboards, otherwise
  /// [maxFreeTextLength].
  final int? maxLength;

  /// Hides the text (backup passphrases, 005). An obscured field shows no
  /// counter, which would reveal its length.
  final bool obscureText;

  int get _limit =>
      maxLength ??
      (keyboardType?.index == TextInputType.number.index
          ? maxNumberTextLength
          : maxFreeTextLength);

  /// Shows the count only in the last fifth before the limit.
  Widget? _counter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) {
    final limit = maxLength;
    if (obscureText) return null;
    if (limit == null || currentLength < limit * 4 ~/ 5) return null;
    return Text(
      AppLocalizations.of(context)
          .fieldLengthCounter(currentLength.toString(), limit.toString()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (initialValue != null) {
      return TextFormField(
        initialValue: initialValue,
        keyboardType: keyboardType,
        decoration: decoration,
        style: style,
        onChanged: onChanged,
        autofocus: autofocus,
        enabled: enabled,
        textInputAction: textInputAction,
        maxLength: _limit,
        buildCounter: _counter,
        obscureText: obscureText,
        enableIMEPersonalizedLearning: false,
        enableSuggestions: false,
        autocorrect: false,
      );
    }
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: decoration,
      style: style,
      onChanged: onChanged,
      autofocus: autofocus,
      enabled: enabled,
      textInputAction: textInputAction,
      maxLength: _limit,
      buildCounter: _counter,
      obscureText: obscureText,
      enableIMEPersonalizedLearning: false,
      enableSuggestions: false,
      autocorrect: false,
    );
  }
}
