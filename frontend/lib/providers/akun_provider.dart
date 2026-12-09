import 'package:flutter/foundation.dart';

import '../models/pengguna.dart';
import '../services/contracts/layanan_pengecualian.dart';
import '../services/penyedia_layanan.dart';

/// Mengelola sesi akun aktif, masuk, daftar, keluar, dan status mode layanan.
class AkunProvider extends ChangeNotifier {
  final PenyediaLayanan _layanan;

  Pengguna? _penggunaAktif;
  bool _sedangMemuat = false;
  String? _pesanGalat;

  AkunProvider(this._layanan);

  Pengguna? get penggunaAktif => _penggunaAktif;
  bool get apakahSudahMasuk => _penggunaAktif != null;
  bool get apakahAdmin => _penggunaAktif?.peran == PeranPengguna.admin;
  bool get apakahModeTiruan => _layanan.apakahModeTiruan;
  bool get sedangMemuat => _sedangMemuat;
  String? get pesanGalat => _pesanGalat;

  void bersihkanGalat() {
    if (_pesanGalat == null) return;
    _pesanGalat = null;
    notifyListeners();
  }

  Future<void> periksaSesi() async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _penggunaAktif = await _layanan.akun.ambilSesiAktif();
    } catch (e) {
      _pesanGalat = e.toString();
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Masuk dengan email dan kata sandi. Mengembalikan true jika berhasil.
  Future<bool> masuk({
    required String email,
    required String kataSandi,
  }) async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _penggunaAktif = await _layanan.akun.masuk(
        email: email,
        kataSandi: kataSandi,
      );
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Terjadi kesalahan saat masuk: $e';
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Mendaftarkan akun baru dan langsung masuk jika berhasil.
  Future<bool> daftar({
    required String nama,
    required String email,
    required String kataSandi,
  }) async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _penggunaAktif = await _layanan.akun.daftar(
        nama: nama,
        email: email,
        kataSandi: kataSandi,
      );
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Terjadi kesalahan saat mendaftar: $e';
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Memperbarui nama pengguna yang sedang masuk.
  Future<bool> ubahNama(String namaBaru) async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _penggunaAktif = await _layanan.akun.ubahNama(namaBaru);
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal mengubah nama: $e';
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Mengganti kata sandi akun yang sedang masuk.
  Future<bool> gantiKataSandi({
    required String kataSandiLama,
    required String kataSandiBaru,
  }) async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      await _layanan.akun.gantiKataSandi(
        kataSandiLama: kataSandiLama,
        kataSandiBaru: kataSandiBaru,
      );
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal mengganti kata sandi: $e';
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<void> keluar() async {
    await _layanan.akun.keluar();
    _penggunaAktif = null;
    _pesanGalat = null;
    notifyListeners();
  }
}
