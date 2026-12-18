import 'package:hive_flutter/hive_flutter.dart';

import '../models/pembacaan_sensor.dart';

class HiveHelper {
  HiveHelper._();
  static final HiveHelper instance = HiveHelper._();
  static const String boxName = 'pembacaanSensorBox';
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(PembacaanSensorAdapter());
    }
    if (!Hive.isBoxOpen(boxName)) {
      await Hive.openBox<PembacaanSensor>(boxName);
    }
    _initialized = true;
  }

  Box<PembacaanSensor> get box => Hive.box<PembacaanSensor>(boxName);

  Future<void> create(PembacaanSensor row) => box.put(row.id, row);

  Future<List<PembacaanSensor>> readAll() async {
    final rows = box.values.toList();
    rows.sort(
      (a, b) => DateTime.parse(b.waktu).compareTo(DateTime.parse(a.waktu)),
    );
    return rows;
  }

  Future<bool> updateValue(String id, double value) async {
    final row = box.get(id);
    if (row == null) return false;
    row.nilai = value;
    await box.put(id, row);
    return true;
  }

  Future<void> delete(String id) => box.delete(id);
}
