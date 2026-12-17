import 'package:shared_preferences/shared_preferences.dart';

class SensorThreshold {
  const SensorThreshold({required this.waspada, required this.siaga});
  final double waspada;
  final double siaga;
}

class PengaturanHelper {
  PengaturanHelper._();
  static final PengaturanHelper instance = PengaturanHelper._();

  static const Map<String, SensorThreshold> defaults = {
    'ketinggian_air': SensorThreshold(waspada: 100, siaga: 150),
    'pergeseran_tanah': SensorThreshold(waspada: 5, siaga: 10),
    'curah_hujan': SensorThreshold(waspada: 50, siaga: 100),
  };

  String _key(String sensor, String level) => 'ambang_${sensor}_$level';

  Future<SensorThreshold> read(String sensor) async {
    final prefs = await SharedPreferences.getInstance();
    final fallback = defaults[sensor]!;
    return SensorThreshold(
      waspada: prefs.getDouble(_key(sensor, 'waspada')) ?? fallback.waspada,
      siaga: prefs.getDouble(_key(sensor, 'siaga')) ?? fallback.siaga,
    );
  }

  Future<Map<String, SensorThreshold>> readAll() async {
    final result = <String, SensorThreshold>{};
    for (final sensor in defaults.keys) {
      result[sensor] = await read(sensor);
    }
    return result;
  }

  Future<void> save(String sensor, SensorThreshold threshold) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_key(sensor, 'waspada'), threshold.waspada);
    await prefs.setDouble(_key(sensor, 'siaga'), threshold.siaga);
  }
}
