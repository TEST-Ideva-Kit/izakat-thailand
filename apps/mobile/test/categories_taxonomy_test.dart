import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/categories/domain/auto_categorizer.dart';
import 'package:mobile/features/categories/domain/known_merchants.dart';
import 'package:mobile/features/categories/domain/taxonomy.dart';

Taxonomy<T> ok<T extends TaxonomyItem>(TaxonomyResult<T> result) =>
    (result as TaxonomyOk<T>).taxonomy;

TaxonomyError err<T extends TaxonomyItem>(TaxonomyResult<T> result) =>
    (result as TaxonomyFailure<T>).error;

void main() {
  final defaults = defaultCategories();

  test('defaults have icons and names in both languages', () {
    expect(defaults.active, isNotEmpty);
    for (final category in defaults.active) {
      expect(categoryIconKeys, contains(category.iconKey));
      expect(category.nameFor('en'), isNotEmpty);
      expect(category.nameFor('th'), isNotEmpty);
    }
  });

  test('create and rename validate names, IDs and icons', () {
    TaxonomyError create(String name, {String id = 'c1', String? icon}) =>
        err(defaults.create(id: id, name: name, iconKey: icon ?? 'pet'));

    expect(create('   '), TaxonomyError.emptyName);
    expect(create('a\nb'), TaxonomyError.invalidCharacters);
    expect(create('ก' * 41), TaxonomyError.nameTooLong);
    expect(create(' FOOD & drink '), TaxonomyError.duplicateName);
    expect(create('อื่นๆ'), TaxonomyError.duplicateName);
    expect(create('Cats', id: 'bad id'), TaxonomyError.invalidId);
    expect(create('Cats', id: 'food'), TaxonomyError.duplicateId);
    expect(create('Cats', icon: 'nope'), TaxonomyError.unknownIcon);

    final added = ok(defaults.create(id: 'c1', name: 'ก' * 40, iconKey: 'pet'));
    expect(added.active.last.id, 'c1');
    final renamed = ok(added.rename('food', '  Eating   out '));
    expect(renamed.find('food')!.nameFor('th'), 'Eating out');
    expect(
      err(renamed.rename('c1', 'eating out')),
      TaxonomyError.duplicateName,
    );
    expect(err(renamed.rename('none', 'X')), TaxonomyError.unknownItem);
    expect(defaults.find('food')!.nameFor('en'), 'Food & drink');
  });

  test('reorder moves within bounds', () {
    final count = defaults.active.length;
    final moved = ok(defaults.move('food', count - 1));
    expect(moved.active.last.id, 'food');
    expect(moved.active.length, count);
    expect(err(defaults.move('food', count)), TaxonomyError.invalidPosition);
    expect(err(defaults.move('food', -1)), TaxonomyError.invalidPosition);
  });

  test('delete keeps history labels and never reuses IDs', () {
    final deleted = ok(defaults.delete('food'));
    expect(deleted.isActive('food'), isFalse);
    expect(deleted.find('food')!.nameFor('en'), 'Food & drink');
    expect(err(deleted.delete('food')), TaxonomyError.unknownItem);
    expect(
      err(deleted.create(id: 'food', name: 'New', iconKey: 'food')),
      TaxonomyError.duplicateId,
    );
    final reused = ok(
      deleted.create(id: 'c2', name: 'Food & drink', iconKey: 'food'),
    );
    expect(reused.isActive('c2'), isTrue);
  });

  test('tags can be created, renamed, reordered and deleted', () {
    var tags = ok(Taxonomy<Tag>.empty().create(id: 't1', name: 'Trip'));
    tags = ok(tags.create(id: 't2', name: 'Work'));
    expect(
      err(tags.create(id: 't3', name: 'trip')),
      TaxonomyError.duplicateName,
    );
    tags = ok(tags.rename('t1', 'Umrah'));
    tags = ok(tags.move('t2', 0));
    expect(tags.active.map((t) => t.name), ['Work', 'Umrah']);
    tags = ok(tags.delete('t2'));
    expect(tags.active.map((t) => t.id), ['t1']);
  });

  test('bundled merchants are normalized and point at defaults', () {
    for (final entry in knownMerchants.entries) {
      expect(normalizeMerchant(entry.key), entry.key);
      expect(defaults.isActive(entry.value), isTrue);
    }
  });

  test('known merchants match whole words and reject conflicts', () {
    String? suggest(String merchant) =>
        suggestCategory(merchant, categories: defaults)?.categoryId;

    expect(suggest('7-ELEVEN #001'), 'groceries');
    expect(suggest('เซเว่นอีเลฟเว่นสาขาทดสอบ'), 'groceries');
    expect(suggest("McDonald's"), 'food');
    expect(suggest('Grab Food order'), 'food');
    expect(suggest('Grab ride'), 'transport');
    expect(suggest('Grabowski Studio'), isNull);
    expect(suggest('Shopee Netflix'), isNull);
    expect(suggest('Netflix Shopee'), isNull);
    expect(suggest('Grab Food then Grab ride'), isNull);
    expect(suggest('Shopee Lazada'), 'shopping');
    expect(suggest(' -- '), isNull);
  });

  test('latest active prior choice wins', () {
    const choices = [
      MerchantChoice(merchant: 'Starbucks', categoryId: 'travel'),
      MerchantChoice(merchant: 'STARBUCKS!', categoryId: 'other'),
    ];
    final latest = suggestCategory(
      'starbucks',
      categories: defaults,
      priorChoices: choices,
    )!;
    expect(latest.categoryId, 'other');
    expect(latest.source, SuggestionSource.priorChoice);

    final withoutOther = ok(defaults.delete('other'));
    final earlier = suggestCategory(
      'starbucks',
      categories: withoutOther,
      priorChoices: choices,
    )!;
    expect(earlier.categoryId, 'travel');
  });

  test('never suggests a deleted category', () {
    final withoutFood = ok(defaults.delete('food'));
    expect(suggestCategory('KFC', categories: withoutFood), isNull);
  });
}
