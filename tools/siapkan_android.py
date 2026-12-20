#!/usr/bin/env python3
"""Menyesuaikan folder android/ yang dibuat otomatis oleh `flutter create`.

Dijalankan oleh GitHub Actions setelah `flutter create`, sebelum build:
  python3 tools/siapkan_android.py [folder_proyek]

Yang dilakukan (aman dijalankan berulang kali):
  1. Nama aplikasi menjadi SORBANKU.
  2. Menambah izin (internet, notifikasi, alarm tepat waktu, lokasi, dsb.).
  3. Mendaftarkan penerima notifikasi terjadwal.
  4. Mengaktifkan "core library desugaring" yang dibutuhkan paket notifikasi.
  5. Memakai kunci tanda tangan permanen jika tersedia (secret GitHub).
  6. Menyalin suara adzan dari folder suara/ jika ada.
  7. Menyalin ikon notifikasi dan keep.xml ke android/app/src/main/res.
"""
import re
import shutil
import sys
from pathlib import Path

NAMA_APLIKASI = "SORBANKU"
DESUGAR = "com.android.tools:desugar_jdk_libs:2.1.4"

IZIN = [
    '<uses-permission android:name="android.permission.INTERNET"/>',
    '<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
    '<uses-permission android:name="android.permission.VIBRATE"/>',
    '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
    '<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" '
    'android:maxSdkVersion="32"/>',
    '<uses-permission android:name="android.permission.USE_EXACT_ALARM"/>',
    '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>',
    '<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>',
]

PENERIMA = """
        <receiver
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"
            android:exported="false" />
        <receiver
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver"
            android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
"""


def gagal(pesan):
    print("GAGAL: " + pesan)
    sys.exit(1)


def siapkan_manifest(path):
    if not path.is_file():
        gagal("AndroidManifest.xml tidak ditemukan: %s" % path)
    teks = path.read_text(encoding="utf-8")

    # 1. Nama aplikasi
    teks, jumlah = re.subn(
        r'android:label="[^"]*"', 'android:label="%s"' % NAMA_APLIKASI, teks
    )
    if jumlah == 0:
        gagal("android:label tidak ditemukan di AndroidManifest.xml")

    # 2. Izin
    posisi = teks.find("<application")
    if posisi < 0:
        gagal("tag <application> tidak ditemukan di AndroidManifest.xml")
    tambahan = ""
    for baris in IZIN:
        nama = re.search(r'android:name="([^"]+)"', baris).group(1)
        if 'android:name="%s"' % nama not in teks:
            tambahan += baris + "\n    "
    if tambahan:
        teks = teks[:posisi] + tambahan + teks[posisi:]

    # 3. Penerima notifikasi terjadwal
    if "ScheduledNotificationReceiver" not in teks:
        akhir = teks.rfind("</application>")
        if akhir < 0:
            gagal("tag </application> tidak ditemukan di AndroidManifest.xml")
        teks = teks[:akhir].rstrip() + "\n" + PENERIMA + "    " + teks[akhir:]

    path.write_text(teks, encoding="utf-8")
    print("Manifest siap: %s" % path)


def siapkan_gradle(folder_app):
    kts = folder_app / "build.gradle.kts"
    groovy = folder_app / "build.gradle"
    if kts.is_file():
        path, is_kts = kts, True
    elif groovy.is_file():
        path, is_kts = groovy, False
    else:
        gagal("build.gradle(.kts) tidak ditemukan di %s" % folder_app)

    teks = path.read_text(encoding="utf-8")

    if "oreLibraryDesugaringEnabled" not in teks:
        if is_kts:
            sisip = "compileOptions {\n        isCoreLibraryDesugaringEnabled = true"
        else:
            sisip = "compileOptions {\n        coreLibraryDesugaringEnabled true"
        teks, jumlah = re.subn(r"compileOptions\s*\{", sisip, teks, count=1)
        if jumlah == 0:
            gagal("blok compileOptions tidak ditemukan di %s" % path.name)

    if "coreLibraryDesugaring(" not in teks and "coreLibraryDesugaring '" not in teks:
        if is_kts:
            teks += '\ndependencies {\n    coreLibraryDesugaring("%s")\n}\n' % DESUGAR
        else:
            teks += "\ndependencies {\n    coreLibraryDesugaring '%s'\n}\n" % DESUGAR

    path.write_text(teks, encoding="utf-8")
    print("Gradle siap: %s" % path)


