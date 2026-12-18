import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'pengaturan_service.dart';

enum StatusLokasi { berhasil, layananMati, ditolak, ditolakPermanen, gagal }

/// Mencari lokasi HP dan menyimpannya sebagai lokasi jadwal sholat.
class LokasiService {
  /// True selama pencarian lokasi berlangsung.
  static final ValueNotifier<bool> sedangMencari = ValueNotifier<bool>(false);

  /// Lokasi dianggap berpindah jika bergeser lebih dari jarak ini (meter).
  static const double _jarakPindah = 3000;

  /// [tanya] true: boleh memunculkan permintaan izin lokasi.
  /// false: hanya jika izin sudah diberikan (dipakai saat aplikasi dibuka).
  static Future<StatusLokasi> perbarui({bool tanya = true}) async {
    if (sedangMencari.value) {
      return StatusLokasi.gagal;
    }
    sedangMencari.value = true;
    try {
      final aktif = await Geolocator.isLocationServiceEnabled();
      if (!aktif) {
        return StatusLokasi.layananMati;
      }

      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied && tanya) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.deniedForever) {
        return StatusLokasi.ditolakPermanen;
      }
      if (izin == LocationPermission.denied ||
          izin == LocationPermission.unableToDetermine) {
        return StatusLokasi.ditolak;
      }

      Position? p;
      try {
        p = await Geolocator.getCurrentPosition(
          locationSettings: LocationSettings(accuracy: LocationAccuracy.medium),
        ).timeout(const Duration(seconds: 25));
      } catch (_) {
        p = null;
      }
      p ??= await Geolocator.getLastKnownPosition();
      if (p == null) {
        return StatusLokasi.gagal;
      }

      final lama = PengaturanService.lokasi.value;
      if (lama != null) {
        final jarak = Geolocator.distanceBetween(
          lama.lat,
          lama.lon,
          p.latitude,
          p.longitude,
        );
        if (jarak < _jarakPindah) {
          return StatusLokasi.berhasil; // masih di tempat yang sama
        }
      }

      final nama = await _namaTempat(p.latitude, p.longitude);
      await PengaturanService.setLokasi(
        LokasiSholat(nama, p.latitude, p.longitude),
      );
      return StatusLokasi.berhasil;
    } catch (_) {
      return StatusLokasi.gagal;
    } finally {
      sedangMencari.value = false;
    }
  }

  /// Nama tempat dari OpenStreetMap (Nominatim). Jika gagal, memakai koordinat.
  static Future<String> _namaTempat(double lat, double lon) async {
    final cadangan = 'Lokasi ${lat.toStringAsFixed(3)}, ${lon.toStringAsFixed(3)}';
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': lat.toStringAsFixed(6),
        'lon': lon.toStringAsFixed(6),
        'zoom': '14',
        'accept-language': 'id',
      });
      final r = await http.get(
        uri,
        headers: {'User-Agent': 'SORBANKU/1.2 (Ansor Ranting Kunir)'},
      ).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) {
        return cadangan;
      }
      final data = json.decode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final alamat = data['address'];
      if (alamat is Map) {
        String? ambil(List<String> kunci) {
          for (final k in kunci) {
            final v = alamat[k];
            if (v != null && v.toString().trim().isNotEmpty) {
              return v.toString().trim();
            }
          }
          return null;
        }

        final bagian = <String>[];
        final desa = ambil(
          ['village', 'suburb', 'hamlet', 'neighbourhood', 'quarter'],
        );
        final kab = ambil(
          ['city', 'town', 'municipality', 'county', 'regency', 'state_district'],
        );
        if (desa != null) {
          bagian.add(desa);
        }
        if (kab != null && kab != desa) {
          bagian.add(kab);
        }
        if (bagian.isEmpty) {
          final prov = ambil(['state']);
          if (prov != null) {
            bagian.add(prov);
          }
        }
        if (bagian.isNotEmpty) {
          return bagian.join(', ');
        }
      }
      return cadangan;
    } catch (_) {
      return cadangan;
    }
  }
}
