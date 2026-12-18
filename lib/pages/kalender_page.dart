import 'package:flutter/material.dart';

import '../services/hijri_service.dart';
import '../services/pengaturan_service.dart';
import '../services/tanggal.dart';

/// Kalender Masehi dengan tanggal Hijriah (dihitung offline, perkiraan).
class KalenderPage extends StatefulWidget {
  const KalenderPage({super.key});

  @override
  State<KalenderPage> createState() => _KalenderPageState();
}

class _KalenderPageState extends State<KalenderPage> {
  late int _tahun;
  late int _bulan;

  static const List<String> _hari = [
    'Min',
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
  ];

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _tahun = n.year;
    _bulan = n.month;
  }

  void _geser(int arah) {
    setState(() {
      _bulan += arah;
      if (_bulan > 12) {
        _bulan = 1;
        _tahun += 1;
      }
      if (_bulan < 1) {
        _bulan = 12;
        _tahun -= 1;
      }
    });
  }

  void _hariIni() {
    final n = DateTime.now();
    setState(() {
      _tahun = n.year;
      _bulan = n.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender'),
        actions: [
          TextButton(onPressed: _hariIni, child: const Text('Hari ini')),
        ],
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: PengaturanService.koreksiHijriah,
        builder: (context, koreksi, _) => _isi(context, koreksi),
      ),
    );
  }

  Widget _isi(BuildContext context, int koreksi) {
    final tema = Theme.of(context);
    final jumlahHari = DateTime(_tahun, _bulan + 1, 0).day;
    final geser = DateTime(_tahun, _bulan, 1).weekday % 7; // Minggu = 0
    final sekarang = DateTime.now();

    final awal = HijriService.dariMasehi(_tahun, _bulan, 1, koreksi: koreksi);
    final akhir =
        HijriService.dariMasehi(_tahun, _bulan, jumlahHari, koreksi: koreksi);
    final rentang = awal.bulan == akhir.bulan && awal.tahun == akhir.tahun
        ? '${awal.namaBulan} ${awal.tahun} H'
        : '${awal.namaBulan} ${awal.tahun} - ${akhir.namaBulan} ${akhir.tahun} H';

    final sel = <Widget>[];
    for (var i = 0; i < geser; i++) {
      sel.add(const SizedBox.shrink());
    }
    final besar = <String>[];

    for (var d = 1; d <= jumlahHari; d++) {
      final h = HijriService.dariMasehi(_tahun, _bulan, d, koreksi: koreksi);
      final nama = HijriService.hariBesar(h);
      final hariIni = d == sekarang.day &&
          _bulan == sekarang.month &&
          _tahun == sekarang.year;
      if (nama != null) {
        besar.add('$d ${namaBulanMasehi[_bulan - 1]} - ${h.teks}: $nama');
      }

      sel.add(
        Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: hariIni
                ? tema.colorScheme.primary
                : (nama != null ? tema.colorScheme.tertiaryContainer : null),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$d',
                style: tema.textTheme.titleMedium?.copyWith(
                  color: hariIni ? tema.colorScheme.onPrimary : null,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${h.hari}',
                style: tema.textTheme.labelSmall?.copyWith(
                  color: hariIni
                      ? tema.colorScheme.onPrimary
                      : tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Bulan sebelumnya',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _geser(-1),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${namaBulanMasehi[_bulan - 1]} $_tahun',
                    style: tema.textTheme.titleLarge,
                  ),
                  Text(rentang, style: tema.textTheme.bodySmall),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _geser(1),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final h in _hari)
              Expanded(
                child: Center(
                  child: Text(
                    h,
                    style: tema.textTheme.labelMedium?.copyWith(
                      color: tema.colorScheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.85,
          children: sel,
        ),
        const SizedBox(height: 16),
        Text('Hari besar Islam bulan ini', style: tema.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (besar.isEmpty)
          Text('Tidak ada.', style: tema.textTheme.bodyMedium)
        else
          for (final b in besar)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.star, size: 18, color: tema.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(b)),
                ],
              ),
            ),
        const SizedBox(height: 16),
        Text(
          'Angka kecil adalah tanggal Hijriah. Tanggal Hijriah dihitung '
          'otomatis tanpa internet sehingga bisa berbeda 1-2 hari dari '
          'penetapan resmi pemerintah atau PBNU. Geser dengan pilihan '
          '"Koreksi tanggal Hijriah" di menu Pengaturan.',
          style: tema.textTheme.bodySmall,
        ),
      ],
    );
  }
}
