import 'package:flutter/material.dart';

import '../services/pembaruan_service.dart';
import 'agenda_page.dart';
import 'bacaan_page.dart';
import 'favorit_page.dart';
import 'kiblat_page.dart';
import 'profil_page.dart';
import 'segera_hadir_page.dart';
import 'video_page.dart';

class LainnyaPage extends StatelessWidget {
  const LainnyaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.groups),
            title: const Text('Profil Ranting'),
            subtitle: const Text('Pengurus, alamat, dan kontak'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfilPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.star),
            title: const Text('Favorit'),
            subtitle: const Text('Bacaan, artikel, dan pengumuman tersimpan'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FavoritPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.menu_book),
            title: const Text('Semua bacaan'),
            subtitle: const Text('Yasin, tahlil, doa, dan dzikir'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BacaanPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.explore),
            title: const Text('Arah kiblat'),
            subtitle: const Text('Kompas kiblat dari lokasi Anda'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const KiblatPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.smart_display),
            title: const Text('Video'),
            subtitle: const Text('Video dari channel YouTube Ansor Kunir'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VideoPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.event_note),
            title: const Text('Agenda ranting'),
            subtitle: const Text('Jadwal kegiatan Ansor Ranting Kunir'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AgendaPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.volunteer_activism),
            title: const Text('Zakat & Sedekah'),
            subtitle: const Text('Segera hadir'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SegeraHadirPage(
                  judul: 'Zakat & Sedekah',
                  ikon: Icons.volunteer_activism,
                  keterangan: 'Informasi zakat dan sedekah sedang dipersiapkan.',
                ),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Tentang SORBANKU'),
            subtitle: const Text('Ansor Ranting Kunir'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'SORBANKU',
              applicationVersion: versiAplikasi,
              children: const [
                Text(
                  'Aplikasi keislaman milik Ansor Ranting Kunir: bacaan '
                  'ibadah, artikel, jadwal sholat, kalender Hijriah, arah kiblat, agenda, '
                  'video, serta pengumuman dan berita ranting.',
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Fitur yang akan datang: zakat dan sedekah.',
            ),
          ),
        ],
      ),
    );
  }
}
