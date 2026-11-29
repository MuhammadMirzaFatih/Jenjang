/// Label prioritas kesenjangan keterampilan (bagian 5.2 PRD).
enum StatusPrioritas {
  terpenuhi,
  tinggi,
  sedang,
  rendah;

  String get label {
    switch (this) {
      case StatusPrioritas.terpenuhi:
        return 'Terpenuhi';
      case StatusPrioritas.tinggi:
        return 'Tinggi';
      case StatusPrioritas.sedang:
        return 'Sedang';
      case StatusPrioritas.rendah:
        return 'Rendah';
    }
  }
}

/// Rincian kesenjangan satu keterampilan dalam hasil analisis.
class ItemAnalisisKeterampilan {
  final int keterampilanId;
  final String namaKeterampilan;
  final String kategori;
  final int jamPerTingkat;
  final int tingkatAwal;
  final int tingkatSaatIni;
  final int tingkatDibutuhkan;
  final int bobot;
  final int selisih;
  final int skorKesenjangan;
  final StatusPrioritas status;

  const ItemAnalisisKeterampilan({
    required this.keterampilanId,
    required this.namaKeterampilan,
    required this.kategori,
    required this.jamPerTingkat,
    required this.tingkatAwal,
    required this.tingkatSaatIni,
    required this.tingkatDibutuhkan,
    required this.bobot,
    required this.selisih,
    required this.skorKesenjangan,
    required this.status,
  });
}

/// Ringkasan hasil analisis kesenjangan untuk target karier aktif pengguna.
class HasilAnalisisKesenjangan {
  final int karierId;
  final String namaKarier;
  final int kesiapanPersen;
  final int totalKesenjangan;
  final int totalMaksimum;
  final List<ItemAnalisisKeterampilan> prioritasBelajar;
  final List<ItemAnalisisKeterampilan> sudahTerpenuhi;

  const HasilAnalisisKesenjangan({
    required this.karierId,
    required this.namaKarier,
    required this.kesiapanPersen,
    required this.totalKesenjangan,
    required this.totalMaksimum,
    required this.prioritasBelajar,
    required this.sudahTerpenuhi,
  });
}
