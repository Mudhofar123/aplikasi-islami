import 'package:flutter/material.dart';

import 'pages/artikel_page.dart';
import 'pages/bacaan_page.dart';
import 'pages/jadwal_sholat_page.dart';
import 'pages/splash_page.dart';

void main() {
  runApp(const AplikasiIslami());
}

class AplikasiIslami extends StatelessWidget {
  const AplikasiIslami({super.key});

  // Warna utama aplikasi (hijau). Ganti kode warna di sini jika ingin tema lain.
  static const Color warnaUtama = Color(0xFF1B6B4A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Islami',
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
    JadwalSholatPage(),
    BacaanPage(),
    ArtikelPage(),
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
            icon: Icon(Icons.access_time),
            selectedIcon: Icon(Icons.access_time_filled),
            label: 'Jadwal Sholat',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Bacaan',
          ),
          NavigationDestination(
            icon: Icon(Icons.article_outlined),
            selectedIcon: Icon(Icons.article),
            label: 'Artikel',
          ),
        ],
      ),
    );
  }
}
