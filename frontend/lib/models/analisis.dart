/// Label prioritas kesenjangan keterampilan (bagian 5.2 PRD).
enum StatusPrioritas {
  terpenuhi,
  tinggi,
  sedang,
  rendah;

  static StatusPrioritas dariString(String nilai) {
    return StatusPrioritas.values.firstWhere(
      (e) => e.name == nilai,
      orElse: () => StatusPrioritas.rendah,
    );
  }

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

  factory ItemAnalisisKeterampilan.dariJson(Map<String, dynamic> json) {
    return ItemAnalisisKeterampilan(
      keterampilanId: json['keterampilan_id'] as int,
      namaKeterampilan: json['nama_keterampilan'] as String,
      kategori: json['kategori'] as String,
      jamPerTingkat: json['jam_per_tingkat'] as int,
      tingkatAwal: json['tingkat_awal'] as int,
      tingkatSaatIni: json['tingkat_saat_ini'] as int,
      tingkatDibutuhkan: json['tingkat_dibutuhkan'] as int,
      bobot: json['bobot'] as int,
      selisih: json['selisih'] as int,
      skorKesenjangan: json['skor_kesenjangan'] as int,
      status: StatusPrioritas.dariString(json['status'] as String),
    );
  }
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

  factory HasilAnalisisKesenjangan.dariJson(Map<String, dynamic> json) {
    final prioritasRaw = json['prioritas_belajar'] as List<dynamic>? ?? const [];
    final terpenuhiRaw = json['sudah_terpenuhi'] as List<dynamic>? ?? const [];
    return HasilAnalisisKesenjangan(
      karierId: json['karier_id'] as int,
      namaKarier: json['nama_karier'] as String,
      kesiapanPersen: json['kesiapan_persen'] as int,
      totalKesenjangan: json['total_kesenjangan'] as int,
      totalMaksimum: json['total_maksimum'] as int,
      prioritasBelajar: prioritasRaw
          .map(
            (e) => ItemAnalisisKeterampilan.dariJson(e as Map<String, dynamic>),
          )
          .toList(),
      sudahTerpenuhi: terpenuhiRaw
          .map(
            (e) => ItemAnalisisKeterampilan.dariJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
