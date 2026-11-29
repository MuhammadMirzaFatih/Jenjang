import '../../models/analisis.dart';
import '../../models/riwayat_kesiapan.dart';
import '../../models/roadmap.dart';
import '../contracts/layanan_pengecualian.dart';
import '../contracts/layanan_roadmap.dart';
import 'penyimpanan_tiruan.dart';

/// Kerangka layanan tiruan untuk analisis kesenjangan dan roadmap mingguan.
/// Logika perhitungan lengkap bagian 5 PRD dan uji unitnya akan dilengkapi di Tahap F2.
class LayananRoadmapTiruan implements LayananRoadmap {
  final PenyimpananTiruan _penyimpanan;

  LayananRoadmapTiruan(this._penyimpanan);

  @override
  Future<HasilAnalisisKesenjangan> ambilAnalisisKesenjangan() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) {
      throw const LayananPengecualian('Silakan masuk terlebih dahulu.');
    }
    final target = _penyimpanan.targetKarierPengguna[penggunaId];
    if (target == null) {
      throw const LayananPengecualian('Pilih target karier terlebih dahulu.');
    }
    final karier = _penyimpanan.daftarKarier.firstWhere(
      (k) => k.id == target.karierId,
    );
    return HasilAnalisisKesenjangan(
      karierId: karier.id,
      namaKarier: karier.nama,
      kesiapanPersen: 0,
      totalKesenjangan: 0,
      totalMaksimum: 0,
      prioritasBelajar: const [],
      sudahTerpenuhi: const [],
    );
  }

  @override
  Future<Roadmap?> ambilRoadmapAktif() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return null;
    final daftar = _penyimpanan.roadmapPengguna[penggunaId] ?? [];
    for (final roadmap in daftar) {
      if (roadmap.status == StatusRoadmap.aktif) return roadmap;
    }
    return null;
  }

  @override
  Future<List<Roadmap>> ambilArsipRoadmap() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return [];
    final daftar = _penyimpanan.roadmapPengguna[penggunaId] ?? [];
    return daftar.where((r) => r.status == StatusRoadmap.arsip).toList();
  }

  @override
  Future<Roadmap> buatRoadmap() async {
    throw const LayananPengecualian(
      'Pembuatan roadmap mingguan akan tersedia pada tahap F2.',
    );
  }

  @override
  Future<Roadmap> buatUlangRoadmap() async {
    return buatRoadmap();
  }

  @override
  Future<Roadmap> tandaiTugasSelesai(int tugasId, bool selesai) async {
    throw const LayananPengecualian(
      'Pelacakan penyelesaian tugas akan tersedia pada tahap F3.',
    );
  }

  @override
  Future<List<RiwayatKesiapan>> ambilRiwayatKesiapan() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return [];
    return List<RiwayatKesiapan>.from(
      _penyimpanan.riwayatPengguna[penggunaId] ?? [],
    );
  }
}
