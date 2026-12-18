import 'package:flutter/material.dart';

import 'pages/artikel_page.dart';
import 'pages/beranda_page.dart';
import 'pages/kalender_page.dart';
import 'pages/pengaturan_page.dart';
import 'pages/tasbih_page.dart';
import 'pages/splash_page.dart';
import 'services/jadwal_service.dart';
import 'services/lokasi_service.dart';
import 'services/notifikasi_service.dart';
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabAktif,
        onDestinationSelected: (index) => setState(() => _tabAktif = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.touch_app_outlined),
            selectedIcon: Icon(Icons.touch_app),
            label: 'Tasbih',
          ),
          NavigationDestination(
            icon: Icon(Icons.article_outlined),
            selectedIcon: Icon(Icons.article),
            label: 'Artikel',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Kalender',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
