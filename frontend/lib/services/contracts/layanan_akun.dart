import '../../models/pengguna.dart';

/// Kontrak layanan autentikasi dan pengelolaan profil akun.
abstract class LayananAkun {
  Future<Pengguna> masuk({
    required String email,
    required String kataSandi,
  });

  Future<Pengguna> daftar({
    required String nama,
    required String email,
    required String kataSandi,
  });

  Future<Pengguna?> ambilSesiAktif();

  Future<Pengguna> ubahNama(String namaBaru);

  Future<void> gantiKataSandi({
    required String kataSandiLama,
    required String kataSandiBaru,
  });

  Future<void> keluar();
}
