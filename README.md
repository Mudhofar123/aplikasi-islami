# Aplikasi Islami (Flutter)

Aplikasi keislaman untuk Android dan iOS dengan tiga fitur:

1. **Jadwal Sholat** – otomatis per kota, memakai metode Kemenag RI (butuh internet).
2. **Bacaan Ibadah** – Yasin, tahlil, dan doa harian dengan teks Arab, Latin, dan terjemah. Berjalan **tanpa internet**. Ukuran huruf Arab bisa diatur.
3. **Artikel Keislaman** – daftar dan halaman baca artikel. Berjalan **tanpa internet**.

> PENTING: isi `bacaan.json` dan `artikel.json` yang ada sekarang hanya **contoh**. Baca bagian "Memeriksa keabsahan konten" di bawah sebelum aplikasi dirilis.

---

## Struktur folder

```
aplikasi_islami/
├── pubspec.yaml                  <- daftar paket yang dipakai
├── assets/data/
│   ├── bacaan.json               <- ISI BACAAN (edit di sini)
│   └── artikel.json              <- ISI ARTIKEL (edit di sini)
└── lib/
    ├── main.dart                 <- titik awal aplikasi + menu bawah
    ├── models.dart               <- bentuk data Bacaan dan Artikel
    ├── services/
    │   ├── data_service.dart     <- membaca file JSON
    │   └── jadwal_service.dart   <- mengambil jadwal sholat dari internet
    └── pages/
        ├── jadwal_sholat_page.dart
        ├── bacaan_page.dart
        └── artikel_page.dart
```

---

## Langkah 1 – Pasang alat yang dibutuhkan (sekali saja)

1. Ikuti panduan resmi pemasangan Flutter di **https://docs.flutter.dev/get-started/install** (pilih sistem operasi Anda). Panduan itu juga memandu memasang **Android Studio** untuk Android.
2. Untuk membuat versi **iOS** Anda wajib memakai **komputer Mac** dengan **Xcode**. Di Windows/Linux Anda hanya bisa membuat versi Android.
3. Setelah selesai, buka terminal dan jalankan:

   ```
   flutter doctor
   ```

   Perbaiki semua tanda silang (✗) yang muncul sesuai petunjuknya.

## Langkah 2 – Siapkan proyek

Buka terminal di dalam folder `aplikasi_islami` ini, lalu jalankan:

```
flutter create --platforms=android,ios --project-name aplikasi_islami .
```

Perintah ini membuat folder `android/` dan `ios/` tanpa menghapus kode di `lib/`.

Jika muncul folder `test/` dengan error saat dijalankan, hapus saja folder `test/` tersebut.

## Langkah 3 – Izinkan akses internet di Android

Buka file `android/app/src/main/AndroidManifest.xml`, lalu tambahkan baris berikut **di atas** tulisan `<application`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

Tanpa baris ini, jadwal sholat tidak akan tampil di versi rilis Android. (iOS tidak perlu langkah ini.)

## Langkah 4 – Jalankan aplikasi

Sambungkan HP Android (aktifkan *USB debugging*) atau nyalakan emulator, lalu:

```
flutter pub get
flutter run
```

---

## Cara mengubah isi

> Aplikasi mengambil `bacaan.json` dan `artikel.json` dari GitHub (`Mudhofar123/aplikasi-islami`, cabang `main`), sehingga isi bisa diubah tanpa build APK baru. Lihat `PANDUAN_KONTEN_ONLINE.md`. File di `assets/data/` juga tertanam sebagai cadangan.

### Menambah bacaan (`assets/data/bacaan.json`)

Salin salah satu blok, ubah isinya, lalu pisahkan antarblok dengan koma:

```json
{
  "id": "doa-masuk-masjid",
  "judul": "Doa Masuk Masjid",
  "kategori": "Doa Harian",
  "catatan": "",
  "arab": "teks Arab di sini",
  "latin": "teks Latin di sini",
  "terjemah": "terjemahan di sini"
}
```

