import 'dart:convert';

import 'package:http/http.dart' as http;

class JadwalSholat {
  final String subuh;
  final String terbit;
  final String dzuhur;
  final String ashar;
  final String maghrib;
  final String isya;
  final String tanggalMasehi;
  final String tanggalHijriah;

  const JadwalSholat({
    required this.subuh,
    required this.terbit,
    required this.dzuhur,
    required this.ashar,
    required this.maghrib,
    required this.isya,
    required this.tanggalMasehi,
    required this.tanggalHijriah,
  });
}

/// Mengambil jadwal sholat hari ini dari Aladhan API.
/// Metode 20 = Kementerian Agama Republik Indonesia (Kemenag).
class JadwalService {
  static Future<JadwalSholat> ambil(String kota) async {
    final uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
      'city': kota,
      'country': 'Indonesia',
      'method': '20',
    });

    final respons = await http.get(uri).timeout(const Duration(seconds: 15));
    if (respons.statusCode != 200) {
      throw Exception('Gagal mengambil jadwal (kode ${respons.statusCode})');
    }

    final data = json.decode(respons.body)['data'] as Map<String, dynamic>;
    final waktu = data['timings'] as Map<String, dynamic>;
    final tanggal = data['date'] as Map<String, dynamic>;
    final hijriah = tanggal['hijri'] as Map<String, dynamic>;
    final bulanHijriah = hijriah['month'] as Map<String, dynamic>;

    // API kadang menambahkan zona waktu, misal "04:35 (WIB)". Ambil jamnya saja.
    String bersih(dynamic nilai) => (nilai as String).split(' ').first;

    return JadwalSholat(
      subuh: bersih(waktu['Fajr']),
      terbit: bersih(waktu['Sunrise']),
      dzuhur: bersih(waktu['Dhuhr']),
      ashar: bersih(waktu['Asr']),
      maghrib: bersih(waktu['Maghrib']),
      isya: bersih(waktu['Isha']),
      tanggalMasehi: tanggal['readable'] as String,
      tanggalHijriah:
          '${hijriah['day']} ${bulanHijriah['en']} ${hijriah['year']} H',
    );
  }
}
