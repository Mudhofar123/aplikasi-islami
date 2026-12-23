import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'data_service.dart';

class KontakProfil {
  /// whatsapp, telepon, email, instagram, youtube, facebook, tiktok, web.
  final String jenis;
  final String nama;
  final String nilai;

  const KontakProfil({
    required this.jenis,
    required this.nama,
    required this.nilai,
  });
}

class PengurusProfil {
  final String jabatan;
  final String nama;

  const PengurusProfil({required this.jabatan, required this.nama});
}

/// Isi halaman Profil Ranting (dari file profil.json).
class ProfilRanting {
  final String nama;
  final String tagline;
  final String tentang;
  final String visi;
  final List<String> misi;
  final List<PengurusProfil> pengurus;
  final String alamat;
  final String peta;
  final List<KontakProfil> kontak;

  const ProfilRanting({
    this.nama = '',
    this.tagline = '',
    this.tentang = '',
    this.visi = '',
    this.misi = const [],
    this.pengurus = const [],
    this.alamat = '',
    this.peta = '',
    this.kontak = const [],
  });

  factory ProfilRanting.dariTeks(String teks) {
    final data = json.decode(teks);
    if (data is! Map) {
      throw const FormatException('profil.json harus diawali tanda { dan diakhiri }');
    }

    String ambil(String kunci) => (data[kunci] ?? '').toString().trim();

    final misi = <String>[];
    final m = data['misi'];
    if (m is List) {
      for (final e in m) {
        final t = e.toString().trim();
        if (t.isNotEmpty) {
          misi.add(t);
        }
      }
    }

    final pengurus = <PengurusProfil>[];
    final p = data['pengurus'];
    if (p is List) {
      for (final e in p) {
        if (e is Map) {
          final jabatan = (e['jabatan'] ?? '').toString().trim();
          final nama = (e['nama'] ?? '').toString().trim();
          if (jabatan.isNotEmpty || nama.isNotEmpty) {
            pengurus.add(PengurusProfil(jabatan: jabatan, nama: nama));
          }
        }
      }
    }

    final kontak = <KontakProfil>[];
    final k = data['kontak'];
    if (k is List) {
      for (final e in k) {
        if (e is Map) {
          final nilai = (e['nilai'] ?? '').toString().trim();
          if (nilai.isNotEmpty) {
            kontak.add(
              KontakProfil(
                jenis: (e['jenis'] ?? 'web').toString().trim().toLowerCase(),
                nama: (e['nama'] ?? '').toString().trim(),
                nilai: nilai,
              ),
            );
          }
        }
      }
    }

    return ProfilRanting(
      nama: ambil('nama'),
      tagline: ambil('tagline'),
      tentang: ambil('tentang'),
      visi: ambil('visi'),
      misi: misi,
      pengurus: pengurus,
      alamat: ambil('alamat'),
      peta: ambil('peta'),
      kontak: kontak,
    );
  }
}

/// Mengambil profil.json dari GitHub; cadangannya salinan terakhir di HP,
/// lalu isi bawaan di dalam aplikasi.
class ProfilService {
  static const String _berkas = 'profil.json';
  static const String _kunciCache = 'cache_profil.json';

  static Future<ProfilRanting> muat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cache = prefs.getString(_kunciCache);
      if (cache != null) {
        return ProfilRanting.dariTeks(cache);
      }
    } catch (_) {
      // salinan rusak: pakai isi bawaan
    }
    final bawaan = await rootBundle.loadString('assets/data/$_berkas');
    return ProfilRanting.dariTeks(bawaan);
  }

  /// Null jika gagal (tanpa internet atau isi file salah).
  static Future<ProfilRanting?> segarkan() async {
    try {
      final respons = await http
          .get(Uri.parse('$alamatKonten$_berkas'))
          .timeout(const Duration(seconds: 10));
      if (respons.statusCode != 200) {
        return null;
      }
      final baru = utf8.decode(respons.bodyBytes);
      final profil = ProfilRanting.dariTeks(baru);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kunciCache, baru);
      return profil;
    } catch (_) {
      return null;
    }
  }
}
