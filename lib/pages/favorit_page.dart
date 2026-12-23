import 'package:flutter/material.dart';

import '../models.dart';
import '../services/favorit_service.dart';
import 'artikel_page.dart';
import 'bacaan_page.dart';
import 'pengumuman_page.dart';

class FavoritPage extends StatefulWidget {
  const FavoritPage({super.key});

  @override
  State<FavoritPage> createState() => _FavoritPageState();
}

class _FavoritPageState extends State<FavoritPage> {
  List<ItemFavorit>? _daftar;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final d = await FavoritService.muat();
    if (!mounted) return;
    setState(() => _daftar = d);
  }

  String _labelJenis(String jenis) {
    switch (jenis) {
      case 'bacaan':
        return 'Bacaan';
      case 'artikel':
        return 'Artikel';
      case 'pengumuman':
        return 'Pengumuman';
    }
    return 'Lainnya';
  }

  IconData _ikonJenis(String jenis) {
    switch (jenis) {
      case 'bacaan':
        return Icons.menu_book_rounded;
      case 'artikel':
        return Icons.article_rounded;
      case 'pengumuman':
        return Icons.campaign_rounded;
    }
    return Icons.star_rounded;
  }

  Widget? _halamanUntuk(ItemFavorit f) {
    try {
      switch (f.jenis) {
        case 'bacaan':
          return BacaanDetailPage(bacaan: Bacaan.fromJson(f.data));
        case 'artikel':
          return ArtikelDetailPage(artikel: Artikel.fromJson(f.data));
        case 'pengumuman':
          return PengumumanDetailPage(item: Pengumuman.fromJson(f.data));
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _buka(ItemFavorit f) async {
    final halaman = _halamanUntuk(f);
    if (halaman == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item ini tidak dapat dibuka.')),
      );
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => halaman));
    _muat();
  }

  Future<void> _hapus(ItemFavorit f) async {
    await FavoritService.hapus(f.jenis, f.id);
    _muat();
  }

  @override
  Widget build(BuildContext context) {
    final daftar = _daftar;
    return Scaffold(
      appBar: AppBar(title: const Text('Favorit')),
      body: daftar == null
          ? const Center(child: CircularProgressIndicator())
          : daftar.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_border_rounded, size: 64),
                        SizedBox(height: 16),
                        Text(
                          'Belum ada favorit.\n\nKetuk ikon bintang di bacaan, '
                          'artikel, atau pengumuman untuk menyimpannya di sini.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: daftar.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final f = daftar[i];
                    final sub = f.sub.isEmpty
                        ? _labelJenis(f.jenis)
                        : '${_labelJenis(f.jenis)} - ${f.sub}';
                    return ListTile(
                      leading: Icon(_ikonJenis(f.jenis)),
                      title: Text(f.judul),
                      subtitle: Text(sub),
                      trailing: IconButton(
                        tooltip: 'Hapus dari Favorit',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _hapus(f),
                      ),
                      onTap: () => _buka(f),
                    );
                  },
                ),
    );
  }
}
