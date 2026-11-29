import '../../models/analisis.dart';
import '../../models/riwayat_kesiapan.dart';
import '../../models/roadmap.dart';

/// Kontrak layanan analisis kesenjangan, roadmap mingguan, dan riwayat kesiapan.
abstract class LayananRoadmap {
  Future<HasilAnalisisKesenjangan> ambilAnalisisKesenjangan();

  Future<Roadmap?> ambilRoadmapAktif();

  Future<List<Roadmap>> ambilArsipRoadmap();

  Future<Roadmap> buatRoadmap();

  Future<Roadmap> buatUlangRoadmap();

  Future<Roadmap> tandaiTugasSelesai(int tugasId, bool selesai);

  Future<List<RiwayatKesiapan>> ambilRiwayatKesiapan();
}
