/// Offline category suggestions from the user's earlier choices and a bundled
/// merchant list. Merchant text is only compared in memory: it is never sent,
/// logged or stored here.
/// Pure Dart: no Flutter, database or network dependency.
library;

import 'known_merchants.dart';
import 'taxonomy.dart';

/// Lower-cases, drops apostrophes, turns punctuation into single spaces and
/// separates a Thai branch suffix from the merchant name.
String normalizeMerchant(String text) => text
    .toLowerCase()
    .replaceAll(RegExp("['’]"), '')
    .replaceAll('สาขา', ' สาขา ')
    .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), ' ')
    .trim();

/// A category the user chose for a merchant.
final class MerchantChoice {
  const MerchantChoice({required this.merchant, required this.categoryId});

  final String merchant;
  final String categoryId;
}

enum SuggestionSource { priorChoice, knownMerchant }

final class CategorySuggestion {
  const CategorySuggestion(this.categoryId, this.source);

  final String categoryId;
  final SuggestionSource source;
}

/// Suggests an active category for [merchant], or null when unsure.
///
/// [priorChoices] must be oldest first. The latest choice of an active
/// category for the same merchant wins over the bundled list. In the list,
/// names are matched as whole words, and a name found inside a longer match is
/// ignored. Remaining matches in different categories give no suggestion.
CategorySuggestion? suggestCategory(
  String merchant, {
  required Taxonomy<Category> categories,
  Iterable<MerchantChoice> priorChoices = const [],
}) {
  final key = normalizeMerchant(merchant);
  if (key.isEmpty) return null;

  String? chosen;
  for (final choice in priorChoices) {
    if (categories.isActive(choice.categoryId) &&
        normalizeMerchant(choice.merchant) == key) {
      chosen = choice.categoryId;
    }
  }
  if (chosen != null) {
    return CategorySuggestion(chosen, SuggestionSource.priorChoice);
  }

  final padded = ' $key ';
  final found = <({int start, int end, String categoryId})>[];
  for (final MapEntry(key: name, value: categoryId) in knownMerchants.entries) {
    final word = ' $name ';
    var start = padded.indexOf(word);
    while (start >= 0) {
      final end = start + name.length;
      found.add((start: start, end: end, categoryId: categoryId));
      start = padded.indexOf(word, start + 1);
    }
  }
  final matches = {
    for (final match in found)
      if (!found.any(
        (other) =>
            other.start <= match.start &&
            other.end >= match.end &&
            other.end - other.start > match.end - match.start,
      ))
        match.categoryId,
  };
  if (matches.length != 1 || !categories.isActive(matches.single)) return null;
  return CategorySuggestion(matches.single, SuggestionSource.knownMerchant);
}
