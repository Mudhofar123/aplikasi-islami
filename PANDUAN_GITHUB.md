# Panduan: Membuat APK lewat GitHub (tanpa memasang Flutter)

Dengan cara ini, GitHub yang membuatkan file APK untuk Anda. Semua dilakukan lewat browser.

## Langkah 1 – Buat akun dan repositori

1. Buka https://github.com lalu daftar akun (jika belum punya).
2. Klik tanda **+** di pojok kanan atas → **New repository**.
3. Isi **Repository name**: `aplikasi-islami`.
4. Pilih **Public** (kuota gratis lebih longgar) atau **Private** (hanya Anda yang bisa melihat kode).
5. **Jangan** centang "Add a README file". Klik **Create repository**.

## Langkah 2 – Unggah proyek

1. Ekstrak file `aplikasi_islami.zip` di komputer Anda.
2. Di halaman repositori yang masih kosong, klik tautan **uploading an existing file**.
3. Buka folder `aplikasi_islami` hasil ekstrak, pilih **semua isinya** (`README.md`, `pubspec.yaml`, folder `lib`, folder `assets`, dan lainnya), lalu seret ke halaman GitHub. Tunggu sampai semua file terunggah.
   - Unggah isi di dalam folder, bukan folder `aplikasi_islami` itu sendiri.
   - Folder tersembunyi seperti `.github` sering tidak ikut terseret. Itu tidak masalah, kita buat manual di Langkah 3.
4. Klik **Commit changes**.

## Langkah 3 – Buat file pengatur build

1. Di halaman repositori, klik **Add file → Create new file**.
2. Pada kolom nama file, ketik persis: `.github/workflows/build-android.yml`
   (saat mengetik tanda `/`, GitHub otomatis membuat folder).
3. Salin seluruh isi di bagian "Isi build-android.yml" di bawah, tempel ke kolom isi.
4. Klik **Commit changes**, lalu **Commit changes** lagi pada jendela konfirmasi.

## Langkah 4 – Ambil APK

1. Klik tab **Actions** di bagian atas repositori. (Jika diminta, klik tombol hijau untuk mengaktifkan Actions.)
2. Proses bernama **Build Android APK** akan berjalan sendiri. Ikon kuning berarti sedang berjalan, hijau berarti berhasil. Biasanya butuh sekitar 5–10 menit.
   - Jika tidak berjalan sendiri: klik **Build Android APK** di daftar kiri → **Run workflow** → **Run workflow**.
3. Klik proses yang berstatus hijau, lalu turun ke bagian **Artifacts** dan klik **aplikasi-islami-apk** untuk mengunduh.
4. Ekstrak file zip yang terunduh. Di dalamnya ada `app-release.apk`.
5. Kirim file itu ke HP Android Anda dan buka. Android akan meminta izin "pasang dari sumber tidak dikenal"; izinkan hanya untuk file ini.

## Jika build gagal (ikon merah ✗)

Klik proses yang merah, buka langkah yang bertanda merah, salin pesan error-nya, dan kirim ke saya. Biasanya perbaikannya cepat.

## Mengubah isi bacaan dan artikel

1. Di GitHub, buka `assets/data/bacaan.json` atau `assets/data/artikel.json`.
2. Klik ikon pensil (**Edit this file**), ubah isinya, lalu **Commit changes**.
3. APK baru dibuat otomatis. Ambil lagi dari tab **Actions** seperti Langkah 4.

Pastikan format JSON benar sebelum menyimpan (cek di https://jsonlint.com), karena satu koma yang salah bisa membuat build atau aplikasi bermasalah.

## Catatan penting

- APK ini cocok untuk **uji coba**. Untuk Google Play, dibutuhkan kunci penandatangan (*signing key*) milik Anda sendiri dan file `.aab`. Saya bisa bantu menyiapkannya nanti.
- **iOS**: file `build-ios.yml` hanya memeriksa apakah kode bisa dikompilasi untuk iOS, dijalankan manual, dan hasilnya tidak bisa dipasang di iPhone. Untuk iPhone/App Store dibutuhkan akun Apple Developer (berbayar) dan pengaturan sertifikat.
- Repositori **Private** punya kuota menit gratis per bulan; **Public** gratis lebih longgar. Cek kuota terbaru di halaman harga GitHub.
- Jangan unggah kata sandi, kunci pribadi, atau data rahasia ke repositori, terutama yang Public.

---

## Isi build-android.yml

```yaml
name: Build Android APK

# Berjalan otomatis setiap ada perubahan di cabang main,
# dan bisa dijalankan manual lewat tombol "Run workflow" di tab Actions.
on:
  push:
    branches: [main]
  workflow_dispatch:

jobs:
  build-android:
    runs-on: ubuntu-latest
    steps:
      - name: Ambil kode
        uses: actions/checkout@v4

      - name: Pasang Java
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - name: Pasang Flutter
        uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true

      - name: Buat folder android
        run: flutter create --platforms=android --project-name aplikasi_islami .

      - name: Tambah izin internet
        run: |
          MANIFEST=android/app/src/main/AndroidManifest.xml
          if ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
            sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$MANIFEST"
          fi
          grep -n "INTERNET" "$MANIFEST"

      - name: Unduh paket
        run: flutter pub get

      - name: Build APK
        run: flutter build apk --release

      - name: Simpan APK agar bisa diunduh
        uses: actions/upload-artifact@v4
        with:
          name: aplikasi-islami-apk
          path: build/app/outputs/flutter-apk/app-release.apk
```
