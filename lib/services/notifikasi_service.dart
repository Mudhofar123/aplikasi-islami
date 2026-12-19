import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../suara_tersedia.dart';
import 'jadwal_service.dart';
import 'pengaturan_service.dart';
import 'tanggal.dart';

/// Pilihan pengguna untuk pengingat waktu sholat.
class PengaturanNotif {
  final bool aktif;

  /// Urutannya sama dengan [namaSholat]: Subuh, Dzuhur, Ashar, Maghrib, Isya.
  final List<bool> sholat;

  /// Berapa menit sebelum waktu sholat pengingat berbunyi (0 = tepat waktu).
  final int menitSebelum;

  /// Pakai suara adzan (hanya untuk pengingat tepat waktu).
  final bool adzan;

  const PengaturanNotif({
    required this.aktif,
    required this.sholat,
    required this.menitSebelum,
    this.adzan = false,
  });

  static const List<int> pilihanMenit = [0, 5, 10, 15, 30];

  PengaturanNotif salin({
    bool? aktif,
    List<bool>? sholat,
    int? menitSebelum,
    bool? adzan,
  }) {
    return PengaturanNotif(
      aktif: aktif ?? this.aktif,
      sholat: sholat ?? this.sholat,
      menitSebelum: menitSebelum ?? this.menitSebelum,
      adzan: adzan ?? this.adzan,
    );
  }
}

/// Hasil penjadwalan ulang.
class HasilJadwal {
  final int jumlah;
  final String? pesanGagal;

  const HasilJadwal(this.jumlah, [this.pesanGagal]);
}

