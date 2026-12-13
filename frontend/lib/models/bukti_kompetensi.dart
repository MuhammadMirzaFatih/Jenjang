/// Jenis bukti kompetensi pada tugas roadmap.
enum JenisBukti {
  proyek,
  sertifikat,
  lainnya;

  static JenisBukti dariString(String nilai) {
    return JenisBukti.values.firstWhere(
      (e) => e.name == nilai,
      orElse: () => JenisBukti.lainnya,
    );
  }

  String get label {
    switch (this) {
      case JenisBukti.proyek:
        return 'Proyek';
      case JenisBukti.sertifikat:
        return 'Sertifikat';
      case JenisBukti.lainnya:
        return 'Lainnya';
    }
  }
}

/// Bukti kompetensi berupa tautan proyek, sertifikat, atau catatan tugas.
class BuktiKompetensi {
  final int id;
  final int penggunaId;
  final int tugasRoadmapId;
  final int keterampilanId;
  final String namaKeterampilan;
  final String judulTugas;
  final JenisBukti jenis;
  final String judul;
  final String tautan;
  final String catatan;
  final DateTime dibuatPada;

  const BuktiKompetensi({
    required this.id,
    required this.penggunaId,
    required this.tugasRoadmapId,
    required this.keterampilanId,
    required this.namaKeterampilan,
    required this.judulTugas,
    required this.jenis,
    required this.judul,
    required this.tautan,
    required this.catatan,
    required this.dibuatPada,
  });

  factory BuktiKompetensi.dariJson(Map<String, dynamic> json) {
    return BuktiKompetensi(
      id: json['id'] as int,
      penggunaId: json['pengguna_id'] as int,
      tugasRoadmapId: json['tugas_roadmap_id'] as int,
      keterampilanId: json['keterampilan_id'] as int,
      namaKeterampilan: json['nama_keterampilan'] as String,
      judulTugas: json['judul_tugas'] as String,
      jenis: JenisBukti.dariString(json['jenis'] as String),
      judul: json['judul'] as String,
      tautan: json['tautan'] as String,
      catatan: json['catatan'] as String? ?? '',
      dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
    );
  }

  BuktiKompetensi salinDengan({
    JenisBukti? jenis,
    String? judul,
    String? tautan,
    String? catatan,
  }) {
    return BuktiKompetensi(
      id: id,
      penggunaId: penggunaId,
      tugasRoadmapId: tugasRoadmapId,
      keterampilanId: keterampilanId,
      namaKeterampilan: namaKeterampilan,
      judulTugas: judulTugas,
      jenis: jenis ?? this.jenis,
      judul: judul ?? this.judul,
      tautan: tautan ?? this.tautan,
      catatan: catatan ?? this.catatan,
      dibuatPada: dibuatPada,
    );
  }
}
