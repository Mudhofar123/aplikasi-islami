import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'data_service.dart';

/// Satu slide banner di beranda.
class IsiBanner {
  /// Nama file di folder assets/images/banner (atau alamat https lengkap).
  /// Kosong = memakai gambar masjid bawaan aplikasi.
  final String gambar;
  final String judul;
  final String pil;

  /// Alamat yang dibuka saat banner diketuk (boleh kosong).
  final String tautan;

  const IsiBanner({
    this.gambar = '',
    this.judul = '',
    this.pil = '',
    this.tautan = '',
  });

  Map<String, dynamic> toJson() => {
        'gambar': gambar,
        'judul': judul,
        'pil': pil,
        'tautan': tautan,
      };

  factory IsiBanner.fromJson(Map<String, dynamic> j) {
    return IsiBanner(
      gambar: (j['gambar'] ?? '').toString().trim(),
      judul: (j['judul'] ?? '').toString(),
      pil: (j['pil'] ?? '').toString(),
      tautan: (j['tautan'] ?? '').toString().trim(),
    );
  }

  bool get kosong =>
      gambar.isEmpty && judul.isEmpty && pil.isEmpty && tautan.isEmpty;
}

/// Mengambil daftar banner dari file banner.json di GitHub.
class BannerService {
  static const String _kunciCache = 'cache_banner';
  static const int _maksimal = 8;

  static List<IsiBanner> _urai(String teks) {
    final data = json.decode(teks);
    final hasil = <IsiBanner>[];
    if (data is Map && data['slide'] is List) {
      for (final e in data['slide'] as List) {
        if (e is Map<String, dynamic>) {
          final b = IsiBanner.fromJson(e);
          if (!b.kosong) {
            hasil.add(b);
          }
        }
        if (hasil.length >= _maksimal) {
          break;
        }
      }
    }
    return hasil;
  }

  /// Daftar terakhir yang tersimpan di HP (kosong jika belum ada).
  static Future<List<IsiBanner>> muatCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString(_kunciCache);
      if (teks == null) {
        return [];
      }
      final daftar = json.decode(teks) as List<dynamic>;
      return daftar
          .map((e) => IsiBanner.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Mengambil daftar terbaru. Null jika gagal (misalnya tanpa internet).
  /// Daftar kosong berarti pemilik tidak mengisi slide: pakai banner bawaan.
  static Future<List<IsiBanner>?> segarkan() async {
    String? teks;
    try {
      final respons = await http
          .get(Uri.parse('${alamatKonten}banner.json'))
          .timeout(const Duration(seconds: 10));
      if (respons.statusCode == 200) {
        final kandidat = utf8.decode(respons.bodyBytes);
        _urai(kandidat); // memastikan JSON benar
        teks = kandidat;
      }
    } catch (_) {
      teks = null;
    }
    if (teks == null) {
      return null;
    }
    try {
      final hasil = _urai(teks);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kunciCache,
        json.encode(hasil.map((b) => b.toJson()).toList()),
      );
      return hasil;
    } catch (_) {
      return null;
    }
  }
}
