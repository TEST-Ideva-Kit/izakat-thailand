/// Versioned supported-slip templates and their registry.
///
/// Recognised text maps to fields only through an explicitly registered
/// template. No match (or more than one) yields no field values. The
/// production registry ships empty until a consented slip corpus exists
/// (spec D-02); tests register clearly synthetic `SYNTHETIC-*` templates.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/time/effective_date.dart';
import 'slip_fields.dart';
import 'slip_parsing.dart';

/// Recognised text, one entry per line, as returned by an on-device engine.
final class OcrText {
  OcrText(Iterable<String> lines) : lines = List.unmodifiable(lines);

  /// Splits engine output into lines.
  factory OcrText.fromText(String text) => OcrText(text.split('\n'));

  final List<String> lines;

  /// The text as stored with the capture item.
  String get text => lines.join('\n');

  @override
  String toString() => 'OcrText(${lines.length} lines)';
}

/// Lines that state a balance are dropped before any field rule runs, so
/// balance text can never become a ledger value (FR-009).
final RegExp _balanceLike = RegExp(
  r'คงเหลือ|balance|available',
  caseSensitive: false,
);

/// One supported slip layout. A template change bumps [version].
abstract interface class SlipTemplate {
  String get id;
  int get version;
  String get displayName;

  bool matches(OcrText text);

  /// Every [SlipField], each `read`, `ambiguous` or `notRead`.
  Map<SlipField, SlipFieldValue> extract(OcrText text);
}

/// How a rule's captured text becomes a field value.
enum SlipValueKind {
  /// A money amount in the template currency (also used for fees).
  amount,

  /// A slip date; see [parseSlipDate].
  date,

  /// Verbatim text, such as a reference or counterparty name.
  text,
}

/// A line rule whose first capture group is the field's source text.
final class SlipFieldRule {
  const SlipFieldRule(this.pattern, this.kind);

  final RegExp pattern;
  final SlipValueKind kind;
}

/// A template declared as line rules. A field is `read` only when exactly
/// one non-balance line matches its rule and the captured text parses.
final class RuleSlipTemplate implements SlipTemplate {
  const RuleSlipTemplate({
    required this.id,
    required this.version,
    required this.displayName,
    required this.currency,
    required this.signature,
    required this.rules,
    this.unambiguousDates = false,
  });

  @override
  final String id;
  @override
  final int version;
  @override
  final String displayName;

  /// The currency every amount on this layout is in.
  final Currency currency;

  /// Patterns that must each match some line for the template to apply.
  final List<RegExp> signature;

  final Map<SlipField, SlipFieldRule> rules;

  /// True when the layout's dates have a single documented field order and
  /// calendar, so a single valid reading may resolve without confirmation.
  final bool unambiguousDates;

  @override
  bool matches(OcrText text) =>
      signature.isNotEmpty &&
      signature.every((p) => text.lines.any((line) => p.hasMatch(line)));

  @override
  Map<SlipField, SlipFieldValue> extract(OcrText text) {
    final lines = text.lines
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && !_balanceLike.hasMatch(line))
        .toList();
    final fields = <SlipField, SlipFieldValue>{
      for (final field in SlipField.values) field: const FieldNotRead(),
    };
    for (final MapEntry(key: field, value: rule) in rules.entries) {
      final captured = <String>{
        for (final line in lines)
          if (rule.pattern.firstMatch(line)?.group(1)?.trim() case final text?
              when text.isNotEmpty)
            text,
      };
      // No match, or conflicting matches, is not an exact read.
      if (captured.length != 1) continue;
      final source = captured.single;
      switch (rule.kind) {
        case SlipValueKind.amount:
          final parsed = parseSlipAmount(source, currency);
          if (parsed == null) continue;
          fields[field] = FieldRead(
            parsed.amount.toDecimalString(),
            sourceText: source,
          );
          final marker = parsed.currencyMarker;
          if (field == SlipField.amount && marker != null) {
            fields[SlipField.currency] = FieldRead(
              currency.code,
              sourceText: marker,
            );
          }
        case SlipValueKind.date:
          fields[field] = switch (parseSlipDate(
            source,
            unambiguousFormat: unambiguousDates,
          )) {
            DateResolved(:final candidate) => FieldRead(
              candidate.date.toIso(),
              sourceText: source,
            ),
            DateRequiresConfirmation(:final candidates) => FieldAmbiguous(
              List.unmodifiable(candidates.map((c) => c.date.toIso())),
              sourceText: source,
            ),
            DateInvalid() => const FieldNotRead(),
          };
        case SlipValueKind.text:
          fields[field] = FieldRead(source, sourceText: source);
      }
    }
    return Map.unmodifiable(fields);
  }
}

/// The fields extracted from one text and the template that produced them.
final class SlipExtraction {
  const SlipExtraction._(this.template, this.fields);

  final SlipTemplate? template;
  final Map<SlipField, SlipFieldValue> fields;

  bool get matched => template != null;
  String? get templateId => template?.id;
  int? get templateVersion => template?.version;
}

/// The explicit, versioned set of supported templates.
final class SlipTemplateRegistry {
  /// Throws [ArgumentError] for duplicate template IDs or a nonpositive
  /// version, which are programming errors in the bundled list.
  SlipTemplateRegistry(Iterable<SlipTemplate> templates)
    : templates = List.unmodifiable(templates) {
    final ids = <String>{};
    for (final template in this.templates) {
      if (!ids.add(template.id) || template.version < 1) {
        throw ArgumentError.value(template.id, 'templates', 'invalid entry');
      }
    }
  }

  /// The production registry: empty until the supported-slip corpus decision
  /// (D-02), so every slip is unsupported and filled in by hand.
  static final SlipTemplateRegistry production = SlipTemplateRegistry(const []);

  final List<SlipTemplate> templates;

  /// Extracts fields with the single matching template. No match, or more
  /// than one, yields every field `notRead`.
  SlipExtraction extract(OcrText text) {
    final matching = templates.where((t) => t.matches(text)).toList();
    if (matching.length != 1) {
      return SlipExtraction._(null, {
        for (final field in SlipField.values) field: const FieldNotRead(),
      });
    }
    final template = matching.single;
    final extracted = template.extract(text);
    return SlipExtraction._(template, {
      for (final field in SlipField.values)
        field: extracted[field] ?? const FieldNotRead(),
    });
  }
}
