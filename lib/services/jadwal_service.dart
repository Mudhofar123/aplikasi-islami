import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'pengaturan_service.dart';
import 'tanggal.dart';

/// Urutan nama sholat; sejajar dengan [HariJadwal.waktuSholat].
const List<String> namaSholat = [
  'Subuh',
  'Dzuhur',
  'Ashar',
  'Maghrib',
  'Isya',
];

/// Ihtiyat (waktu pengaman): menit yang ditambahkan pada lima waktu sholat
/// agar sama dengan jadwal Kemenag RI dan NU Online. Ubah angka ini jika
/// jadwal masih berbeda.
const int ihtiyatMenit = 1;

/// Menambah menit pada jam "HH:mm".
String _geserJam(String jam, int menit) {
  final bagian = jam.split(':');
  final total = int.parse(bagian[0]) * 60 + int.parse(bagian[1]) + menit;
  final m = ((total % 1440) + 1440) % 1440;
  final h = m ~/ 60;
  final mm = m % 60;
  return '${h < 10 ? '0' : ''}$h:${mm < 10 ? '0' : ''}$mm';
}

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

  /// Salinan jadwal dengan lima waktu sholat digeser [menit] menit.
  /// Waktu terbit tidak diubah.
  HariJadwal geser(int menit) {
    if (menit == 0) {
      return this;
    }
    return HariJadwal(
      tahun: tahun,
      bulan: bulan,
      hari: hari,
      subuh: _geserJam(subuh, menit),
      terbit: terbit,
      dzuhur: _geserJam(dzuhur, menit),
      ashar: _geserJam(ashar, menit),
      maghrib: _geserJam(maghrib, menit),
      isya: _geserJam(isya, menit),
      zona: zona,
    );
  }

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

  static tz.Location zonaWaktu(String zona) {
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

  static String _kunci(LokasiSholat lokasi, int tahun, int bulan) =>
      'jadwal2_${lokasi.kunci}_${tahun}_$bulan';

  /// Jadwal satu bulan dengan ihtiyat sudah ditambahkan.
  static Future<List<HariJadwal>> ambilBulan(
    LokasiSholat lokasi,
    int tahun,
    int bulan, {
    bool paksa = false,
  }) async {
    final mentah = await _ambilBulanMentah(lokasi, tahun, bulan, paksa: paksa);
    return mentah.map((h) => h.geser(ihtiyatMenit)).toList();
  }

  /// Jadwal satu bulan apa adanya dari Aladhan. Memakai salinan di HP jika
  /// ada, kecuali [paksa] true. Jika unduhan gagal tetapi salinan lama ada,
  /// salinan lama dipakai.
  static Future<List<HariJadwal>> _ambilBulanMentah(
    LokasiSholat lokasi,
    int tahun,
    int bulan, {
    bool paksa = false,
  }) async {
    List<HariJadwal>? tersimpan;
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString(_kunci(lokasi, tahun, bulan));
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
      List<HariJadwal> hasil;
      try {
        hasil = await _unduhBulan(lokasi, tahun, bulan);
      } catch (e) {
        // Cadangan: ambil jadwal hari ini saja dengan alamat lama.
        final sekarang = DateTime.now();
        if (sekarang.year != tahun || sekarang.month != bulan) {
          rethrow;
        }
        final satu = await _unduhHariIni(lokasi, tahun, bulan, sekarang.day);
        return [satu];
      }
      try {
        await prefs?.setString(
          _kunci(lokasi, tahun, bulan),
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

  static Future<HariJadwal> _unduhHariIni(
    LokasiSholat lokasi,
    int tahun,
    int bulan,
    int hari,
  ) async {
    final uri = Uri.https(
      _host,
      '/v1/timings/${dua(hari)}-${dua(bulan)}-$tahun',
      {
        'latitude': lokasi.lat.toStringAsFixed(4),
        'longitude': lokasi.lon.toStringAsFixed(4),
        'method': '20',
      },
    );
    final respons = await http.get(uri).timeout(const Duration(seconds: 20));
    if (respons.statusCode != 200) {
      throw Exception('Gagal mengambil jadwal (kode ${respons.statusCode})');
    }
    final data = (json.decode(utf8.decode(respons.bodyBytes))
        as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final waktu = data['timings'] as Map<String, dynamic>;
    var zona = zonaPerkiraan(lokasi);
    final meta = data['meta'];
    if (meta is Map && meta['timezone'] != null) {
      zona = meta['timezone'].toString();
    }
    return HariJadwal(
      tahun: tahun,
      bulan: bulan,
      hari: hari,
      subuh: _jam(_ambil(waktu, 'Fajr')),
      terbit: _jam(_ambil(waktu, 'Sunrise')),
      dzuhur: _jam(_ambil(waktu, 'Dhuhr')),
      ashar: _jam(_ambil(waktu, 'Asr')),
      maghrib: _jam(_ambil(waktu, 'Maghrib')),
      isya: _jam(_ambil(waktu, 'Isha')),
      zona: zona,
    );
  }

  static Future<List<HariJadwal>> _unduhBulan(
    LokasiSholat lokasi,
    int tahun,
    int bulan,
  ) async {
    final uri = Uri.https(_host, '/v1/calendar/$tahun/${dua(bulan)}', {
      'latitude': lokasi.lat.toStringAsFixed(4),
      'longitude': lokasi.lon.toStringAsFixed(4),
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

    final zonaCadangan = zonaPerkiraan(lokasi);
    final hasil = <HariJadwal>[];
    var urut = 0;
    for (final item in data) {
      urut++;
      final m = item as Map<String, dynamic>;
      final waktu = m['timings'] as Map<String, dynamic>;

      var zona = zonaCadangan;
      final meta = m['meta'];
      if (meta is Map && meta['timezone'] != null) {
        zona = meta['timezone'].toString();
      }

      // Hari diambil dari urutan data (tanggal 1, 2, 3, ...), sehingga tidak
      // bergantung pada format tanggal dari API.
      hasil.add(
        HariJadwal(
          tahun: tahun,
          bulan: bulan,
          hari: urut,
          subuh: _jam(_ambil(waktu, 'Fajr')),
          terbit: _jam(_ambil(waktu, 'Sunrise')),
          dzuhur: _jam(_ambil(waktu, 'Dhuhr')),
          ashar: _jam(_ambil(waktu, 'Asr')),
          maghrib: _jam(_ambil(waktu, 'Maghrib')),
          isya: _jam(_ambil(waktu, 'Isha')),
          zona: zona,
        ),
      );
    }

    if (hasil.isEmpty) {
      throw Exception('Jadwal kosong');
    }
    return hasil;
  }

  static dynamic _ambil(Map<String, dynamic> waktu, String kunci) {
    for (final e in waktu.entries) {
      if (e.key.toLowerCase() == kunci.toLowerCase()) {
        return e.value;
      }
    }
    throw FormatException('Waktu $kunci tidak ada di data');
  }

  /// Perkiraan zona waktu dari koordinat, dipakai hanya jika API tidak
  /// menyebutkan zona waktu.
  static String zonaPerkiraan(LokasiSholat lokasi) {
    if (lokasi.lon < 114.4) {
      return 'Asia/Jakarta';
    }
    if (lokasi.lon < 127.0) {
      return 'Asia/Makassar';
    }
    return 'Asia/Jayapura';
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
    LokasiSholat lokasi, {
    bool paksa = false,
  }) async {
    final perangkat = DateTime.now();
    var daftar = await ambilBulan(
      lokasi,
      perangkat.year,
      perangkat.month,
      paksa: paksa,
    );

    final loc = zonaWaktu(daftar.first.zona);
    final w = tz.TZDateTime.now(loc);
    if (w.year != perangkat.year || w.month != perangkat.month) {
      daftar = await ambilBulan(lokasi, w.year, w.month, paksa: paksa);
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
        final depan = await ambilBulan(lokasi, tahunDepan, bulanDepan);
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
