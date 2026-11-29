/// Representasi satu keterampilan beserta estimasi jam belajar per tingkat.
class Keterampilan {
  final int id;
  final String nama;
  final String kategori;
  final int jamPerTingkat;
  final bool aktif;

  const Keterampilan({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.jamPerTingkat,
    this.aktif = true,
  });

  factory Keterampilan.dariJson(Map<String, dynamic> json) {
    return Keterampilan(
      id: json['id'] as int,
      nama: json['nama'] as String,
      kategori: json['kategori'] as String,
      jamPerTingkat: json['jam_per_tingkat'] as int,
      aktif: json['aktif'] as bool? ?? true,
    );
  }

  Keterampilan salinDengan({
    int? id,
    String? nama,
    String? kategori,
    int? jamPerTingkat,
    bool? aktif,
  }) {
    return Keterampilan(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      jamPerTingkat: jamPerTingkat ?? this.jamPerTingkat,
      aktif: aktif ?? this.aktif,
    );
  }
}
