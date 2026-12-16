import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/jadwal_service.dart';

/// Daftar kota yang bisa dipilih. Tambahkan kota lain di sini jika perlu.
const List<String> daftarKota = [
  'Jakarta',
  'Bandung',
  'Semarang',
  'Yogyakarta',
  'Surakarta',
  'Surabaya',
  'Malang',
  'Cirebon',
  'Bogor',
  'Medan',
  'Banda Aceh',
  'Padang',
  'Pekanbaru',
  'Palembang',
  'Bandar Lampung',
  'Pontianak',
  'Banjarmasin',
  'Balikpapan',
  'Makassar',
  'Manado',
  'Denpasar',
  'Mataram',
  'Kupang',
  'Ambon',
  'Jayapura',
];

class JadwalSholatPage extends StatefulWidget {
  const JadwalSholatPage({super.key});

  @override
  State<JadwalSholatPage> createState() => _JadwalSholatPageState();
}

class _JadwalSholatPageState extends State<JadwalSholatPage> {
  String _kota = 'Jakarta';
  JadwalSholat? _jadwal;
  bool _memuat = true;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    final prefs = await SharedPreferences.getInstance();
    final tersimpan = prefs.getString('kota');
    if (tersimpan != null && daftarKota.contains(tersimpan)) {
      _kota = tersimpan;
    }
    await _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      final hasil = await JadwalService.ambil(_kota);
      if (!mounted) return;
      setState(() {
        _jadwal = hasil;
        _memuat = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pesanError =
            'Jadwal tidak dapat dimuat. Periksa koneksi internet Anda lalu coba lagi.';
        _memuat = false;
      });
    }
  }

  Future<void> _gantiKota(String? kota) async {
    if (kota == null || kota == _kota) return;
    setState(() => _kota = kota);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kota', kota);
    await _muat();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Sholat')),
      body: RefreshIndicator(
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(Icons.location_on, color: tema.colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        underline: const SizedBox.shrink(),
                        value: _kota,
                        items: daftarKota
                            .map(
                              (k) => DropdownMenuItem(value: k, child: Text(k)),
                            )
                            .toList(),
                        onChanged: _gantiKota,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _isi(tema),
          ],
        ),
      ),
    );
  }

  Widget _isi(ThemeData tema) {
    if (_memuat) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_pesanError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(Icons.wifi_off, size: 48, color: tema.colorScheme.error),
            const SizedBox(height: 12),
            Text(_pesanError!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _muat,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    final j = _jadwal!;
    final baris = <(String, String, IconData)>[
      ('Subuh', j.subuh, Icons.nights_stay),
      ('Terbit', j.terbit, Icons.wb_twilight),
      ('Dzuhur', j.dzuhur, Icons.wb_sunny),
      ('Ashar', j.ashar, Icons.wb_sunny_outlined),
      ('Maghrib', j.maghrib, Icons.wb_twilight),
      ('Isya', j.isya, Icons.dark_mode),
    ];

    return Column(
      children: [
        Card(
          color: tema.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        j.tanggalMasehi,
                        style: tema.textTheme.titleMedium?.copyWith(
                          color: tema.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        j.tanggalHijriah,
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: tema.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.mosque,
                  size: 36,
                  color: tema.colorScheme.onPrimaryContainer,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (final b in baris)
                ListTile(
                  leading: Icon(b.$3, color: tema.colorScheme.primary),
                  title: Text(b.$1),
                  trailing: Text(
                    b.$2,
                    style: tema.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Sumber: Aladhan API (metode Kemenag RI). Waktu mengikuti zona waktu kota yang dipilih. '
          'Tarik ke bawah untuk memuat ulang.',
          style: tema.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
