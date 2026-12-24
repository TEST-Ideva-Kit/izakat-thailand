/// User-managed categories and tags.
///
/// Deleting only marks an item: its ID and name stay resolvable, so existing
/// records and budgets are never rewritten.
/// Pure Dart: no Flutter, database or network dependency.
library;

import '../../ledger/domain/ledger_models.dart';

/// Longest accepted name, in Unicode code points.
const int maxTaxonomyNameLength = 40;

/// Icon keys a category may use; the UI maps each one to an icon.
const Set<String> categoryIconKeys = {
  'food',
  'groceries',
  'transport',
  'housing',
  'utilities',
  'shopping',
  'health',
  'education',
  'entertainment',
  'travel',
  'donation',
  'other',
  'family',
  'pet',
  'work',
  'gift',
};

enum TaxonomyError {
  emptyName,
  nameTooLong,
  invalidCharacters,
  duplicateName,
  invalidId,
  duplicateId,
  unknownIcon,
  unknownItem,
  invalidPosition,
}

sealed class TaxonomyItem {
  const TaxonomyItem._(this.id, {this.customName, this.isDeleted = false});

  final String id;

  /// The name the user typed; null for a default that was never renamed.
  final String? customName;
  final bool isDeleted;

  /// Every name the item is currently shown as, across languages.
  List<String> get names;

  TaxonomyItem _copy({String? customName, bool? isDeleted});
}

final class Category extends TaxonomyItem {
  const Category._(
    super.id,
    this.iconKey, {
    this.defaultNameEn,
    this.defaultNameTh,
    super.customName,
    super.isDeleted,
  }) : super._();

  final String iconKey;
  final String? defaultNameEn;
  final String? defaultNameTh;

  /// The name to show for a `th` or `en` [languageCode].
  String nameFor(String languageCode) =>
      customName ??
      (languageCode == 'th' ? defaultNameTh : defaultNameEn) ??
      '';

  @override
  List<String> get names {
    final custom = customName;
    if (custom != null) return [custom];
    return [?defaultNameEn, ?defaultNameTh];
  }

  @override
  Category _copy({String? customName, bool? isDeleted}) => Category._(
    id,
    iconKey,
    defaultNameEn: defaultNameEn,
    defaultNameTh: defaultNameTh,
    customName: customName ?? this.customName,
    isDeleted: isDeleted ?? this.isDeleted,
  );
}

final class Tag extends TaxonomyItem {
  const Tag._(super.id, {super.customName, super.isDeleted}) : super._();

  String get name => customName ?? '';

  @override
  List<String> get names => [name];

  @override
  Tag _copy({String? customName, bool? isDeleted}) => Tag._(
    id,
    customName: customName ?? this.customName,
    isDeleted: isDeleted ?? this.isDeleted,
  );
}

sealed class TaxonomyResult<T extends TaxonomyItem> {
  const TaxonomyResult();
}

final class TaxonomyOk<T extends TaxonomyItem> extends TaxonomyResult<T> {
  const TaxonomyOk(this.taxonomy);

  final Taxonomy<T> taxonomy;
}

final class TaxonomyFailure<T extends TaxonomyItem> extends TaxonomyResult<T> {
  const TaxonomyFailure(this.error);

  final TaxonomyError error;
}

/// An immutable, ordered list of categories or of tags.
final class Taxonomy<T extends TaxonomyItem> {
  Taxonomy._(Iterable<T> items) : _items = List.unmodifiable(items);

  Taxonomy.empty() : this._(const []);

  final List<T> _items;

  /// Items not deleted, in the user's order.
  List<T> get active => List.unmodifiable(_items.where((i) => !i.isDeleted));

