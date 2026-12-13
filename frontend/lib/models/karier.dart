import 'keterampilan.dart';

/// Pemetaan kebutuhan keterampilan pada sebuah karier beserta bobotnya.
class KarierKeterampilan {
  final int id;
  final int karierId;
  final int keterampilanId;
  final int tingkatDibutuhkan;
  final int bobot;
  final Keterampilan? keterampilan;

  const KarierKeterampilan({
    required this.id,
    required this.karierId,
    required this.keterampilanId,
    required this.tingkatDibutuhkan,
    required this.bobot,
    this.keterampilan,
  });

  factory KarierKeterampilan.dariJson(
    Map<String, dynamic> json, {
    Keterampilan? keterampilan,
  }) {
    final keterampilanJson = json['keterampilan'];
    final keterampilanParsed = keterampilan ??
        (keterampilanJson is Map<String, dynamic>
            ? Keterampilan.dariJson(keterampilanJson)
            : null);
    return KarierKeterampilan(
      id: json['id'] as int,
      karierId: json['karier_id'] as int,
      keterampilanId: json['keterampilan_id'] as int,
      tingkatDibutuhkan: json['tingkat_dibutuhkan'] as int,
      bobot: json['bobot'] as int,
      keterampilan: keterampilanParsed,
    );
  }
}

/// Model target karier yang tersedia di sistem.
class Karier {
  final int id;
  final String nama;
  final String deskripsi;
  final bool aktif;
  final int jumlahKeterampilan;
  final List<KarierKeterampilan> daftarKeterampilan;

  const Karier({
    required this.id,
    required this.nama,
    required this.deskripsi,
    this.aktif = true,
    this.jumlahKeterampilan = 0,
    this.daftarKeterampilan = const [],
  });

  factory Karier.dariJson(Map<String, dynamic> json) {
    final rawDaftar = json['daftar_keterampilan'] as List<dynamic>? ?? const [];
    final daftarKeterampilan = rawDaftar
        .map((e) => KarierKeterampilan.dariJson(e as Map<String, dynamic>))
        .toList();
    return Karier(
      id: json['id'] as int,
      nama: json['nama'] as String,
      deskripsi: json['deskripsi'] as String,
      aktif: json['aktif'] is int
          ? (json['aktif'] as int) == 1
          : (json['aktif'] as bool? ?? true),
      jumlahKeterampilan: json['jumlah_keterampilan'] as int? ??
          daftarKeterampilan.length,
      daftarKeterampilan: daftarKeterampilan,
    );
  }

  Karier salinDengan({
    int? id,
    String? nama,
    String? deskripsi,
    bool? aktif,
    int? jumlahKeterampilan,
    List<KarierKeterampilan>? daftarKeterampilan,
  }) {
    return Karier(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      deskripsi: deskripsi ?? this.deskripsi,
      aktif: aktif ?? this.aktif,
      jumlahKeterampilan: jumlahKeterampilan ?? this.jumlahKeterampilan,
      daftarKeterampilan: daftarKeterampilan ?? this.daftarKeterampilan,
    );
  }
}

/// Target karier aktif yang dipilih pengguna.
class TargetKarierPengguna {
  final int penggunaId;
  final int karierId;
  final Karier? karier;
  final int? waktuBelajarPerMinggu;

  const TargetKarierPengguna({
    required this.penggunaId,
    required this.karierId,
    this.karier,
    this.waktuBelajarPerMinggu,
  });

  factory TargetKarierPengguna.dariJson(Map<String, dynamic> json) {
    final karierJson = json['karier'];
    return TargetKarierPengguna(
      penggunaId: json['pengguna_id'] as int,
      karierId: json['karier_id'] as int,
      karier: karierJson is Map<String, dynamic>
          ? Karier.dariJson(karierJson)
          : null,
      waktuBelajarPerMinggu: json['waktu_belajar_per_minggu'] as int?,
    );
  }
}
