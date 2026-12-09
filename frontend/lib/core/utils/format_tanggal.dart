/// Utilitas pemformatan tanggal ringkas dalam bahasa Indonesia.
class FormatTanggal {
  FormatTanggal._();

  static const List<String> _namaBulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String tanggalPendek(DateTime tanggal) {
    final bulan = _namaBulan[tanggal.month - 1];
    return '${tanggal.day} $bulan ${tanggal.year}';
  }

  /// Menghasilkan rentang tanggal 7 hari untuk minggu ke-[nomorMinggu] (mulai 1).
  static String rentangMinggu(DateTime tanggalMulai, int nomorMinggu) {
    final awal = tanggalMulai.add(Duration(days: (nomorMinggu - 1) * 7));
    final akhir = awal.add(const Duration(days: 6));
    if (awal.year == akhir.year && awal.month == akhir.month) {
      return '${awal.day}–${akhir.day} ${_namaBulan[awal.month - 1]} ${awal.year}';
    }
    return '${tanggalPendek(awal)} – ${tanggalPendek(akhir)}';
  }
}
