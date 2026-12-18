import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/lokasi_service.dart';
import '../services/pengaturan_service.dart';

/// Mencari lokasi HP lalu menampilkan hasilnya lewat pesan singkat.
Future<void> cariLokasiDenganPesan(BuildContext context) async {
  final pesan = ScaffoldMessenger.of(context);
  final status = await LokasiService.perbarui(tanya: true);

  String teks;
  SnackBarAction? aksi;
  switch (status) {
    case StatusLokasi.berhasil:
      teks = 'Lokasi: ${PengaturanService.lokasi.value?.nama ?? '-'}';
      break;
    case StatusLokasi.layananMati:
      teks = 'GPS/lokasi di HP sedang mati. Nyalakan dulu, lalu coba lagi.';
      aksi = SnackBarAction(
        label: 'Buka',
        onPressed: () => Geolocator.openLocationSettings(),
      );
      break;
    case StatusLokasi.ditolak:
      teks = 'Izin lokasi belum diberikan.';
      break;
    case StatusLokasi.ditolakPermanen:
      teks = 'Izin lokasi ditolak. Aktifkan lewat pengaturan aplikasi.';
      aksi = SnackBarAction(
        label: 'Buka',
        onPressed: () => Geolocator.openAppSettings(),
      );
      break;
    case StatusLokasi.gagal:
      teks = 'Lokasi belum bisa ditemukan. Coba lagi di tempat terbuka.';
      break;
  }
  pesan.showSnackBar(SnackBar(content: Text(teks), action: aksi));
}

/// Kartu ajakan untuk mengizinkan lokasi (tampil saat lokasi belum diatur).
class KartuIzinLokasi extends StatelessWidget {
  const KartuIzinLokasi({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme.onPrimaryContainer;

    return Card(
      color: tema.colorScheme.primaryContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on, color: warna),
                const SizedBox(width: 8),
                Text(
                  'Jadwal sholat sesuai lokasi Anda',
                  style: tema.textTheme.titleSmall?.copyWith(color: warna),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Izinkan lokasi agar waktu sholat dihitung berdasarkan tempat '
              'HP Anda berada.',
              style: tema.textTheme.bodyMedium?.copyWith(color: warna),
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<bool>(
              valueListenable: LokasiService.sedangMencari,
              builder: (context, mencari, _) {
                return FilledButton.icon(
                  onPressed:
                      mencari ? null : () => cariLokasiDenganPesan(context),
                  icon: mencari
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  label: Text(mencari ? 'Mencari lokasi...' : 'Gunakan lokasi saya'),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
