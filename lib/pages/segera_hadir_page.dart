import 'package:flutter/material.dart';

/// Halaman sementara untuk fitur yang belum tersedia.
/// Bisa dipakai sebagai tab (tanpa tombol kembali) maupun halaman biasa.
class SegeraHadirPage extends StatelessWidget {
  final String judul;
  final IconData ikon;
  final String keterangan;

  const SegeraHadirPage({
    super.key,
    required this.judul,
    required this.ikon,
    required this.keterangan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: tema.colorScheme.primaryContainer,
                child: Icon(
                  ikon,
                  size: 44,
                  color: tema.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 20),
              Text('Segera hadir', style: tema.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                keterangan,
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
