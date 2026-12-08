/// WMO kodovi vremena koje koristi više pravila preporuka.
abstract final class WeatherCodes {
  /// Grmljavinsko nevrijeme.
  static const Set<int> thunderstorm = {95, 96, 99};

  /// Snijeg i snježni pljuskovi.
  static const Set<int> snow = {71, 73, 75, 77, 85, 86};
}
