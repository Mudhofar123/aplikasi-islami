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

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'kategori': kategori,
        'arab': arab,
        'latin': latin,
        'terjemah': terjemah,
        'catatan': catatan,
      };

  factory Bacaan.fromJson(Map<String, dynamic> json) {
    return Bacaan(
      id: (json['id'] ?? json['judul'] ?? '').toString(),
      judul: (json['judul'] ?? '').toString(),
      kategori: (json['kategori'] ?? 'Lainnya').toString(),
      arab: (json['arab'] ?? '').toString(),
      latin: (json['latin'] ?? '').toString(),
      terjemah: (json['terjemah'] ?? '').toString(),
      catatan: (json['catatan'] ?? '').toString(),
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'penulis': penulis,
        'tanggal': tanggal,
        'ringkasan': ringkasan,
        'isi': isi,
        'gambar': gambar,
      };

  factory Artikel.fromJson(Map<String, dynamic> json) {
    return Artikel(
      id: (json['id'] ?? json['judul'] ?? '').toString(),
      judul: (json['judul'] ?? '').toString(),
      penulis: (json['penulis'] ?? '').toString(),
      tanggal: (json['tanggal'] ?? '').toString(),
      ringkasan: (json['ringkasan'] ?? '').toString(),
      isi: (json['isi'] ?? '').toString(),
      gambar: (json['gambar'] ?? '').toString().trim(),
    );
  }
}

/// Mengubah teks tanggal "2026-12-25" menjadi tanggal; null jika tidak valid.
DateTime? bacaTanggal(String teks) {
  final t = DateTime.tryParse(teks.trim());
  if (t == null) {
    return null;
  }
  return DateTime(t.year, t.month, t.day);
}

/// Satu agenda kegiatan ranting.
class Agenda {
  final String id;
  final String judul;

  /// Tanggal dalam format tahun-bulan-hari, contoh "2026-12-25".
  final String tanggal;
  final String waktu;
  final String tempat;
  final String deskripsi;

  /// Nama file gambar (opsional), disimpan di assets/images/artikel/.
  final String gambar;

  const Agenda({
    required this.id,
    required this.judul,
    required this.tanggal,
    this.waktu = '',
    this.tempat = '',
    this.deskripsi = '',
    this.gambar = '',
  });

  DateTime? get tanggalDate => bacaTanggal(tanggal);

  factory Agenda.fromJson(Map<String, dynamic> json) {
    return Agenda(
      id: json['id'].toString(),
      judul: json['judul'].toString(),
      tanggal: json['tanggal'].toString(),
      waktu: (json['waktu'] ?? '').toString(),
      tempat: (json['tempat'] ?? '').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      gambar: (json['gambar'] ?? '').toString().trim(),
    );
  }
}

/// Satu pengumuman atau berita ranting.
class Pengumuman {
  final String id;
  final String judul;

  /// "Pengumuman" atau "Berita".
  final String kategori;

  /// Tanggal dalam format tahun-bulan-hari, contoh "2026-12-25".
  final String tanggal;
  final String isi;
  final String gambar;

  /// Pengumuman penting selalu tampil paling atas.
  final bool penting;

  const Pengumuman({
    required this.id,
    required this.judul,
    required this.tanggal,
    this.kategori = 'Pengumuman',
    this.isi = '',
    this.gambar = '',
    this.penting = false,
  });

  DateTime? get tanggalDate => bacaTanggal(tanggal);

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'kategori': kategori,
        'tanggal': tanggal,
        'isi': isi,
        'gambar': gambar,
        'penting': penting,
      };

  factory Pengumuman.fromJson(Map<String, dynamic> json) {
    return Pengumuman(
      id: json['id'].toString(),
      judul: json['judul'].toString(),
      tanggal: json['tanggal'].toString(),
      kategori: (json['kategori'] ?? 'Pengumuman').toString(),
      isi: (json['isi'] ?? '').toString(),
      gambar: (json['gambar'] ?? '').toString().trim(),
      penting: json['penting'] == true,
    );
  }
}

/// Urutan: yang penting dulu, lalu yang terbaru.
List<Pengumuman> urutkanPengumuman(List<Pengumuman> daftar) {
  final hasil = List<Pengumuman>.from(daftar);
  hasil.sort((a, b) {
    if (a.penting != b.penting) {
      return a.penting ? -1 : 1;
    }
    final ta = a.tanggalDate;
    final tb = b.tanggalDate;
    if (ta == null && tb == null) {
      return 0;
    }
    if (ta == null) {
      return 1;
    }
    if (tb == null) {
      return -1;
    }
    return tb.compareTo(ta);
  });
  return hasil;
}

/// Agenda yang belum lewat, paling dekat dulu.
List<Agenda> agendaMendatang(List<Agenda> daftar) {
  final n = DateTime.now();
  final hariIni = DateTime(n.year, n.month, n.day);
  final hasil = daftar.where((a) {
    final t = a.tanggalDate;
    return t != null && !t.isBefore(hariIni);
  }).toList();
  hasil.sort((a, b) => a.tanggalDate!.compareTo(b.tanggalDate!));
  return hasil;
}

/// Agenda yang sudah lewat, paling baru dulu.
List<Agenda> agendaLewat(List<Agenda> daftar) {
  final n = DateTime.now();
  final hariIni = DateTime(n.year, n.month, n.day);
  final hasil = daftar.where((a) {
    final t = a.tanggalDate;
    return t != null && t.isBefore(hariIni);
  }).toList();
  hasil.sort((a, b) => b.tanggalDate!.compareTo(a.tanggalDate!));
  return hasil;
}
