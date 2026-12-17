import 'dart:async';

import 'package:flutter/material.dart';

/// Tampilan awal berisi logo, tampil sebentar lalu masuk ke menu aplikasi.
/// Pengguna juga bisa mengetuk layar untuk langsung masuk.
class SplashPage extends StatefulWidget {
  /// Halaman yang dibuka setelah tampilan awal selesai.
  final Widget tujuan;

  const SplashPage({super.key, required this.tujuan});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  // Lama logo ditampilkan sebelum masuk menu. Ubah angka ini jika ingin lebih cepat/lambat.
  static const Duration _lamaTampil = Duration(milliseconds: 2400);

  late final AnimationController _animasi = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _muncul = CurvedAnimation(
    parent: _animasi,
    curve: Curves.easeOutCubic,
  );
  Timer? _timer;
  bool _sudahPindah = false;

  @override
  void initState() {
    super.initState();
    _animasi.forward();
    _timer = Timer(_lamaTampil, _lanjut);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animasi.dispose();
    super.dispose();
  }

  void _lanjut() {
    if (_sudahPindah || !mounted) return;
    _sudahPindah = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => widget.tujuan,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lebarLayar = MediaQuery.of(context).size.width;
    final ukuranLogo = (lebarLayar * 0.72).clamp(200.0, 380.0);

    return Scaffold(
      // Latar putih mengikuti latar logo, baik saat mode terang maupun gelap.
      backgroundColor: Colors.white,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _lanjut,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: FadeTransition(
                    opacity: _muncul,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.9, end: 1.0)
                          .animate(_muncul),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: ukuranLogo,
                        height: ukuranLogo,
                        fit: BoxFit.contain,
                        semanticLabel: 'Logo Ansor Ranting Kunir SORBANKU',
                      ),
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFF1B6B4A),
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