- `id` harus unik.
- `kategori` menjadi tombol penyaring otomatis. Kategori baru akan muncul sendiri.
- Gunakan `\n` untuk pindah baris di dalam teks.
- `catatan` boleh dikosongkan (`""`). Jika diisi, akan tampil sebagai kotak catatan di atas bacaan.

### Menulis artikel (`assets/data/artikel.json`)

Format sama. Isi artikel ada di `"isi"`, gunakan `\n\n` untuk paragraf baru. Artikel paling atas di file tampil paling atas di aplikasi.

> Setiap kali mengedit JSON, pastikan tanda kutip dan koma benar. Anda bisa memeriksanya di https://jsonlint.com. Setelah mengedit, jalankan ulang aplikasi (`flutter run`).

### Menambah kota jadwal sholat

Buka `lib/pages/jadwal_sholat_page.dart`, tambahkan nama kota di daftar `daftarKota`.

### Mengganti warna

Buka `lib/main.dart`, ubah kode warna pada `warnaUtama`.

### Mengganti nama aplikasi dan ikon

- Nama Android: `android:label` di `AndroidManifest.xml`.
- Nama iOS: `CFBundleDisplayName` di `ios/Runner/Info.plist`.
- Ikon: paket `flutter_launcher_icons` (cari panduannya di pub.dev).

---

## Memeriksa keabsahan konten (wajib)

- **Teks Arab, Latin, dan terjemah** pada contoh ditulis sebagai bahan awal dan **belum diverifikasi** oleh ahli. Sebelum dirilis, bandingkan dengan mushaf yang sudah ditashih (misalnya Mushaf Standar Indonesia terbitan Kemenag) dan minta ustadz/kiai memeriksanya.
- **Surat Yasin** sudah memuat ayat 1–83, tetapi belum diperiksa ahli. Periksa setiap ayat dengan teliti.
- **Susunan bacaan tahlil** berbeda-beda antar daerah dan majelis. Sesuaikan dengan rujukan yang Anda pakai.
- **Terjemahan** dari Kemenag atau penerbit lain memiliki ketentuan hak cipta. Gunakan yang berlisensi atau tulis/minta terjemahan sendiri.
- **Artikel**: gunakan tulisan sendiri. Jangan menyalin artikel dari NU Online atau situs lain tanpa izin.
- **Nama dan logo**: jangan memakai nama atau logo NU Online/organisasi lain tanpa izin.

## Tentang jadwal sholat

- Data berasal dari [Aladhan API](https://aladhan.com/prayer-times-api) dengan metode 20 (Kemenag RI). Hasilnya bisa berbeda satu atau dua menit dari jadwal resmi Kemenag setempat. Untuk keperluan resmi, cocokkan dengan jadwal Kemenag.
- Tanggal Hijriah dari API bisa berbeda satu hari dari penetapan resmi pemerintah.
- Aplikasi ini belum memakai GPS. Pengguna memilih kota secara manual (pilihan tersimpan otomatis).

---

## Membuat file untuk dipasang/dirilis

**Android (APK untuk uji coba):**

```
flutter build apk --release
```

Hasil: `build/app/outputs/flutter-apk/app-release.apk`

**Android (untuk Google Play):**

```
flutter build appbundle --release
```

Perlu akun Google Play Developer dan *signing key*. Panduan: https://docs.flutter.dev/deployment/android

**iOS (untuk App Store):** wajib Mac, Xcode, dan akun Apple Developer (berbayar). Panduan: https://docs.flutter.dev/deployment/ios

---

## Ide pengembangan berikutnya

- Notifikasi/adzan pengingat waktu sholat
- Arah kiblat dan kalender Hijriah
- Penanda bacaan terakhir dan favorit
- Pencarian bacaan dan artikel
- Artikel dari server (agar bisa menambah artikel tanpa memperbarui aplikasi)
- Audio murattal
