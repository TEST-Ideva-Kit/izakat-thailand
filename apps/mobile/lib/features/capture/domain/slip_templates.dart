/// Versioned supported-slip templates and their registry.
///
/// Recognised text maps to fields only through an explicitly registered
/// template. A bank-specific template takes precedence over the registry's
/// generic fallback; no match, or more than one bank-specific match, yields
/// no field values. The production registry has no bank-specific template
/// until a consented slip corpus exists, and the generic label-based Thai
/// template as its fallback (spec D-02, changed 2026-10-24); tests register
/// clearly synthetic `SYNTHETIC-*` templates.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../../core/money/currency_registry.dart';
import '../../../core/time/effective_date.dart';
import 'generic_slip_template.dart';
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

  /// The trimmed, non-empty lines a field rule may read. Lines that state a
  /// balance are dropped first, so balance text can never become a ledger
  /// value (FR-009).
  List<String> get fieldLines => [
    for (final line in lines)
      if (line.trim() case final trimmed
          when trimmed.isNotEmpty && !_balanceLike.hasMatch(trimmed))
        trimmed,
  ];

  @override
  String toString() => 'OcrText(${lines.length} lines)';
}

/// Balance wording; see [OcrText.fieldLines].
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
    final lines = text.fieldLines;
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
  /// Throws [ArgumentError] for duplicate template IDs (including the
  /// [fallback]'s) or a nonpositive version, which are programming errors in
  /// the bundled list.
  SlipTemplateRegistry(Iterable<SlipTemplate> templates, {this.fallback})
    : templates = List.unmodifiable(templates) {
    final ids = <String>{};
    for (final template in [...this.templates, ?fallback]) {
      if (!ids.add(template.id) || template.version < 1) {
        throw ArgumentError.value(template.id, 'templates', 'invalid entry');
      }
    }
  }

  /// The production registry: no bank-specific template until the
  /// supported-slip corpus decision (D-02), and the generic label-based
  /// Thai template as the fallback (product-owner decision 2026-10-24).
  static final SlipTemplateRegistry production = SlipTemplateRegistry(
    const [],
    fallback: GenericThaiSlipTemplate(CurrencyRegistry.bundled.lookup('THB')!),
  );

  /// Bank-specific templates.
  final List<SlipTemplate> templates;

  /// The generic template, used only when no bank-specific template
  /// matches.
  final SlipTemplate? fallback;

  /// Extracts fields with the single matching bank-specific template, or
  /// else with the [fallback] if it matches. Two or more matching
  /// bank-specific templates are a conflict that the fallback does not
  /// settle; that, or no match at all, yields every field `notRead`.
  SlipExtraction extract(OcrText text) {
    final matching = templates.where((t) => t.matches(text)).toList();
    final template = switch (matching) {
      [final single] => single,
      [] when fallback?.matches(text) ?? false => fallback!,
      _ => null,
    };
    if (template == null) {
      return SlipExtraction._(null, {
        for (final field in SlipField.values) field: const FieldNotRead(),
      });
    }
    final extracted = template.extract(text);
    return SlipExtraction._(template, {
      for (final field in SlipField.values)
        field: extracted[field] ?? const FieldNotRead(),
    });
  }
}

/// A review hint, never a read field. Do not use the folder, account currency
/// or verified labels to infer the currency of an unmarked transfer.
String? suggestedSlipCurrency(
  OcrText text,
  Map<SlipField, SlipFieldValue> fields,
) {
  if (fields[SlipField.currency] is! FieldNotRead ||
      fields[SlipField.amount] is! FieldRead) {
    return null;
  }
  final receipt = composeSaraAm(text.fieldLines.join('\n'));
  if (!_scbName.hasMatch(receipt) ||
      !receipt.contains('สำเร็จ') ||
      !receipt.contains('จาก') ||
      !receipt.contains('ไปยัง') ||
      !(receipt.contains('รหัสอ้างอิง') || receipt.contains('เลขที่รายการ')) ||
      _foreignTransfer.hasMatch(receipt)) {
    return null;
  }
  return 'THB';
}

final _scbName = RegExp(r'(?<![a-z])SCB(?![a-z])', caseSensitive: false);
final _foreignTransfer = RegExp(
  r'[$€£¥₹₩₫₭₱]|ต่างประเทศ|แลกเปลี่ยน|ดอลลาร์|ยูโร|เยน|หยวน|ปอนด์|ริงกิต|'
  r'international|exchange|remittance|\bfx\b|'
  r'(?<![a-z])(?:USD|EUR|GBP|JPY|CNY|RMB|SGD|HKD|MYR|AUD|CAD|CHF|NZD|'
  r'INR|IDR|KRW|VND|LAK|MMK|PHP|KHR|TWD|AED|SAR|BND)(?![a-z])',
  caseSensitive: false,
);
