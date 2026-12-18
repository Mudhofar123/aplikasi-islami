import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Daftar kota yang bisa dipilih. Tambahkan kota lain di sini jika perlu.
const List<String> daftarKota = [
  'Jakarta',
  'Bandung',
  'Semarang',
  'Yogyakarta',
  'Surakarta',
  'Surabaya',
  'Malang',
  'Cirebon',
  'Bogor',
  'Medan',
  'Banda Aceh',
  'Padang',
  'Pekanbaru',
  'Palembang',
  'Bandar Lampung',
  'Pontianak',
  'Banjarmasin',
  'Balikpapan',
  'Makassar',
  'Manado',
  'Denpasar',
  'Mataram',
  'Kupang',
  'Ambon',
  'Jayapura',
];

/// Pengaturan umum yang dipakai beberapa halaman sekaligus.
class PengaturanService {
  /// Kota aktif untuk jadwal sholat dan pengingat.
  static final ValueNotifier<String> kota = ValueNotifier<String>('Jakarta');

  /// Koreksi tanggal Hijriah dalam hari (-2 sampai +2).
  static final ValueNotifier<int> koreksiHijriah = ValueNotifier<int>(0);

  static Future<void> muat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tersimpan = prefs.getString('kota');
      if (tersimpan != null && daftarKota.contains(tersimpan)) {
        kota.value = tersimpan;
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

  static Future<void> setKota(String nilai) async {
    if (!daftarKota.contains(nilai)) {
      return;
    }
    kota.value = nilai;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('kota', nilai);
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
