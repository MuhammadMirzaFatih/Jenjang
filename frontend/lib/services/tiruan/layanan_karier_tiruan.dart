import '../../models/karier.dart';
import '../../models/roadmap.dart';
import '../contracts/layanan_karier.dart';
import '../contracts/layanan_pengecualian.dart';
import 'penyimpanan_tiruan.dart';

/// Implementasi tiruan untuk daftar karier dan pemilihan target karier pengguna.
class LayananKarierTiruan implements LayananKarier {
  final PenyimpananTiruan _penyimpanan;

  LayananKarierTiruan(this._penyimpanan);

  @override
  Future<List<Karier>> ambilDaftarKarier() async {
    return _penyimpanan.daftarKarier.where((k) => k.aktif).map((karier) {
      final pemetaan = _penyimpanan.daftarPemetaan
          .where((p) => p.karierId == karier.id && (p.keterampilan?.aktif ?? true))
          .toList();
      return karier.salinDengan(
        jumlahKeterampilan: pemetaan.length,
        daftarKeterampilan: pemetaan,
      );
    }).toList();
  }

  @override
  Future<Karier> ambilDetailKarier(int karierId) async {
    final karier = _penyimpanan.daftarKarier.firstWhere(
      (k) => k.id == karierId,
      orElse: () => throw const LayananPengecualian('Karier tidak ditemukan.'),
    );
    final pemetaan = _penyimpanan.daftarPemetaan
        .where((p) => p.karierId == karier.id && (p.keterampilan?.aktif ?? true))
        .toList();
    return karier.salinDengan(
      jumlahKeterampilan: pemetaan.length,
      daftarKeterampilan: pemetaan,
    );
  }

  @override
  Future<TargetKarierPengguna?> ambilTargetAktif() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return null;
    final target = _penyimpanan.targetKarierPengguna[penggunaId];
    if (target == null) return null;
    final detail = await ambilDetailKarier(target.karierId);
    return TargetKarierPengguna(
      penggunaId: penggunaId,
      karierId: target.karierId,
      karier: detail,
      waktuBelajarPerMinggu: target.waktuBelajarPerMinggu,
    );
  }

  @override
  Future<TargetKarierPengguna> pilihTargetKarier(int karierId) async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) {
      throw const LayananPengecualian('Silakan masuk terlebih dahulu.');
    }

    final detail = await ambilDetailKarier(karierId);
    final targetLama = _penyimpanan.targetKarierPengguna[penggunaId];

    // Mengganti target karier mengarsipkan roadmap aktif yang sebelumnya ada.
    if (targetLama != null && targetLama.karierId != karierId) {
      final daftarRoadmap = _penyimpanan.roadmapPengguna[penggunaId];
      if (daftarRoadmap != null) {
        for (var i = 0; i < daftarRoadmap.length; i++) {
          if (daftarRoadmap[i].status == StatusRoadmap.aktif) {
            daftarRoadmap[i] = daftarRoadmap[i].salinDengan(
              status: StatusRoadmap.arsip,
            );
          }
        }
      }
    }

    final targetBaru = TargetKarierPengguna(
      penggunaId: penggunaId,
      karierId: karierId,
      karier: detail,
      waktuBelajarPerMinggu: targetLama?.waktuBelajarPerMinggu,
    );
    _penyimpanan.targetKarierPengguna[penggunaId] = targetBaru;
    return targetBaru;
  }
}
