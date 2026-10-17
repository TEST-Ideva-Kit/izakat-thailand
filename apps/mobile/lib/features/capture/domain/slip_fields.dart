/// Slip fields and their per-field provenance states.
///
/// A field is `read` only when a matched template rule produced it, `notRead`
/// when nothing reliable was read (never a guessed value or zero), `ambiguous`
/// when several readings remain, and `userEntered`/`userCorrected` once the
/// user supplies a value. Values are canonical strings: a decimal amount at
/// the currency's minor-unit precision without grouping (`1250.00`), an
/// ISO-4217 code, an ISO date, or verbatim text.
/// Pure Dart: no Flutter, database or network dependency.
library;

/// The fields a slip template may map. There is deliberately no balance
/// field: balance text on a slip is never mapped to a ledger value (FR-009).
enum SlipField {
  amount('amount'),
  currency('currency'),
  date('date'),
  time('time'),
  reference('reference'),
  counterpartyText('counterparty_text'),
  fee('fee');

  const SlipField(this.storageName);

  /// Stable persisted name (`capture_fields.field`).
  final String storageName;

  /// The field persisted as [name], or null for any unknown name, including
  /// every balance-like name.
  static SlipField? fromStorageName(String name) {
    for (final field in values) {
      if (field.storageName == name) return field;
    }
    return null;
  }
}

/// Provenance of one field value.
enum FieldState { read, notRead, ambiguous, userEntered, userCorrected }

/// The state and value of one slip field. Invalid combinations, such as a
/// `notRead` field with a value, cannot be constructed.
sealed class SlipFieldValue {
  const SlipFieldValue();

  FieldState get state;

  /// The single settled value, or null for `notRead` and `ambiguous`.
  String? get value;

  /// Restores a persisted field; returns null when the parts violate the
  /// field-state rules instead of guessing.
  static SlipFieldValue? restore({
    required FieldState state,
    String? value,
    List<String>? candidates,
    String? originalReadValue,
    String? sourceText,
  }) {
    final hasValue = value != null && value.isNotEmpty;
    if (value != null && value.isEmpty) return null;
    if (state != FieldState.ambiguous && candidates != null) return null;
    if (state != FieldState.userCorrected && originalReadValue != null) {
      return null;
    }
    switch (state) {
      case FieldState.notRead:
        return hasValue || sourceText != null ? null : const FieldNotRead();
      case FieldState.read:
        return hasValue ? FieldRead(value, sourceText: sourceText) : null;
      case FieldState.userEntered:
        return hasValue
            ? FieldUserEntered(value, sourceText: sourceText)
            : null;
      case FieldState.userCorrected:
        if (!hasValue || originalReadValue == null || originalReadValue == '') {
          return null;
        }
        return FieldUserCorrected(
          value,
          originalReadValue: originalReadValue,
          sourceText: sourceText,
        );
      case FieldState.ambiguous:
        if (value != null ||
            candidates == null ||
            candidates.isEmpty ||
            candidates.any((c) => c.isEmpty)) {
          return null;
        }
        return FieldAmbiguous(
          List.unmodifiable(candidates),
          sourceText: sourceText,
        );
    }
  }

  /// The field after the user sets [newValue]. A changed `read` value becomes
  /// `userCorrected` and keeps the original read value; restoring the
  /// original read value returns to `read`.
  SlipFieldValue edit(String newValue);
}

/// Read exactly by a matched template rule.
final class FieldRead extends SlipFieldValue {
  const FieldRead(this.value, {this.sourceText});

  @override
  final String value;

  /// The verbatim OCR span the value came from.
  final String? sourceText;

  @override
  FieldState get state => FieldState.read;

  @override
  SlipFieldValue edit(String newValue) => newValue == value
      ? this
      : FieldUserCorrected(
          newValue,
          originalReadValue: value,
          sourceText: sourceText,
        );

  @override
  bool operator ==(Object other) =>
      other is FieldRead &&
      other.value == value &&
      other.sourceText == sourceText;

  @override
  int get hashCode => Object.hash(FieldState.read, value, sourceText);

  @override
  String toString() => 'FieldRead';
}

/// Nothing was read. Holds no value by construction.
final class FieldNotRead extends SlipFieldValue {
  const FieldNotRead();

  @override
  String? get value => null;

  @override
  FieldState get state => FieldState.notRead;

  @override
  SlipFieldValue edit(String newValue) => FieldUserEntered(newValue);

  @override
  bool operator ==(Object other) => other is FieldNotRead;

  @override
  int get hashCode => FieldState.notRead.hashCode;

  @override
  String toString() => 'FieldNotRead';
}

/// Several readings remain; only an explicit user choice settles it.
final class FieldAmbiguous extends SlipFieldValue {
  const FieldAmbiguous(this.candidates, {this.sourceText});

  /// Canonical candidate values in presentation order.
  final List<String> candidates;
  final String? sourceText;

  @override
  String? get value => null;

  @override
  FieldState get state => FieldState.ambiguous;

  /// Choosing one reading, or typing another, is a user-entered value.
  @override
  SlipFieldValue edit(String newValue) =>
      FieldUserEntered(newValue, sourceText: sourceText);

  @override
  bool operator ==(Object other) =>
      other is FieldAmbiguous &&
      other.sourceText == sourceText &&
      _sameList(other.candidates, candidates);

  @override
  int get hashCode =>
      Object.hash(FieldState.ambiguous, Object.hashAll(candidates), sourceText);

  @override
  String toString() => 'FieldAmbiguous(${candidates.length})';
}

/// Supplied by the user for a field that had no single read value.
final class FieldUserEntered extends SlipFieldValue {
  const FieldUserEntered(this.value, {this.sourceText});

  @override
  final String value;
  final String? sourceText;

  @override
  FieldState get state => FieldState.userEntered;

  @override
  SlipFieldValue edit(String newValue) =>
      FieldUserEntered(newValue, sourceText: sourceText);

  @override
  bool operator ==(Object other) =>
      other is FieldUserEntered &&
      other.value == value &&
      other.sourceText == sourceText;

  @override
  int get hashCode => Object.hash(FieldState.userEntered, value, sourceText);

  @override
  String toString() => 'FieldUserEntered';
}

/// A read value the user replaced; the original read value is kept.
final class FieldUserCorrected extends SlipFieldValue {
  const FieldUserCorrected(
    this.value, {
    required this.originalReadValue,
    this.sourceText,
  });

  @override
  final String value;
  final String originalReadValue;
  final String? sourceText;

  @override
  FieldState get state => FieldState.userCorrected;

  @override
  SlipFieldValue edit(String newValue) => newValue == originalReadValue
      ? FieldRead(originalReadValue, sourceText: sourceText)
      : FieldUserCorrected(
          newValue,
          originalReadValue: originalReadValue,
          sourceText: sourceText,
        );

  @override
  bool operator ==(Object other) =>
      other is FieldUserCorrected &&
      other.value == value &&
      other.originalReadValue == originalReadValue &&
      other.sourceText == sourceText;

  @override
  int get hashCode => Object.hash(
    FieldState.userCorrected,
    value,
    originalReadValue,
    sourceText,
  );

  @override
  String toString() => 'FieldUserCorrected';
}

bool _sameList(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
