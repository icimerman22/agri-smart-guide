import 'package:agri_smart_guide/features/weather/domain/weather_code_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WeatherCodeMapper', () {
    test('vraća odgovarajući opis na hrvatskom za poznate WMO kodove', () {
      expect(WeatherCodeMapper.describe(0), 'Vedro');
      expect(WeatherCodeMapper.describe(3), 'Oblačno');
      expect(WeatherCodeMapper.describe(61), 'Kiša');
      expect(WeatherCodeMapper.describe(95), 'Grmljavinsko nevrijeme');
    });

    test('vraća zadani opis za nepoznati kod', () {
      expect(WeatherCodeMapper.describe(999), 'Promjenjivo vrijeme');
    });
  });
}
