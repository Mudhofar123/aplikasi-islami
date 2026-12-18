import 'package:flutter/material.dart';

import 'pages/artikel_page.dart';
import 'pages/beranda_page.dart';
import 'pages/kalender_page.dart';
import 'pages/pengaturan_page.dart';
import 'pages/segera_hadir_page.dart';
import 'pages/splash_page.dart';
import 'services/jadwal_service.dart';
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
  PengaturanService.kota.addListener(() {
    NotifikasiService.jadwalkanUlang();
  });
  runApp(const AplikasiIslami());
  NotifikasiService.jadwalkanUlang();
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

class _HalamanUtamaState extends State<HalamanUtama> {
  int _tabAktif = 0;

  final List<Widget> _halaman = const [
    BerandaPage(),
    SegeraHadirPage(
      judul: 'Al-Quran',
      ikon: Icons.menu_book,
      keterangan: 'Al-Quran lengkap sedang dipersiapkan.',
    ),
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
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Al-Quran',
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
