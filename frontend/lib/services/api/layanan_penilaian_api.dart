import '../../models/penilaian.dart';
import '../contracts/layanan_penilaian.dart';
import 'klien_api.dart';

/// Implementasi layanan penilaian keterampilan dan waktu belajar via REST API.
class LayananPenilaianApi implements LayananPenilaian {
  final KlienApi _klien;

  LayananPenilaianApi(this._klien);

  @override
  Future<List<PenilaianKeterampilan>> ambilPenilaianAktif() async {
    final data = await _klien.get('/penilaian');
    final daftar = data['daftar_penilaian'] as List<dynamic>? ?? const [];
    return daftar
        .map((e) => PenilaianKeterampilan.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<int?> ambilWaktuBelajarPerMinggu() async {
    final data = await _klien.get('/penilaian');
    return data['waktu_belajar_per_minggu'] as int?;
  }

  @override
  Future<void> simpanPenilaian({
    required List<PenilaianKeterampilan> daftarPenilaian,
    required int waktuBelajarPerMinggu,
  }) async {
    await _klien.put(
      '/penilaian',
      body: {
        'daftar_penilaian': daftarPenilaian
            .map(
              (item) => {
                'keterampilan_id': item.keterampilanId,
                'tingkat': item.tingkat,
              },
            )
            .toList(),
        'waktu_belajar_per_minggu': waktuBelajarPerMinggu,
      },
    );
  }
}
