import 'package:flutter/material.dart';

import 'bacaan_page.dart';
import 'segera_hadir_page.dart';

class LainnyaPage extends StatelessWidget {
  const LainnyaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(
        children: [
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
            subtitle: const Text('Segera hadir'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SegeraHadirPage(
                  judul: 'Arah Kiblat',
                  ikon: Icons.explore,
                  keterangan: 'Penunjuk arah kiblat sedang dipersiapkan.',
                ),
              ),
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
              applicationVersion: '1.3.0',
              children: const [
                Text(
                  'Aplikasi keislaman milik Ansor Ranting Kunir: bacaan '
                  'ibadah, artikel, jadwal sholat, kalender Hijriah, agenda, '
                  'serta pengumuman dan berita ranting.',
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Fitur yang akan datang: arah kiblat serta zakat dan sedekah.',
            ),
          ),
        ],
      ),
    );
  }
}
