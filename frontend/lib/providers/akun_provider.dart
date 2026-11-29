import 'package:flutter/foundation.dart';

import '../models/pengguna.dart';
import '../services/penyedia_layanan.dart';

/// Mengelola sesi akun aktif dan status mode layanan (tiruan/API).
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

  Future<void> keluar() async {
    await _layanan.akun.keluar();
    _penggunaAktif = null;
    notifyListeners();
  }
}
