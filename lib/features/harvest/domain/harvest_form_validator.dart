enum HarvestQuantityUnit { kg, t }

class HarvestFormValidator {
  const HarvestFormValidator._();

  static const int maxNoteLength = 500;

  static String? validatePlanting(String? plantingId) {
    if (plantingId == null || plantingId.trim().isEmpty) {
      return 'Odaberite sadnju.';
    }
    return null;
  }

  static String? validateHarvestDate(DateTime? harvestedAt) {
    if (harvestedAt == null) {
      return 'Odaberite datum berbe.';
    }
    return null;
  }

  static double? parseNumber(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  static String? validateQuantity(String? rawQuantity, HarvestQuantityUnit unit) {
    final parsed = parseNumber(rawQuantity);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Unesite ispravnu količinu.';
    }
    if (parsed <= 0) {
      return 'Količina mora biti veća od 0.';
    }
    return null;
  }

  static double? toKilograms(String? rawQuantity, HarvestQuantityUnit unit) {
    final parsed = parseNumber(rawQuantity);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed <= 0) {
      return null;
    }
    switch (unit) {
      case HarvestQuantityUnit.kg:
        return parsed;
      case HarvestQuantityUnit.t:
        return parsed * 1000;
    }
  }

  static String formatFromKilograms(double quantityKg, HarvestQuantityUnit unit) {
    final value = unit == HarvestQuantityUnit.t ? quantityKg / 1000 : quantityKg;
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  static String? validateNote(String? note) {
    if (note != null && note.trim().length > maxNoteLength) {
      return 'Napomena može imati najviše $maxNoteLength znakova.';
    }
    return null;
  }
}
