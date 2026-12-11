import 'package:agri_smart_guide/features/soil/domain/soil_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SoilValidators.parseNumber', () {
    test('accepts comma and dot as decimal separator', () {
      expect(SoilValidators.parseNumber(' 6,5 '), 6.5);
      expect(SoilValidators.parseNumber('6.5'), 6.5);
    });

    test('returns null for missing or invalid input', () {
      expect(SoilValidators.parseNumber(null), isNull);
      expect(SoilValidators.parseNumber('abc'), isNull);
    });
  });

  group('SoilValidators.ph', () {
    test('accepts inclusive bounds', () {
      expect(SoilValidators.ph('0'), isNull);
      expect(SoilValidators.ph('14'), isNull);
    });

    test('rejects empty, invalid and out of range values', () {
      expect(SoilValidators.ph(' '), 'Unesite pH vrijednost tla.');
      expect(SoilValidators.ph('x'), 'Unesite valjanu pH vrijednost.');
      expect(SoilValidators.ph('NaN'), 'Unesite valjanu pH vrijednost.');
      expect(
        SoilValidators.ph('14,1'),
        'pH vrijednost mora biti između 0 i 14.',
      );
    });
  });

  group('SoilValidators.moisture', () {
    test('accepts inclusive bounds', () {
      expect(SoilValidators.moisture('0'), isNull);
      expect(SoilValidators.moisture('100'), isNull);
    });

    test('rejects empty, invalid and out of range values', () {
      expect(SoilValidators.moisture(''), 'Unesite vlažnost tla.');
      expect(
        SoilValidators.moisture('x'),
        'Unesite valjanu vrijednost vlažnosti.',
      );
      expect(
        SoilValidators.moisture('-1'),
        'Vlažnost mora biti između 0 i 100 %.',
      );
    });
  });

  test('range checks reject non-finite values', () {
    expect(SoilValidators.isValidPh(double.infinity), isFalse);
    expect(SoilValidators.isValidMoisture(double.nan), isFalse);
  });
}
