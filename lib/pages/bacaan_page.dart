import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import '../services/data_service.dart';

class BacaanPage extends StatefulWidget {
  /// Judul di bagian atas halaman.
  final String judul;

  /// Jika diisi, hanya bacaan yang kategori/judulnya memuat salah satu kata
  /// ini (huruf besar/kecil diabaikan) yang ditampilkan.
  final List<String>? kataKunciKategori;

  /// Pesan jika tidak ada bacaan yang cocok.
  final String pesanKosong;

  const BacaanPage({
    super.key,
    this.judul = 'Bacaan Ibadah',
    this.kataKunciKategori,
    this.pesanKosong = 'Belum ada bacaan di bagian ini.',
  });

  @override
  State<BacaanPage> createState() => _BacaanPageState();
}

class _BacaanPageState extends State<BacaanPage> {
  List<Bacaan>? _daftar;
  bool _gagal = false;
  String _rincianGalat = '';
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    try {
      final lokal = await DataService.muatBacaanLokal();
      if (!mounted) return;
      setState(() => _daftar = lokal);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _gagal = true;
        _rincianGalat = e.toString();
      });
    }
    await _segarkan(tampilPesan: false);
  }

  Future<void> _segarkan({required bool tampilPesan}) async {
    final baru = await DataService.segarkanBacaan();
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
                ? 'Bacaan diperbarui.'
                : 'Sudah yang terbaru (atau tidak ada koneksi internet).',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.judul)),
      body: _isi(),
    );
  }

  Widget _isi() {
    final seluruh = _daftar;
    if (seluruh == null) {
      if (_gagal) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Bacaan tidak dapat dimuat. Periksa file bacaan.json.\n\n'
              'Rincian: $_rincianGalat',
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    final kunci = widget.kataKunciKategori;
    final semua = kunci == null
        ? seluruh
        : seluruh.where((b) {
            final teks = '${b.kategori} ${b.judul}'.toLowerCase();
            return kunci.any((k) => teks.contains(k.toLowerCase()));
          }).toList();

    if (semua.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _segarkan(tampilPesan: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 80),
            const Icon(Icons.menu_book_outlined, size: 56),
            const SizedBox(height: 16),
            Text(widget.pesanKosong, textAlign: TextAlign.center),
          ],
        ),
      );
    }

    final kategori = <String>['Semua', ...{for (final b in semua) b.kategori}];
    if (!kategori.contains(_filter)) _filter = 'Semua';
    final tampil = _filter == 'Semua'
        ? semua
        : semua.where((b) => b.kategori == _filter).toList();

    return Column(
      children: [
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: kategori.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final k = kategori[i];
              return ChoiceChip(
                label: Text(k),
                selected: _filter == k,
                onSelected: (_) => setState(() => _filter = k),
              );
            },
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _segarkan(tampilPesan: true),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: tampil.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final b = tampil[i];
                return ListTile(
                  title: Text(b.judul),
                  subtitle: Text(b.kategori),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BacaanDetailPage(bacaan: b),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class BacaanDetailPage extends StatefulWidget {
  final Bacaan bacaan;

  const BacaanDetailPage({super.key, required this.bacaan});

  @override
  State<BacaanDetailPage> createState() => _BacaanDetailPageState();
}

class _BacaanDetailPageState extends State<BacaanDetailPage> {
  double _ukuranArab = 28;
  bool _tampilLatin = true;
  bool _tampilTerjemah = true;

  @override
  void initState() {
    super.initState();
    _muatPengaturan();
  }

  Future<void> _muatPengaturan() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _ukuranArab = prefs.getDouble('ukuran_arab') ?? 28;
      _tampilLatin = prefs.getBool('tampil_latin') ?? true;
      _tampilTerjemah = prefs.getBool('tampil_terjemah') ?? true;
    });
  }

  Future<void> _simpanPengaturan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('ukuran_arab', _ukuranArab);
    await prefs.setBool('tampil_latin', _tampilLatin);
    await prefs.setBool('tampil_terjemah', _tampilTerjemah);
  }

  void _bukaPengaturan() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pengaturan tampilan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('Ukuran huruf Arab: ${_ukuranArab.round()}'),
                  Slider(
                    min: 20,
                    max: 48,
                    divisions: 28,
                    value: _ukuranArab,
                    onChanged: (v) {
                      setSheetState(() => _ukuranArab = v);
                      setState(() {});
                    },
                    onChangeEnd: (_) => _simpanPengaturan(),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tampilkan teks Latin'),
                    value: _tampilLatin,
                    onChanged: (v) {
                      setSheetState(() => _tampilLatin = v);
                      setState(() {});
                      _simpanPengaturan();
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tampilkan terjemahan'),
                    value: _tampilTerjemah,
                    onChanged: (v) {
                      setSheetState(() => _tampilTerjemah = v);
                      setState(() {});
                      _simpanPengaturan();
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bacaan;
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(b.judul),
        actions: [
          IconButton(
            tooltip: 'Pengaturan tampilan',
            icon: const Icon(Icons.text_fields),
            onPressed: _bukaPengaturan,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (b.catatan.isNotEmpty)
            Card(
              color: tema.colorScheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  b.catatan,
                  style: TextStyle(color: tema.colorScheme.onTertiaryContainer),
                ),
              ),
            ),
          const SizedBox(height: 8),
          SelectableText(
            b.arab,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: _ukuranArab,
              height: 2.0,
            ),
          ),
          if (_tampilLatin) ...[
            const Divider(height: 32),
            Text(
              'Latin',
              style: tema.textTheme.labelLarge?.copyWith(
                color: tema.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              b.latin,
              style: tema.textTheme.bodyLarge?.copyWith(
                fontStyle: FontStyle.italic,
                height: 1.6,
              ),
            ),
          ],
          if (_tampilTerjemah) ...[
            const Divider(height: 32),
            Text(
              'Terjemahan',
              style: tema.textTheme.labelLarge?.copyWith(
                color: tema.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              b.terjemah,
              style: tema.textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
