/// Nilai tingkat kemampuan awal yang diisi pengguna untuk satu keterampilan.
class PenilaianKeterampilan {
  final int keterampilanId;
  final int tingkat;

  const PenilaianKeterampilan({
    required this.keterampilanId,
    required this.tingkat,
  });

  factory PenilaianKeterampilan.dariJson(Map<String, dynamic> json) {
    return PenilaianKeterampilan(
      keterampilanId: json['keterampilan_id'] as int,
      tingkat: json['tingkat'] as int,
    );
  }
}
