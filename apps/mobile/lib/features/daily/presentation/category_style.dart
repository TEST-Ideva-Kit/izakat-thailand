/// Icon and pastel tint per category (009 FR-005). Built-in categories have
/// fixed IDs; user categories get a generic icon and a stable tint.
library;

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/data/draft_repository.dart';

final class CategoryStyle {
  const CategoryStyle(this.icon, this.tint);

  final IconData icon;
  final Color tint;
}

/// Built-in category IDs, seeded through `LedgerService.saveCategory`.
/// The value is the ARB-free fallback name (shown names come from ARB).
const builtInCategoryIcons = <String, IconData>{
  'cat-food': Icons.restaurant,
  'cat-transport': Icons.directions_bus,
  'cat-shopping': Icons.shopping_bag_outlined,
  'cat-bills': Icons.receipt_long,
  'cat-health': Icons.local_hospital_outlined,
  'cat-family': Icons.family_restroom,
  'cat-sadaqah': Icons.volunteer_activism_outlined,
  'cat-salary': Icons.payments_outlined,
  'cat-other': Icons.category_outlined,
};

CategoryStyle categoryStyle(String? id) {
  if (id == null) {
    return const CategoryStyle(Icons.swap_vert, Color(0xFFB7DFF5));
  }
  final ids = builtInCategoryIcons.keys.toList();
  final index = ids.indexOf(id);
  final tint =
      AppColors.tints[(index >= 0
              ? index
              : id.codeUnits.fold(0, (a, b) => a + b)) %
          AppColors.tints.length];
  return CategoryStyle(builtInCategoryIcons[id] ?? Icons.label_outline, tint);
}

String builtInCategoryName(AppLocalizations l10n, String id) => switch (id) {
  'cat-food' => l10n.dailyCategoryFood,
  'cat-transport' => l10n.dailyCategoryTransport,
  'cat-shopping' => l10n.dailyCategoryShopping,
  'cat-bills' => l10n.dailyCategoryBills,
  'cat-health' => l10n.dailyCategoryHealth,
  'cat-family' => l10n.dailyCategoryFamily,
  'cat-sadaqah' => l10n.dailyCategorySadaqah,
  'cat-salary' => l10n.dailyCategorySalary,
  _ => l10n.dailyCategoryOther,
};

/// Built-in categories follow the app language; user categories keep
/// their own names.
String categoryName(AppLocalizations l10n, CategoryLabel c) =>
    builtInCategoryIcons.containsKey(c.id)
    ? builtInCategoryName(l10n, c.id)
    : c.name;
