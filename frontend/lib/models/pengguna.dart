/// Peran akun pengguna dalam aplikasi Jenjang.
enum PeranPengguna {
  pengguna,
  admin;

  static PeranPengguna dariString(String nilai) {
    return nilai == 'admin' ? PeranPengguna.admin : PeranPengguna.pengguna;
  }

  String get teks => this == PeranPengguna.admin ? 'admin' : 'pengguna';
}

/// Data profil pengguna (tanpa kata sandi di UI).
class Pengguna {
  final int id;
  final String nama;
  final String email;
  final PeranPengguna peran;

  const Pengguna({
    required this.id,
    required this.nama,
    required this.email,
    required this.peran,
  });

  factory Pengguna.dariJson(Map<String, dynamic> json) {
    return Pengguna(
      id: json['id'] as int,
      nama: json['nama'] as String,
      email: json['email'] as String,
      peran: PeranPengguna.dariString(json['peran'] as String),
    );
  }

  Pengguna salinDengan({
    int? id,
    String? nama,
    String? email,
    PeranPengguna? peran,
  }) {
    return Pengguna(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      peran: peran ?? this.peran,
    );
  }
}
