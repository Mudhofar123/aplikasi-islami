import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Satu item yang disimpan di Favorit. Isinya disalin lengkap sehingga
/// tetap bisa dibuka walau HP sedang offline.
class ItemFavorit {
  /// "bacaan", "artikel", atau "pengumuman".
  final String jenis;
  final String id;
  final String judul;
  final String sub;
  final Map<String, dynamic> data;

  ItemFavorit({
    required this.jenis,
    required this.id,
    required this.judul,
    this.sub = '',
    required this.data,
  });

  Map<String, dynamic> toJson() => {
        'jenis': jenis,
        'id': id,
        'judul': judul,
        'sub': sub,
        'data': data,
      };

  factory ItemFavorit.fromJson(Map<String, dynamic> j) {
    final d = j['data'];
    return ItemFavorit(
      jenis: (j['jenis'] ?? '').toString(),
      id: (j['id'] ?? '').toString(),
      judul: (j['judul'] ?? '').toString(),
      sub: (j['sub'] ?? '').toString(),
      data: d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{},
    );
  }
}

/// Menyimpan daftar favorit di HP (SharedPreferences).
class FavoritService {
  static const String _kunci = 'favorit_v1';

  /// Angka ini naik setiap kali daftar favorit berubah.
  static final ValueNotifier<int> perubahan = ValueNotifier<int>(0);

  static Future<List<ItemFavorit>> muat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString(_kunci);
      if (teks == null) {
        return <ItemFavorit>[];
      }
      final daftar = json.decode(teks);
      final hasil = <ItemFavorit>[];
      if (daftar is List) {
        for (final e in daftar) {
          if (e is Map) {
            hasil.add(ItemFavorit.fromJson(Map<String, dynamic>.from(e)));
          }
        }
      }
      return hasil;
    } catch (_) {
      return <ItemFavorit>[];
    }
  }

  static Future<void> _simpan(List<ItemFavorit> daftar) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kunci,
      json.encode(daftar.map((e) => e.toJson()).toList()),
    );
    perubahan.value = perubahan.value + 1;
  }

  static Future<bool> ada(String jenis, String id) async {
    final daftar = await muat();
    return daftar.any((e) => e.jenis == jenis && e.id == id);
  }

  /// Menyimpan jika belum ada, menghapus jika sudah ada.
  /// Mengembalikan true jika item sekarang menjadi favorit.
  static Future<bool> alih(ItemFavorit item) async {
    final daftar = await muat();
    final sebelum = daftar.length;
    daftar.removeWhere((e) => e.jenis == item.jenis && e.id == item.id);
    final jadiFavorit = daftar.length == sebelum;
    if (jadiFavorit) {
      daftar.insert(0, item);
    }
    await _simpan(daftar);
    return jadiFavorit;
  }

  static Future<void> hapus(String jenis, String id) async {
    final daftar = await muat();
    daftar.removeWhere((e) => e.jenis == jenis && e.id == id);
    await _simpan(daftar);
  }
}
