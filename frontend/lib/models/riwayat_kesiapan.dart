/// Catatan riwayat perubahan kesiapan karier pengguna (bagian 5.6 PRD).
class RiwayatKesiapan {
  final int id;
  final int penggunaId;
  final int karierId;
  final String namaKarier;
  final int kesiapanPersen;
  final DateTime waktuCatat;

  const RiwayatKesiapan({
    required this.id,
    required this.penggunaId,
    required this.karierId,
    required this.namaKarier,
    required this.kesiapanPersen,
    required this.waktuCatat,
  });

  factory RiwayatKesiapan.dariJson(Map<String, dynamic> json) {
    return RiwayatKesiapan(
      id: json['id'] as int,
      penggunaId: json['pengguna_id'] as int,
      karierId: json['karier_id'] as int,
      namaKarier: json['nama_karier'] as String,
      kesiapanPersen: json['kesiapan_persen'] as int,
      waktuCatat: DateTime.parse(json['waktu_catat'] as String),
    );
  }
}
