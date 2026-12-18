import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'tanggal.dart';

/// Urutan nama sholat; sejajar dengan [HariJadwal.waktuSholat].
const List<String> namaSholat = [
  'Subuh',
  'Dzuhur',
  'Ashar',
  'Maghrib',
  'Isya',
];

/// Jadwal sholat satu hari. Jam berupa teks "HH:mm" menurut zona waktu kota.
class HariJadwal {
  final int tahun;
  final int bulan;
  final int hari;
  final String subuh;
  final String terbit;
  final String dzuhur;
  final String ashar;
  final String maghrib;
  final String isya;
  final String zona;

  const HariJadwal({
    required this.tahun,
    required this.bulan,
    required this.hari,
    required this.subuh,
    required this.terbit,
    required this.dzuhur,
    required this.ashar,
    required this.maghrib,
    required this.isya,
    required this.zona,
  });

  /// Lima waktu sholat, urutannya sama dengan [namaSholat].
  List<String> get waktuSholat => [subuh, dzuhur, ashar, maghrib, isya];

  Map<String, dynamic> toJson() => {
        'y': tahun,
        'm': bulan,
        'd': hari,
        'fa': subuh,
        'sr': terbit,
        'dh': dzuhur,
        'as': ashar,
        'mg': maghrib,
        'is': isya,
        'z': zona,
      };

  factory HariJadwal.fromJson(Map<String, dynamic> j) {
    return HariJadwal(
      tahun: j['y'] as int,
      bulan: j['m'] as int,
      hari: j['d'] as int,
      subuh: j['fa'] as String,
      terbit: j['sr'] as String,
      dzuhur: j['dh'] as String,
      ashar: j['as'] as String,
      maghrib: j['mg'] as String,
      isya: j['is'] as String,
      zona: j['z'] as String,
    );
  }
}

/// Jadwal hari ini dan (jika ada) besok.
class JadwalHari {
  final HariJadwal hariIni;
  final HariJadwal? besok;

  const JadwalHari(this.hariIni, this.besok);
}

/// Mengambil jadwal sholat sebulan penuh dari Aladhan API (metode 20 =
/// Kementerian Agama RI) dan menyimpannya di HP agar tetap bisa dipakai
/// tanpa internet.
class JadwalService {
  static const String _host = 'api.aladhan.com';

  /// Harus dipanggil sekali saat aplikasi mulai.
  static void siapkanZona() {
    tzdata.initializeTimeZones();
  }

  static tz.Location lokasi(String zona) {
    try {
      return tz.getLocation(zona);
    } catch (_) {
      return tz.getLocation('Asia/Jakarta');
    }
  }

  static String singkatanZona(String zona) {
    switch (zona) {
      case 'Asia/Makassar':
        return 'WITA';
      case 'Asia/Jayapura':
        return 'WIT';
      default:
        return 'WIB';
    }
  }

  static String _kunci(String kota, int tahun, int bulan) =>
      'jadwal_${kota}_${tahun}_$bulan';

  /// Jadwal satu bulan. Memakai salinan di HP jika ada, kecuali [paksa] true.
  /// Jika unduhan gagal tetapi salinan lama ada, salinan lama dipakai.
  static Future<List<HariJadwal>> ambilBulan(
    String kota,
    int tahun,
    int bulan, {
    bool paksa = false,
  }) async {
    List<HariJadwal>? tersimpan;
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString(_kunci(kota, tahun, bulan));
      if (teks != null) {
        final daftar = (json.decode(teks) as List<dynamic>)
            .map((e) => HariJadwal.fromJson(e as Map<String, dynamic>))
            .toList();
        if (daftar.isNotEmpty) {
          tersimpan = daftar;
        }
      }
    } catch (_) {
      tersimpan = null;
    }

    if (tersimpan != null && !paksa) {
      return tersimpan;
    }

