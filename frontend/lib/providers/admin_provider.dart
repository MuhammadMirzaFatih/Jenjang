import 'package:flutter/foundation.dart';

import '../models/karier.dart';
import '../models/keterampilan.dart';
import '../models/sumber_belajar.dart';
import '../services/contracts/layanan_pengecualian.dart';
import '../services/penyedia_layanan.dart';

/// Mengelola state data master di Panel Admin (karier, keterampilan, pemetaan, sumber belajar).
class AdminProvider extends ChangeNotifier {
  final PenyediaLayanan _layanan;

  List<Karier> _daftarKarier = [];
  List<Keterampilan> _daftarKeterampilan = [];
  List<KarierKeterampilan> _pemetaanAktif = [];
  List<SumberBelajar> _daftarSumberBelajar = [];
  int? _karierTerpilihId;
  bool _sedangMemuat = false;
  bool _sedangMenyimpan = false;
  String? _pesanGalat;

  AdminProvider(this._layanan);

  List<Karier> get daftarKarier => List.unmodifiable(_daftarKarier);
  List<Keterampilan> get daftarKeterampilan =>
      List.unmodifiable(_daftarKeterampilan);
  List<KarierKeterampilan> get pemetaanAktif =>
      List.unmodifiable(_pemetaanAktif);
  List<SumberBelajar> get daftarSumberBelajar =>
      List.unmodifiable(_daftarSumberBelajar);
  int? get karierTerpilihId => _karierTerpilihId;
  bool get sedangMemuat => _sedangMemuat;
  bool get sedangMenyimpan => _sedangMenyimpan;
  String? get pesanGalat => _pesanGalat;

  Future<void> muatSemuaData() async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      final hasil = await Future.wait([
        _layanan.admin.ambilSemuaKarier(),
        _layanan.admin.ambilSemuaKeterampilan(),
        _layanan.admin.ambilSemuaSumberBelajar(),
      ]);
      _daftarKarier = hasil[0] as List<Karier>;
      _daftarKeterampilan = hasil[1] as List<Keterampilan>;
      _daftarSumberBelajar = hasil[2] as List<SumberBelajar>;

      if (_karierTerpilihId == null && _daftarKarier.isNotEmpty) {
        _karierTerpilihId = _daftarKarier.first.id;
      }
      if (_karierTerpilihId != null) {
        _pemetaanAktif =
            await _layanan.admin.ambilPemetaanKarier(_karierTerpilihId!);
      }
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
    } catch (e) {
      _pesanGalat = 'Gagal memuat data admin: $e';
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<void> pilihKarierPemetaan(int karierId) async {
    _karierTerpilihId = karierId;
    _pesanGalat = null;
    notifyListeners();
    try {
      _pemetaanAktif = await _layanan.admin.ambilPemetaanKarier(karierId);
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> simpanKarier({
    int? id,
    required String nama,
    required String deskripsi,
  }) async {
    return _eksekusiSimpan(() async {
      await _layanan.admin.simpanKarier(
        id: id,
        nama: nama,
        deskripsi: deskripsi,
      );
      _daftarKarier = await _layanan.admin.ambilSemuaKarier();
    });
  }

  Future<bool> ubahStatusKarier(int id, bool aktif) async {
    return _eksekusiSimpan(() async {
      await _layanan.admin.ubahStatusKarier(id, aktif);
      _daftarKarier = await _layanan.admin.ambilSemuaKarier();
    });
  }

  Future<bool> simpanKeterampilan({
    int? id,
    required String nama,
    required String kategori,
    required int jamPerTingkat,
  }) async {
    return _eksekusiSimpan(() async {
      await _layanan.admin.simpanKeterampilan(
        id: id,
        nama: nama,
        kategori: kategori,
        jamPerTingkat: jamPerTingkat,
      );
      _daftarKeterampilan = await _layanan.admin.ambilSemuaKeterampilan();
      _daftarKarier = await _layanan.admin.ambilSemuaKarier();
      if (_karierTerpilihId != null) {
        _pemetaanAktif =
            await _layanan.admin.ambilPemetaanKarier(_karierTerpilihId!);
      }
    });
  }

  Future<bool> ubahStatusKeterampilan(int id, bool aktif) async {
    return _eksekusiSimpan(() async {
      await _layanan.admin.ubahStatusKeterampilan(id, aktif);
      _daftarKeterampilan = await _layanan.admin.ambilSemuaKeterampilan();
      _daftarKarier = await _layanan.admin.ambilSemuaKarier();
      if (_karierTerpilihId != null) {
        _pemetaanAktif =
            await _layanan.admin.ambilPemetaanKarier(_karierTerpilihId!);
      }
    });
  }

  Future<bool> simpanPemetaan({
    int? id,
    required int karierId,
    required int keterampilanId,
    required int tingkatDibutuhkan,
    required int bobot,
  }) async {
    return _eksekusiSimpan(() async {
      await _layanan.admin.simpanPemetaan(
        id: id,
        karierId: karierId,
        keterampilanId: keterampilanId,
        tingkatDibutuhkan: tingkatDibutuhkan,
        bobot: bobot,
      );
      _daftarKarier = await _layanan.admin.ambilSemuaKarier();
      _pemetaanAktif = await _layanan.admin.ambilPemetaanKarier(karierId);
    });
  }

  Future<bool> hapusPemetaan(int id) async {
    return _eksekusiSimpan(() async {
      await _layanan.admin.hapusPemetaan(id);
      _daftarKarier = await _layanan.admin.ambilSemuaKarier();
      if (_karierTerpilihId != null) {
        _pemetaanAktif =
            await _layanan.admin.ambilPemetaanKarier(_karierTerpilihId!);
      }
    });
  }

  Future<bool> simpanSumberBelajar({
    int? id,
    required int keterampilanId,
    required int tingkatTarget,
    required String judul,
    required TipeSumberBelajar tipe,
    required String tautan,
    required bool perluDiverifikasi,
  }) async {
    return _eksekusiSimpan(() async {
      await _layanan.admin.simpanSumberBelajar(
        id: id,
        keterampilanId: keterampilanId,
        tingkatTarget: tingkatTarget,
        judul: judul,
        tipe: tipe,
        tautan: tautan,
        perluDiverifikasi: perluDiverifikasi,
      );
      _daftarSumberBelajar = await _layanan.admin.ambilSemuaSumberBelajar();
    });
  }

  Future<bool> ubahStatusSumberBelajar(int id, bool aktif) async {
    return _eksekusiSimpan(() async {
      await _layanan.admin.ubahStatusSumberBelajar(id, aktif);
      _daftarSumberBelajar = await _layanan.admin.ambilSemuaSumberBelajar();
    });
  }

  Future<bool> _eksekusiSimpan(Future<void> Function() aksi) async {
    _sedangMenyimpan = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      await aksi();
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal menyimpan perubahan: $e';
      return false;
    } finally {
      _sedangMenyimpan = false;
      notifyListeners();
    }
  }

  void bersihkan() {
    _daftarKarier = [];
    _daftarKeterampilan = [];
    _pemetaanAktif = [];
    _daftarSumberBelajar = [];
    _karierTerpilihId = null;
    _pesanGalat = null;
    _sedangMemuat = false;
    _sedangMenyimpan = false;
    notifyListeners();
  }
}
