/// Jenis materi sumber belajar.
enum TipeSumberBelajar {
  dokumentasi,
  artikel,
  video,
  latihan;

  static TipeSumberBelajar dariString(String nilai) {
    return TipeSumberBelajar.values.firstWhere(
      (e) => e.name == nilai,
      orElse: () => TipeSumberBelajar.artikel,
    );
  }

  String get label {
    switch (this) {
      case TipeSumberBelajar.dokumentasi:
        return 'Dokumentasi';
      case TipeSumberBelajar.artikel:
        return 'Artikel';
      case TipeSumberBelajar.video:
        return 'Video';
      case TipeSumberBelajar.latihan:
        return 'Latihan';
    }
  }
}

/// Sumber belajar untuk keterampilan pada tingkat target tertentu.
class SumberBelajar {
  final int id;
  final int keterampilanId;
  final int tingkatTarget;
  final String judul;
  final TipeSumberBelajar tipe;
  final String tautan;
  final bool perluDiverifikasi;
  final bool aktif;

  const SumberBelajar({
    required this.id,
    required this.keterampilanId,
    required this.tingkatTarget,
    required this.judul,
    required this.tipe,
    required this.tautan,
    this.perluDiverifikasi = false,
    this.aktif = true,
  });

  factory SumberBelajar.dariJson(Map<String, dynamic> json) {
    return SumberBelajar(
      id: json['id'] as int,
      keterampilanId: json['keterampilan_id'] as int,
      tingkatTarget: json['tingkat_target'] as int,
      judul: json['judul'] as String,
      tipe: TipeSumberBelajar.dariString(json['tipe'] as String),
      tautan: json['tautan'] as String,
      perluDiverifikasi: json['perlu_diverifikasi'] as bool? ?? false,
      aktif: json['aktif'] as bool? ?? true,
    );
  }

  SumberBelajar salinDengan({
    int? id,
    int? keterampilanId,
    int? tingkatTarget,
    String? judul,
    TipeSumberBelajar? tipe,
    String? tautan,
    bool? perluDiverifikasi,
    bool? aktif,
  }) {
    return SumberBelajar(
      id: id ?? this.id,
      keterampilanId: keterampilanId ?? this.keterampilanId,
      tingkatTarget: tingkatTarget ?? this.tingkatTarget,
      judul: judul ?? this.judul,
      tipe: tipe ?? this.tipe,
      tautan: tautan ?? this.tautan,
      perluDiverifikasi: perluDiverifikasi ?? this.perluDiverifikasi,
      aktif: aktif ?? this.aktif,
    );
  }
}
