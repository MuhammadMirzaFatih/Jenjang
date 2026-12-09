import '../../models/bukti_kompetensi.dart';
import '../contracts/layanan_bukti.dart';
import '../contracts/layanan_pengecualian.dart';
import 'penyimpanan_tiruan.dart';

/// Implementasi tiruan untuk pengelolaan bukti kompetensi di memori.
class LayananBuktiTiruan implements LayananBukti {
  final PenyimpananTiruan _penyimpanan;

  LayananBuktiTiruan(this._penyimpanan);

  @override
  Future<List<BuktiKompetensi>> ambilSemuaBukti() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return [];
    return List<BuktiKompetensi>.from(
      _penyimpanan.buktiPengguna[penggunaId] ?? [],
    );
  }

  @override
  Future<List<BuktiKompetensi>> ambilBuktiPerTugas(int tugasRoadmapId) async {
    final semua = await ambilSemuaBukti();
    return semua.where((b) => b.tugasRoadmapId == tugasRoadmapId).toList();
  }

  @override
  Future<BuktiKompetensi> tambahBukti({
    required int tugasRoadmapId,
    required JenisBukti jenis,
    required String judul,
    required String tautan,
    required String catatan,
  }) async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) {
      throw const LayananPengecualian('Silakan masuk terlebih dahulu.');
    }
    _validasiBukti(judul: judul, tautan: tautan);

    final daftarRoadmap = _penyimpanan.roadmapPengguna[penggunaId] ?? [];
    int? keterampilanId;
    String namaKeterampilan = '';
    String judulTugas = '';
    for (final roadmap in daftarRoadmap) {
      for (final tugas in roadmap.daftarTugas) {
        if (tugas.id == tugasRoadmapId) {
          keterampilanId = tugas.keterampilanId;
          namaKeterampilan = tugas.namaKeterampilan;
          judulTugas = tugas.judul;
          break;
        }
      }
      if (keterampilanId != null) break;
    }

    if (keterampilanId == null) {
      throw const LayananPengecualian('Tugas roadmap tidak ditemukan.');
    }

    final bukti = BuktiKompetensi(
      id: _penyimpanan.buatIdBaru(),
      penggunaId: penggunaId,
      tugasRoadmapId: tugasRoadmapId,
      keterampilanId: keterampilanId,
      namaKeterampilan: namaKeterampilan,
      judulTugas: judulTugas,
      jenis: jenis,
      judul: judul.trim(),
      tautan: tautan.trim(),
      catatan: catatan.trim(),
      dibuatPada: DateTime.now(),
    );
    _penyimpanan.buktiPengguna.putIfAbsent(penggunaId, () => []).add(bukti);
    return bukti;
  }

  @override
  Future<BuktiKompetensi> ubahBukti({
    required int id,
    required JenisBukti jenis,
    required String judul,
    required String tautan,
    required String catatan,
  }) async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) {
      throw const LayananPengecualian('Silakan masuk terlebih dahulu.');
    }
    _validasiBukti(judul: judul, tautan: tautan);

    final daftar = _penyimpanan.buktiPengguna[penggunaId] ?? [];
    final indeks = daftar.indexWhere((b) => b.id == id);
    if (indeks == -1) {
      throw const LayananPengecualian('Bukti tidak ditemukan.');
    }
    final diperbarui = daftar[indeks].salinDengan(
      jenis: jenis,
      judul: judul.trim(),
      tautan: tautan.trim(),
      catatan: catatan.trim(),
    );
    daftar[indeks] = diperbarui;
    return diperbarui;
  }

  @override
  Future<void> hapusBukti(int id) async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return;
    _penyimpanan.buktiPengguna[penggunaId]?.removeWhere((b) => b.id == id);
  }

  void _validasiBukti({required String judul, required String tautan}) {
    if (judul.trim().isEmpty) {
      throw const LayananPengecualian('Judul bukti wajib diisi.');
    }
    final uri = Uri.tryParse(tautan.trim());
    final skemaValid =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
    if (!skemaValid) {
      throw const LayananPengecualian(
        'Tautan harus berupa alamat http atau https yang valid.',
      );
    }
  }
}