  /// Any item, including a deleted one, so history can still be labelled.
  T? find(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  bool isActive(String id) => find(id)?.isDeleted == false;

  TaxonomyResult<T> rename(String id, String name) {
    final item = find(id);
    if (item == null || item.isDeleted) {
      return TaxonomyFailure(TaxonomyError.unknownItem);
    }
    final cleaned = _clean(name);
    final error = _nameError(cleaned, exceptId: id);
    if (error != null) return TaxonomyFailure(error);
    if (item.names.contains(cleaned)) return TaxonomyOk(this);
    return _replace(item._copy(customName: cleaned) as T);
  }

  /// Moves an active item to [position] among the active items.
  TaxonomyResult<T> move(String id, int position) {
    final ordered = active.toList();
    final from = ordered.indexWhere((i) => i.id == id);
    if (from < 0) return TaxonomyFailure(TaxonomyError.unknownItem);
    if (position < 0 || position >= ordered.length) {
      return TaxonomyFailure(TaxonomyError.invalidPosition);
    }
    ordered.insert(position, ordered.removeAt(from));
    return TaxonomyOk(
      Taxonomy._([...ordered, ..._items.where((i) => i.isDeleted)]),
    );
  }

  TaxonomyResult<T> delete(String id) {
    final item = find(id);
    if (item == null || item.isDeleted) {
      return TaxonomyFailure(TaxonomyError.unknownItem);
    }
    return _replace(item._copy(isDeleted: true) as T);
  }

  TaxonomyResult<T> _replace(T changed) => TaxonomyOk(
    Taxonomy._([for (final i in _items) i.id == changed.id ? changed : i]),
  );

  TaxonomyResult<T> _add(T item) {
    if (!isValidStableId(item.id)) {
      return TaxonomyFailure(TaxonomyError.invalidId);
    }
    // IDs of deleted items are never reused.
    if (find(item.id) != null) {
      return TaxonomyFailure(TaxonomyError.duplicateId);
    }
    final error = _nameError(item.customName ?? '');
    if (error != null) return TaxonomyFailure(error);
    return TaxonomyOk(Taxonomy._([..._items, item]));
  }

  TaxonomyError? _nameError(String name, {String? exceptId}) {
    if (name.isEmpty) return TaxonomyError.emptyName;
    if (_forbidden.hasMatch(name)) return TaxonomyError.invalidCharacters;
    if (name.runes.length > maxTaxonomyNameLength) {
      return TaxonomyError.nameTooLong;
    }
    final key = name.toLowerCase();
    final taken = active.any(
      (i) => i.id != exceptId && i.names.any((n) => n.toLowerCase() == key),
    );
    return taken ? TaxonomyError.duplicateName : null;
  }
}

final RegExp _forbidden = RegExp(
  r'[\u0000-\u001F\u007F-\u009F\u200B\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF]',
);

String _clean(String name) => name.trim().replaceAll(RegExp(' +'), ' ');

extension CategoryCreation on Taxonomy<Category> {
  TaxonomyResult<Category> create({
    required String id,
    required String name,
    required String iconKey,
  }) {
    if (!categoryIconKeys.contains(iconKey)) {
      return TaxonomyFailure(TaxonomyError.unknownIcon);
    }
    return _add(Category._(id, iconKey, customName: _clean(name)));
  }
}

extension TagCreation on Taxonomy<Tag> {
  TaxonomyResult<Tag> create({required String id, required String name}) =>
      _add(Tag._(id, customName: _clean(name)));
}

/// The starting categories. Each ID is also its icon key.
Taxonomy<Category> defaultCategories() => Taxonomy._([
  for (final (id, en, th) in const [
    ('food', 'Food & drink', 'อาหารและเครื่องดื่ม'),
    ('groceries', 'Groceries', 'ของใช้ในบ้าน'),
    ('transport', 'Transport', 'การเดินทาง'),
    ('housing', 'Housing', 'ที่อยู่อาศัย'),
    ('utilities', 'Bills & utilities', 'ค่าน้ำค่าไฟและบิล'),
    ('shopping', 'Shopping', 'ช้อปปิ้ง'),
    ('health', 'Health', 'สุขภาพ'),
    ('education', 'Education', 'การศึกษา'),
    ('entertainment', 'Entertainment', 'ความบันเทิง'),
    ('travel', 'Travel', 'ท่องเที่ยว'),
    ('donation', 'Donations', 'การบริจาค'),
    ('other', 'Other', 'อื่นๆ'),
  ])
    Category._(id, id, defaultNameEn: en, defaultNameTh: th),
]);
