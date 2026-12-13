import '../../models/karier.dart';
import '../../models/keterampilan.dart';
import '../../models/sumber_belajar.dart';
import '../contracts/layanan_admin.dart';
import 'klien_api.dart';

/// Implementasi layanan panel admin pengelolaan data master melalui REST API.
class LayananAdminApi implements LayananAdmin {
  final KlienApi _klien;

  LayananAdminApi(this._klien);

  @override
  Future<List<Karier>> ambilSemuaKarier() async {
    final data = await _klien.get('/admin/karier');
    final daftar = data['daftar_karier'] as List<dynamic>? ?? const [];
    return daftar
        .map((e) => Karier.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Karier> simpanKarier({
    int? id,
    required String nama,
    required String deskripsi,
  }) async {
    final payload = {
      'nama': nama.trim(),
      'deskripsi': deskripsi.trim(),
    };
    final data = id == null
        ? await _klien.post('/admin/karier', body: payload)
        : await _klien.put('/admin/karier/$id', body: payload);
    return Karier.dariJson(data['karier'] as Map<String, dynamic>);
  }

  @override
  Future<void> ubahStatusKarier(int id, bool aktif) async {
    await _klien.patch(
      '/admin/karier/$id/status',
      body: {'aktif': aktif},
    );
  }

  @override
  Future<List<Keterampilan>> ambilSemuaKeterampilan() async {
    final data = await _klien.get('/admin/keterampilan');
    final daftar = data['daftar_keterampilan'] as List<dynamic>? ?? const [];
    return daftar
        .map((e) => Keterampilan.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Keterampilan> simpanKeterampilan({
    int? id,
    required String nama,
    required String kategori,
    required int jamPerTingkat,
  }) async {
    final payload = {
      'nama': nama.trim(),
      'kategori': kategori.trim(),
      'jam_per_tingkat': jamPerTingkat,
    };
    final data = id == null
        ? await _klien.post('/admin/keterampilan', body: payload)
        : await _klien.put('/admin/keterampilan/$id', body: payload);
    return Keterampilan.dariJson(
      data['keterampilan'] as Map<String, dynamic>,
    );
  }

  @override
  Future<void> ubahStatusKeterampilan(int id, bool aktif) async {
    await _klien.patch(
      '/admin/keterampilan/$id/status',
      body: {'aktif': aktif},
    );
  }

  @override
  Future<List<KarierKeterampilan>> ambilPemetaanKarier(int karierId) async {
    final data = await _klien.get('/admin/karier/$karierId/pemetaan');
    final daftar = data['daftar_pemetaan'] as List<dynamic>? ?? const [];
    return daftar
        .map((e) => KarierKeterampilan.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<KarierKeterampilan> simpanPemetaan({
    int? id,
    required int karierId,
    required int keterampilanId,
    required int tingkatDibutuhkan,
    required int bobot,
  }) async {
    final data = id == null
        ? await _klien.post(
            '/admin/pemetaan',
            body: {
              'karier_id': karierId,
              'keterampilan_id': keterampilanId,
              'tingkat_dibutuhkan': tingkatDibutuhkan,
              'bobot': bobot,
            },
          )
        : await _klien.put(
            '/admin/pemetaan/$id',
            body: {
              'tingkat_dibutuhkan': tingkatDibutuhkan,
              'bobot': bobot,
            },
          );
    return KarierKeterampilan.dariJson(
      data['pemetaan'] as Map<String, dynamic>,
    );
  }

  @override
  Future<void> hapusPemetaan(int id) async {
    await _klien.delete('/admin/pemetaan/$id');
  }

  @override
  Future<List<SumberBelajar>> ambilSemuaSumberBelajar() async {
    final data = await _klien.get('/admin/sumber-belajar');
    final daftar = data['daftar_sumber_belajar'] as List<dynamic>? ?? const [];
    return daftar
        .map((e) => SumberBelajar.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<SumberBelajar> simpanSumberBelajar({
    int? id,
    required int keterampilanId,
    required int tingkatTarget,
    required String judul,
    required TipeSumberBelajar tipe,
    required String tautan,
    required bool perluDiverifikasi,
  }) async {
    final payload = {
      'keterampilan_id': keterampilanId,
      'tingkat_target': tingkatTarget,
      'judul': judul.trim(),
      'tipe': tipe.name,
      'tautan': tautan.trim(),
      'perlu_diverifikasi': perluDiverifikasi,
    };
    final data = id == null
        ? await _klien.post('/admin/sumber-belajar', body: payload)
        : await _klien.put('/admin/sumber-belajar/$id', body: payload);
    return SumberBelajar.dariJson(
      data['sumber_belajar'] as Map<String, dynamic>,
    );
  }

  @override
  Future<void> ubahStatusSumberBelajar(int id, bool aktif) async {
    await _klien.patch(
      '/admin/sumber-belajar/$id/status',
      body: {'aktif': aktif},
    );
  }
}
