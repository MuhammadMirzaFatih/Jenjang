import '../../models/bukti_kompetensi.dart';
import '../contracts/layanan_bukti.dart';
import 'klien_api.dart';

/// Implementasi layanan pengelolaan bukti kompetensi yang memanggil REST API.
class LayananBuktiApi implements LayananBukti {
  final KlienApi _klien;

  LayananBuktiApi(this._klien);

  @override
  Future<List<BuktiKompetensi>> ambilSemuaBukti() async {
    final data = await _klien.get('/bukti');
    final daftar = data['daftar_bukti'] as List<dynamic>? ?? const [];
    return daftar
        .map((e) => BuktiKompetensi.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<BuktiKompetensi>> ambilBuktiPerTugas(int tugasRoadmapId) async {
    final data = await _klien.get('/bukti/tugas/$tugasRoadmapId');
    final daftar = data['daftar_bukti'] as List<dynamic>? ?? const [];
    return daftar
        .map((e) => BuktiKompetensi.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<BuktiKompetensi> tambahBukti({
    required int tugasRoadmapId,
    required JenisBukti jenis,
    required String judul,
    required String tautan,
    required String catatan,
  }) async {
    final data = await _klien.post(
      '/bukti',
      body: {
        'tugas_roadmap_id': tugasRoadmapId,
        'jenis': jenis.name,
        'judul': judul.trim(),
        'tautan': tautan.trim(),
        'catatan': catatan.trim(),
      },
    );
    return BuktiKompetensi.dariJson(data['bukti'] as Map<String, dynamic>);
  }

  @override
  Future<BuktiKompetensi> ubahBukti({
    required int id,
    required JenisBukti jenis,
    required String judul,
    required String tautan,
    required String catatan,
  }) async {
    final data = await _klien.put(
      '/bukti/$id',
      body: {
        'jenis': jenis.name,
        'judul': judul.trim(),
        'tautan': tautan.trim(),
        'catatan': catatan.trim(),
      },
    );
    return BuktiKompetensi.dariJson(data['bukti'] as Map<String, dynamic>);
  }

  @override
  Future<void> hapusBukti(int id) async {
    await _klien.delete('/bukti/$id');
  }
}
