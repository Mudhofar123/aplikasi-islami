import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/profil_service.dart';

const Color _hijauTua = Color(0xFF0B6B2D);
const Color _hijauSedang = Color(0xFF168A3C);

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  ProfilRanting? _profil;
  bool _gagal = false;
  String _rincian = '';

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    try {
      final p = await ProfilService.muat();
      if (!mounted) return;
      setState(() => _profil = p);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _gagal = true;
        _rincian = e.toString();
      });
    }
    await _segarkan(tampilPesan: false);
  }

  Future<void> _segarkan({required bool tampilPesan}) async {
    final baru = await ProfilService.segarkan();
    if (!mounted) return;
    if (baru != null) {
      setState(() {
        _profil = baru;
        _gagal = false;
      });
    }
    if (tampilPesan) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            baru != null
                ? 'Profil diperbarui.'
                : 'Tidak ada pembaruan (atau tidak ada koneksi internet).',
          ),
        ),
      );
    }
  }

  Future<void> _bukaTautan(String alamat) async {
    final pesan = ScaffoldMessenger.of(context);
    var berhasil = false;
    try {
      berhasil = await launchUrl(
        Uri.parse(alamat),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      berhasil = false;
    }
    if (!berhasil) {
      pesan.showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka tautan ini.')),
      );
    }
  }

  String _alamatKontak(KontakProfil k) {
    final n = k.nilai.trim();
    switch (k.jenis) {
      case 'whatsapp':
      case 'wa':
        var angka = n.replaceAll(RegExp(r'[^0-9]'), '');
        if (angka.startsWith('0')) {
          angka = '62${angka.substring(1)}';
        }
        return 'https://wa.me/$angka';
      case 'telepon':
      case 'telp':
      case 'hp':
        return 'tel:${n.replaceAll(' ', '')}';
      case 'email':
        return 'mailto:$n';
      case 'instagram':
        if (!n.contains('/') && !n.contains('.')) {
          return 'https://instagram.com/${n.replaceAll('@', '')}';
        }
        break;
    }
    if (n.startsWith('http://') || n.startsWith('https://')) {
      return n;
    }
    return 'https://$n';
  }

  IconData _ikonKontak(String jenis) {
    switch (jenis) {
      case 'whatsapp':
      case 'wa':
        return Icons.chat_rounded;
      case 'telepon':
      case 'telp':
      case 'hp':
        return Icons.call_rounded;
      case 'email':
        return Icons.email_rounded;
      case 'instagram':
        return Icons.camera_alt_rounded;
      case 'youtube':
        return Icons.smart_display_rounded;
      case 'facebook':
        return Icons.facebook;
      case 'tiktok':
        return Icons.music_note_rounded;
    }
    return Icons.public;
  }

  String _namaKontak(KontakProfil k) {
    if (k.nama.isNotEmpty) {
      return k.nama;
    }
    switch (k.jenis) {
      case 'whatsapp':
      case 'wa':
        return 'WhatsApp';
      case 'telepon':
      case 'telp':
      case 'hp':
        return 'Telepon';
      case 'email':
        return 'Email';
      case 'instagram':
        return 'Instagram';
      case 'youtube':
        return 'YouTube';
      case 'facebook':
        return 'Facebook';
      case 'tiktok':
        return 'TikTok';
    }
    return 'Tautan';
  }

  Widget _bagian(ThemeData tema, String judul, Widget isi) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              judul,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: tema.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            isi,
          ],
        ),
      ),
    );
  }

  Widget _kepala(ProfilRanting p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_hijauTua, _hijauSedang],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stack) =>
                  const Icon(Icons.mosque, size: 48, color: _hijauTua),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            p.nama.isEmpty ? 'Ansor Ranting Kunir' : p.nama,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (p.tagline.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              p.tagline,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Ranting')),
      body: _isi(context),
    );
  }

  Widget _isi(BuildContext context) {
    final p = _profil;
    if (p == null) {
      if (_gagal) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Profil tidak dapat dimuat. Periksa file profil.json.\n\n'
              'Rincian: $_rincian',
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    final tema = Theme.of(context);
    final bagian = <Widget>[_kepala(p)];

    if (p.tentang.isNotEmpty) {
      bagian.add(
        _bagian(
          tema,
          'Tentang Kami',
          Text(p.tentang, style: tema.textTheme.bodyLarge?.copyWith(height: 1.6)),
        ),
      );
    }

    if (p.visi.isNotEmpty || p.misi.isNotEmpty) {
      bagian.add(
        _bagian(
          tema,
          'Visi dan Misi',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.visi.isNotEmpty) ...[
                Text(
                  'Visi',
                  style: tema.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(p.visi, style: tema.textTheme.bodyLarge?.copyWith(height: 1.6)),
              ],
              if (p.visi.isNotEmpty && p.misi.isNotEmpty)
                const SizedBox(height: 12),
              if (p.misi.isNotEmpty) ...[
                Text(
                  'Misi',
                  style: tema.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                for (var i = 0; i < p.misi.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 24, child: Text('${i + 1}.')),
                        Expanded(
                          child: Text(
                            p.misi[i],
                            style: tema.textTheme.bodyLarge?.copyWith(height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    }

    if (p.pengurus.isNotEmpty) {
      bagian.add(
        _bagian(
          tema,
          'Susunan Pengurus',
          Column(
            children: [
              for (final u in p.pengurus)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 4,
                        child: Text(u.jabatan, style: tema.textTheme.bodyMedium),
                      ),
                      Expanded(
                        flex: 6,
                        child: Text(
                          u.nama,
                          style: tema.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (p.alamat.isNotEmpty) {
      final peta = p.peta.isNotEmpty
          ? p.peta
          : 'https://www.google.com/maps/search/?api=1&query='
              '${Uri.encodeComponent(p.alamat)}';
      bagian.add(
        _bagian(
          tema,
          'Alamat Sekretariat',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.alamat, style: tema.textTheme.bodyLarge?.copyWith(height: 1.5)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _bukaTautan(peta),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Buka di peta'),
              ),
            ],
          ),
        ),
      );
    }

    if (p.kontak.isNotEmpty) {
      bagian.add(
        _bagian(
          tema,
          'Hubungi Kami',
          Column(
            children: [
              for (final k in p.kontak)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_ikonKontak(k.jenis)),
                  title: Text(_namaKontak(k)),
                  subtitle: Text(k.nilai),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _bukaTautan(_alamatKontak(k)),
                ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _segarkan(tampilPesan: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: bagian,
      ),
    );
  }
}
