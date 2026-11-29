import '../../models/bukti_kompetensi.dart';

/// Kontrak layanan bukti kompetensi untuk tugas roadmap.
abstract class LayananBukti {
  Future<List<BuktiKompetensi>> ambilSemuaBukti();

  Future<List<BuktiKompetensi>> ambilBuktiPerTugas(int tugasRoadmapId);

  Future<BuktiKompetensi> tambahBukti({
    required int tugasRoadmapId,
    required JenisBukti jenis,
    required String judul,
    required String tautan,
    required String catatan,
  });

  Future<BuktiKompetensi> ubahBukti({
    required int id,
    required JenisBukti jenis,
    required String judul,
    required String tautan,
    required String catatan,
  });

  Future<void> hapusBukti(int id);
}
