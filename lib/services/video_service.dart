import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'data_service.dart';

/// Satu video YouTube.
class VideoYoutube {
  final String id;
  final String judul;

  /// Tanggal tayang dalam format ISO (boleh kosong).
  final String tanggal;

  const VideoYoutube(this.id, this.judul, this.tanggal);

  String get gambarKecil => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
  String get alamatYoutube => 'https://www.youtube.com/watch?v=$id';

  DateTime? get tanggalDate => DateTime.tryParse(tanggal)?.toLocal();

  Map<String, dynamic> toJson() => {'id': id, 'judul': judul, 'tanggal': tanggal};

  factory VideoYoutube.fromJson(Map<String, dynamic> j) {
    return VideoYoutube(
      (j['id'] ?? '').toString(),
      (j['judul'] ?? '').toString(),
      (j['tanggal'] ?? '').toString(),
    );
  }
}

/// Mengambil daftar video.
///
/// Sumber:
/// 1. Channel YouTube (kolom "channel_id" di video.json): video terbaru
///    (sekitar 15) diambil otomatis lewat feed RSS resmi YouTube.
/// 2. Daftar manual (kolom "video" di video.json): video lain yang ingin
///    ditampilkan, ditulis dengan link atau kode videonya.
class VideoService {
  static const String _kunciCache = 'cache_video_gabungan';

  /// Daftar terakhir yang tersimpan di HP (kosong jika belum ada).
  static Future<List<VideoYoutube>> muatCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString(_kunciCache);
      if (teks == null) {
        return [];
      }
      final daftar = json.decode(teks) as List<dynamic>;
      return daftar
          .map((e) => VideoYoutube.fromJson(e as Map<String, dynamic>))
          .where((v) => v.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Mengambil daftar terbaru. Mengembalikan null jika tidak ada yang bisa
  /// diperoleh (misalnya tidak ada internet).
  static Future<List<VideoYoutube>?> segarkan() async {
    final konfig = await _bacaKonfigurasi();
    if (konfig == null) {
      return null;
    }

    final idChannel = _ambilIdChannel((konfig['channel_id'] ?? '').toString());
    final manual = <VideoYoutube>[];
    final daftarManual = konfig['video'];
    if (daftarManual is List) {
      for (final e in daftarManual) {
        if (e is Map) {
          final id = ambilIdVideo(
            (e['id'] ?? e['link'] ?? e['url'] ?? '').toString(),
          );
          if (id != null) {
            manual.add(
              VideoYoutube(
                id,
                (e['judul'] ?? 'Video').toString(),
                (e['tanggal'] ?? '').toString(),
              ),
            );
          }
        }
      }
    }

    var dariChannel = <VideoYoutube>[];
    var channelGagal = false;
    if (idChannel.isNotEmpty) {
      try {
        dariChannel = await _unduhFeed(idChannel);
      } catch (_) {
        channelGagal = true;
      }
    }
    if (channelGagal) {
      // Tidak ada internet / YouTube tidak bisa dihubungi: pakai salinan lama.
      dariChannel = await muatCache();
    }

    final hasil = <VideoYoutube>[];
    final sudah = <String>{};
    for (final v in [...dariChannel, ...manual]) {
      if (v.id.isNotEmpty && sudah.add(v.id)) {
        hasil.add(v);
      }
    }

    if (channelGagal) {
      return hasil.isEmpty ? null : hasil;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kunciCache,
        json.encode(hasil.map((v) => v.toJson()).toList()),
      );
    } catch (_) {}
    return hasil;
  }

  // ---------- Bagian dalam ----------

  static Future<Map<String, dynamic>?> _bacaKonfigurasi() async {
    String? teks;
    try {
      final respons = await http
          .get(Uri.parse('${alamatKonten}video.json'))
          .timeout(const Duration(seconds: 10));
      if (respons.statusCode == 200) {
        final kandidat = utf8.decode(respons.bodyBytes);
        json.decode(kandidat); // memastikan JSON benar
        teks = kandidat;
      }
    } catch (_) {
      teks = null;
    }
    if (teks == null) {
      try {
        teks = await rootBundle.loadString('assets/data/video.json');
      } catch (_) {
        return null;
      }
    }
    try {
      final data = json.decode(teks);
      if (data is Map<String, dynamic>) {
        return data;
      }
    } catch (_) {}
    return null;
  }

  static Future<List<VideoYoutube>> _unduhFeed(String idChannel) async {
    final respons = await http
        .get(
          Uri.parse(
            'https://www.youtube.com/feeds/videos.xml?channel_id=$idChannel',
          ),
        )
        .timeout(const Duration(seconds: 15));
    if (respons.statusCode != 200) {
      throw Exception('Feed YouTube: ${respons.statusCode}');
    }
    final xml = utf8.decode(respons.bodyBytes);
    final hasil = <VideoYoutube>[];
    for (final m in RegExp(r'<entry>([\s\S]*?)</entry>').allMatches(xml)) {
      final blok = m.group(1) ?? '';
      final id = RegExp(r'<yt:videoId>([^<]+)</yt:videoId>')
          .firstMatch(blok)
          ?.group(1);
      if (id == null) {
        continue;
      }
      final judul =
          RegExp(r'<title>([^<]*)</title>').firstMatch(blok)?.group(1) ?? '';
      final tanggal = RegExp(r'<published>([^<]+)</published>')
              .firstMatch(blok)
              ?.group(1) ??
          '';
      hasil.add(VideoYoutube(id.trim(), _dekode(judul), tanggal.trim()));
    }
    return hasil;
  }

  static String _dekode(String s) {
    return s
        .replaceAllMapped(
          RegExp(r'&#(\d+);'),
          (m) => String.fromCharCode(int.parse(m.group(1)!)),
        )
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&')
        .trim();
  }

  /// Menerima kode channel (UCxxxx) atau tautan yang memuatnya.
  static String _ambilIdChannel(String s) {
    final m = RegExp(r'UC[\w-]{22}').firstMatch(s);
    return m?.group(0) ?? '';
  }

  /// Menerima kode video (11 huruf) atau tautan YouTube biasa/pendek/shorts.
  static String? ambilIdVideo(String s) {
    final t = s.trim();
    if (RegExp(r'^[\w-]{11}$').hasMatch(t)) {
      return t;
    }
    final m = RegExp(r'(?:v=|youtu\.be/|shorts/|embed/|live/)([\w-]{11})')
        .firstMatch(t);
    return m?.group(1);
  }
}
