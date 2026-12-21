import 'dart:math' as math;

/// Perhitungan arah kiblat dan arah hadap HP. Semuanya dihitung di HP
/// (tanpa internet).
class Kiblat {
  /// Letak Ka'bah (derajat).
  static const double _lintangKabah = 21.4225;
  static const double _bujurKabah = 39.8262;

  static double _rad(double derajat) => derajat * math.pi / 180;

  /// Arah kiblat dari titik (lat, lon): derajat searah jarum jam dari utara
  /// sebenarnya (0 = utara, 90 = timur, 180 = selatan, 270 = barat).
  static double arah(double lat, double lon) {
    final p1 = _rad(lat);
    final p2 = _rad(_lintangKabah);
    final selisihBujur = _rad(_bujurKabah - lon);
    final y = math.sin(selisihBujur);
    final x = math.cos(p1) * math.tan(p2) -
        math.sin(p1) * math.cos(selisihBujur);
    final derajat = math.atan2(y, x) * 180 / math.pi;
    return (derajat + 360) % 360;
  }

  /// Jarak lurus (kilometer) dari titik (lat, lon) ke Ka'bah.
  static double jarakKm(double lat, double lon) {
    final p1 = _rad(lat);
    final p2 = _rad(_lintangKabah);
    final dLat = p2 - p1;
    final dLon = _rad(_bujurKabah - lon);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(p1) * math.cos(p2) * math.pow(math.sin(dLon / 2), 2);
    return 6371.0 * 2 * math.asin(math.sqrt(a.toDouble()));
  }

  /// Arah hadap bagian atas HP terhadap utara magnet (derajat), dari sensor
  /// percepatan (a) dan sensor medan magnet (m). Null jika data belum layak.
  static double? arahPerangkat(
    double ax,
    double ay,
    double az,
    double mx,
    double my,
    double mz,
  ) {
    var hx = my * az - mz * ay;
    var hy = mz * ax - mx * az;
    var hz = mx * ay - my * ax;
    final normH = math.sqrt(hx * hx + hy * hy + hz * hz);
    if (normH < 0.1) {
      return null;
    }
    hx /= normH;
    hy /= normH;
    hz /= normH;
    final normA = math.sqrt(ax * ax + ay * ay + az * az);
    if (normA < 0.1) {
      return null;
    }
    final gx = ax / normA;
    final gz = az / normA;
    final my2 = gz * hx - gx * hz;
    final derajat = math.atan2(hy, my2) * 180 / math.pi;
    return (derajat + 360) % 360;
  }

  /// Selisih sudut a - b, hasilnya antara -180 dan 180.
  static double selisih(double a, double b) {
    var d = (a - b) % 360;
    if (d > 180) {
      d -= 360;
    }
    return d;
  }

  /// Nama arah mata angin dalam bahasa Indonesia.
  static String namaArah(double derajat) {
    const nama = [
      'utara',
      'timur laut',
      'timur',
      'tenggara',
      'selatan',
      'barat daya',
      'barat',
      'barat laut',
    ];
    final i = (((derajat % 360) + 22.5) ~/ 45) % 8;
    return nama[i];
  }
}
