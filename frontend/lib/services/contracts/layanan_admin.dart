import '../../models/karier.dart';
import '../../models/keterampilan.dart';
import '../../models/sumber_belajar.dart';

/// Kontrak layanan pengelolaan data master untuk peran admin.
abstract class LayananAdmin {
  Future<List<Karier>> ambilSemuaKarier();
  Future<Karier> simpanKarier({
    int? id,
    required String nama,
    required String deskripsi,
  });
  Future<void> ubahStatusKarier(int id, bool aktif);

  Future<List<Keterampilan>> ambilSemuaKeterampilan();
  Future<Keterampilan> simpanKeterampilan({
    int? id,
    required String nama,
    required String kategori,
    required int jamPerTingkat,
  });
  Future<void> ubahStatusKeterampilan(int id, bool aktif);

  Future<List<KarierKeterampilan>> ambilPemetaanKarier(int karierId);
  Future<KarierKeterampilan> simpanPemetaan({
    int? id,
    required int karierId,
    required int keterampilanId,
    required int tingkatDibutuhkan,
    required int bobot,
  });
  Future<void> hapusPemetaan(int id);

  Future<List<SumberBelajar>> ambilSemuaSumberBelajar();
  Future<SumberBelajar> simpanSumberBelajar({
    int? id,
    required int keterampilanId,
    required int tingkatTarget,
    required String judul,
    required TipeSumberBelajar tipe,
    required String tautan,
    required bool perluDiverifikasi,
  });
  Future<void> ubahStatusSumberBelajar(int id, bool aktif);
}
