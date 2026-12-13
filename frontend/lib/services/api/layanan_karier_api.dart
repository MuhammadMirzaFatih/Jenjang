import '../../models/karier.dart';
import '../contracts/layanan_karier.dart';
import 'klien_api.dart';

/// Implementasi layanan karier dan target aktif pengguna yang memanggil REST API.
class LayananKarierApi implements LayananKarier {
  final KlienApi _klien;

  LayananKarierApi(this._klien);

  @override
  Future<List<Karier>> ambilDaftarKarier() async {
    final data = await _klien.get('/karier');
    final daftar = data['daftar_karier'];
    if (daftar is! List<dynamic>) {
      return const [];
    }
    return daftar
        .map((e) => Karier.dariJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Karier> ambilDetailKarier(int karierId) async {
    final data = await _klien.get('/karier/$karierId');
    return Karier.dariJson(data['karier'] as Map<String, dynamic>);
  }

  @override
  Future<TargetKarierPengguna?> ambilTargetAktif() async {
    final data = await _klien.get('/target-karier');
    final target = data['target'];
    if (target is! Map<String, dynamic>) {
      return null;
    }
    return TargetKarierPengguna.dariJson(target);
  }

  @override
  Future<TargetKarierPengguna> pilihTargetKarier(int karierId) async {
    final data = await _klien.put(
      '/target-karier',
      body: {'karier_id': karierId},
    );
    return TargetKarierPengguna.dariJson(
      data['target'] as Map<String, dynamic>,
    );
  }
}
