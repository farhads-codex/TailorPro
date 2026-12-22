import 'package:flutter_test/flutter_test.dart';
import 'package:tailorpro/core/roman_normalizer.dart';

void main() {
  test('Ali / Aly / Urdu give the same key', () {
    expect(nameKey('Ali'), 'ali');
    expect(nameKey('Aly'), 'ali');
    expect(nameKey('علی'), 'ali');
  });
  test('Mohammad and Muhammad share key and skeleton', () {
    expect(nameKey('Mohammad'), nameKey('Muhammad'));
    expect(nameSkel('Mohammed'), nameSkel('Muhammad'));
  });
  test('Waqas and Vaqas match', () {
    expect(nameKey('Waqas'), nameKey('Vaqas'));
  });
  test('skeleton is per word', () {
    expect(nameSkel('Mohammad Butt'), 'mhmd bt');
  });
}
