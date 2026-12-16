# Panduan: Mengubah Bacaan dan Artikel Tanpa Build APK Baru

Mulai versi ini, aplikasi mengambil `bacaan.json` dan `artikel.json` langsung dari repositori GitHub Anda:

`https://raw.githubusercontent.com/Mudhofar123/aplikasi-islami/main/assets/data/`

Jadi cukup edit file di GitHub, dan pengguna akan menerima isi terbaru saat membuka aplikasi.

## Syarat

1. Repositori `Mudhofar123/aplikasi-islami` harus **Public**. Cek di Settings → General → paling bawah (Danger Zone) → Change visibility. Jika Private, HP pengguna tidak bisa mengambil file dan aplikasi memakai isi bawaan saja.
2. Nama cabang harus `main` dan file ada di folder `assets/data/`. Jika ada yang berbeda, ubah `alamatKonten` di `lib/services/data_service.dart`.
3. **Sekali saja**: unggah proyek versi ini ke GitHub dan ambil APK barunya (lihat `PANDUAN_GITHUB.md`). Fitur ini baru aktif di APK yang dibuat dari versi ini. APK lama tetap memakai isi bawaan.

## Cara mengubah isi

1. Buka repositori di GitHub → folder `assets` → `data`.
2. Klik `bacaan.json` atau `artikel.json`, lalu klik ikon pensil (**Edit this file**).
3. Ubah atau tambahkan isinya. Format dijelaskan di `README.md`.
4. Pastikan JSON benar di https://jsonlint.com sebelum menyimpan.
5. Klik **Commit changes**.

Build APK **tidak** berjalan lagi untuk perubahan di folder `assets/data/`, karena memang tidak perlu.

## Kapan pengguna melihat perubahan

- Aplikasi memeriksa pembaruan setiap kali tab Bacaan atau Artikel dibuka, dan pengguna juga bisa menarik daftar ke bawah untuk memuat ulang.
- GitHub menyimpan salinan sementara file, jadi perubahan bisa butuh sekitar 5 menit sebelum sampai ke HP.
- Isi yang sudah diunduh tersimpan di HP, sehingga tetap bisa dibaca tanpa internet.

## Jika isi salah atau rusak

- Jika file JSON rusak (misalnya kurang koma), aplikasi **mengabaikan** file itu dan tetap memakai isi sebelumnya. Pengguna tidak melihat error.
- Jika Anda keliru menyimpan isi bacaan, perbaiki dan simpan lagi di GitHub. Untuk membatalkan, buka file → **History** → pilih versi sebelumnya → **Revert** atau salin isinya kembali.

## Yang tetap butuh APK baru

Perubahan pada tampilan, fitur, tombol, warna, daftar kota, atau kode di folder `lib/`.

## Penting: ini teks Al-Qur'an dan dzikir

Begitu disimpan di GitHub, perubahan langsung diterima semua pengguna. Periksa teks Arab, Latin, dan terjemah (atau minta ustadz/kiai memeriksanya) **sebelum** menekan Commit. Karena repositori Public, semua orang juga bisa melihat riwayat perubahan.
