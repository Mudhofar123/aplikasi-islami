/// Nama hari dan bulan dalam bahasa Indonesia, serta pemformat tanggal sederhana.

const List<String> namaHariId = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const List<String> namaBulanMasehi = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Nama hari untuk tanggal tertentu (1 = Senin ... 7 = Minggu).
String namaHariDari(int tahun, int bulan, int hari) {
  final w = DateTime(tahun, bulan, hari).weekday;
  return namaHariId[w - 1];
}

/// Contoh: "Kamis, 17 Desember 2026".
String tanggalPanjang(int tahun, int bulan, int hari) {
  return '${namaHariDari(tahun, bulan, hari)}, $hari ${namaBulanMasehi[bulan - 1]} $tahun';
}

/// Mengubah angka menjadi dua digit, misalnya 5 menjadi "05".
String dua(int n) => n.toString().padLeft(2, '0');
