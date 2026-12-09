import '../../core/constants/tingkat_kemampuan.dart';
import '../../models/karier.dart';
import '../../models/penilaian.dart';
import '../../models/riwayat_kesiapan.dart';
import '../contracts/layanan_pengecualian.dart';
import '../contracts/layanan_penilaian.dart';
import 'hitung_kesenjangan_tiruan.dart';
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

    // Validasi rentang nilai 0..4 dan kelengkapan seluruh keterampilan karier aktif.
    final keterampilanWajib = _penyimpanan.daftarPemetaan
        .where((p) => p.karierId == target.karierId)
        .map((p) => p.keterampilanId)
        .toSet();
    final petaInput = <int, int>{};
    for (final item in daftarPenilaian) {
      if (item.tingkat < TingkatKemampuan.minimum ||
          item.tingkat > TingkatKemampuan.maksimum) {
        throw const LayananPengecualian(
          'Tingkat kemampuan harus antara 0 sampai 4.',
        );
      }
      petaInput[item.keterampilanId] = item.tingkat;
    }
    if (!petaInput.keys.toSet().containsAll(keterampilanWajib)) {
      throw const LayananPengecualian(
        'Semua keterampilan pada target karier wajib dinilai.',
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

    // Catat riwayat kesiapan setiap kali penilaian disimpan (5.6 PRD).
    final pemetaan = _penyimpanan.daftarPemetaan
        .where((p) => p.karierId == target.karierId)
        .toList();
    final karier = _penyimpanan.daftarKarier.firstWhere(
      (k) => k.id == target.karierId,
    );
    final tingkatAwal = <int, int>{
      for (final entry in peta.entries) entry.key: entry.value.tingkat,
    };
    final analisis = HitungKesenjanganTiruan.hitungAnalisis(
      karierId: karier.id,
      namaKarier: karier.nama,
      pemetaan: pemetaan,
      tingkatAwalPerKeterampilan: tingkatAwal,
    );
    _penyimpanan.riwayatPengguna.putIfAbsent(penggunaId, () => []).add(
          RiwayatKesiapan(
            id: _penyimpanan.buatIdBaru(),
            penggunaId: penggunaId,
            karierId: karier.id,
            namaKarier: karier.nama,
            kesiapanPersen: analisis.kesiapanPersen,
            waktuCatat: DateTime.now(),
          ),
        );
  }
}
