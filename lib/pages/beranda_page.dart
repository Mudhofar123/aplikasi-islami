import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../services/banner_service.dart';
import '../services/data_service.dart';
import '../services/hijri_service.dart';
import '../services/jadwal_service.dart';
import '../services/pengaturan_service.dart';
import '../services/tanggal.dart';
import 'agenda_page.dart';
import 'bacaan_page.dart';
import 'ikon_hias.dart';
import 'favorit_page.dart';
import 'jadwal_sholat_page.dart';
import 'kiblat_page.dart';
import 'lokasi_ui.dart';
import 'lainnya_page.dart';
import 'pencarian_page.dart';
import 'pengumuman_page.dart';
import 'profil_page.dart';
import 'tasbih_page.dart';
import 'video_page.dart';

// Warna beranda (hijau).
const Color _hijauTua = Color(0xFF0B6B2D);
const Color _hijauSedang = Color(0xFF168A3C);
const Color _hijauPucat = Color(0xFFE6F4E8);
const Color _teksHijau = Color(0xFF123D22);

bool _gelap(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Hiasan kartu: putih kehijauan (mode terang) atau permukaan gelap.
BoxDecoration _hiasanKartu(BuildContext context, double radius) {
  final tema = Theme.of(context);
  if (_gelap(context)) {
    return BoxDecoration(
      color: tema.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(radius),
    );
  }
  return BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFFFFF), _hijauPucat],
    ),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: const Color(0x26168A3C)),
    boxShadow: const [
      BoxShadow(
        color: Color(0x1A0B6B2D),
        blurRadius: 10,
        offset: Offset(0, 4),
      ),
    ],
  );
}

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  void _buka(BuildContext context, Widget halaman) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => halaman));
  }

  @override
  Widget build(BuildContext context) {
    final menu = <_ItemMenu>[
      _ItemMenu(
        'Tasbih\nDigital',
        null,
        () => _buka(context, const TasbihPage()),
      ),
      _ItemMenu(
        'Wirid &\nDoa',
        Icons.menu_book_rounded,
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
        'Jadwal\nShalat',
        Icons.access_time_rounded,
        () => _buka(context, const JadwalSholatPage()),
      ),
      _ItemMenu(
        'Arah\nKiblat',
        Icons.explore_rounded,
        () => _buka(context, const KiblatPage()),
      ),
      _ItemMenu(
        'Tahlil &\nYasin',
        Icons.auto_stories_rounded,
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
        'Maulid &\nQasidah',
        Icons.music_note_rounded,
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
        'Pengumuman\n& Berita',
        Icons.campaign_rounded,
        () => _buka(context, const PengumumanPage()),
      ),
      _ItemMenu(
        'Video\n',
        Icons.smart_display_rounded,
        () => _buka(context, const VideoPage()),
      ),
    ];

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const _KepalaBeranda(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 0.82,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    children: [for (final m in menu) _KartuMenu(item: m)],
                  ),
                  const SizedBox(height: 12),
                  _TombolLainnya(
                    onTap: () => _buka(context, const LainnyaPage()),
                  ),
                  const SizedBox(height: 16),
                  const KartuSholatBerikutnya(),
                  const KabarRanting(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bagian atas beranda: judul, tanggal, lonceng, dan banner geser.
class _KepalaBeranda extends StatelessWidget {
  const _KepalaBeranda();

  @override
  Widget build(BuildContext context) {
    final sekarang = DateTime.now();
    final atas = MediaQuery.of(context).padding.top;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_hijauTua, _hijauSedang],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      padding: EdgeInsets.fromLTRB(16, atas + 12, 16, 18),
      child: Column(
        children: [
          ValueListenableBuilder<int>(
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
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProfilPage()),
                    ),
                    child: Container(
                      width: 60,
                      height: 60,
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stack) => const Icon(
                          Icons.mosque,
                          size: 36,
                          color: _hijauTua,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'SORBANKU',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Text(
                          tanggalPanjang(
                            sekarang.year,
                            sekarang.month,
                            sekarang.day,
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          hijri.teks,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cari',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PencarianPage()),
                    ),
                    icon: const Icon(
                      Icons.search_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Favorit',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FavoritPage()),
                    ),
                    icon: const Icon(
                      Icons.star_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const _Lonceng(),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          const BannerBeranda(),
        ],
      ),
    );
  }
}

/// Lonceng pengumuman; bertitik merah jika ada pengumuman penting.
class _Lonceng extends StatefulWidget {
  const _Lonceng();

  @override
  State<_Lonceng> createState() => _LoncengState();
}

class _LoncengState extends State<_Lonceng> {
  bool _adaPenting = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final daftar = await DataService.muatPengumumanLokal();
      if (!mounted) return;
      setState(() => _adaPenting = daftar.any((p) => p.penting));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Pengumuman',
      onPressed: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PengumumanPage()),
        );
        if (mounted) {
          _muat();
        }
      },
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            color: Colors.white,
            size: 30,
          ),
          if (_adaPenting)
            Positioned(
              right: 2,
              top: 1,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Banner geser di beranda (berganti sendiri tiap beberapa detik).
///
/// Isinya diatur lewat file banner.json di GitHub. Jika file itu kosong atau
/// belum bisa dimuat, dipakai tiga banner bawaan.
class BannerBeranda extends StatefulWidget {
  const BannerBeranda({super.key});

  @override
  State<BannerBeranda> createState() => _BannerBerandaState();
}

class _BannerBerandaState extends State<BannerBeranda> {
  static const List<IsiBanner> _bawaan = [
    IsiBanner(
      judul: 'Mari Tingkatkan\nAmal Ibadah',
      pil: 'Menuju Ridha Allah SWT',
    ),
    IsiBanner(
      judul: 'Jaga Sholat\nTepat Waktu',
      pil: 'Aktifkan pengingat sholat',
    ),
    IsiBanner(
      judul: 'Selamat Datang\ndi SORBANKU',
      pil: 'Ansor Ranting Kunir',
    ),
  ];

  final PageController _pengendali = PageController();
  Timer? _timer;
  int _halaman = 0;
  List<IsiBanner> _slide = _bawaan;

  @override
  void initState() {
    super.initState();
    _muat();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pengendali.hasClients || _slide.length < 2) return;
      final berikut = (_halaman + 1) % _slide.length;
      _pengendali.animateToPage(
        berikut,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _muat() async {
    final cache = await BannerService.muatCache();
    if (!mounted) return;
    if (cache.isNotEmpty) {
      _pasang(cache);
    }
    final baru = await BannerService.segarkan();
    if (!mounted || baru == null) return;
    _pasang(baru.isEmpty ? _bawaan : baru);
  }

  void _pasang(List<IsiBanner> daftar) {
    setState(() {
      _slide = daftar;
      if (_halaman >= daftar.length) {
        _halaman = 0;
        if (_pengendali.hasClients) {
          _pengendali.jumpToPage(0);
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pengendali.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 176,
        child: Stack(
          children: [
            PageView.builder(
              controller: _pengendali,
              itemCount: _slide.length,
              onPageChanged: (i) => setState(() => _halaman = i),
              itemBuilder: (context, i) =>
                  _SlideBanner(isi: _slide[i], variasi: i),
            ),
            if (_slide.length > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 8,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _slide.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _halaman ? 14 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _halaman
                              ? Colors.white
                              : const Color(0x99FFFFFF),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SlideBanner extends StatelessWidget {
  final IsiBanner isi;
  final int variasi;

  const _SlideBanner({required this.isi, required this.variasi});

  Future<void> _bukaTautan() async {
    try {
      await launchUrl(
        Uri.parse(isi.tautan),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final adaGambar = isi.gambar.isNotEmpty;
    final alamat = alamatGambarBanner(isi.gambar);

    Widget isiSlide;
    if (adaGambar && alamat != null) {
      // Banner buatan sendiri: gambar memenuhi banner. Selama gambar belum
      // terunduh (atau gagal), tampil latar masjid bawaan.
      isiSlide = Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _LatarBanner(variasi)),
          Image.network(
            alamat,
            fit: BoxFit.cover,
            errorBuilder: (context, galat, jejak) => const SizedBox.shrink(),
          ),
          if (isi.judul.isNotEmpty || isi.pil.isNotEmpty)
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x99000000)],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 26),
              alignment: Alignment.bottomLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isi.judul.isNotEmpty)
                    Text(
                      isi.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                  if (isi.pil.isNotEmpty)
                    Text(
                      isi.pil,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                ],
              ),
            ),
        ],
      );
    } else {
      // Banner bawaan: gambar masjid dengan tulisan.
      isiSlide = Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _LatarBanner(variasi)),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
            child: Row(
              children: [
                Expanded(
                  flex: 11,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isi.judul.isNotEmpty)
                        Text(
                          isi.judul,
                          style: const TextStyle(
                            fontFamily: 'serif',
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.bold,
                            fontSize: 24,
                            height: 1.15,
                            color: _hijauTua,
                          ),
                        ),
                      if (isi.pil.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _hijauSedang,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            isi.pil,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Spacer(flex: 8),
              ],
            ),
          ),
        ],
      );
    }

    if (isi.tautan.isEmpty) {
      return isiSlide;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _bukaTautan,
      child: isiSlide,
    );
  }
}

/// Latar banner: langit, awan, bukit hijau, dan masjid.
class _LatarBanner extends CustomPainter {
  final int variasi;

  _LatarBanner(this.variasi);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final persegi = Offset.zero & size;

    canvas.drawRect(
      persegi,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8FD0F2), Color(0xFFEAF7FF)],
        ).createShader(persegi),
    );

    // Awan.
    final awan = Paint()..color = const Color(0xCCFFFFFF);
    final geser = variasi * 14.0;
    for (final a in [
      [0.62, 0.16, 46.0, 14.0],
      [0.80, 0.28, 36.0, 11.0],
      [0.45, 0.30, 30.0, 9.0],
    ]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * a[0] + geser * (a[0] > 0.6 ? 1 : -0.6), h * a[1]),
          width: a[2],
          height: a[3],
        ),
        awan,
      );
    }

    // Masjid.
    gambarMasjid(
      canvas,
      Rect.fromLTWH(w * 0.50, h * 0.14, w * 0.46, h * 0.72),
      dinding: const Color(0xFFF6EFD9),
      kubah: const Color(0xFF1F9444),
      hiasan: const Color(0xFFC9B98A),
    );

    // Bukit.
    final bukitBelakang = Path()
      ..moveTo(0, h * 0.80)
      ..quadraticBezierTo(w * 0.30, h * 0.68, w * 0.60, h * 0.82)
      ..quadraticBezierTo(w * 0.85, h * 0.92, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bukitBelakang, Paint()..color = const Color(0xFF4DB65A));
    final bukitDepan = Path()
      ..moveTo(0, h * 0.90)
      ..quadraticBezierTo(w * 0.35, h * 0.80, w * 0.70, h * 0.92)
      ..quadraticBezierTo(w * 0.90, h * 0.98, w, h * 0.90)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bukitDepan, Paint()..color = const Color(0xFF2E9B43));
  }

  @override
  bool shouldRepaint(covariant _LatarBanner lama) => lama.variasi != variasi;
}

