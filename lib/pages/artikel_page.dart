import 'package:flutter/material.dart';

import '../models.dart';
import '../services/data_service.dart';
import 'aksi_konten.dart';

class ArtikelPage extends StatefulWidget {
  const ArtikelPage({super.key});

  @override
  State<ArtikelPage> createState() => _ArtikelPageState();
}

class _ArtikelPageState extends State<ArtikelPage> {
  List<Artikel>? _daftar;
  bool _gagal = false;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    try {
      final lokal = await DataService.muatArtikelLokal();
      if (!mounted) return;
      setState(() => _daftar = lokal);
    } catch (_) {
      if (!mounted) return;
      setState(() => _gagal = true);
    }
    await _segarkan(tampilPesan: false);
  }

  Future<void> _segarkan({required bool tampilPesan}) async {
    final baru = await DataService.segarkanArtikel();
    if (!mounted) return;
    if (baru != null) {
      setState(() {
        _daftar = baru;
        _gagal = false;
      });
    }
    if (tampilPesan) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            baru != null
                ? 'Artikel diperbarui.'
                : 'Sudah yang terbaru (atau tidak ada koneksi internet).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Artikel Keislaman')),
      body: _isi(Theme.of(context)),
    );
  }

  Widget _isi(ThemeData tema) {
    final daftar = _daftar;
    if (daftar == null) {
      if (_gagal) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Artikel tidak dapat dimuat. Periksa file artikel.json.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    if (daftar.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _segarkan(tampilPesan: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Center(child: Text('Belum ada artikel.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _segarkan(tampilPesan: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: daftar.length,
        itemBuilder: (context, i) {
          final a = daftar[i];
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ArtikelDetailPage(artikel: a),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (alamatGambar(a.gambar) != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          alamatGambar(a.gambar)!,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) =>
                              const SizedBox.shrink(),
                          loadingBuilder: (context, child, progres) {
                            if (progres == null) {
                              return child;
                            }
                            return const SizedBox(
                              height: 160,
                              child: Center(child: CircularProgressIndicator()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(a.judul, style: tema.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      '${a.penulis} • ${a.tanggal}',
                      style: tema.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      a.ringkasan,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ArtikelDetailPage extends StatelessWidget {
  final Artikel artikel;

  const ArtikelDetailPage({super.key, required this.artikel});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Artikel'),
        actions: [
          TombolFavorit(
            jenis: 'artikel',
            id: artikel.id,
            judul: artikel.judul,
            sub: artikel.penulis,
            data: () => artikel.toJson(),
          ),
          TombolBagikan(teks: () => teksBagikanArtikel(artikel)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(artikel.judul, style: tema.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            '${artikel.penulis} • ${artikel.tanggal}',
            style: tema.textTheme.bodySmall,
          ),
          if (alamatGambar(artikel.gambar) != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                alamatGambar(artikel.gambar)!,
                width: double.infinity,
                fit: BoxFit.fitWidth,
                errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                loadingBuilder: (context, child, progres) {
                  if (progres == null) {
                    return child;
                  }
                  return const SizedBox(
                    height: 180,
                    child: Center(child: CircularProgressIndicator()),
                  );
                },
              ),
            ),
          ],
          const Divider(height: 32),
          SelectableText(
            artikel.isi,
            style: tema.textTheme.bodyLarge?.copyWith(height: 1.7),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
