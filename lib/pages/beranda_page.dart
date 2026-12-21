import 'dart:async';

import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models.dart';
import '../services/data_service.dart';
import '../services/hijri_service.dart';
import '../services/jadwal_service.dart';
import '../services/pengaturan_service.dart';
import '../services/tanggal.dart';
import 'agenda_page.dart';
import 'bacaan_page.dart';
import 'jadwal_sholat_page.dart';
import 'kiblat_page.dart';
import 'lokasi_ui.dart';
import 'lainnya_page.dart';
import 'pencarian_page.dart';
import 'pengumuman_page.dart';
import 'tasbih_page.dart';
import 'video_page.dart';

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  void _buka(BuildContext context, Widget halaman) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => halaman));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final sekarang = DateTime.now();

    final menu = <_ItemMenu>[
      _ItemMenu(
        'Tasbih Digital',
        Icons.touch_app,
        () => _buka(context, const TasbihPage()),
      ),
      _ItemMenu(
        'Wirid & Doa',
        Icons.self_improvement,
        () => _buka(
          context,
          const BacaanPage(
            judul: 'Wirid & Doa',
            kataKunciKategori: ['doa', 'wirid', 'dzikir', 'zikir'],
            pesanKosong:
                'Belum ada wirid atau doa. Tambahkan di file bacaan.json '
                'dengan kategori "Doa" atau "Wirid".',
          ),
        ),
      ),
      _ItemMenu(
        'Jadwal Shalat',
        Icons.access_time,
        () => _buka(context, const JadwalSholatPage()),
      ),
      _ItemMenu(
        'Arah Kiblat',
        Icons.explore,
        () => _buka(context, const KiblatPage()),
      ),
      _ItemMenu(
        'Tahlil & Yasin',
        Icons.auto_stories,
        () => _buka(
          context,
          const BacaanPage(
            judul: 'Tahlil & Yasin',
            kataKunciKategori: ['tahlil', 'yasin'],
            pesanKosong: 'Belum ada bacaan tahlil atau yasin.',
          ),
        ),
      ),
      _ItemMenu(
        'Maulid & Qasidah',
        Icons.library_music,
        () => _buka(
          context,
          const BacaanPage(
            judul: 'Maulid & Qasidah',
            kataKunciKategori: [
              'maulid',
              'qasidah',
              'kasidah',
              'shalawat',
              'sholawat',
            ],
            pesanKosong:
                'Belum ada maulid atau qasidah. Tambahkan di file '
                'bacaan.json dengan kategori "Maulid", "Qasidah" atau '
                '"Shalawat".',
          ),
        ),
      ),
      _ItemMenu(
        'Pengumuman & Berita',
        Icons.campaign,
        () => _buka(context, const PengumumanPage()),
      ),
      _ItemMenu(
        'Video',
        Icons.smart_display,
        () => _buka(context, const VideoPage()),
      ),
      _ItemMenu(
        'Lainnya',
        Icons.apps,
        () => _buka(context, const LainnyaPage()),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _kepala(tema, sekarang),
            const SizedBox(height: 20),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 0.78,
              mainAxisSpacing: 8,
              crossAxisSpacing: 4,
              children: [for (final m in menu) _TombolMenu(item: m)],
            ),
            const SizedBox(height: 16),
            _kolomCari(context, tema),
            const SizedBox(height: 16),
            const KartuSholatBerikutnya(),
            const KabarRanting(),
          ],
        ),
      ),
    );
  }

  Widget _kepala(ThemeData tema, DateTime sekarang) {
    return ValueListenableBuilder<int>(
      valueListenable: PengaturanService.koreksiHijriah,
      builder: (context, koreksi, _) {
        final hijri = HijriService.dariMasehi(
          sekarang.year,
          sekarang.month,
          sekarang.day,
          koreksi: koreksi,
        );
        return Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 48,
              height: 48,
              errorBuilder: (context, error, stack) =>
                  Icon(Icons.mosque, size: 40, color: tema.colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SORBANKU',
                    style: tema.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: tema.colorScheme.primary,
                    ),
                  ),
                  Text(
                    tanggalPanjang(sekarang.year, sekarang.month, sekarang.day),
                    style: tema.textTheme.bodySmall,
                  ),
                  Text(hijri.teks, style: tema.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _kolomCari(BuildContext context, ThemeData tema) {
    return Material(
      color: tema.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => _buka(context, const PencarianPage()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.search, color: tema.colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Text(
                'Cari doa, wirid, artikel',
                style: tema.textTheme.bodyLarge?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemMenu {
  final String nama;
  final IconData ikon;
  final VoidCallback aksi;

  const _ItemMenu(this.nama, this.ikon, this.aksi);
}

class _TombolMenu extends StatelessWidget {
  final _ItemMenu item;

  const _TombolMenu({required this.item});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: item.aksi,
      child: Column(
        children: [
          const SizedBox(height: 4),
          CircleAvatar(
            radius: 28,
            backgroundColor: tema.colorScheme.primaryContainer,
            child: Icon(
              item.ikon,
              size: 28,
              color: tema.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.nama,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tema.textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

/// Kartu "sholat berikutnya" beserta hitung mundur.
class KartuSholatBerikutnya extends StatefulWidget {
  const KartuSholatBerikutnya({super.key});

  @override
  State<KartuSholatBerikutnya> createState() => _KartuSholatBerikutnyaState();
}

class _KartuSholatBerikutnyaState extends State<KartuSholatBerikutnya> {
  JadwalHari? _jadwal;
  bool _gagal = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    PengaturanService.lokasi.addListener(_muat);
    _muat();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      _periksaGantiHari();
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    PengaturanService.lokasi.removeListener(_muat);
    super.dispose();
  }

  void _periksaGantiHari() {
    final j = _jadwal;
    if (j == null) {
      return;
    }
    final w = tz.TZDateTime.now(JadwalService.zonaWaktu(j.hariIni.zona));
    if (w.day != j.hariIni.hari || w.month != j.hariIni.bulan) {
      _muat();
    }
  }

  Future<void> _muat() async {
    final lokasi = PengaturanService.lokasi.value;
    if (lokasi == null) {
      if (mounted) {
        setState(() {
          _jadwal = null;
          _gagal = false;
        });
      }
      return;
    }
    try {
      final hasil = await JadwalService.ambilHariIni(lokasi);
      if (!mounted) {
        return;
      }
      setState(() {
        _jadwal = hasil;
        _gagal = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _gagal = true);
    }
  }

  tz.TZDateTime _waktu(tz.Location loc, HariJadwal h, int i) {
    final bagian = h.waktuSholat[i].split(':');
    return tz.TZDateTime(
      loc,
      h.tahun,
      h.bulan,
      h.hari,
      int.parse(bagian[0]),
      int.parse(bagian[1]),
    );
  }

  String _hitungMundur(Duration d) {
    final menit = d.inMinutes;
    if (menit < 1) {
      return 'kurang dari 1 menit lagi';
    }
    final jam = menit ~/ 60;
    final sisa = menit % 60;
    if (jam == 0) {
      return '$sisa menit lagi';
    }
    return '$jam jam $sisa menit lagi';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final j = _jadwal;

    if (PengaturanService.lokasi.value == null) {
      return const KartuIzinLokasi();
    }

    Widget isi;
    if (j == null) {
      isi = _gagal
          ? Row(
              children: [
                Icon(Icons.wifi_off, color: tema.colorScheme.onPrimaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Jadwal belum bisa dimuat. Ketuk untuk mencoba lagi.',
                    style: TextStyle(color: tema.colorScheme.onPrimaryContainer),
                  ),
                ),
              ],
            )
          : const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              ),
            );
    } else {
      isi = _isiJadwal(tema, j);
    }

    return Card(
      color: tema.colorScheme.primaryContainer,
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (j == null) {
            _muat();
            return;
          }
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const JadwalSholatPage()),
          );
        },
        child: Padding(padding: const EdgeInsets.all(16), child: isi),
      ),
    );
  }

  Widget _isiJadwal(ThemeData tema, JadwalHari j) {
    final warna = tema.colorScheme.onPrimaryContainer;
    final h = j.hariIni;
    final loc = JadwalService.zonaWaktu(h.zona);
    final sekarang = tz.TZDateTime.now(loc);
    final singkat = JadwalService.singkatanZona(h.zona);

    var berikut = -1;
    tz.TZDateTime? saatBerikut;
    for (var i = 0; i < 5; i++) {
      final w = _waktu(loc, h, i);
      if (w.isAfter(sekarang)) {
        berikut = i;
        saatBerikut = w;
        break;
      }
    }

    String nama;
    String jam;
    String sisa;
    if (saatBerikut != null) {
      nama = namaSholat[berikut];
      jam = h.waktuSholat[berikut];
      sisa = _hitungMundur(saatBerikut.difference(sekarang));
    } else if (j.besok != null) {
      nama = namaSholat[0];
      jam = j.besok!.subuh;
      sisa = _hitungMundur(_waktu(loc, j.besok!, 0).difference(sekarang));
    } else {
      nama = 'Subuh';
      jam = '';
      sisa = 'besok';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.location_on, size: 16, color: warna),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                PengaturanService.lokasi.value?.nama ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tema.textTheme.labelMedium?.copyWith(color: warna),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Sholat berikutnya',
          style: tema.textTheme.labelMedium?.copyWith(color: warna),
        ),
        Text(
          jam.isEmpty ? nama : '$nama  $jam $singkat',
          style: tema.textTheme.headlineSmall?.copyWith(
            color: warna,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(sisa, style: tema.textTheme.bodyMedium?.copyWith(color: warna)),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 5; i++)
              _kolomWaktu(tema, namaSholat[i], h.waktuSholat[i], i == berikut),
          ],
        ),
      ],
    );
  }

  Widget _kolomWaktu(ThemeData tema, String nama, String jam, bool sorot) {
    final warna = sorot
        ? tema.colorScheme.primary
        : tema.colorScheme.onPrimaryContainer;
    return Column(
      children: [
        Text(
          nama,
          style: tema.textTheme.labelSmall?.copyWith(
            color: warna,
            fontWeight: sorot ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          jam,
          style: tema.textTheme.bodyMedium?.copyWith(
            color: warna,
            fontWeight: sorot ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Ringkasan agenda terdekat dan pengumuman/berita terbaru di Beranda.
class KabarRanting extends StatefulWidget {
  const KabarRanting({super.key});

  @override
  State<KabarRanting> createState() => _KabarRantingState();
}

class _KabarRantingState extends State<KabarRanting> {
  List<Agenda> _agenda = [];
  List<Pengumuman> _kabar = [];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final a = await DataService.muatAgendaLokal();
      if (mounted) {
        setState(() => _agenda = a);
      }
    } catch (_) {}
    try {
      final p = await DataService.muatPengumumanLokal();
      if (mounted) {
        setState(() => _kabar = p);
      }
    } catch (_) {}
    try {
      final a = await DataService.segarkanAgenda();
      if (a != null && mounted) {
        setState(() => _agenda = a);
      }
    } catch (_) {}
    try {
      final p = await DataService.segarkanPengumuman();
      if (p != null && mounted) {
        setState(() => _kabar = p);
      }
    } catch (_) {}
  }

  Future<void> _buka(Widget halaman) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => halaman),
    );
    if (mounted) {
      _muat();
    }
  }

  Widget _judul(ThemeData tema, String teks, Widget tujuan) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: Row(
        children: [
          Expanded(child: Text(teks, style: tema.textTheme.titleMedium)),
          TextButton(
            onPressed: () => _buka(tujuan),
            child: const Text('Lihat semua'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final mendatang = agendaMendatang(_agenda).take(2).toList();
    final kabar = urutkanPengumuman(_kabar).take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (mendatang.isNotEmpty) ...[
          _judul(tema, 'Agenda terdekat', const AgendaPage()),
          for (final a in mendatang)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: BlokTanggal(tanggal: a.tanggalDate),
                title: Text(a.judul, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [
                    if (a.waktu.isNotEmpty) a.waktu,
                    if (a.tempat.isNotEmpty) a.tempat,
                  ].join('  |  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => _buka(AgendaDetailPage(agenda: a)),
              ),
            ),
        ],
        if (kabar.isNotEmpty) ...[
          _judul(tema, 'Pengumuman & berita', const PengumumanPage()),
          for (final p in kabar)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  p.penting ? Icons.push_pin : Icons.campaign,
                  color: p.penting
                      ? tema.colorScheme.error
                      : tema.colorScheme.primary,
                ),
                title: Text(p.judul, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(p.kategori),
                onTap: () => _buka(PengumumanDetailPage(item: p)),
              ),
            ),
        ],
      ],
    );
  }
}
