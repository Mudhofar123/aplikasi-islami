import 'package:flutter/material.dart';

import '../models.dart';
import '../services/data_service.dart';

class ArtikelPage extends StatefulWidget {
  const ArtikelPage({super.key});

  @override
  State<ArtikelPage> createState() => _ArtikelPageState();
}

class _ArtikelPageState extends State<ArtikelPage> {
  late final Future<List<Artikel>> _future = DataService.muatArtikel();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Artikel Keislaman')),
      body: FutureBuilder<List<Artikel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Artikel tidak dapat dimuat. Periksa file assets/data/artikel.json.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final daftar = snapshot.data!;
          if (daftar.isEmpty) {
            return const Center(child: Text('Belum ada artikel.'));
          }

          return ListView.builder(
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
      appBar: AppBar(title: const Text('Artikel')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(artikel.judul, style: tema.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            '${artikel.penulis} • ${artikel.tanggal}',
            style: tema.textTheme.bodySmall,
          ),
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
