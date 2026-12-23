import 'package:flutter/material.dart';

import '../models.dart';
import '../services/data_service.dart';
import '../services/tanggal.dart';
import 'aksi_konten.dart';
import 'gambar_konten.dart';

String _teksTanggal(Pengumuman p) {
  final t = p.tanggalDate;
  if (t == null) {
    return p.tanggal;
  }
  return '${t.day} ${namaBulanMasehi[t.month - 1]} ${t.year}';
}

class PengumumanPage extends StatefulWidget {
  const PengumumanPage({super.key});

  @override
  State<PengumumanPage> createState() => _PengumumanPageState();
}

class _PengumumanPageState extends State<PengumumanPage> {
  List<Pengumuman>? _daftar;
  bool _gagal = false;
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    try {
      final lokal = await DataService.muatPengumumanLokal();
      if (!mounted) {
        return;
      }
      setState(() => _daftar = lokal);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _gagal = true);
    }
    await _segarkan(tampilPesan: false);
  }

  Future<void> _segarkan({required bool tampilPesan}) async {
    final baru = await DataService.segarkanPengumuman();
    if (!mounted) {
      return;
    }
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
                ? 'Diperbarui.'
                : 'Sudah yang terbaru (atau tidak ada koneksi internet).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengumuman & Berita')),
      body: _isi(Theme.of(context)),
    );
  }

  Widget _isi(ThemeData tema) {
    final semua = _daftar;
    if (semua == null) {
      if (_gagal) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Data tidak dapat dimuat. Periksa file pengumuman.json.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    final kategori = <String>['Semua'];
    for (final p in semua) {
      if (!kategori.contains(p.kategori)) {
        kategori.add(p.kategori);
      }
    }
    final aktif = kategori.contains(_filter) ? _filter : 'Semua';
    final terurut = urutkanPengumuman(semua);
    final tampil = aktif == 'Semua'
        ? terurut
        : terurut.where((p) => p.kategori == aktif).toList();

    return Column(
      children: [
        if (kategori.length > 2)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final k in kategori)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(k),
                      selected: aktif == k,
                      onSelected: (_) => setState(() => _filter = k),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _segarkan(tampilPesan: true),
            child: tampil.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 120),
                      Center(child: Text('Belum ada pengumuman atau berita.')),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    itemCount: tampil.length,
                    itemBuilder: (context, i) => _kartu(tema, tampil[i]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _kartu(ThemeData tema, Pengumuman p) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PengumumanDetailPage(item: p)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.gambar.isNotEmpty) ...[
                GambarKonten(nama: p.gambar, tinggi: 150),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  if (p.penting) ...[
                    Icon(
                      Icons.push_pin,
                      size: 16,
                      color: tema.colorScheme.error,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    p.kategori,
                    style: tema.textTheme.labelMedium?.copyWith(
                      color: tema.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text('  -  '),
                  Text(_teksTanggal(p), style: tema.textTheme.labelMedium),
                ],
              ),
              const SizedBox(height: 6),
              Text(p.judul, style: tema.textTheme.titleMedium),
              if (p.isi.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  p.isi,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tema.textTheme.bodyMedium,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PengumumanDetailPage extends StatelessWidget {
  final Pengumuman item;

  const PengumumanDetailPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(item.kategori),
        actions: [
          TombolFavorit(
            jenis: 'pengumuman',
            id: item.id,
            judul: item.judul,
            sub: item.kategori,
            data: () => item.toJson(),
          ),
          TombolBagikan(teks: () => teksBagikanPengumuman(item)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GambarKonten(nama: item.gambar),
          if (item.gambar.isNotEmpty) const SizedBox(height: 16),
          Text(item.judul, style: tema.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(_teksTanggal(item), style: tema.textTheme.bodySmall),
          const Divider(height: 32),
          SelectableText(
            item.isi,
            style: tema.textTheme.bodyLarge?.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}
