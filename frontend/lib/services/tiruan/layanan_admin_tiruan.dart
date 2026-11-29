import '../../models/karier.dart';
import '../../models/keterampilan.dart';
import '../../models/sumber_belajar.dart';
import '../contracts/layanan_admin.dart';
import '../contracts/layanan_pengecualian.dart';
import 'penyimpanan_tiruan.dart';

/// Implementasi tiruan untuk panel admin pengelolaan data master.
class LayananAdminTiruan implements LayananAdmin {
  final PenyimpananTiruan _penyimpanan;

  LayananAdminTiruan(this._penyimpanan);

  @override
  Future<List<Karier>> ambilSemuaKarier() async {
    return _penyimpanan.daftarKarier.map((karier) {
      final pemetaan = _penyimpanan.daftarPemetaan
          .where((p) => p.karierId == karier.id)
          .toList();
      return karier.salinDengan(
        jumlahKeterampilan: pemetaan.length,
        daftarKeterampilan: pemetaan,
      );
    }).toList();
  }

  @override
  Future<Karier> simpanKarier({
    int? id,
    required String nama,
    required String deskripsi,
  }) async {
    if (nama.trim().isEmpty || deskripsi.trim().isEmpty) {
      throw const LayananPengecualian('Nama dan deskripsi karier wajib diisi.');
    }
    if (id == null) {
      final baru = Karier(
        id: _penyimpanan.buatIdBaru(),
        nama: nama.trim(),
        deskripsi: deskripsi.trim(),
      );
      _penyimpanan.daftarKarier.add(baru);
      return baru;
    }
    final idx = _penyimpanan.daftarKarier.indexWhere((k) => k.id == id);
    if (idx == -1) {
      throw const LayananPengecualian('Karier tidak ditemukan.');
    }
    final diperbarui = _penyimpanan.daftarKarier[idx].salinDengan(
      nama: nama.trim(),
      deskripsi: deskripsi.trim(),
    );
    _penyimpanan.daftarKarier[idx] = diperbarui;
    return diperbarui;
  }

  @override
  Future<void> ubahStatusKarier(int id, bool aktif) async {
    final idx = _penyimpanan.daftarKarier.indexWhere((k) => k.id == id);
    if (idx != -1) {
      _penyimpanan.daftarKarier[idx] =
          _penyimpanan.daftarKarier[idx].salinDengan(aktif: aktif);
    }
  }

  @override
  Future<List<Keterampilan>> ambilSemuaKeterampilan() async {
    return List<Keterampilan>.from(_penyimpanan.daftarKeterampilan);
  }

  @override
  Future<Keterampilan> simpanKeterampilan({
    int? id,
    required String nama,
    required String kategori,
    required int jamPerTingkat,
  }) async {
    if (nama.trim().isEmpty || kategori.trim().isEmpty) {
      throw const LayananPengecualian(
        'Nama dan kategori keterampilan wajib diisi.',
      );
    }
    if (jamPerTingkat < 1 || jamPerTingkat > 5) {
      throw const LayananPengecualian(
        'Jam per tingkat harus antara 1 sampai 5 jam.',
      );
    }
    if (id == null) {
      final baru = Keterampilan(
        id: _penyimpanan.buatIdBaru(),
        nama: nama.trim(),
        kategori: kategori.trim(),
        jamPerTingkat: jamPerTingkat,
      );
      _penyimpanan.daftarKeterampilan.add(baru);
      return baru;
    }
    final idx = _penyimpanan.daftarKeterampilan.indexWhere((k) => k.id == id);
    if (idx == -1) {
      throw const LayananPengecualian('Keterampilan tidak ditemukan.');
    }
    final diperbarui = _penyimpanan.daftarKeterampilan[idx].salinDengan(
      nama: nama.trim(),
      kategori: kategori.trim(),
      jamPerTingkat: jamPerTingkat,
    );
    _penyimpanan.daftarKeterampilan[idx] = diperbarui;
    return diperbarui;
  }

  @override
  Future<void> ubahStatusKeterampilan(int id, bool aktif) async {
    final idx = _penyimpanan.daftarKeterampilan.indexWhere((k) => k.id == id);
    if (idx != -1) {
      _penyimpanan.daftarKeterampilan[idx] =
          _penyimpanan.daftarKeterampilan[idx].salinDengan(aktif: aktif);
    }
  }

  @override
  Future<List<KarierKeterampilan>> ambilPemetaanKarier(int karierId) async {
    return _penyimpanan.daftarPemetaan
        .where((p) => p.karierId == karierId)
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
    final keterampilan = _penyimpanan.daftarKeterampilan.firstWhere(
      (k) => k.id == keterampilanId,
      orElse: () =>
          throw const LayananPengecualian('Keterampilan tidak ditemukan.'),
    );
    final item = KarierKeterampilan(
      id: id ?? _penyimpanan.buatIdBaru(),
      karierId: karierId,
      keterampilanId: keterampilanId,
      tingkatDibutuhkan: tingkatDibutuhkan,
      bobot: bobot,
      keterampilan: keterampilan,
    );
    if (id == null) {
      _penyimpanan.daftarPemetaan.add(item);
    } else {
      final idx = _penyimpanan.daftarPemetaan.indexWhere((p) => p.id == id);
      if (idx != -1) {
        _penyimpanan.daftarPemetaan[idx] = item;
      }
    }
    return item;
  }

  @override
  Future<void> hapusPemetaan(int id) async {
    _penyimpanan.daftarPemetaan.removeWhere((p) => p.id == id);
  }

  @override
  Future<List<SumberBelajar>> ambilSemuaSumberBelajar() async {
    return List<SumberBelajar>.from(_penyimpanan.daftarSumberBelajar);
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
    if (judul.trim().isEmpty || tautan.trim().isEmpty) {
      throw const LayananPengecualian(
        'Judul dan tautan sumber belajar wajib diisi.',
      );
    }
    if (id == null) {
      final baru = SumberBelajar(
        id: _penyimpanan.buatIdBaru(),
        keterampilanId: keterampilanId,
        tingkatTarget: tingkatTarget,
        judul: judul.trim(),
        tipe: tipe,
        tautan: tautan.trim(),
        perluDiverifikasi: perluDiverifikasi,
      );
      _penyimpanan.daftarSumberBelajar.add(baru);
      return baru;
    }
    final idx = _penyimpanan.daftarSumberBelajar.indexWhere((s) => s.id == id);
    if (idx == -1) {
      throw const LayananPengecualian('Sumber belajar tidak ditemukan.');
    }
    final diperbarui = _penyimpanan.daftarSumberBelajar[idx].salinDengan(
      keterampilanId: keterampilanId,
      tingkatTarget: tingkatTarget,
      judul: judul.trim(),
      tipe: tipe,
      tautan: tautan.trim(),
      perluDiverifikasi: perluDiverifikasi,
    );
    _penyimpanan.daftarSumberBelajar[idx] = diperbarui;
    return diperbarui;
  }

  @override
  Future<void> ubahStatusSumberBelajar(int id, bool aktif) async {
    final idx = _penyimpanan.daftarSumberBelajar.indexWhere((s) => s.id == id);
    if (idx != -1) {
      _penyimpanan.daftarSumberBelajar[idx] =
          _penyimpanan.daftarSumberBelajar[idx].salinDengan(aktif: aktif);
    }
  }
}
