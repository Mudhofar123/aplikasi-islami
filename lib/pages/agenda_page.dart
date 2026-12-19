import 'package:flutter/material.dart';

import '../models.dart';
import '../services/data_service.dart';
import '../services/tanggal.dart';
import 'gambar_konten.dart';

/// Kotak kecil berisi tanggal (angka besar dan nama bulan singkat).
class BlokTanggal extends StatelessWidget {
  final DateTime? tanggal;

  const BlokTanggal({super.key, required this.tanggal});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final t = tanggal;

    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: tema.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: t == null
          ? Icon(Icons.event, color: tema.colorScheme.onPrimaryContainer)
          : Column(
              children: [
                Text(
                  '${t.day}',
                  style: tema.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tema.colorScheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  namaBulanMasehi[t.month - 1].substring(0, 3).toUpperCase(),
                  style: tema.textTheme.labelSmall?.copyWith(
                    color: tema.colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Teks tanggal lengkap untuk sebuah agenda, atau teks aslinya jika tidak valid.
String teksTanggalAgenda(String mentah, DateTime? t) {
  if (t == null) {
    return mentah;
  }
  return tanggalPanjang(t.year, t.month, t.day);
}

class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key});

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  List<Agenda>? _daftar;
  bool _gagal = false;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    try {
      final lokal = await DataService.muatAgendaLokal();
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
    final baru = await DataService.segarkanAgenda();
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
                ? 'Agenda diperbarui.'
                : 'Sudah yang terbaru (atau tidak ada koneksi internet).',
          ),
        ),
      );
    }
  }

  void _buka(Agenda a) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AgendaDetailPage(agenda: a)),
    );
  }

  Widget _kartu(Agenda a) {
    final t = a.tanggalDate;
    final rincian = <String>[
      if (a.waktu.isNotEmpty) a.waktu,
      if (a.tempat.isNotEmpty) a.tempat,
    ].join('  |  ');

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: BlokTanggal(tanggal: t),
        title: Text(a.judul),
        subtitle: Text(
          rincian.isEmpty ? teksTanggalAgenda(a.tanggal, t) : rincian,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _buka(a),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agenda Kegiatan Ranting')),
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
              'Agenda tidak dapat dimuat. Periksa file agenda.json.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    final mendatang = agendaMendatang(daftar);
    final lewat = agendaLewat(daftar);
    // Agenda dengan tanggal yang salah tulis tetap ditampilkan agar terlihat.
    final rusak = daftar.where((a) => a.tanggalDate == null).toList();

    return RefreshIndicator(
      onRefresh: () => _segarkan(tampilPesan: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text('Akan datang', style: tema.textTheme.titleMedium),
          ),
          if (mendatang.isEmpty && rusak.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada agenda yang akan datang.'),
            ),
          for (final a in mendatang) _kartu(a),
          for (final a in rusak) _kartu(a),
          if (lewat.isNotEmpty)
            ExpansionTile(
              title: Text('Sudah lewat (${lewat.length})'),
              children: [for (final a in lewat) _kartu(a)],
            ),
          const SizedBox(height: 8),
          Text(
            'Tarik ke bawah untuk memuat agenda terbaru.',
            style: tema.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class AgendaDetailPage extends StatelessWidget {
  final Agenda agenda;

  const AgendaDetailPage({super.key, required this.agenda});

  Widget _baris(ThemeData tema, IconData ikon, String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 22, color: tema.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(teks, style: tema.textTheme.bodyLarge)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final t = agenda.tanggalDate;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Agenda')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GambarKonten(nama: agenda.gambar),
          if (agenda.gambar.isNotEmpty) const SizedBox(height: 16),
          Text(agenda.judul, style: tema.textTheme.headlineSmall),
          const SizedBox(height: 16),
          _baris(tema, Icons.event, teksTanggalAgenda(agenda.tanggal, t)),
          if (agenda.waktu.isNotEmpty)
            _baris(tema, Icons.access_time, agenda.waktu),
          if (agenda.tempat.isNotEmpty)
            _baris(tema, Icons.place, agenda.tempat),
          if (agenda.deskripsi.isNotEmpty) ...[
            const Divider(height: 32),
            SelectableText(
              agenda.deskripsi,
              style: tema.textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
          ],
        ],
      ),
    );
  }
}
