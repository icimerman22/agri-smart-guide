import 'package:flutter_test/flutter_test.dart';
import 'package:agri_smart_guide/features/harvest/domain/harvest_form_validator.dart';

void main() {
  group('HarvestFormValidator.validatePlanting', () {
    test('returns error when null, empty, or whitespace', () {
      expect(HarvestFormValidator.validatePlanting(null), isNotNull);
      expect(HarvestFormValidator.validatePlanting(''), isNotNull);
      expect(HarvestFormValidator.validatePlanting('   '), isNotNull);
    });

    test('returns null when plantingId is valid', () {
      expect(HarvestFormValidator.validatePlanting('planting_1'), isNull);
    });
  });

  group('HarvestFormValidator.validateHarvestDate', () {
    test('returns error when date is null', () {
      expect(HarvestFormValidator.validateHarvestDate(null), isNotNull);
    });

    test('returns null when date is provided', () {
      expect(
        HarvestFormValidator.validateHarvestDate(DateTime(2026, 7, 15)),
        isNull,
      );
    });
  });

  group('HarvestFormValidator.validateQuantity and toKilograms', () {
    test('accepts comma and dot decimal separators', () {
      expect(
        HarvestFormValidator.validateQuantity('12,5', HarvestQuantityUnit.kg),
        isNull,
      );
      expect(
        HarvestFormValidator.toKilograms('12,5', HarvestQuantityUnit.kg),
        12.5,
      );
      expect(
        HarvestFormValidator.toKilograms('1.25', HarvestQuantityUnit.t),
        1250.0,
      );
    });

    test('rejects missing, non-numeric, zero, or negative values', () {
      expect(
        HarvestFormValidator.validateQuantity('', HarvestQuantityUnit.kg),
        isNotNull,
      );
      expect(
        HarvestFormValidator.validateQuantity('abc', HarvestQuantityUnit.kg),
        isNotNull,
      );
      expect(
        HarvestFormValidator.validateQuantity('0', HarvestQuantityUnit.kg),
        isNotNull,
      );
      expect(
        HarvestFormValidator.validateQuantity('-5', HarvestQuantityUnit.t),
        isNotNull,
      );
      expect(
        HarvestFormValidator.toKilograms('0', HarvestQuantityUnit.kg),
        isNull,
      );
    });

    test('formats kilograms back to kg and t cleanly', () {
      expect(
        HarvestFormValidator.formatFromKilograms(2500, HarvestQuantityUnit.t),
        '2.5',
      );
      expect(
        HarvestFormValidator.formatFromKilograms(450, HarvestQuantityUnit.kg),
        '450',
      );
    });
  });

  group('HarvestFormValidator.validateNote', () {
    test('allows empty or up to maxNoteLength characters', () {
      expect(HarvestFormValidator.validateNote(''), isNull);
      expect(HarvestFormValidator.validateNote(null), isNull);
      expect(
        HarvestFormValidator.validateNote(
          'a' * HarvestFormValidator.maxNoteLength,
        ),
        isNull,
      );
    });

    test('rejects notes longer than maxNoteLength', () {
      expect(
        HarvestFormValidator.validateNote(
          'a' * (HarvestFormValidator.maxNoteLength + 1),
        ),
        isNotNull,
      );
    });
  });
}