def siapkan_penandatanganan(folder_app):
    """Memakai kunci tanda tangan permanen jika SORBANKU_KEYSTORE diisi."""
    import os

    ks = os.environ.get("SORBANKU_KEYSTORE", "").strip()
    if not ks:
        print("Kunci permanen tidak ada: APK ditandatangani kunci sementara.")
        return
    if not Path(ks).is_file():
        gagal("file kunci tidak ditemukan: %s" % ks)
    for nama in ("SORBANKU_STORE_PASSWORD", "SORBANKU_KEY_ALIAS", "SORBANKU_KEY_PASSWORD"):
        if not os.environ.get(nama, "").strip():
            gagal("secret %s belum diisi di GitHub" % nama)

    kts = folder_app / "build.gradle.kts"
    groovy = folder_app / "build.gradle"
    if kts.is_file():
        path, is_kts = kts, True
    elif groovy.is_file():
        path, is_kts = groovy, False
    else:
        gagal("build.gradle(.kts) tidak ditemukan di %s" % folder_app)

    teks = path.read_text(encoding="utf-8")
    if "SORBANKU_KEYSTORE" in teks:
        print("Penandatanganan sudah diatur.")
        return

    if is_kts:
        blok = (
            "android {\n"
            "    signingConfigs {\n"
            '        create("rilis") {\n'
            '            storeFile = file(System.getenv("SORBANKU_KEYSTORE"))\n'
            '            storePassword = System.getenv("SORBANKU_STORE_PASSWORD")\n'
            '            keyAlias = System.getenv("SORBANKU_KEY_ALIAS")\n'
            '            keyPassword = System.getenv("SORBANKU_KEY_PASSWORD")\n'
            "        }\n"
            "    }"
        )
        lama, baru = 'signingConfigs.getByName("debug")', 'signingConfigs.getByName("rilis")'
    else:
        blok = (
            "android {\n"
            "    signingConfigs {\n"
            "        rilis {\n"
            '            storeFile file(System.getenv("SORBANKU_KEYSTORE"))\n'
            '            storePassword System.getenv("SORBANKU_STORE_PASSWORD")\n'
            '            keyAlias System.getenv("SORBANKU_KEY_ALIAS")\n'
            '            keyPassword System.getenv("SORBANKU_KEY_PASSWORD")\n'
            "        }\n"
            "    }"
        )
        lama, baru = "signingConfigs.debug", "signingConfigs.rilis"

    teks, n1 = re.subn(r"android\s*\{", lambda m: blok, teks, count=1)
    if n1 == 0:
        gagal("blok android { } tidak ditemukan di %s" % path.name)
    if lama not in teks:
        gagal("pengaturan signingConfig rilis tidak ditemukan di %s" % path.name)
    teks = teks.replace(lama, baru)
    path.write_text(teks, encoding="utf-8")
    print("Kunci permanen dipasang: %s" % path)


def salin_ikon(akar, folder_res):
    sumber = akar / "ikon" / "notif"
    if not sumber.is_dir():
        gagal("folder ikon/notif tidak ditemukan")
    shutil.copytree(str(sumber), str(folder_res), dirs_exist_ok=True)
    print("Ikon notifikasi disalin ke %s" % folder_res)


