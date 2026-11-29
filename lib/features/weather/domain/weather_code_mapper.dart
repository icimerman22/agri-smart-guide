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
}