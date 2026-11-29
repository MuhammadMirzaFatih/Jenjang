/// Konstanta skala tingkat kemampuan (0 sampai 4) sesuai bagian 5.1 PRD.
class TingkatKemampuan {
  TingkatKemampuan._();

  static const int minimum = 0;
  static const int maksimum = 4;

  static const Map<int, String> namaTingkat = {
    0: 'Belum tahu',
    1: 'Pemula',
    2: 'Dasar',
    3: 'Menengah',
    4: 'Mahir',
  };

  /// Mengembalikan nama tingkat kemampuan dalam bahasa Indonesia.
  static String label(int tingkat) {
    return namaTingkat[tingkat] ?? 'Tidak diketahui';
  }
}

/// Konstanta validasi waktu belajar per minggu (bagian 5.4 angka 8 PRD).
class BatasWaktuBelajar {
  BatasWaktuBelajar._();

  static const int minimumJam = 5;
  static const int maksimumJam = 40;
}
