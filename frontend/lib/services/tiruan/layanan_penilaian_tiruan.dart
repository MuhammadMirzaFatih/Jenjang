import '../../core/constants/tingkat_kemampuan.dart';
import '../../models/karier.dart';
import '../../models/penilaian.dart';
import '../contracts/layanan_pengecualian.dart';
import '../contracts/layanan_penilaian.dart';
import 'penyimpanan_tiruan.dart';

/// Implementasi tiruan untuk penilaian keterampilan dan waktu belajar mingguan.
class LayananPenilaianTiruan implements LayananPenilaian {
  final PenyimpananTiruan _penyimpanan;

  LayananPenilaianTiruan(this._penyimpanan);

  @override
  Future<List<PenilaianKeterampilan>> ambilPenilaianAktif() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return [];
    final peta = _penyimpanan.penilaianPengguna[penggunaId];
    if (peta == null) return [];
    return peta.values.toList();
  }

  @override
  Future<int?> ambilWaktuBelajarPerMinggu() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return null;
    return _penyimpanan.targetKarierPengguna[penggunaId]?.waktuBelajarPerMinggu;
  }

  @override
  Future<void> simpanPenilaian({
    required List<PenilaianKeterampilan> daftarPenilaian,
    required int waktuBelajarPerMinggu,
  }) async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) {
      throw const LayananPengecualian('Silakan masuk terlebih dahulu.');
    }
    if (waktuBelajarPerMinggu < BatasWaktuBelajar.minimumJam ||
        waktuBelajarPerMinggu > BatasWaktuBelajar.maksimumJam) {
      throw const LayananPengecualian(
        'Waktu belajar per minggu harus antara 5 sampai 40 jam.',
      );
    }

    final target = _penyimpanan.targetKarierPengguna[penggunaId];
    if (target == null) {
      throw const LayananPengecualian(
        'Pilih target karier sebelum menyimpan penilaian.',
      );
    }

    final peta = _penyimpanan.penilaianPengguna.putIfAbsent(
      penggunaId,
      () => {},
    );
    for (final item in daftarPenilaian) {
      peta[item.keterampilanId] = item;
    }

    _penyimpanan.targetKarierPengguna[penggunaId] = TargetKarierPengguna(
      penggunaId: penggunaId,
      karierId: target.karierId,
      karier: target.karier,
      waktuBelajarPerMinggu: waktuBelajarPerMinggu,
    );
  }
}
