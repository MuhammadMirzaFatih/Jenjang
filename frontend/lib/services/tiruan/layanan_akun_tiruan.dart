import '../../models/pengguna.dart';
import '../contracts/layanan_akun.dart';
import '../contracts/layanan_pengecualian.dart';
import 'penyimpanan_tiruan.dart';

/// Implementasi tiruan untuk autentikasi dan profil pengguna di memori.
class LayananAkunTiruan implements LayananAkun {
  final PenyimpananTiruan _penyimpanan;

  LayananAkunTiruan(this._penyimpanan);

  @override
  Future<Pengguna> masuk({
    required String email,
    required String kataSandi,
  }) async {
    final emailBersih = email.trim().toLowerCase();
    for (final akun in _penyimpanan.daftarAkun) {
      if (akun.pengguna.email.toLowerCase() == emailBersih &&
          akun.kataSandi == kataSandi) {
        _penyimpanan.penggunaAktifId = akun.pengguna.id;
        return akun.pengguna;
      }
    }
    throw const LayananPengecualian('Email atau kata sandi salah.');
  }

  @override
  Future<Pengguna> daftar({
    required String nama,
    required String email,
    required String kataSandi,
  }) async {
    final namaBersih = nama.trim();
    final emailBersih = email.trim().toLowerCase();

    if (namaBersih.isEmpty) {
      throw const LayananPengecualian('Nama wajib diisi.');
    }
    if (!emailBersih.contains('@')) {
      throw const LayananPengecualian('Format email tidak valid.');
    }
    if (kataSandi.length < 8) {
      throw const LayananPengecualian('Kata sandi minimal 8 karakter.');
    }

    final sudahAda = _penyimpanan.daftarAkun.any(
      (a) => a.pengguna.email.toLowerCase() == emailBersih,
    );
    if (sudahAda) {
      throw const LayananPengecualian('Email sudah terdaftar.');
    }

    final penggunaBaru = Pengguna(
      id: _penyimpanan.buatIdBaru(),
      nama: namaBersih,
      email: emailBersih,
      peran: PeranPengguna.pengguna,
    );
    _penyimpanan.daftarAkun.add(
      AkunTiruan(pengguna: penggunaBaru, kataSandi: kataSandi),
    );
    _penyimpanan.penggunaAktifId = penggunaBaru.id;
    return penggunaBaru;
  }

  @override
  Future<Pengguna?> ambilSesiAktif() async {
    return _penyimpanan.penggunaAktif;
  }

  @override
  Future<Pengguna> ubahNama(String namaBaru) async {
    final id = _penyimpanan.penggunaAktifId;
    if (id == null) {
      throw const LayananPengecualian('Sesi tidak ditemukan. Silakan masuk.');
    }
    final namaBersih = namaBaru.trim();
    if (namaBersih.isEmpty) {
      throw const LayananPengecualian('Nama tidak boleh kosong.');
    }

    final akun = _penyimpanan.daftarAkun.firstWhere(
      (a) => a.pengguna.id == id,
    );
    akun.pengguna = akun.pengguna.salinDengan(nama: namaBersih);
    return akun.pengguna;
  }

  @override
  Future<void> gantiKataSandi({
    required String kataSandiLama,
    required String kataSandiBaru,
  }) async {
    final id = _penyimpanan.penggunaAktifId;
    if (id == null) {
      throw const LayananPengecualian('Sesi tidak ditemukan. Silakan masuk.');
    }
    if (kataSandiBaru.length < 8) {
      throw const LayananPengecualian('Kata sandi baru minimal 8 karakter.');
    }

    final akun = _penyimpanan.daftarAkun.firstWhere(
      (a) => a.pengguna.id == id,
    );
    if (akun.kataSandi != kataSandiLama) {
      throw const LayananPengecualian('Kata sandi lama tidak sesuai.');
    }
    akun.kataSandi = kataSandiBaru;
  }

  @override
  Future<void> keluar() async {
    _penyimpanan.penggunaAktifId = null;
  }
}
