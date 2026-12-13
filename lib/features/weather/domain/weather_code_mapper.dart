import 'package:flutter/material.dart';

class WeatherCodeMapper {
  static String describe(int code) {
    switch (code) {
      case 0:
        return 'Vedro';
      case 1:
      case 2:
        return 'Djelomično sunčano';
      case 3:
        return 'Oblačno';
      case 45:
      case 48:
        return 'Magla';
      case 51:
      case 53:
      case 55:
        return 'Rosulja';
      case 61:
      case 63:
      case 65:
        return 'Kiša';
      case 71:
      case 73:
      case 75:
        return 'Snijeg';
      case 80:
      case 81:
      case 82:
        return 'Pljuskovi';
      case 95:
      case 96:
      case 99:
        return 'Grmljavinsko nevrijeme';
      default:
        return 'Promjenjivo vrijeme';
    }
  }

  static IconData iconFor(int code) {
    switch (code) {
      case 0:
        return Icons.wb_sunny;
      case 1:
      case 2:
        return Icons.wb_cloudy;
      case 3:
        return Icons.cloud;
      case 45:
      case 48:
        return Icons.foggy;
      case 51:
      case 53:
      case 55:
      case 61:
      case 63:
      case 65:
      case 80:
      case 81:
      case 82:
        return Icons.grain;
      case 71:
      case 73:
      case 75:
        return Icons.ac_unit;
      case 95:
      case 96:
      case 99:
        return Icons.thunderstorm;
      default:
        return Icons.thermostat;
    }
  }
}
