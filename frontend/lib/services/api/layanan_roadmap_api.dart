import '../../models/analisis.dart';
import '../../models/riwayat_kesiapan.dart';
import '../../models/roadmap.dart';
import '../contracts/layanan_roadmap.dart';
import 'klien_api.dart';

/// Implementasi layanan analisis kesenjangan, roadmap mingguan, dan riwayat via REST API.
class LayananRoadmapApi implements LayananRoadmap {
  final KlienApi _klien;

  LayananRoadmapApi(this._klien);

  @override
  Future<HasilAnalisisKesenjangan> ambilAnalisisKesenjangan() async {
    final data = await _klien.get('/analisis');
    return HasilAnalisisKesenjangan.dariJson(
      data['analisis'] as Map<String, dynamic>,
    );
  }

  @override
  Future<Roadmap?> ambilRoadmapAktif() async {
    final data = await _klien.get('/roadmap/aktif');
    final roadmap = data['roadmap'];
    if (roadmap is! Map<String, dynamic>) {
      return null;
    }
    return Roadmap.dariJson(roadmap);
  }

  @override
  Future<List<Roadmap>> ambilArsipRoadmap() async {
    final data = await _klien.get('/roadmap/arsip');
    final arsip = data['arsip'] as List<dynamic>? ?? const [];
    return arsip
        .map((e) => Roadmap.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Roadmap> buatRoadmap() async {
    final data = await _klien.post('/roadmap');
    return Roadmap.dariJson(data['roadmap'] as Map<String, dynamic>);
  }

  @override
  Future<Roadmap> buatUlangRoadmap() async {
    final data = await _klien.post('/roadmap/buat-ulang');
    return Roadmap.dariJson(data['roadmap'] as Map<String, dynamic>);
  }

  @override
  Future<Roadmap> tandaiTugasSelesai(int tugasId, bool selesai) async {
    final data = await _klien.patch(
      '/tugas/$tugasId/selesai',
      body: {'selesai': selesai},
    );
    return Roadmap.dariJson(data['roadmap'] as Map<String, dynamic>);
  }

  @override
  Future<List<RiwayatKesiapan>> ambilRiwayatKesiapan() async {
    final data = await _klien.get('/riwayat-kesiapan');
    final riwayat = data['riwayat'] as List<dynamic>? ?? const [];
    return riwayat
        .map((e) => RiwayatKesiapan.dariJson(e as Map<String, dynamic>))
        .toList();
  }
}
