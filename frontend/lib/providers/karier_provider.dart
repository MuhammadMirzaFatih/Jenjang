import 'package:flutter/foundation.dart';

import '../models/karier.dart';
import '../services/contracts/layanan_pengecualian.dart';
import '../services/penyedia_layanan.dart';

/// Mengelola daftar karier dan target karier aktif pengguna.
class KarierProvider extends ChangeNotifier {
  final PenyediaLayanan _layanan;

  List<Karier> _daftarKarier = [];
  TargetKarierPengguna? _targetAktif;
  bool _sedangMemuat = false;
  bool _sedangMenyimpan = false;
  String? _pesanGalat;

  KarierProvider(this._layanan);

  List<Karier> get daftarKarier => _daftarKarier;
  TargetKarierPengguna? get targetAktif => _targetAktif;
  bool get sedangMemuat => _sedangMemuat;
  bool get sedangMenyimpan => _sedangMenyimpan;
  String? get pesanGalat => _pesanGalat;

  /// Memuat daftar karier aktif dan target karier pengguna saat ini.
  Future<void> muatData() async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      final hasil = await Future.wait([
        _layanan.karier.ambilDaftarKarier(),
        _layanan.karier.ambilTargetAktif(),
      ]);
      _daftarKarier = hasil[0] as List<Karier>;
      _targetAktif = hasil[1] as TargetKarierPengguna?;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
    } catch (e) {
      _pesanGalat = 'Gagal memuat data karier: $e';
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Memilih atau mengganti target karier aktif pengguna.
  Future<bool> pilihTarget(int karierId) async {
    _sedangMenyimpan = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _targetAktif = await _layanan.karier.pilihTargetKarier(karierId);
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal memilih target karier: $e';
      return false;
    } finally {
      _sedangMenyimpan = false;
      notifyListeners();
    }
  }

  /// Membersihkan state lokal saat pengguna keluar akun.
  void bersihkan() {
    _daftarKarier = [];
    _targetAktif = null;
    _pesanGalat = null;
    _sedangMemuat = false;
    _sedangMenyimpan = false;
    notifyListeners();
  }
}
