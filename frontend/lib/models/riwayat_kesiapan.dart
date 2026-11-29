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
}