class _ItemMenu {
  final String nama;

  /// Null berarti memakai ikon tasbih buatan sendiri.
  final IconData? ikon;
  final VoidCallback aksi;

  const _ItemMenu(this.nama, this.ikon, this.aksi);
}

class _KartuMenu extends StatelessWidget {
  final _ItemMenu item;

  const _KartuMenu({required this.item});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warnaIkon = _gelap(context) ? tema.colorScheme.primary : _hijauSedang;
    final warnaTeks = _gelap(context) ? tema.colorScheme.onSurface : _teksHijau;

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: _hiasanKartu(context, 20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: item.aksi,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (item.ikon == null)
                  IkonTasbih(ukuran: 36, warna: warnaIkon)
                else
                  Icon(item.ikon, size: 38, color: warnaIkon),
                const SizedBox(height: 8),
                // Nama ditulis dua baris; FittedBox mengecilkan sedikit jika
                // terlalu lebar, sehingga kata tidak pernah terpotong.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.nama,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.15,
                      fontWeight: FontWeight.w600,
                      color: warnaTeks,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TombolLainnya extends StatelessWidget {
  final VoidCallback onTap;

  const _TombolLainnya({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warnaIkon = _gelap(context) ? tema.colorScheme.primary : _hijauSedang;
    final warnaTeks = _gelap(context) ? tema.colorScheme.onSurface : _teksHijau;

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: _hiasanKartu(context, 28),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IkonTitikSembilan(ukuran: 24, warna: warnaIkon),
                    const SizedBox(width: 14),
                    Text(
                      'Lainnya',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: warnaTeks,
                      ),
                    ),
                  ],
                ),
                Positioned(
                  right: 16,
                  child: Icon(Icons.chevron_right_rounded, color: warnaTeks),
                ),
              ],
            ),
          ),
        ),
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
    final j = _jadwal;

    if (PengaturanService.lokasi.value == null) {
      return const KartuIzinLokasi();
    }

    final tema = Theme.of(context);
    final warnaTeks = _gelap(context) ? tema.colorScheme.onSurface : _teksHijau;

    Widget isi;
    if (j == null) {
      isi = _gagal
          ? Row(
              children: [
                Icon(Icons.wifi_off, color: warnaTeks),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Jadwal belum bisa dimuat. Ketuk untuk mencoba lagi.',
                    style: TextStyle(color: warnaTeks),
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
      isi = _isiJadwal(warnaTeks, j);
    }

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: _hiasanKartu(context, 24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            if (j == null) {
              _muat();
              return;
            }
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const JadwalSholatPage()),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                if (!_gelap(context))
                  const Positioned.fill(
                    child: CustomPaint(painter: _LatarKartuSholat()),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 34),
                  child: isi,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _isiJadwal(Color warna, JadwalHari j) {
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

    return Row(
      children: [
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.location_on, size: 18, color: warna),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      PengaturanService.lokasi.value?.nama ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: warna,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Sholat berikutnya',
                style: TextStyle(color: warna, fontSize: 13),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  jam.isEmpty ? nama : '$nama  $jam $singkat',
                  style: TextStyle(
                    color: warna,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.access_time_rounded, size: 18, color: warna),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      sisa,
                      style: TextStyle(color: warna, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(flex: 4),
      ],
    );
  }
}

/// Latar kartu sholat: siluet masjid hijau dan bukit dengan garis kuning.
class _LatarKartuSholat extends CustomPainter {
  const _LatarKartuSholat();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    gambarMasjid(
      canvas,
      Rect.fromLTWH(w * 0.58, h * 0.22, w * 0.40, h * 0.62),
      dinding: const Color(0x663DB45A),
      kubah: const Color(0x8C2E9B43),
      hiasan: const Color(0x66168A3C),
    );

    final bukit = Path()
      ..moveTo(w * 0.40, h)
      ..quadraticBezierTo(w * 0.70, h * 0.74, w, h * 0.80)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(bukit, Paint()..color = const Color(0xFF4DB65A));

    final garis = Path()
      ..moveTo(0, h * 0.92)
      ..quadraticBezierTo(w * 0.55, h * 0.98, w, h * 0.70);
    canvas.drawPath(
      garis,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFC8D93A),
    );
  }

  @override
  bool shouldRepaint(covariant _LatarKartuSholat lama) => false;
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
