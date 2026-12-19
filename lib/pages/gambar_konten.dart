import 'package:flutter/material.dart';

import '../services/data_service.dart';

/// Gambar dari GitHub (folder assets/images/artikel). Jika nama file kosong,
/// salah, atau HP offline, tidak menampilkan apa pun.
class GambarKonten extends StatelessWidget {
  final String nama;
  final double? tinggi;

  const GambarKonten({super.key, required this.nama, this.tinggi});

  @override
  Widget build(BuildContext context) {
    final alamat = alamatGambar(nama);
    if (alamat == null) {
      return const SizedBox.shrink();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        alamat,
        width: double.infinity,
        height: tinggi,
        fit: tinggi == null ? BoxFit.fitWidth : BoxFit.cover,
        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
        loadingBuilder: (context, child, progres) {
          if (progres == null) {
            return child;
          }
          return SizedBox(
            height: tinggi ?? 180,
            child: const Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}
