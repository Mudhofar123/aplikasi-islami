import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models.dart';

/// Membaca konten bacaan dan artikel dari folder assets/data.
class DataService {
  static Future<List<Bacaan>> muatBacaan() async {
    final teks = await rootBundle.loadString('assets/data/bacaan.json');
    final daftar = json.decode(teks) as List<dynamic>;
    return daftar
        .map((e) => Bacaan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<Artikel>> muatArtikel() async {
    final teks = await rootBundle.loadString('assets/data/artikel.json');
    final daftar = json.decode(teks) as List<dynamic>;
    return daftar
        .map((e) => Artikel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
