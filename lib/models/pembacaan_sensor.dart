import 'package:hive/hive.dart';

part 'pembacaan_sensor.g.dart';

@HiveType(typeId: 0)
class PembacaanSensor extends HiveObject {
  PembacaanSensor({
    required this.id,
    required this.jenisSensor,
    required this.nilai,
    required this.lokasiPos,
    required this.waktu,
  });

  @HiveField(0)
  late String id;

  @HiveField(1)
  late String jenisSensor;

  @HiveField(2)
  late double nilai;

  @HiveField(3)
  late String lokasiPos;

  @HiveField(4)
  late String waktu;
}
