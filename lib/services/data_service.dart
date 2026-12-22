import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';

/// Alamat folder konten online (repositori GitHub Anda, harus PUBLIC).
/// Jika nama akun, repositori, atau cabang berubah, ubah alamat ini.
const String alamatKonten =
    'https://raw.githubusercontent.com/Mudhofar123/aplikasi-islami/main/assets/data/';

/// Alamat folder gambar artikel di GitHub. Isi kolom "gambar" di artikel.json
/// dengan nama file di folder ini (atau alamat lengkap https://...).
const String alamatGambarArtikel =
    'https://raw.githubusercontent.com/Mudhofar123/aplikasi-islami/main/assets/images/artikel/';

/// Alamat folder gambar banner beranda di GitHub.
const String alamatGambarBannerFolder =
    'https://raw.githubusercontent.com/Mudhofar123/aplikasi-islami/main/assets/images/banner/';

/// Mengubah nama file banner menjadi alamat lengkap (atau null jika kosong).
String? alamatGambarBanner(String gambar) {
  final g = gambar.trim();
  if (g.isEmpty) {
    return null;
  }
  if (g.startsWith('http://') || g.startsWith('https://')) {
    return g;
  }
  return '$alamatGambarBannerFolder${Uri.encodeComponent(g)}';
}

/// Mengubah isi kolom "gambar" menjadi alamat lengkap (atau null jika kosong).
String? alamatGambar(String gambar) {
  final g = gambar.trim();
  if (g.isEmpty) {
    return null;
  }
  if (g.startsWith('http://') || g.startsWith('https://')) {
    return g;
  }
  return '$alamatGambarArtikel${Uri.encodeComponent(g)}';
}

const String _fileBacaan = 'bacaan.json';
const String _fileArtikel = 'artikel.json';
const String _fileAgenda = 'agenda.json';
const String _filePengumuman = 'pengumuman.json';

/// Mengelola konten bacaan dan artikel.
///
/// Urutan sumber data:
/// 1. Salinan terakhir yang pernah diunduh (tersimpan di HP).
/// 2. Isi bawaan yang tertanam di aplikasi (assets/data), jika belum pernah mengunduh.
/// Setelah itu aplikasi mencoba mengunduh versi terbaru dari GitHub.
/// Jika unduhan gagal atau isinya rusak, isi yang lama tetap dipakai.
class DataService {
  // ---------- Bacaan ----------

  static Future<List<Bacaan>> muatBacaanLokal() async {
    final teks = await _teksLokal(_fileBacaan, _parseBacaan);
    return _parseBacaan(teks);
  }

  /// Mengembalikan daftar baru jika ada pembaruan, atau null jika tidak ada
  /// perubahan / unduhan gagal.
  static Future<List<Bacaan>?> segarkanBacaan() async {
    final teks = await _unduhJikaBerubah(_fileBacaan, _parseBacaan);
    return teks == null ? null : _parseBacaan(teks);
  }

  // ---------- Artikel ----------

  static Future<List<Artikel>> muatArtikelLokal() async {
    final teks = await _teksLokal(_fileArtikel, _parseArtikel);
    return _parseArtikel(teks);
  }

  static Future<List<Artikel>?> segarkanArtikel() async {
    final teks = await _unduhJikaBerubah(_fileArtikel, _parseArtikel);
    return teks == null ? null : _parseArtikel(teks);
  }

  // ---------- Agenda ----------

  static Future<List<Agenda>> muatAgendaLokal() async {
    final teks = await _teksLokal(_fileAgenda, _parseAgenda);
    return _parseAgenda(teks);
  }

  static Future<List<Agenda>?> segarkanAgenda() async {
    final teks = await _unduhJikaBerubah(_fileAgenda, _parseAgenda);
    return teks == null ? null : _parseAgenda(teks);
  }

  // ---------- Pengumuman & berita ----------

  static Future<List<Pengumuman>> muatPengumumanLokal() async {
    final teks = await _teksLokal(_filePengumuman, _parsePengumuman);
    return _parsePengumuman(teks);
  }

  static Future<List<Pengumuman>?> segarkanPengumuman() async {
    final teks = await _unduhJikaBerubah(_filePengumuman, _parsePengumuman);
    return teks == null ? null : _parsePengumuman(teks);
  }

  // ---------- Bagian dalam ----------

  static List<Agenda> _parseAgenda(String teks) {
    final daftar = json.decode(teks) as List<dynamic>;
    return daftar
        .map((e) => Agenda.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static List<Pengumuman> _parsePengumuman(String teks) {
    final daftar = json.decode(teks) as List<dynamic>;
    return daftar
        .map((e) => Pengumuman.fromJson(e as Map<String, dynamic>))
        .toList();
  }


  static List<Bacaan> _parseBacaan(String teks) {
    final daftar = json.decode(teks) as List<dynamic>;
    // Satu bacaan yang rusak dilewati, tidak menggagalkan seluruh daftar.
    final hasil = <Bacaan>[];
    for (final e in daftar) {
      try {
        final b = Bacaan.fromJson(e as Map<String, dynamic>);
        if (b.judul.isNotEmpty) {
          hasil.add(b);
        }
      } catch (_) {}
    }
    return hasil;
  }

  static List<Artikel> _parseArtikel(String teks) {
    final daftar = json.decode(teks) as List<dynamic>;
    final hasil = <Artikel>[];
    for (final e in daftar) {
      try {
        final a = Artikel.fromJson(e as Map<String, dynamic>);
        if (a.judul.isNotEmpty) {
          hasil.add(a);
        }
      } catch (_) {}
    }
    return hasil;
  }

  static String _kunciCache(String file) => 'cache_$file';

  /// Teks yang dipakai saat ini: salinan unduhan jika valid, kalau tidak isi bawaan.
  static Future<String> _teksLokal(
    String file,
    Object Function(String) validasi,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cache = prefs.getString(_kunciCache(file));
      if (cache != null) {
        validasi(cache); // melempar error jika rusak
        return cache;
      }
    } catch (_) {
      // salinan rusak atau tidak terbaca: pakai isi bawaan
    }
    return rootBundle.loadString('assets/data/$file');
  }

  /// Mengunduh file dari GitHub. Mengembalikan teksnya hanya jika valid dan
  /// berbeda dari yang sedang dipakai; selain itu null.
  static Future<String?> _unduhJikaBerubah(
    String file,
    Object Function(String) validasi,
  ) async {
    try {
      final respons = await http
          .get(Uri.parse('$alamatKonten$file'))
          .timeout(const Duration(seconds: 10));
      if (respons.statusCode != 200) return null;

      final baru = utf8.decode(respons.bodyBytes);
      validasi(baru); // jika JSON salah, lompat ke catch dan abaikan

      final saatIni = await _teksLokal(file, validasi);
      if (_normal(saatIni) == _normal(baru)) return null;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kunciCache(file), baru);
      return baru;
    } catch (_) {
      return null;
    }
  }

  static String _normal(String s) => s.replaceAll('\r\n', '\n').trim();
}
