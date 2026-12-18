/// Tanggal Hijriah.
class TanggalHijriah {
  final int tahun;
  final int bulan; // 1 - 12
  final int hari;

  const TanggalHijriah(this.tahun, this.bulan, this.hari);

  String get namaBulan {
    var i = bulan - 1;
    if (i < 0) {
      i = 0;
    }
    if (i > 11) {
      i = 11;
    }
    return HijriService.namaBulan[i];
  }

  /// Contoh: "17 Rajab 1448 H".
  String get teks => '$hari $namaBulan $tahun H';
}

/// Perhitungan tanggal Hijriah secara offline (hisab tabel / "Kuwaiti algorithm").
///
/// Hasilnya PERKIRAAN dan bisa berbeda 1-2 hari dari penetapan resmi
/// pemerintah atau PBNU (yang memakai rukyat/hisab imkanur rukyat).
/// Karena itu tersedia pengaturan koreksi hari di menu Pengaturan.
class HijriService {
  static const List<String> namaBulan = [
    'Muharram',
    'Safar',
    'Rabiul Awal',
    'Rabiul Akhir',
    'Jumadil Awal',
    'Jumadil Akhir',
    'Rajab',
    "Sya'ban",
    'Ramadhan',
    'Syawal',
    "Dzulqa'dah",
    'Dzulhijjah',
  ];

  /// [koreksi] menggeser hasil dalam hari. Misalnya +1 berarti tanggal
  /// Hijriah dimajukan satu hari dari hasil perhitungan.
  static TanggalHijriah dariMasehi(
    int tahun,
    int bulan,
    int hari, {
    int koreksi = 0,
  }) {
    final jd = DateTime.utc(tahun, bulan, hari)
            .difference(DateTime.utc(1970, 1, 1))
            .inDays +
        2440588 +
        koreksi;

    var l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final m = (24 * l) ~/ 709;
    final d = l - (709 * m) ~/ 24;
    final y = 30 * n + j - 30;
    return TanggalHijriah(y, m, d);
  }

  /// Nama hari besar Islam jika tanggal Hijriah ini adalah hari besar.
  static String? hariBesar(TanggalHijriah h) {
    if (h.bulan == 1 && h.hari == 1) return 'Tahun Baru Islam';
    if (h.bulan == 1 && h.hari == 10) return 'Hari Asyura';
    if (h.bulan == 3 && h.hari == 12) return 'Maulid Nabi Muhammad SAW';
    if (h.bulan == 7 && h.hari == 27) return "Isra Mi'raj";
    if (h.bulan == 8 && h.hari == 15) return "Nisfu Sya'ban";
    if (h.bulan == 9 && h.hari == 1) return 'Awal Puasa Ramadhan';
    if (h.bulan == 9 && h.hari == 17) return "Nuzulul Qur'an";
    if (h.bulan == 10 && h.hari == 1) return 'Idul Fitri';
    if (h.bulan == 12 && h.hari == 9) return 'Hari Arafah';
    if (h.bulan == 12 && h.hari == 10) return 'Idul Adha';
    return null;
  }
}
