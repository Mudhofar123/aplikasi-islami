import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lokasi yang dipakai untuk menghitung jadwal sholat.
class LokasiSholat {
  final String nama;
  final double lat;
  final double lon;

  const LokasiSholat(this.nama, this.lat, this.lon);

  /// Kunci untuk menyimpan jadwal di HP (ketelitian sekitar 1 km).
  String get kunci => '${lat.toStringAsFixed(2)}_${lon.toStringAsFixed(2)}';

  String get koordinat => '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';

  Map<String, dynamic> toJson() => {'n': nama, 'la': lat, 'lo': lon};

  factory LokasiSholat.fromJson(Map<String, dynamic> j) {
    return LokasiSholat(
      j['n'].toString(),
      (j['la'] as num).toDouble(),
      (j['lo'] as num).toDouble(),
    );
  }
}

/// Pengaturan umum yang dipakai beberapa halaman sekaligus.
class PengaturanService {
  /// Lokasi HP untuk jadwal sholat dan pengingat. Null = belum diatur.
  static final ValueNotifier<LokasiSholat?> lokasi =
      ValueNotifier<LokasiSholat?>(null);

  /// Koreksi tanggal Hijriah dalam hari (-2 sampai +2).
  static final ValueNotifier<int> koreksiHijriah = ValueNotifier<int>(0);

  static Future<void> muat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString('lokasi');
      if (teks != null) {
        try {
          lokasi.value =
              LokasiSholat.fromJson(json.decode(teks) as Map<String, dynamic>);
        } catch (_) {
          lokasi.value = null;
        }
      }
      var k = prefs.getInt('koreksi_hijriah') ?? 0;
      if (k < -2) {
        k = -2;
      }
      if (k > 2) {
        k = 2;
      }
      koreksiHijriah.value = k;
    } catch (_) {
      // Jika gagal membaca, pakai nilai bawaan.
    }
  }

  static Future<void> setLokasi(LokasiSholat nilai) async {
    lokasi.value = nilai;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lokasi', json.encode(nilai.toJson()));
    } catch (_) {}
  }

  static Future<void> setKoreksiHijriah(int nilai) async {
    if (nilai < -2 || nilai > 2) {
      return;
    }
    koreksiHijriah.value = nilai;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('koreksi_hijriah', nilai);
    } catch (_) {}
  }
}
