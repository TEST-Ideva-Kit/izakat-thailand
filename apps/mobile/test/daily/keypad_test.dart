// 009 US2 acceptance 1: the keypad evaluates + − × ÷ exactly.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/daily/application/keypad.dart';

String type(String keys) =>
    keys.split('').fold('', (text, key) => keypadPress(text, key));

void main() {
  test('100+20 is 120.00', () => expect(keypadValue(type('100+20')), 12000));
  test('× and ÷ bind first', () {
    expect(keypadValue(type('2+3×4')), 1400);
    expect(keypadValue(type('100÷3')), 3333);
    expect(keypadValue(type('200÷3')), 6667);
    expect(keypadValue(type('10−2.5')), 750);
    expect(keypadValue(type('0.1+0.2')), 30);
  });
  test('invalid or non-positive results are null', () {
    expect(keypadValue(''), isNull);
    expect(keypadValue(type('5÷0')), isNull);
    expect(keypadValue(type('5−5')), isNull);
    expect(keypadValue('5+'), isNull);
  });
  test('input stays well-formed', () {
    expect(type('+5'), '5');
    expect(type('5+×2'), '5×2');
    expect(type('1.234'), '1.23');
    expect(type('.5'), '0.5');
    expect(type('007'), '7');
    expect(keypadPress('12', '⌫'), '1');
    expect(keypadPress('12', 'C'), '');
  });
}
