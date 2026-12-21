import 'package:flutter/material.dart';

/// Menampilkan teks Arab.
///
/// - Teks biasa (doa, tahlil, yasin): satu blok rata kanan.
/// - Syair/shalawat (Maulid, Diba', Barzanji, qasidah): jika teks ditulis
///   satu bait per baris dan dua bagian bait dipisah tanda hias (misalnya
///   ۞ atau ❁), setiap bait ditampilkan satu baris rapi: bagian pertama di
///   kanan, tanda hias di tengah, bagian kedua di kiri, dengan garis
///   pemisah antarbait.
class TeksArab extends StatelessWidget {
  final String teks;
  final double ukuran;

  const TeksArab({super.key, required this.teks, required this.ukuran});

  /// Tanda hias yang dikenali sebagai pemisah dua bagian bait.
  static final RegExp _pemisah = RegExp('[۞❁❀✿❃❋✽❂✤✥❖◈✦✾❊✢✣•◆◇]');

  static const double _lebarHias = 28;

  static double _ukuranMuat(List<String> bagian, double lebar, double ukuran) {
    final batas = ukuran * 0.62;
    var u = ukuran;
    while (u >= batas) {
      var muat = true;
      for (final t in bagian) {
        final tp = TextPainter(
          text: TextSpan(
            text: t,
            style: TextStyle(fontFamily: 'Amiri', fontSize: u),
          ),
          textDirection: TextDirection.rtl,
          maxLines: 1,
        )..layout();
        final lebarTeks = tp.width;
        tp.dispose();
        if (lebarTeks > lebar) {
          muat = false;
          break;
        }
      }
      if (muat) {
        return u;
      }
      u -= 1;
    }
    return batas;
  }

  @override
  Widget build(BuildContext context) {
    final baris = teks
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final bagian = baris
        .map(
          (b) => b
              .split(_pemisah)
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList(),
        )
        .toList();
    final jumlahSyair = bagian.where((p) => p.length >= 2).length;

    if (jumlahSyair < 2) {
      return SelectableText(
        teks,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: TextStyle(fontFamily: 'Amiri', fontSize: ukuran, height: 2.0),
      );
    }

    final tema = Theme.of(context);
    return LayoutBuilder(
      builder: (context, kendala) {
        // Satu ukuran huruf untuk semua bait, secukupnya agar setiap
        // bagian muat satu baris (paling kecil 62% dari pilihan pengguna).
        var ukuranPakai = ukuran;
        for (final p in bagian) {
          if (p.length < 2) {
            continue;
          }
          final lebarBagian =
              (kendala.maxWidth - _lebarHias * (p.length - 1) - 8) / p.length;
          final u = _ukuranMuat(p, lebarBagian, ukuran);
          if (u < ukuranPakai) {
            ukuranPakai = u;
          }
        }
        final gaya = TextStyle(
          fontFamily: 'Amiri',
          fontSize: ukuranPakai,
          height: 1.9,
        );

        final anak = <Widget>[];
        for (var i = 0; i < bagian.length; i++) {
          final p = bagian[i];
          if (i > 0) {
            anak.add(
              Divider(height: 1, color: tema.colorScheme.outlineVariant),
            );
          }
          Widget isi;
          if (p.length >= 2) {
            isi = Row(
              textDirection: TextDirection.rtl,
              children: [
                for (var j = 0; j < p.length; j++) ...[
                  if (j > 0)
                    SizedBox(
                      width: _lebarHias,
                      child: Icon(
                        Icons.filter_vintage_outlined,
                        size: 16,
                        color: tema.colorScheme.primary,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      p[j],
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: gaya,
                    ),
                  ),
                ],
              ],
            );
          } else {
            isi = Text(
              p.isEmpty ? '' : p.first,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: gaya,
            );
          }
          anak.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: isi,
            ),
          );
        }
        return SelectionArea(child: Column(children: anak));
      },
    );
  }
}
