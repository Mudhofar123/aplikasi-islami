import 'package:flutter/material.dart';

import 'pages/artikel_page.dart';
import 'pages/beranda_page.dart';
import 'pages/ikon_hias.dart';
import 'pages/kalender_page.dart';
import 'pages/pengaturan_page.dart';
import 'pages/tasbih_page.dart';
import 'pages/splash_page.dart';
import 'services/jadwal_service.dart';
import 'services/lokasi_service.dart';
import 'services/notifikasi_service.dart';
import 'services/pembaruan_service.dart';
import 'services/pengaturan_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  JadwalService.siapkanZona();
  await PengaturanService.muat();
  try {
    await NotifikasiService.init();
  } catch (_) {
    // Aplikasi tetap jalan walau notifikasi gagal disiapkan.
  }
  PengaturanService.lokasi.addListener(() {
    NotifikasiService.jadwalkanUlang();
  });
  runApp(const AplikasiIslami());
  segarkanLokasiDanPengingat();
}

DateTime? _terakhirSegarkan;

/// Memeriksa apakah HP berpindah tempat (jika izin lokasi sudah ada) dan
/// menjadwalkan ulang pengingat sholat. Dibatasi agar tidak terlalu sering.
Future<void> segarkanLokasiDanPengingat() async {
  final sekarang = DateTime.now();
  final terakhir = _terakhirSegarkan;
  if (terakhir != null && sekarang.difference(terakhir).inMinutes < 10) {
    return;
  }
  _terakhirSegarkan = sekarang;
  try {
    await LokasiService.perbarui(tanya: false);
  } catch (_) {}
  await NotifikasiService.jadwalkanUlang();
}

class AplikasiIslami extends StatelessWidget {
  const AplikasiIslami({super.key});

  // Warna utama aplikasi (hijau). Ganti kode warna di sini jika ingin tema lain.
  static const Color warnaUtama = Color(0xFF1B6B4A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SORBANKU',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: warnaUtama,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: warnaUtama,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      // Mengikuti pengaturan terang/gelap di HP pengguna.
      themeMode: ThemeMode.system,
      // Tampilan awal (logo) dulu, lalu masuk ke menu utama.
      home: const SplashPage(tujuan: HalamanUtama()),
    );
  }
}

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key});

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama>
    with WidgetsBindingObserver {
  int _tabAktif = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _periksaPembaruan();
  }

  /// Memberi tahu jika ada versi aplikasi yang lebih baru di GitHub Releases.
  Future<void> _periksaPembaruan() async {
    await Future<void>.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    final hasil = await PembaruanService.periksa();
    final info = hasil.info;
    if (!mounted || info == null) return;
    if (await PembaruanService.sudahDitunda(info.build)) return;
    if (!mounted) return;
    await tampilkanDialogPembaruan(context, info);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      segarkanLokasiDanPengingat();
    }
  }

  final List<Widget> _halaman = const [
    BerandaPage(),
    TasbihPage(),
    ArtikelPage(),
    KalenderPage(),
    PengaturanPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tabAktif, children: _halaman),
      bottomNavigationBar: _NavigasiHijau(
        aktif: _tabAktif,
        onPilih: (index) => setState(() => _tabAktif = index),
      ),
    );
  }
}

/// Bilah navigasi bawah berbentuk pil hijau; tab aktif berlatar putih.
class _NavigasiHijau extends StatelessWidget {
  final int aktif;
  final ValueChanged<int> onPilih;

  const _NavigasiHijau({required this.aktif, required this.onPilih});

  static const Color _hijauTua = Color(0xFF0B6B2D);
  static const Color _hijauSedang = Color(0xFF168A3C);

  static const List<String> _nama = [
    'Beranda',
    'Tasbih',
    'Artikel',
    'Kalender',
    'Pengaturan',
  ];

  static const List<IconData?> _ikon = [
    Icons.home_rounded,
    null, // tasbih: ikon buatan sendiri
    Icons.article_rounded,
    Icons.calendar_month_rounded,
    Icons.settings_rounded,
  ];

  Widget _gambarIkon(int i, Color warna) {
    final data = _ikon[i];
    if (data == null) {
      return IkonTasbih(ukuran: 24, warna: warna);
    }
    return Icon(data, size: 24, color: warna);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: Container(
          height: 68,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_hijauTua, _hijauSedang],
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(
                color: Color(0x330B6B2D),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < _nama.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onPilih(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: i == aktif ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _gambarIkon(i, i == aktif ? _hijauTua : Colors.white),
                          const SizedBox(height: 3),
                          Text(
                            _nama[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  i == aktif ? FontWeight.bold : FontWeight.w500,
                              color: i == aktif ? _hijauTua : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
