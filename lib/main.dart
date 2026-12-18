import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'helpers/hive_helper.dart';
import 'helpers/pengaturan_helper.dart';
import 'models/pembacaan_sensor.dart';
import 'state/sensor_cubit.dart';
import 'theme/app_theme.dart';
import 'widgets/sensor_card.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveHelper.instance.init();
  await PengaturanHelper.instance.readAll();
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SensorCubit()),
        BlocProvider(create: (_) => ThemeCubit()),
      ],
      child: const SiagaApp(),
    ),
  );
}

class SiagaApp extends StatelessWidget {
  const SiagaApp({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<ThemeCubit, ThemeMode>(
    builder: (context, mode) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Siaga Bencana',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      home: const DashboardPage(),
    ),
  );
}

const sensorNames = <String, String>{
  'ketinggian_air': 'Ketinggian air',
  'pergeseran_tanah': 'Pergeseran tanah',
  'curah_hujan': 'Curah hujan',
};

const sensorLocations = <String, String>{
  'ketinggian_air': 'Pos Sungai Citarum',
  'pergeseran_tanah': 'Pos Lembang',
  'curah_hujan': 'Pos Dayeuhkolot',
};

const sensorIcons = <String, IconData>{
  'ketinggian_air': Icons.water,
  'pergeseran_tanah': Icons.terrain,
  'curah_hujan': Icons.cloud,
};

int _rank(String status) =>
    status == 'Siaga' ? 2 : (status == 'Waspada' ? 1 : 0);

String statusUntuk(double value, SensorThreshold threshold) {
  if (value >= threshold.siaga) return 'Siaga';
  if (value >= threshold.waspada) return 'Waspada';
  return 'Aman';
}

Future<String> statusTerbaru() async {
  final rows = await HiveHelper.instance.readAll();
  final thresholds = await PengaturanHelper.instance.readAll();
  final latest = <String, PembacaanSensor>{};
  for (final row in rows) {
    latest.putIfAbsent(row.jenisSensor, () => row);
  }
  var result = 'Aman';
  for (final entry in latest.entries) {
    final current = statusUntuk(entry.value.nilai, thresholds[entry.key]!);
    if (_rank(current) > _rank(result)) result = current;
  }
  return result;
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<String> _statusFuture;

  @override
  void initState() {
    super.initState();
    _statusFuture = statusTerbaru();
  }

  void _refreshStatus() {
    final future = statusTerbaru();
    setState(() {
      _statusFuture = future;
    });
  }

  Future<void> _saveReadings() async {
    final values = context.read<SensorCubit>().state;
    final now = DateTime.now();
    var offset = 0;
    for (final sensor in sensorNames.keys) {
      final time = now.add(Duration(milliseconds: offset++));
      final id = '${time.microsecondsSinceEpoch}_$sensor';
      await HiveHelper.instance.create(
        PembacaanSensor(
          id: id,
          jenisSensor: sensor,
          nilai: values[sensor]!,
          lokasiPos: sensorLocations[sensor]!,
          waktu: time.toIso8601String(),
        ),
      );
    }
    if (!mounted) return;
    _refreshStatus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tiga pembacaan sensor tersimpan di perangkat.'),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    );
    if (mounted) _refreshStatus();
  }

  Future<void> _openHistory() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const HistoryPage()),
    );
    if (mounted) _refreshStatus();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Siaga Bencana'),
      actions: [
        FutureBuilder<String>(
          future: _statusFuture,
          builder: (context, snapshot) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Chip(
              label: Text(snapshot.data ?? 'Aman'),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Pengaturan ambang batas',
          onPressed: _openSettings,
          icon: const Icon(Icons.tune),
        ),
        IconButton(
          tooltip: 'Ganti tema',
          onPressed: () => context.read<ThemeCubit>().toggle(),
          icon: const Icon(Icons.dark_mode_outlined),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Pemantauan Sensor',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        const Text('Nilai pembacaan untuk pos pemantauan bencana.'),
        const SizedBox(height: 14),
        BlocBuilder<SensorCubit, Map<String, double>>(
          builder: (context, values) => Column(
            children: [
              for (final sensor in sensorNames.keys)
                SensorCard(
                  title: sensorNames[sensor]!,
                  location: sensorLocations[sensor]!,
                  value:
                      '${values[sensor]!.toStringAsFixed(1)} ${sensor == 'ketinggian_air' ? 'cm' : 'mm'}',
                  icon: sensorIcons[sensor]!,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _saveReadings,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Simpan pembacaan terbaru'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _openSettings,
          icon: const Icon(Icons.tune),
          label: const Text('Atur ambang batas'),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _openHistory,
      icon: const Icon(Icons.history),
      label: const Text('Riwayat Sensor'),
    ),
  );
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<PembacaanSensor>> _rows;

  @override
  void initState() {
    super.initState();
    _rows = HiveHelper.instance.readAll();
  }

  void _reload() {
    final future = HiveHelper.instance.readAll();
    setState(() {
      _rows = future;
    });
  }

  Future<void> _edit(PembacaanSensor row) async {
    final input = TextEditingController(text: row.nilai.toString());
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Koreksi nilai sensor'),
        content: TextField(
          controller: input,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Nilai baru'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              double.tryParse(input.text.replaceAll(',', '.')),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (value == null || value < 0) return;
    await HiveHelper.instance.updateValue(row.id, value);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat Sensor')),
    body: FutureBuilder<List<PembacaanSensor>>(
      future: _rows,
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final rows = snapshot.data!;
        return FutureBuilder<Map<String, SensorThreshold>>(
          future: PengaturanHelper.instance.readAll(),
          builder: (context, settings) {
            if (!settings.hasData)
              return const Center(child: CircularProgressIndicator());
            final latest = <String, PembacaanSensor>{};
            for (final row in rows) {
              latest.putIfAbsent(row.jenisSensor, () => row);
            }
            var overall = 'Aman';
            for (final item in latest.entries) {
              final status = statusUntuk(
                item.value.nilai,
                settings.data![item.key]!,
              );
              if (_rank(status) > _rank(overall)) overall = status;
            }
            return Column(
              children: [
                ListTile(
                  title: const Text('Status berdasarkan pembacaan terbaru'),
                  trailing: Chip(label: Text(overall)),
                ),
                Expanded(
                  child: rows.isEmpty
                      ? const Center(
                          child: Text('Belum ada data. Simpan dari dashboard.'),
                        )
                      : ListView.builder(
                          itemCount: rows.length,
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            final threshold = settings.data![row.jenisSensor]!;
                            final state = statusUntuk(row.nilai, threshold);
                            return Dismissible(
                              key: ValueKey(row.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.red.shade100,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: const Icon(Icons.delete_outline),
                              ),
                              onDismissed: (_) async {
                                await HiveHelper.instance.delete(row.id);
                                _reload();
                              },
                              child: Card(
                                child: ListTile(
                                  onTap: () => _edit(row),
                                  leading: const Icon(Icons.sensors),
                                  title: Text(
                                    sensorNames[row.jenisSensor] ??
                                        row.jenisSensor,
                                  ),
                                  subtitle: Text(
                                    '${row.lokasiPos}\n${_formatTime(row.waktu)}\n$state  |  Nilai ${row.nilai.toStringAsFixed(1)}',
                                  ),
                                  isThreeLine: true,
                                  trailing: IconButton(
                                    tooltip: 'Hapus pembacaan',
                                    onPressed: () async {
                                      await HiveHelper.instance.delete(row.id);
                                      if (mounted) _reload();
                                    },
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

String _formatTime(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return value;
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final Map<String, TextEditingController> _warning = {};
  final Map<String, TextEditingController> _alert = {};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final entry in PengaturanHelper.defaults.entries) {
      _warning[entry.key] = TextEditingController(
        text: entry.value.waspada.toString(),
      );
      _alert[entry.key] = TextEditingController(
        text: entry.value.siaga.toString(),
      );
    }
    _load();
  }

  Future<void> _load() async {
    final values = await PengaturanHelper.instance.readAll();
    if (!mounted) return;
    for (final entry in values.entries) {
      _warning[entry.key]!.text = entry.value.waspada.toString();
      _alert[entry.key]!.text = entry.value.siaga.toString();
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final values = <String, SensorThreshold>{};
    for (final sensor in sensorNames.keys) {
      final warning = double.tryParse(
        _warning[sensor]!.text.replaceAll(',', '.'),
      );
      final alert = double.tryParse(_alert[sensor]!.text.replaceAll(',', '.'));
      if (warning == null || alert == null || warning < 0 || alert <= warning) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Isi angka valid. Ambang Siaga harus lebih tinggi dari Waspada.',
            ),
          ),
        );
        return;
      }
      values[sensor] = SensorThreshold(waspada: warning, siaga: alert);
    }
    setState(() => _saving = true);
    for (final entry in values.entries) {
      await PengaturanHelper.instance.save(entry.key, entry.value);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ambang batas tersimpan di perangkat.')),
    );
  }

  @override
  void dispose() {
    for (final controller in [..._warning.values, ..._alert.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pengaturan Ambang Batas')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Atur status Waspada dan Siaga untuk setiap sensor.',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 12),
              for (final sensor in sensorNames.keys)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sensorNames[sensor]!,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _warning[sensor],
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Waspada',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _alert[sensor],
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Siaga',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Menyimpan...' : 'Simpan pengaturan'),
              ),
            ],
          ),
  );
}
