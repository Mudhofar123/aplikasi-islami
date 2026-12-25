import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Nama versi yang ditampilkan di aplikasi. Samakan dengan "version:" di
/// pubspec.yaml setiap kali Anda menaikkan versi.
const String versiAplikasi = '1.4.5';

/// Nomor build aplikasi ini. Diisi otomatis oleh GitHub saat membuat APK
/// (--dart-define=BUILD_NUMBER=...). Nilai 0 berarti tidak diketahui.
const int nomorBuild = int.fromEnvironment('BUILD_NUMBER', defaultValue: 0);

const String _alamatVersi =
    'https://github.com/Mudhofar123/aplikasi-islami/releases/latest/download/versi.json';

/// Alamat unduhan APK terbaru.
const String alamatUnduhApk =
    'https://github.com/Mudhofar123/aplikasi-islami/releases/latest/download/SORBANKU.apk';

class InfoPembaruan {
  final int build;
  final String versi;
  final String catatan;

  const InfoPembaruan(this.build, this.versi, this.catatan);
}

class HasilCekPembaruan {
  /// Terisi jika ada versi yang lebih baru.
  final InfoPembaruan? info;

  /// True jika pemeriksaan gagal (misalnya tanpa internet).
  final bool gagal;

  /// True jika nomor build aplikasi ini tidak diketahui.
  final bool tidakDiketahui;

  const HasilCekPembaruan({
    this.info,
    this.gagal = false,
    this.tidakDiketahui = false,
  });
}

class PembaruanService {
  static const String _kunciDitunda = 'pembaruan_ditunda';

  /// Memeriksa apakah ada versi yang lebih baru di halaman Releases.
  static Future<HasilCekPembaruan> periksa() async {
    if (nomorBuild <= 0) {
      return const HasilCekPembaruan(tidakDiketahui: true);
    }
    try {
      final respons = await http
          .get(Uri.parse(_alamatVersi))
          .timeout(const Duration(seconds: 10));
      if (respons.statusCode != 200) {
        return const HasilCekPembaruan(gagal: true);
      }
      final data = json.decode(utf8.decode(respons.bodyBytes));
      if (data is! Map) {
        return const HasilCekPembaruan(gagal: true);
      }
      final build = int.tryParse((data['build'] ?? '').toString()) ?? 0;
      if (build > nomorBuild) {
        return HasilCekPembaruan(
          info: InfoPembaruan(
            build,
            (data['versi'] ?? '').toString(),
            (data['catatan'] ?? '').toString(),
          ),
        );
      }
      return const HasilCekPembaruan();
    } catch (_) {
      return const HasilCekPembaruan(gagal: true);
    }
  }

  /// Apakah pengguna sudah menekan "Nanti" untuk build ini.
  static Future<bool> sudahDitunda(int build) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getInt(_kunciDitunda) ?? 0) >= build;
    } catch (_) {
      return false;
    }
  }

  static Future<void> tunda(int build) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kunciDitunda, build);
    } catch (_) {}
  }
}

/// Menampilkan kotak pemberitahuan pembaruan.
Future<void> tampilkanDialogPembaruan(
  BuildContext context,
  InfoPembaruan info,
) {
  final versiBaru = info.versi.isEmpty ? '' : 'Versi ${info.versi} ';
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        icon: const Icon(Icons.system_update),
        title: const Text('Pembaruan tersedia'),
        content: Text(
          '${versiBaru}(build ${info.build}) sudah tersedia.\n'
          'Versi terpasang: $versiAplikasi (build $nomorBuild).\n\n'
          '${info.catatan.isEmpty ? 'Unduh dan pasang untuk mendapatkan perbaikan dan fitur terbaru.' : info.catatan}',
        ),
        actions: [
          TextButton(
            onPressed: () {
              PembaruanService.tunda(info.build);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Nanti'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              try {
                await launchUrl(
                  Uri.parse(alamatUnduhApk),
                  mode: LaunchMode.externalApplication,
                );
              } catch (_) {}
            },
            child: const Text('Unduh'),
          ),
        ],
      );
    },
  );
}
