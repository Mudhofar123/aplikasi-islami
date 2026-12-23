import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../services/favorit_service.dart';
import '../services/pembaruan_service.dart';

const String _penutup =
    '\n\n_Dari aplikasi SORBANKU - Ansor Ranting Kunir_\nUnduh: $alamatUnduhApk';

/// Batas panjang teks yang dikirim lewat tautan WhatsApp. Teks yang lebih
/// panjang dipotong; pilihan "Salin teks" tetap menyalin seluruhnya.
const int _batasWa = 1500;

bool _adaIsi(String teks) {
  final t = teks.trim().toLowerCase();
  if (t.isEmpty || t == '-') return false;
  if (t.startsWith('tanpa ') && t.length < 40) return false;
  return true;
}

String teksBagikanBacaan(Bacaan b) {
  final s = StringBuffer('*${b.judul}*');
  if (b.arab.trim().isNotEmpty) {
    s.write('\n\n${b.arab.trim()}');
  }
  if (_adaIsi(b.latin)) {
    s.write('\n\n${b.latin.trim()}');
  }
  if (_adaIsi(b.terjemah)) {
    s.write('\n\nArtinya:\n${b.terjemah.trim()}');
  }
  return s.toString();
}

String teksBagikanArtikel(Artikel a) {
  final s = StringBuffer('*${a.judul}*');
  final info = [a.penulis.trim(), a.tanggal.trim()]
      .where((e) => e.isNotEmpty)
      .join(' - ');
  if (info.isNotEmpty) {
    s.write('\n$info');
  }
  if (a.isi.trim().isNotEmpty) {
    s.write('\n\n${a.isi.trim()}');
  } else if (a.ringkasan.trim().isNotEmpty) {
    s.write('\n\n${a.ringkasan.trim()}');
  }
  return s.toString();
}

String teksBagikanPengumuman(Pengumuman p) {
  final s = StringBuffer('*${p.kategori}: ${p.judul}*');
  if (p.tanggal.trim().isNotEmpty) {
    s.write('\n${p.tanggal.trim()}');
  }
  if (p.isi.trim().isNotEmpty) {
    s.write('\n\n${p.isi.trim()}');
  }
  return s.toString();
}

String _potong(String isi) {
  if (isi.length <= _batasWa) {
    return isi;
  }
  var potong = isi.substring(0, _batasWa);
  final baris = potong.lastIndexOf('\n');
  if (baris > _batasWa ~/ 2) {
    potong = potong.substring(0, baris);
  }
  return '$potong\n...\n(Selengkapnya ada di aplikasi SORBANKU)';
}

/// Membuka pilihan bagikan: WhatsApp atau salin teks.
Future<void> bagikanTeks(BuildContext context, String isi) async {
  final pesan = ScaffoldMessenger.of(context);

  Future<void> salin() async {
    await Clipboard.setData(ClipboardData(text: '$isi$_penutup'));
    pesan.hideCurrentSnackBar();
    pesan.showSnackBar(
      const SnackBar(content: Text('Teks disalin. Tempel di aplikasi mana pun.')),
    );
  }

  Future<void> kirimWa() async {
    var berhasil = false;
    try {
      final alamat = Uri.parse(
        'https://wa.me/?text=${Uri.encodeComponent('${_potong(isi)}$_penutup')}',
      );
      berhasil = await launchUrl(alamat, mode: LaunchMode.externalApplication);
    } catch (_) {
      berhasil = false;
    }
    if (!berhasil) {
      await Clipboard.setData(ClipboardData(text: '$isi$_penutup'));
      pesan.hideCurrentSnackBar();
      pesan.showSnackBar(
        const SnackBar(
          content: Text('WhatsApp tidak bisa dibuka. Teks sudah disalin.'),
        ),
      );
    }
  }

  await showModalBottomSheet<void>(
    context: context,
    builder: (sheet) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Bagikan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.chat_rounded),
              title: const Text('Kirim lewat WhatsApp'),
              onTap: () {
                Navigator.of(sheet).pop();
                kirimWa();
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Salin teks'),
              onTap: () {
                Navigator.of(sheet).pop();
                salin();
              },
            ),
          ],
        ),
      );
    },
  );
}

/// Tombol bagikan untuk AppBar.
class TombolBagikan extends StatelessWidget {
  final String Function() teks;

  const TombolBagikan({super.key, required this.teks});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Bagikan',
      icon: const Icon(Icons.share_outlined),
      onPressed: () => bagikanTeks(context, teks()),
    );
  }
}

/// Tombol bintang untuk menyimpan ke Favorit.
class TombolFavorit extends StatefulWidget {
  final String jenis;
  final String id;
  final String judul;
  final String sub;
  final Map<String, dynamic> Function() data;

  const TombolFavorit({
    super.key,
    required this.jenis,
    required this.id,
    required this.judul,
    this.sub = '',
    required this.data,
  });

  @override
  State<TombolFavorit> createState() => _TombolFavoritState();
}

class _TombolFavoritState extends State<TombolFavorit> {
  bool _favorit = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void didUpdateWidget(TombolFavorit lama) {
    super.didUpdateWidget(lama);
    if (lama.id != widget.id || lama.jenis != widget.jenis) {
      _muat();
    }
  }

  Future<void> _muat() async {
    final f = await FavoritService.ada(widget.jenis, widget.id);
    if (!mounted) return;
    setState(() => _favorit = f);
  }

  Future<void> _alih() async {
    final pesan = ScaffoldMessenger.of(context);
    final jadi = await FavoritService.alih(
      ItemFavorit(
        jenis: widget.jenis,
        id: widget.id,
        judul: widget.judul,
        sub: widget.sub,
        data: widget.data(),
      ),
    );
    if (!mounted) return;
    setState(() => _favorit = jadi);
    pesan.hideCurrentSnackBar();
    pesan.showSnackBar(
      SnackBar(
        content: Text(jadi ? 'Disimpan ke Favorit.' : 'Dihapus dari Favorit.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _favorit ? 'Hapus dari Favorit' : 'Simpan ke Favorit',
      icon: Icon(
        _favorit ? Icons.star_rounded : Icons.star_border_rounded,
        color: _favorit ? const Color(0xFFFFC107) : null,
      ),
      onPressed: _alih,
    );
  }
}
