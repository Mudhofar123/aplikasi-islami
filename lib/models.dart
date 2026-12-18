/// Satu bacaan ibadah (surat, doa, dzikir, dll).
class Bacaan {
  final String id;
  final String judul;
  final String kategori;
  final String arab;
  final String latin;
  final String terjemah;
  final String catatan;

  const Bacaan({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.arab,
    required this.latin,
    required this.terjemah,
    this.catatan = '',
  });

  factory Bacaan.fromJson(Map<String, dynamic> json) {
    return Bacaan(
      id: json['id'] as String,
      judul: json['judul'] as String,
      kategori: json['kategori'] as String,
      arab: json['arab'] as String,
      latin: json['latin'] as String,
      terjemah: json['terjemah'] as String,
      catatan: (json['catatan'] as String?) ?? '',
    );
  }
}

/// Satu artikel keislaman.
class Artikel {
  final String id;
  final String judul;
  final String penulis;
  final String tanggal;
  final String ringkasan;
  final String isi;

  /// Nama file gambar (opsional), misalnya "kegiatan1.jpg".
  final String gambar;

  const Artikel({
    required this.id,
    required this.judul,
    required this.penulis,
    required this.tanggal,
    required this.ringkasan,
    required this.isi,
    this.gambar = '',
  });

  factory Artikel.fromJson(Map<String, dynamic> json) {
    return Artikel(
      id: json['id'] as String,
      judul: json['judul'] as String,
      penulis: json['penulis'] as String,
      tanggal: json['tanggal'] as String,
      ringkasan: json['ringkasan'] as String,
      isi: json['isi'] as String,
      gambar: ((json['gambar'] as String?) ?? '').trim(),
    );
  }
}
