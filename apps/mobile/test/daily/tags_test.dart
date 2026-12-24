// 009 tags: parsing, composing and recent tags. Synthetic notes only.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/daily/application/tags.dart';

void main() {
  test('tags come from #words in any script; text keeps the rest', () {
    const note = 'Lunch with team #Work #ร้านป้า #work x#no';
    expect(tagsOf(note), ['work', 'ร้านป้า']);
    expect(noteText(note), 'Lunch with team x#no');
    expect(tagsOf(null), isEmpty);
    expect(noteText('#only'), isNull);
  });

  test('compose stores text then tags and parses back', () {
    final note = composeNote('  Coffee  ', ['work', 'work', 'ร้านป้า']);
    expect(note, 'Coffee #work #ร้านป้า');
    expect(tagsOf(note), ['work', 'ร้านป้า']);
    expect(noteText(note), 'Coffee');
    expect(composeNote('', []), isNull);
    expect(composeNote('', ['trip']), '#trip');
  });

  test('typed tags are normalised or refused', () {
    expect(normalTag('#Trip'), 'trip');
    expect(normalTag(' a b '), 'ab');
    expect(normalTag('ทริป'), 'ทริป');
    expect(normalTag('a.b'), isNull);
    expect(normalTag('#'), isNull);
  });

  test('recent tags are newest first without repeats', () {
    expect(recentTags(['#b #a', null, '#c #b', '#d'], limit: 3), [
      'b',
      'a',
      'c',
    ]);
  });
}
