import '../../models/penilaian.dart';

/// Kontrak layanan penilaian keterampilan dan waktu belajar mingguan.
abstract class LayananPenilaian {
  Future<List<PenilaianKeterampilan>> ambilPenilaianAktif();

  Future<int?> ambilWaktuBelajarPerMinggu();

  Future<void> simpanPenilaian({
    required List<PenilaianKeterampilan> daftarPenilaian,
    required int waktuBelajarPerMinggu,
  });
}