    try {
      final hasil = await _unduhBulan(kota, tahun, bulan);
      try {
        await prefs?.setString(
          _kunci(kota, tahun, bulan),
          json.encode(hasil.map((h) => h.toJson()).toList()),
        );
      } catch (_) {}
      return hasil;
    } catch (e) {
      if (tersimpan != null) {
        return tersimpan;
      }
      rethrow;
    }
  }

  static Future<List<HariJadwal>> _unduhBulan(
    String kota,
    int tahun,
    int bulan,
  ) async {
    final uri = Uri.https(_host, '/v1/calendarByCity/$tahun/${dua(bulan)}', {
      'city': kota,
      'country': 'Indonesia',
      'method': '20',
    });

    final respons = await http.get(uri).timeout(const Duration(seconds: 20));
    if (respons.statusCode != 200) {
      throw Exception('Gagal mengambil jadwal (kode ${respons.statusCode})');
    }

    final badan =
        json.decode(utf8.decode(respons.bodyBytes)) as Map<String, dynamic>;
    final data = badan['data'];
    if (data is! List) {
      throw Exception('Format jadwal tidak dikenali');
    }

    final hasil = <HariJadwal>[];
    for (final item in data) {
      final m = item as Map<String, dynamic>;
      final waktu = m['timings'] as Map<String, dynamic>;
      final tanggal = m['date'] as Map<String, dynamic>;
      final g = tanggal['gregorian'] as Map<String, dynamic>;
      final gBulan = g['month'] as Map<String, dynamic>;
      final meta = m['meta'] as Map<String, dynamic>;

      hasil.add(
        HariJadwal(
          tahun: int.parse(g['year'].toString()),
          bulan: int.parse(gBulan['number'].toString()),
          hari: int.parse(g['day'].toString()),
          subuh: _jam(waktu['Fajr']),
          terbit: _jam(waktu['Sunrise']),
          dzuhur: _jam(waktu['Dhuhr']),
          ashar: _jam(waktu['Asr']),
          maghrib: _jam(waktu['Maghrib']),
          isya: _jam(waktu['Isha']),
          zona: meta['timezone'].toString(),
        ),
      );
    }

    if (hasil.isEmpty) {
      throw Exception('Jadwal kosong');
    }
    return hasil;
  }

  /// API kadang menulis jam sebagai "04:35 (WIB)". Ambil "04:35" saja.
  static String _jam(dynamic nilai) {
    final teks = nilai.toString().trim().split(' ').first;
    final cocok = RegExp(r'^\d{1,2}:\d{2}$').hasMatch(teks);
    if (!cocok) {
      throw FormatException('Format jam tidak dikenali: $teks');
    }
    return teks.length == 4 ? '0$teks' : teks;
  }

  /// Jadwal hari ini (menurut zona waktu kota) dan besok.
  static Future<JadwalHari> ambilHariIni(
    String kota, {
    bool paksa = false,
  }) async {
    final perangkat = DateTime.now();
    var daftar = await ambilBulan(
      kota,
      perangkat.year,
      perangkat.month,
      paksa: paksa,
    );

    final loc = lokasi(daftar.first.zona);
    final w = tz.TZDateTime.now(loc);
    if (w.year != perangkat.year || w.month != perangkat.month) {
      daftar = await ambilBulan(kota, w.year, w.month, paksa: paksa);
    }

    final idx = daftar.indexWhere(
      (h) => h.tahun == w.year && h.bulan == w.month && h.hari == w.day,
    );
    if (idx < 0) {
      throw Exception('Jadwal hari ini tidak ditemukan');
    }

    final hariIni = daftar[idx];
    HariJadwal? besok;
    if (idx + 1 < daftar.length) {
      besok = daftar[idx + 1];
    } else {
      try {
        final tahunDepan = w.month == 12 ? w.year + 1 : w.year;
        final bulanDepan = w.month == 12 ? 1 : w.month + 1;
        final depan = await ambilBulan(kota, tahunDepan, bulanDepan);
        if (depan.isNotEmpty) {
          besok = depan.first;
        }
      } catch (_) {
        besok = null;
      }
    }
    return JadwalHari(hariIni, besok);
  }
}
