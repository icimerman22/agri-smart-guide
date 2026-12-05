import 'package:agri_smart_guide/features/soil/domain/recommendations/decimal_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cijeli broj bez decimala', () {
    expect(formatDecimal(15), '15');
    expect(formatDecimal(0), '0');
    expect(formatDecimal(100), '100');
  });

  test('decimalni zarez i bez suvišnih nula', () {
    expect(formatDecimal(24.5), '24,5');
    expect(formatDecimal(5.80), '5,8');
    expect(formatDecimal(5.55), '5,55');
  });

  test('zaokružuje na dvije decimale', () {
    expect(formatDecimal(5.556), '5,56');
  });

  test('zadržava najmanji broj decimala', () {
    expect(formatDecimal(6, minFractionDigits: 1), '6,0');
    expect(formatDecimal(7.5, minFractionDigits: 1), '7,5');
    expect(formatDecimal(5.55, minFractionDigits: 1), '5,55');
  });
}
