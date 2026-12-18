import 'package:flutter/material.dart';

import '../models.dart';
import '../services/data_service.dart';
import 'artikel_page.dart';
import 'bacaan_page.dart';

/// Mencari di semua bacaan dan artikel yang tersimpan di HP.
class PencarianPage extends StatefulWidget {
  const PencarianPage({super.key});

  @override
  State<PencarianPage> createState() => _PencarianPageState();
}

class _PencarianPageState extends State<PencarianPage> {
  List<Bacaan> _bacaan = [];
  List<Artikel> _artikel = [];
  bool _memuat = true;
  String _kata = '';

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      _bacaan = await DataService.muatBacaanLokal();
    } catch (_) {
      _bacaan = [];
    }
    try {
      _artikel = await DataService.muatArtikelLokal();
    } catch (_) {
      _artikel = [];
    }
    if (!mounted) {
      return;
    }
    setState(() => _memuat = false);
  }

  /// Huruf kecil, tanda baca Arab-Latin (ā, ṣ, ', dst.) disederhanakan
  /// agar "shalat" dan "ṣalāt" saling cocok.
  static String normalisasi(String s) {
    const peta = {
      'ā': 'a', 'ī': 'i', 'ū': 'u', 'ē': 'e', 'ō': 'o',
      'á': 'a', 'à': 'a', 'í': 'i', 'ì': 'i', 'ú': 'u', 'ù': 'u',
      'ṣ': 's', 'ś': 's', 'ḍ': 'd', 'ṭ': 't', 'ẓ': 'z', 'ḥ': 'h',
      'ḫ': 'h', 'ġ': 'g', 'ʿ': '', 'ʾ': '', '’': '', '‘': '', "'": '',
      '`': '', '-': ' ',
    };
    final buf = StringBuffer();
    for (final r in s.toLowerCase().runes) {
      final ch = String.fromCharCode(r);
      buf.write(peta[ch] ?? ch);
    }
    return buf.toString();
  }

  bool _cocok(String teks, String kata, String kataMentah) {
    return normalisasi(teks).contains(kata) || teks.contains(kataMentah);
  }

  @override
  Widget build(BuildContext context) {
    final kataMentah = _kata.trim();
    final kata = normalisasi(kataMentah);

    final hasilBacaan = kata.isEmpty
        ? <Bacaan>[]
        : _bacaan
            .where(
              (b) =>
                  _cocok(b.judul, kata, kataMentah) ||
                  _cocok(b.kategori, kata, kataMentah) ||
                  _cocok(b.latin, kata, kataMentah) ||
                  _cocok(b.terjemah, kata, kataMentah) ||
                  b.arab.contains(kataMentah),
            )
            .toList();
    final hasilArtikel = kata.isEmpty
        ? <Artikel>[]
        : _artikel
            .where(
              (a) =>
                  _cocok(a.judul, kata, kataMentah) ||
                  _cocok(a.ringkasan, kata, kataMentah) ||
                  _cocok(a.isi, kata, kataMentah),
            )
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Cari doa, wirid, artikel',
            border: InputBorder.none,
          ),
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() => _kata = v),
        ),
      ),
      body: _isi(kata, hasilBacaan, hasilArtikel),
    );
  }

  Widget _isi(String kata, List<Bacaan> bacaan, List<Artikel> artikel) {
    if (_memuat) {
      return const Center(child: CircularProgressIndicator());
    }
    if (kata.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Ketik kata kunci, misalnya "yasin", "tahlil", atau judul artikel.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (bacaan.isEmpty && artikel.isEmpty) {
      return const Center(child: Text('Tidak ada hasil.'));
    }

    final tema = Theme.of(context);
    return ListView(
      children: [
        if (bacaan.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Bacaan',
              style: tema.textTheme.titleSmall?.copyWith(
                color: tema.colorScheme.primary,
              ),
            ),
          ),
          for (final b in bacaan)
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: Text(b.judul),
              subtitle: Text(b.kategori),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => BacaanDetailPage(bacaan: b)),
              ),
            ),
        ],
        if (artikel.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Artikel',
              style: tema.textTheme.titleSmall?.copyWith(
                color: tema.colorScheme.primary,
              ),
            ),
          ),
          for (final a in artikel)
            ListTile(
              leading: const Icon(Icons.article),
              title: Text(a.judul),
              subtitle: Text(
                a.ringkasan,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ArtikelDetailPage(artikel: a),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