/// Pengingat waktu sholat lewat notifikasi lokal (tanpa server).
/// Pengingat dijadwalkan untuk 12 hari ke depan setiap aplikasi dibuka,
/// atau saat pengaturan/kota diubah.
class NotifikasiService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _siap = false;
  static bool _berjalan = false;
  static bool _ulangLagi = false;

  static const int _hariKeDepan = 12;
  static const int _idUjiCoba = 9999;

  /// Teks status yang ditampilkan di halaman Pengaturan.
  static final ValueNotifier<String> status = ValueNotifier<String>('');

  static const String _kAktif = 'notif_aktif';
  static const String _kSholat = 'notif_sholat';
  static const String _kMenit = 'notif_menit';
  static const String _kAdzan = 'notif_adzan';

  static Future<void> init() async {
    if (_siap) {
      return;
    }
    try {
      await _plugin.initialize(
        settings: InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_sorbanku'),
          iOS: DarwinInitializationSettings(),
        ),
      );
    } catch (_) {
      await _plugin.initialize(
        settings: InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
    }
    _siap = true;
  }

  /// Meminta izin notifikasi (Android 13+). Mengembalikan true jika boleh.
  static Future<bool> mintaIzin() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) {
      return true;
    }
    try {
      final ok = await android.requestNotificationsPermission();
      if (ok != null) {
        return ok;
      }
    } catch (_) {}
    try {
      final aktif = await android.areNotificationsEnabled();
      return aktif ?? true;
    } catch (_) {
      return true;
    }
  }

  /// [adzan]: pakai suara adzan jika filenya tersedia. [sholat]: urutan sholat
  /// (0 = Subuh), karena Subuh boleh memakai suara adzan tersendiri.
  static NotificationDetails _detail({bool adzan = false, int sholat = 1}) {
    if (adzan && adzanTersedia) {
      final subuh = sholat == 0 && adzanSubuhTersedia;
      final suara = subuh ? 'adzan_subuh' : 'adzan';
      return NotificationDetails(
        android: AndroidNotificationDetails(
          'waktu_sholat_$suara',
          subuh ? 'Adzan Subuh' : 'Adzan',
          channelDescription: 'Pengingat tepat waktu dengan suara adzan',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(suara),
        ),
        iOS: DarwinNotificationDetails(),
      );
    }
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'waktu_sholat',
        'Waktu sholat',
        channelDescription: 'Pengingat waktu sholat lima waktu',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
  }

  static Future<PengaturanNotif> muatPengaturan() async {
    try {
      final p = await SharedPreferences.getInstance();
      final aktif = p.getBool(_kAktif) ?? false;
      final teks = p.getString(_kSholat) ?? '11111';
      final sholat = <bool>[];
      for (var i = 0; i < 5; i++) {
        sholat.add(i < teks.length ? teks[i] == '1' : true);
      }
      var menit = p.getInt(_kMenit) ?? 0;
      if (!PengaturanNotif.pilihanMenit.contains(menit)) {
        menit = 0;
      }
      return PengaturanNotif(
        aktif: aktif,
        sholat: sholat,
        menitSebelum: menit,
        adzan: p.getBool(_kAdzan) ?? false,
      );
    } catch (_) {
      return const PengaturanNotif(
        aktif: false,
        sholat: [true, true, true, true, true],
        menitSebelum: 0,
      );
    }
  }

  static Future<void> simpanPengaturan(PengaturanNotif n) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kAktif, n.aktif);
      await p.setString(_kSholat, n.sholat.map((b) => b ? '1' : '0').join());
      await p.setInt(_kMenit, n.menitSebelum);
      await p.setBool(_kAdzan, n.adzan);
    } catch (_) {}
  }

  /// Mengisi [status] dengan jumlah pengingat yang sedang terjadwal.
  static Future<void> muatRingkasan() async {
    try {
      await init();
      final n = await muatPengaturan();
      if (!n.aktif) {
        status.value = 'Pengingat dimatikan.';
        return;
      }
      final daftar = await _plugin.pendingNotificationRequests();
      final jumlah = daftar.where((e) => e.id != _idUjiCoba).length;
      status.value = jumlah == 0
          ? 'Belum ada pengingat terjadwal.'
          : '$jumlah pengingat terjadwal.';
    } catch (_) {
      status.value = '';
    }
  }

  static Future<bool> kirimUjiCoba() async {
    try {
      final ok = await mintaIzin();
      if (!ok) {
        return false;
      }
      final n = await muatPengaturan();
      await _plugin.show(
        id: _idUjiCoba,
        title: 'Uji notifikasi SORBANKU',
        body: 'Jika Anda melihat ini, pengingat sholat siap digunakan.',
        notificationDetails: _detail(adzan: n.adzan && n.menitSebelum == 0, sholat: 1),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Menjadwalkan ulang semua pengingat. Aman dipanggil berkali-kali:
  /// panggilan yang bertumpuk digabung menjadi satu putaran ulang.
  static Future<void> jadwalkanUlang() async {
    if (_berjalan) {
      _ulangLagi = true;
      return;
    }
    _berjalan = true;
    try {
      do {
        _ulangLagi = false;
        await _kerjakan();
      } while (_ulangLagi);
    } finally {
      _berjalan = false;
    }
  }

  static Future<void> _kerjakan() async {
    try {
      await init();
      final n = await muatPengaturan();

      if (!n.aktif) {
        await _plugin.cancelAll();
        status.value = 'Pengingat dimatikan.';
        return;
      }

      final hasil = await _susun(n);
      if (hasil.pesanGagal != null) {
        status.value = hasil.pesanGagal!;
      } else {
        status.value = '${hasil.jumlah} pengingat terjadwal '
            '(12 hari ke depan).';
      }
    } catch (e) {
      status.value = 'Gagal menjadwalkan pengingat.';
    }
  }

  static Future<HasilJadwal> _susun(PengaturanNotif n) async {
    final lokasiSaya = PengaturanService.lokasi.value;
    if (lokasiSaya == null) {
      return const HasilJadwal(
        0,
        'Lokasi belum diatur. Izinkan lokasi di menu Pengaturan.',
      );
    }
    final nama = lokasiSaya.nama;

    // 1. Ambil jadwal dulu. Jika gagal (misalnya tanpa internet),
    //    pengingat lama dibiarkan.
    var semua = <HariJadwal>[];
    var mulai = -1;
    var loc = JadwalService.zonaWaktu('Asia/Jakarta');
    try {
      final d = DateTime.now();
      var daftar = await JadwalService.ambilBulan(lokasiSaya, d.year, d.month);
      loc = JadwalService.zonaWaktu(daftar.first.zona);
      final w = tz.TZDateTime.now(loc);
      if (w.year != d.year || w.month != d.month) {
        daftar = await JadwalService.ambilBulan(lokasiSaya, w.year, w.month);
      }
      semua = <HariJadwal>[...daftar];
      try {
        final tahunDepan = w.month == 12 ? w.year + 1 : w.year;
        final bulanDepan = w.month == 12 ? 1 : w.month + 1;
        semua.addAll(
          await JadwalService.ambilBulan(lokasiSaya, tahunDepan, bulanDepan),
        );
      } catch (_) {}
      mulai = semua.indexWhere(
        (h) => h.tahun == w.year && h.bulan == w.month && h.hari == w.day,
      );
      if (mulai < 0) {
        throw Exception('Hari ini tidak ada di jadwal');
      }
    } catch (_) {
      return const HasilJadwal(
        0,
        'Belum bisa memperbarui pengingat (butuh internet). '
        'Pengingat lama tetap berlaku.',
      );
    }

    // 2. Hapus yang lama, pasang yang baru.
    await _plugin.cancelAll();

    final sekarang = tz.TZDateTime.now(loc);
    var mode = AndroidScheduleMode.exactAllowWhileIdle;
    var jumlah = 0;

    for (var i = 0; i < _hariKeDepan; i++) {
      final idx = mulai + i;
      if (idx >= semua.length) {
        break;
      }
      final h = semua[idx];
      final waktu = h.waktuSholat;

      for (var s = 0; s < 5; s++) {
        if (!n.sholat[s]) {
          continue;
        }
        final bagian = waktu[s].split(':');
        final jam = int.parse(bagian[0]);
        final menit = int.parse(bagian[1]);

        var saat = tz.TZDateTime(loc, h.tahun, h.bulan, h.hari, jam, menit);
        if (n.menitSebelum > 0) {
          saat = saat.add(Duration(minutes: -n.menitSebelum));
        }
        if (!saat.isAfter(sekarang)) {
          continue;
        }

        final sholat = namaSholat[s];
        final judul = n.menitSebelum == 0
            ? 'Waktunya Sholat $sholat'
            : 'Sholat $sholat ${n.menitSebelum} menit lagi';
        final isi = n.menitSebelum == 0
            ? 'Pukul ${dua(jam)}:${dua(menit)} untuk wilayah $nama.'
            : 'Masuk waktu pukul ${dua(jam)}:${dua(menit)} ($nama).';
        final id = 1000 + i * 10 + s;

        try {
          await _plugin.zonedSchedule(
            id: id,
            title: judul,
            body: isi,
            scheduledDate: saat,
            notificationDetails: _detail(
              adzan: n.adzan && n.menitSebelum == 0,
              sholat: s,
            ),
            androidScheduleMode: mode,
          );
          jumlah++;
        } catch (_) {
          if (mode == AndroidScheduleMode.exactAllowWhileIdle) {
            mode = AndroidScheduleMode.inexactAllowWhileIdle;
            try {
              await _plugin.zonedSchedule(
                id: id,
                title: judul,
                body: isi,
                scheduledDate: saat,
                notificationDetails: _detail(
                  adzan: n.adzan && n.menitSebelum == 0,
                  sholat: s,
                ),
                androidScheduleMode: mode,
              );
              jumlah++;
            } catch (_) {}
          }
        }
      }
    }

    return HasilJadwal(jumlah);
  }
}