def siapkan_suara(akar, folder_res):
    """Menyalin suara adzan dari folder suara/ (jika ada) sebagai resource Android.

    Nama file yang dikenali: adzan.(mp3|ogg|wav) dan adzan_subuh.(mp3|ogg|wav).
    Hasilnya ditulis ke lib/suara_tersedia.dart agar aplikasi tahu mana yang ada.
    """
    sumber = akar / "suara"
    ada = {"adzan": False, "adzan_subuh": False}

    if sumber.is_dir():
        for nama in ada:
            cocok = sorted(
                f
                for f in sumber.iterdir()
                if f.is_file()
                and f.stem.lower() == nama
                and f.suffix.lower() in (".mp3", ".ogg", ".wav")
            )
            if not cocok:
                continue
            if len(cocok) > 1:
                print("Peringatan: ada beberapa file %s, dipakai %s" % (nama, cocok[0].name))
            raw = folder_res / "raw"
            raw.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(str(cocok[0]), str(raw / (nama + cocok[0].suffix.lower())))
            ada[nama] = True
            print("Suara disalin: %s" % cocok[0].name)
        for f in sumber.iterdir():
            if f.is_file() and f.suffix.lower() in (".mp3", ".ogg", ".wav"):
                if f.stem.lower() not in ada:
                    print(
                        "Peringatan: %s diabaikan. Namai file adzan.mp3 atau adzan_subuh.mp3." % f.name
                    )

    # Sumber daya yang tidak dipanggil lewat kode harus ditandai agar tidak dibuang R8.
    keep = folder_res / "raw" / "keep.xml"
    if keep.is_file():
        teks = keep.read_text(encoding="utf-8")
        tambahan = "".join(",@raw/" + n for n, v in ada.items() if v)
        if tambahan and "@raw/" not in teks:
            teks = re.sub(r'tools:keep="([^"]*)"', lambda m: 'tools:keep="%s%s"' % (m.group(1), tambahan), teks, count=1)
            keep.write_text(teks, encoding="utf-8")

    dart = akar / "lib" / "suara_tersedia.dart"
    dart.parent.mkdir(parents=True, exist_ok=True)
    dart.write_text(
        "// Dibuat otomatis oleh tools/siapkan_android.py saat build.\n"
        "const bool adzanTersedia = %s;\n"
        "const bool adzanSubuhTersedia = %s;\n"
        % (str(ada["adzan"]).lower(), str(ada["adzan_subuh"]).lower()),
        encoding="utf-8",
    )
    print("Suara adzan tersedia: %s, adzan subuh: %s" % (ada["adzan"], ada["adzan_subuh"]))


def siapkan_font(akar):
    """Mendaftarkan font Amiri di pubspec.yaml bila file fontnya ada di
    assets/fonts/. Tanpa file font, tidak ada yang diubah (aplikasi tetap
    memakai font Arab bawaan HP)."""
    folder = akar / "assets" / "fonts"
    berkas = {}
    if folder.is_dir():
        for f in folder.iterdir():
            n = f.name.lower()
            if n.endswith(".ttf") and n.startswith("amiri") and "quran" not in n:
                berkas[n] = f.name
    biasa = berkas.get("amiri-regular.ttf")
    tebal = berkas.get("amiri-bold.ttf")
    if not biasa:
        print("Font Amiri tidak ditemukan; memakai font bawaan HP.")
        return
    pub = akar / "pubspec.yaml"
    teks = pub.read_text(encoding="utf-8")
    if "family: Amiri" in teks:
        print("Font Amiri sudah terdaftar.")
        return
    baris = ["  fonts:", "    - family: Amiri", "      fonts:",
             "        - asset: assets/fonts/%s" % biasa]
    if tebal:
        baris += ["        - asset: assets/fonts/%s" % tebal,
                  "          weight: 700"]
    blok = "\n".join(baris) + "\n"
    hasil = []
    sisip = False
    for b in teks.splitlines(keepends=True):
        hasil.append(b)
        if not sisip and b.rstrip() == "flutter:":
            hasil.append(blok)
            sisip = True
    if not sisip:
        gagal("pubspec.yaml tidak punya bagian 'flutter:'")
        return
    pub.write_text("".join(hasil), encoding="utf-8")
    print("Font Amiri terdaftar: %s%s" % (biasa, " + tebal" if tebal else ""))


def main():
    akar = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path.cwd()
    app = akar / "android" / "app"
    siapkan_manifest(app / "src" / "main" / "AndroidManifest.xml")
    siapkan_gradle(app)
    siapkan_penandatanganan(app)
    salin_ikon(akar, app / "src" / "main" / "res")
    siapkan_suara(akar, app / "src" / "main" / "res")
    siapkan_font(akar)
    print("Selesai.")


if __name__ == "__main__":
    main()
