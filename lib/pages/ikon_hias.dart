import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ikon tasbih (lingkaran manik-manik dengan jumbai).
class IkonTasbih extends StatelessWidget {
  final double ukuran;
  final Color warna;

  const IkonTasbih({super.key, required this.ukuran, required this.warna});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: CustomPaint(painter: _PainterTasbih(warna)),
    );
  }
}

class _PainterTasbih extends CustomPainter {
  final Color warna;

  _PainterTasbih(this.warna);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cat = Paint()..color = warna;
    final pusat = Offset(s * 0.5, s * 0.43);
    final jari = s * 0.36;
    const jumlah = 13;
    for (var i = 0; i < jumlah; i++) {
      final sudut = -math.pi / 2 + 2 * math.pi * i / jumlah;
      final c = Offset(
        pusat.dx + jari * math.cos(sudut),
        pusat.dy + jari * math.sin(sudut),
      );
      canvas.drawCircle(c, s * 0.075, cat);
    }
    // Jumbai di bawah.
    canvas.drawCircle(Offset(s * 0.5, s * 0.86), s * 0.07, cat);
    canvas.drawRect(
      Rect.fromLTRB(s * 0.485, s * 0.78, s * 0.515, s * 0.84),
      cat,
    );
    canvas.drawRect(
      Rect.fromLTRB(s * 0.47, s * 0.92, s * 0.53, s * 1.0),
      cat,
    );
  }

  @override
  bool shouldRepaint(covariant _PainterTasbih lama) => lama.warna != warna;
}

/// Ikon sembilan titik (tombol "Lainnya").
class IkonTitikSembilan extends StatelessWidget {
  final double ukuran;
  final Color warna;

  const IkonTitikSembilan({
    super.key,
    required this.ukuran,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: CustomPaint(painter: _PainterTitik(warna)),
    );
  }
}

class _PainterTitik extends CustomPainter {
  final Color warna;

  _PainterTitik(this.warna);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cat = Paint()..color = warna;
    for (var baris = 0; baris < 3; baris++) {
      for (var kolom = 0; kolom < 3; kolom++) {
        canvas.drawCircle(
          Offset(s * (0.18 + 0.32 * kolom), s * (0.18 + 0.32 * baris)),
          s * 0.11,
          cat,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PainterTitik lama) => lama.warna != warna;
}

/// Menggambar masjid sederhana pada [area] (perbandingan ideal sekitar 1,2 : 1).
void gambarMasjid(
  Canvas canvas,
  Rect area, {
  required Color dinding,
  required Color kubah,
  required Color hiasan,
}) {
  double x(double u) => area.left + u * area.width;
  double y(double v) => area.top + v * area.height;
  final pDinding = Paint()..color = dinding;
  final pKubah = Paint()..color = kubah;
  final pHiasan = Paint()..color = hiasan;

  // Menara.
  canvas.drawRect(Rect.fromLTRB(x(0.86), y(0.22), x(0.94), y(1.0)), pDinding);
  canvas.drawRect(Rect.fromLTRB(x(0.84), y(0.20), x(0.96), y(0.24)), pHiasan);
  canvas.drawArc(
    Rect.fromLTRB(x(0.84), y(0.08), x(0.96), y(0.32)),
    math.pi,
    math.pi,
    true,
    pKubah,
  );
  canvas.drawRect(Rect.fromLTRB(x(0.895), y(0.0), x(0.905), y(0.09)), pHiasan);

  // Bangunan utama.
  canvas.drawRect(Rect.fromLTRB(x(0.08), y(0.56), x(0.80), y(1.0)), pDinding);
  canvas.drawRect(Rect.fromLTRB(x(0.06), y(0.52), x(0.82), y(0.58)), pHiasan);

  // Kubah kecil di kiri dan kanan.
  for (final cx in [0.17, 0.71]) {
    canvas.drawArc(
      Rect.fromLTRB(x(cx - 0.08), y(0.40), x(cx + 0.08), y(0.64)),
      math.pi,
      math.pi,
      true,
      pKubah,
    );
  }

  // Kubah utama.
  canvas.drawRect(Rect.fromLTRB(x(0.30), y(0.40), x(0.58), y(0.54)), pDinding);
  canvas.drawArc(
    Rect.fromLTRB(x(0.22), y(0.06), x(0.66), y(0.74)),
    math.pi,
    math.pi,
    true,
    pKubah,
  );
  canvas.drawRect(Rect.fromLTRB(x(0.435), y(0.0), x(0.445), y(0.08)), pHiasan);

  // Jendela lengkung.
  final jari = Radius.circular(area.width * 0.0375);
  for (final cx in [0.18, 0.31, 0.44, 0.57, 0.70]) {
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(x(cx - 0.0375), y(0.68), x(cx + 0.0375), y(1.0)),
        topLeft: jari,
        topRight: jari,
      ),
      pHiasan,
    );
  }
}
