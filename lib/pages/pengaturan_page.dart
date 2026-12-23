import 'package:flutter/material.dart';

import '../services/jadwal_service.dart';
import '../suara_tersedia.dart';
import '../services/lokasi_service.dart';
import '../services/notifikasi_service.dart';
import '../services/pembaruan_service.dart';
import '../services/pengaturan_service.dart';
import 'lokasi_ui.dart';

class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  PengaturanNotif? _notif;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final n = await NotifikasiService.muatPengaturan();
    if (!mounted) {
      return;
    }
    setState(() => _notif = n);
    NotifikasiService.muatRingkasan();
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _simpan(PengaturanNotif baru) async {
    setState(() => _notif = baru);
    await NotifikasiService.simpanPengaturan(baru);
    await NotifikasiService.jadwalkanUlang();
  }

  Future<void> _gantiAktif(bool nilai) async {
    final n = _notif;
    if (n == null) {
      return;
    }
    if (nilai) {
      final boleh = await NotifikasiService.mintaIzin();
      if (!mounted) {
        return;
      }
      if (!boleh) {
        _pesan(
          'Izin notifikasi ditolak. Aktifkan izin notifikasi untuk SORBANKU '
          'di pengaturan HP.',
        );
        return;
      }
    }
    await _simpan(n.salin(aktif: nilai));
  }

  Future<void> _gantiSholat(int i, bool nilai) async {
    final n = _notif;
    if (n == null) {
      return;
    }
    final daftar = List<bool>.from(n.sholat);
    daftar[i] = nilai;
    await _simpan(n.salin(sholat: daftar));
  }

  Future<void> _gantiMenit(int? nilai) async {
    final n = _notif;
    if (n == null || nilai == null) {
      return;
    }
    await _simpan(n.salin(menitSebelum: nilai));
  }

  Future<void> _ujiCoba() async {
    final ok = await NotifikasiService.kirimUjiCoba();
    if (!mounted) {
      return;
    }
    _pesan(
      ok
          ? 'Notifikasi uji dikirim.'
          : 'Notifikasi tidak bisa dikirim. Periksa izin notifikasi.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final n = _notif;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: n == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _judul(tema, 'Pengingat waktu sholat'),
                SwitchListTile(
                  title: const Text('Aktifkan pengingat'),
                  subtitle: const Text(
                    'Notifikasi saat masuk waktu sholat',
                  ),
                  value: n.aktif,
                  onChanged: _gantiAktif,
                ),
                if (n.aktif) ..._pengaturanPengingat(tema, n),
                const Divider(),
                _judul(tema, 'Lokasi'),
                ValueListenableBuilder<LokasiSholat?>(
                  valueListenable: PengaturanService.lokasi,
                  builder: (context, lokasi, _) {
                    return ListTile(
                      leading: const Icon(Icons.location_on),
                      title: Text(lokasi?.nama ?? 'Belum diatur'),
                      subtitle: Text(
                        lokasi == null
                            ? 'Izinkan lokasi untuk jadwal sholat'
                            : 'Koordinat ${lokasi.koordinat}',
                      ),
                      trailing: ValueListenableBuilder<bool>(
                        valueListenable: LokasiService.sedangMencari,
                        builder: (context, mencari, _) {
                          if (mencari) {
                            return const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            );
                          }
                          return IconButton(
                            tooltip: 'Perbarui lokasi saya',
                            icon: const Icon(Icons.my_location),
                            onPressed: () => cariLokasiDenganPesan(context),
                          );
                        },
                      ),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Jadwal sholat mengikuti lokasi HP dan diperbarui otomatis '
                    'saat Anda berpindah tempat (jarak lebih dari 3 km) ketika '
                    'aplikasi dibuka. Koordinat dikirim ke layanan jadwal '
                    '(Aladhan) dan nama tempat dicari lewat OpenStreetMap; '
                    'tidak ada data yang disimpan di server SORBANKU.',
                    style: tema.textTheme.bodySmall,
                  ),
                ),
                const Divider(),
                _judul(tema, 'Kalender'),
                ValueListenableBuilder<int>(
                  valueListenable: PengaturanService.koreksiHijriah,
                  builder: (context, k, _) {
                    return ListTile(
                      leading: const Icon(Icons.calendar_month),
                      title: const Text('Koreksi tanggal Hijriah'),
                      subtitle: const Text(
                        'Sesuaikan jika berbeda dengan penetapan setempat',
                      ),
                      trailing: DropdownButton<int>(
                        value: k,
                        items: const [
                          DropdownMenuItem(value: -2, child: Text('-2 hari')),
                          DropdownMenuItem(value: -1, child: Text('-1 hari')),
                          DropdownMenuItem(value: 0, child: Text('Normal')),
                          DropdownMenuItem(value: 1, child: Text('+1 hari')),
                          DropdownMenuItem(value: 2, child: Text('+2 hari')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            PengaturanService.setKoreksiHijriah(v);
                          }
                        },
                      ),
                    );
                  },
                ),
                const Divider(),
                _judul(tema, 'Tentang'),
                ListTile(
                  leading: const Icon(Icons.system_update),
                  title: const Text('Periksa pembaruan'),
                  subtitle: Text(
                    nomorBuild > 0
                        ? 'Versi $versiAplikasi (build $nomorBuild)'
                        : 'Versi $versiAplikasi',
                  ),
                  onTap: _periksaPembaruan,
                ),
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
                        'Aplikasi keislaman milik Ansor Ranting Kunir. '
                        'Jadwal sholat memakai metode Kemenag RI.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _periksaPembaruan() async {
    final pesan = ScaffoldMessenger.of(context);
    pesan.showSnackBar(
      const SnackBar(content: Text('Memeriksa pembaruan...')),
    );
    final hasil = await PembaruanService.periksa();
    if (!mounted) return;
    pesan.hideCurrentSnackBar();
    final info = hasil.info;
    if (info != null) {
      await tampilkanDialogPembaruan(context, info);
      return;
    }
    String teks;
    if (hasil.tidakDiketahui) {
      teks = 'Pemeriksaan pembaruan hanya aktif pada aplikasi hasil build '
          'terbaru dari GitHub.';
    } else if (hasil.gagal) {
      teks = 'Tidak bisa memeriksa pembaruan. Periksa koneksi internet.';
    } else {
      teks = 'Aplikasi sudah versi terbaru.';
    }
    pesan.showSnackBar(SnackBar(content: Text(teks)));
  }

  Widget _judul(ThemeData tema, String teks) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        teks,
        style: tema.textTheme.titleSmall?.copyWith(
          color: tema.colorScheme.primary,
        ),
      ),
    );
  }

  List<Widget> _pengaturanPengingat(ThemeData tema, PengaturanNotif n) {
    return [
      for (var i = 0; i < 5; i++)
        SwitchListTile(
          title: Text(namaSholat[i]),
          value: n.sholat[i],
          onChanged: (v) => _gantiSholat(i, v),
        ),
      ListTile(
        title: const Text('Waktu pengingat'),
        trailing: DropdownButton<int>(
          value: n.menitSebelum,
          items: [
            for (final m in PengaturanNotif.pilihanMenit)
              DropdownMenuItem(
                value: m,
                child: Text(m == 0 ? 'Tepat waktu' : '$m menit sebelum'),
              ),
          ],
          onChanged: _gantiMenit,
        ),
      ),
      if (adzanTersedia)
        SwitchListTile(
          title: const Text('Suara adzan'),
          subtitle: const Text(
            'Dipakai untuk pengingat tepat waktu. Pengingat sebelum waktu '
            'sholat memakai nada notifikasi biasa.',
          ),
          value: n.adzan,
          onChanged: (v) => _simpan(n.salin(adzan: v)),
        )
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(
            'Suara adzan belum tersedia di aplikasi ini. Untuk menambahkannya, '
            'unggah file adzan.mp3 ke folder suara di GitHub (lihat panduan).',
            style: tema.textTheme.bodySmall,
          ),
        ),
      ValueListenableBuilder<String>(
        valueListenable: NotifikasiService.status,
        builder: (context, teks, _) {
          if (teks.isEmpty) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(teks, style: tema.textTheme.bodySmall),
          );
        },
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                await NotifikasiService.jadwalkanUlang();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Perbarui sekarang'),
            ),
            OutlinedButton.icon(
              onPressed: _ujiCoba,
              icon: const Icon(Icons.notifications_active),
              label: const Text('Uji notifikasi'),
            ),
          ],
        ),
      ),
      Card(
        margin: const EdgeInsets.all(16),
        color: tema.colorScheme.surfaceContainerHighest,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Pengingat dijadwalkan untuk 12 hari ke depan setiap aplikasi '
            'dibuka, jadi buka SORBANKU minimal beberapa hari sekali. '
            'Suara memakai nada notifikasi bawaan HP (bukan suara adzan). '
            'Jika pengingat tidak berbunyi, di pengaturan HP ubah baterai '
            'SORBANKU menjadi "Tanpa batasan" dan izinkan "Mulai otomatis" '
            '(terutama di Xiaomi, Oppo, Vivo, dan Samsung).',
            style: tema.textTheme.bodySmall,
          ),
        ),
      ),
    ];
  }
}
