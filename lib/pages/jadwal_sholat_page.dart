import 'package:flutter/material.dart';

import '../services/hijri_service.dart';
import '../services/lokasi_service.dart';
import '../services/jadwal_service.dart';
import '../services/pengaturan_service.dart';
import '../services/tanggal.dart';
import 'lokasi_ui.dart';

class JadwalSholatPage extends StatefulWidget {
  const JadwalSholatPage({super.key});

  @override
  State<JadwalSholatPage> createState() => _JadwalSholatPageState();
}

class _JadwalSholatPageState extends State<JadwalSholatPage> {
  JadwalHari? _jadwal;
  bool _memuat = true;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    PengaturanService.lokasi.addListener(_lokasiBerubah);
    _muat();
  }

  @override
  void dispose() {
    PengaturanService.lokasi.removeListener(_lokasiBerubah);
    super.dispose();
  }

  void _lokasiBerubah() {
    _muat();
  }

  Future<void> _muat({bool paksa = false}) async {
    final lokasi = PengaturanService.lokasi.value;
    if (lokasi == null) {
      setState(() {
        _jadwal = null;
        _memuat = false;
        _pesanError = null;
      });
      return;
    }
    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      final hasil = await JadwalService.ambilHariIni(lokasi, paksa: paksa);
      if (!mounted) {
        return;
      }
      setState(() {
        _jadwal = hasil;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _pesanError =
            'Jadwal tidak dapat dimuat. Periksa koneksi internet Anda lalu coba lagi.\n\nRincian: $e';
        _memuat = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Sholat')),
      body: RefreshIndicator(
        onRefresh: () => _muat(paksa: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            ValueListenableBuilder<LokasiSholat?>(
              valueListenable: PengaturanService.lokasi,
              builder: (context, lokasi, _) {
                if (lokasi == null) {
                  return const KartuIzinLokasi();
                }
                return Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.location_on,
                      color: tema.colorScheme.primary,
                    ),
                    title: Text(lokasi.nama),
                    subtitle: const Text('Lokasi HP Anda'),
                    trailing: ValueListenableBuilder<bool>(
                      valueListenable: LokasiService.sedangMencari,
                      builder: (context, mencari, _) {
                        if (mencari) {
                          return const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          );
                        }
                        return IconButton(
                          tooltip: 'Perbarui lokasi',
                          icon: const Icon(Icons.my_location),
                          onPressed: () => cariLokasiDenganPesan(context),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _isi(tema),
          ],
        ),
      ),
    );
  }

  Widget _isi(ThemeData tema) {
    if (PengaturanService.lokasi.value == null) {
      return const SizedBox.shrink();
    }
    if (_memuat && _jadwal == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_pesanError != null && _jadwal == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(Icons.wifi_off, size: 48, color: tema.colorScheme.error),
            const SizedBox(height: 12),
            Text(_pesanError!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _muat(paksa: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    final h = _jadwal!.hariIni;
    final hijri = HijriService.dariMasehi(
      h.tahun,
      h.bulan,
      h.hari,
      koreksi: PengaturanService.koreksiHijriah.value,
    );
    final baris = <(String, String, IconData)>[
      ('Subuh', h.subuh, Icons.nights_stay),
      ('Terbit', h.terbit, Icons.wb_twilight),
      ('Dzuhur', h.dzuhur, Icons.wb_sunny),
      ('Ashar', h.ashar, Icons.wb_sunny_outlined),
      ('Maghrib', h.maghrib, Icons.wb_twilight),
      ('Isya', h.isya, Icons.dark_mode),
    ];
    final singkat = JadwalService.singkatanZona(h.zona);

    return Column(
      children: [
        if (_memuat) const LinearProgressIndicator(),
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
                        tanggalPanjang(h.tahun, h.bulan, h.hari),
                        style: tema.textTheme.titleMedium?.copyWith(
                          color: tema.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hijri.teks,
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
                    '${b.$2} $singkat',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Sumber: Aladhan API (metode Kemenag RI). Waktu dihitung dari lokasi '
          'HP dan mengikuti zona waktunya. Tarik ke bawah untuk memuat ulang. '
          'Atur pengingat sholat di menu Pengaturan.',
          style: tema.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
