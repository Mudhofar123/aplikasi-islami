#!/usr/bin/env python3
"""Menyesuaikan folder android/ yang dibuat otomatis oleh `flutter create`.

Dijalankan oleh GitHub Actions setelah `flutter create`, sebelum build:
  python3 tools/siapkan_android.py [folder_proyek]

Yang dilakukan (aman dijalankan berulang kali):
  1. Nama aplikasi menjadi SORBANKU.
  2. Menambah izin (internet, notifikasi, alarm tepat waktu, lokasi, dsb.).
  3. Mendaftarkan penerima notifikasi terjadwal.
  4. Mengaktifkan "core library desugaring" yang dibutuhkan paket notifikasi.
  5. Menyalin ikon notifikasi dan keep.xml ke android/app/src/main/res.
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


def salin_ikon(akar, folder_res):
    sumber = akar / "ikon" / "notif"
    if not sumber.is_dir():
        gagal("folder ikon/notif tidak ditemukan")
    shutil.copytree(str(sumber), str(folder_res), dirs_exist_ok=True)
    print("Ikon notifikasi disalin ke %s" % folder_res)


def main():
    akar = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path.cwd()
    app = akar / "android" / "app"
    siapkan_manifest(app / "src" / "main" / "AndroidManifest.xml")
    siapkan_gradle(app)
    salin_ikon(akar, app / "src" / "main" / "res")
    print("Selesai.")


if __name__ == "__main__":
    main()
