import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../services/kiblat.dart';
import '../services/lokasi_service.dart';
import '../services/pengaturan_service.dart';
import 'lokasi_ui.dart';

/// Penunjuk arah kiblat: kompas yang berputar mengikuti HP, dengan tanda
/// Ka'bah di arah kiblat dari lokasi GPS pengguna.
class KiblatPage extends StatefulWidget {
  const KiblatPage({super.key});

  @override
  State<KiblatPage> createState() => _KiblatPageState();
}

class _KiblatPageState extends State<KiblatPage> {
  StreamSubscription<AccelerometerEvent>? _langgananAcc;
  StreamSubscription<MagnetometerEvent>? _langgananMag;
  Timer? _pemeriksa;

  // Nilai sensor yang sudah dihaluskan.
  double _ax = 0, _ay = 0, _az = 0;
  double _mx = 0, _my = 0, _mz = 0;
  bool _adaAcc = false;
  bool _adaMag = false;

  double? _arahHp; // derajat dari utara magnet, sudah dihaluskan
  bool _tanpaSensor = false;
  bool _sensorLambat = false;
  bool _sejajarSebelumnya = false;

  @override
  void initState() {
    super.initState();
    _mulaiSensor();
    _pemeriksa = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      if (_arahHp == null) {
        setState(() => _sensorLambat = true);
      }
    });
  }

  void _mulaiSensor() {
    try {
      _langgananAcc = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          if (!_adaAcc) {
            _ax = e.x;
            _ay = e.y;
            _az = e.z;
            _adaAcc = true;
          } else {
            _ax += 0.15 * (e.x - _ax);
            _ay += 0.15 * (e.y - _ay);
            _az += 0.15 * (e.z - _az);
          }
        },
        onError: (Object _) => _sensorRusak(),
      );
      _langgananMag = magnetometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (e) {
          if (!_adaMag) {
            _mx = e.x;
            _my = e.y;
            _mz = e.z;
            _adaMag = true;
          } else {
            _mx += 0.15 * (e.x - _mx);
            _my += 0.15 * (e.y - _my);
            _mz += 0.15 * (e.z - _mz);
          }
          _hitung();
        },
        onError: (Object _) => _sensorRusak(),
      );
    } catch (_) {
      _sensorRusak();
    }
  }

  void _sensorRusak() {
    if (!mounted) return;
    setState(() => _tanpaSensor = true);
  }

  void _hitung() {
    if (!mounted || !_adaAcc || !_adaMag) return;
    final h = Kiblat.arahPerangkat(_ax, _ay, _az, _mx, _my, _mz);
    if (h == null) return;

    final lama = _arahHp;
    final baru = lama == null
        ? h
        : (lama + 0.3 * Kiblat.selisih(h, lama) + 360) % 360;

    final lokasi = PengaturanService.lokasi.value;
    var sejajar = false;
    if (lokasi != null) {
      final kiblat = Kiblat.arah(lokasi.lat, lokasi.lon);
      sejajar = Kiblat.selisih(kiblat, baru).abs() <= 3;
    }
    if (sejajar && !_sejajarSebelumnya) {
      HapticFeedback.mediumImpact();
    }
    _sejajarSebelumnya = sejajar;

    setState(() {
      _arahHp = baru;
      _sensorLambat = false;
    });
  }

  @override
  void dispose() {
    _pemeriksa?.cancel();
    _langgananAcc?.cancel();
    _langgananMag?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Arah Kiblat'),
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: LokasiService.sedangMencari,
            builder: (context, mencari, _) {
              return IconButton(
                tooltip: 'Perbarui lokasi',
                onPressed:
                    mencari ? null : () => cariLokasiDenganPesan(context),
                icon: mencari
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
              );
            },
          ),
        ],
      ),
      body: ValueListenableBuilder<LokasiSholat?>(
        valueListenable: PengaturanService.lokasi,
        builder: (context, lokasi, _) {
          if (lokasi == null) {
            return _tanpaLokasi(context);
          }
          return _isi(context, lokasi);
        },
      ),
    );
  }

  Widget _tanpaLokasi(BuildContext context) {
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: tema.colorScheme.primaryContainer,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Arah kiblat dihitung dari lokasi Anda',
                  style: tema.textTheme.titleSmall?.copyWith(
                    color: tema.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Izinkan lokasi agar arah kiblat bisa dihitung dengan '
                  'tepat dari tempat HP Anda berada.',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: tema.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => cariLokasiDenganPesan(context),
                  icon: const Icon(Icons.my_location),
                  label: const Text('Gunakan lokasi saya'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _isi(BuildContext context, LokasiSholat lokasi) {
    final tema = Theme.of(context);
    final kiblat = Kiblat.arah(lokasi.lat, lokasi.lon);
    final jarak = Kiblat.jarakKm(lokasi.lat, lokasi.lon);
    final arahHp = _arahHp;

    String status;
    Color warnaStatus = tema.colorScheme.onSurface;
    if (_tanpaSensor) {
      status = 'HP ini tidak punya sensor kompas. Gunakan sudut kiblat di '
          'bawah dengan kompas lain.';
    } else if (arahHp == null) {
      status = _sensorLambat
          ? 'Sensor kompas belum merespons. Gerakkan HP membentuk angka 8.'
          : 'Mengaktifkan sensor kompas...';
    } else {
      final d = Kiblat.selisih(kiblat, arahHp);
      if (d.abs() <= 3) {
        status = 'Anda sudah menghadap kiblat';
        warnaStatus = Colors.green.shade700;
      } else if (d > 0) {
        status = 'Putar HP ke kanan ${d.round()}°';
      } else {
        status = 'Putar HP ke kiri ${(-d).round()}°';
      }
    }

    final lebar = MediaQuery.of(context).size.width;
    final ukuran = math.min(lebar - 48, 360.0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Icon(Icons.location_on, size: 18, color: tema.colorScheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                lokasi.nama,
                style: tema.textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: SizedBox(
            width: ukuran,
            height: ukuran,
            child: CustomPaint(
              painter: _KompasPainter(
                arahHp: arahHp ?? 0,
                kiblat: kiblat,
                latar: tema.colorScheme.surfaceContainerHighest,
                garis: tema.colorScheme.outline,
                teks: tema.colorScheme.onSurface,
                kiblatWarna: tema.colorScheme.primary,
                penanda: tema.colorScheme.error,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          status,
          textAlign: TextAlign.center,
          style: tema.textTheme.titleMedium?.copyWith(color: warnaStatus),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Arah kiblat: ${kiblat.toStringAsFixed(1)}° '
                  '(${Kiblat.namaArah(kiblat)})',
                  style: tema.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Dihitung dari utara sebenarnya, searah jarum jam.',
                  style: tema.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Jarak ke Ka\'bah: sekitar ${_ribuan(jarak.round())} km',
                  style: tema.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Cara memakai: letakkan HP mendatar (layar menghadap atas), lalu '
          'putar badan sampai tanda Ka\'bah berada tepat di segitiga merah '
          'bagian atas. Jauhkan HP dari magnet, casing magnetis, dan '
          'benda logam. Jika arah terasa melenceng, gerakkan HP membentuk '
          'angka 8 beberapa kali untuk mengkalibrasi sensor.',
          style: tema.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Kompas HP bisa melenceng beberapa derajat. Untuk memastikan, '
          'cocokkan dengan arah kiblat masjid atau mushala di sekitar Anda.',
          style: tema.textTheme.bodySmall,
        ),
      ],
    );
  }

  String _ribuan(int n) {
    final s = n.toString();
    final hasil = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) {
        hasil.write('.');
      }
      hasil.write(s[i]);
    }
    return hasil.toString();
  }
}

class _KompasPainter extends CustomPainter {
  final double arahHp;
  final double kiblat;
  final Color latar;
  final Color garis;
  final Color teks;
  final Color kiblatWarna;
  final Color penanda;

  _KompasPainter({
    required this.arahHp,
    required this.kiblat,
    required this.latar,
    required this.garis,
    required this.teks,
    required this.kiblatWarna,
    required this.penanda,
  });

  void _huruf(Canvas canvas, String t, double jari, Color warna) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
          color: warna,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -jari - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 10;

    canvas.drawCircle(pusat, r, Paint()..color = latar);
    canvas.drawCircle(
      pusat,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = garis,
    );

    canvas.save();
    canvas.translate(pusat.dx, pusat.dy);
    canvas.rotate(-arahHp * math.pi / 180);

    final garisTipis = Paint()
      ..color = garis
      ..strokeWidth = 1.5;
    final garisTebal = Paint()
      ..color = teks
      ..strokeWidth = 2.5;
    for (var d = 0; d < 360; d += 10) {
      canvas.save();
      canvas.rotate(d * math.pi / 180);
      final besar = d % 90 == 0;
      final sedang = d % 30 == 0;
      final panjang = besar ? 16.0 : (sedang ? 12.0 : 7.0);
      canvas.drawLine(
        Offset(0, -r + 4),
        Offset(0, -r + 4 + panjang),
        sedang ? garisTebal : garisTipis,
      );
      canvas.restore();
    }

    const huruf = ['U', 'T', 'S', 'B'];
    for (var i = 0; i < 4; i++) {
      canvas.save();
      canvas.rotate(i * math.pi / 2);
      _huruf(canvas, huruf[i], r - 36, i == 0 ? penanda : teks);
      canvas.restore();
    }

    // Garis dan tanda Ka'bah pada arah kiblat.
    canvas.save();
    canvas.rotate(kiblat * math.pi / 180);
    canvas.drawLine(
      Offset.zero,
      Offset(0, -(r - 66)),
      Paint()
        ..color = kiblatWarna
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    final kotak = Rect.fromCenter(
      center: Offset(0, -(r - 76)),
      width: 28,
      height: 28,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kotak, const Radius.circular(3)),
      Paint()..color = const Color(0xFF1B1B1B),
    );
    canvas.drawRect(
      Rect.fromLTWH(kotak.left, kotak.top + 8, kotak.width, 4),
      Paint()..color = const Color(0xFFD4AF37),
    );
    canvas.restore();

    canvas.restore();

    canvas.drawCircle(pusat, 6, Paint()..color = kiblatWarna);

    // Segitiga penanda tetap di bagian atas (arah hadap HP).
    final segitiga = Path()
      ..moveTo(pusat.dx, pusat.dy - r - 2)
      ..lineTo(pusat.dx - 10, pusat.dy - r - 2 + 20)
      ..lineTo(pusat.dx + 10, pusat.dy - r - 2 + 20)
      ..close();
    canvas.drawPath(segitiga, Paint()..color = penanda);
  }

  @override
  bool shouldRepaint(covariant _KompasPainter lama) {
    return lama.arahHp != arahHp ||
        lama.kiblat != kiblat ||
        lama.latar != latar ||
        lama.garis != garis ||
        lama.teks != teks;
  }
}
