import 'package:flutter/foundation.dart';

import '../models/penilaian.dart';
import '../services/contracts/layanan_pengecualian.dart';
import '../services/penyedia_layanan.dart';

/// Mengelola data penilaian keterampilan (0–4) dan waktu belajar mingguan (5–40 jam).
class PenilaianProvider extends ChangeNotifier {
  final PenyediaLayanan _layanan;

  Map<int, int> _nilaiPerKeterampilan = {};
  int? _waktuBelajarPerMinggu;
  bool _sedangMemuat = false;
  bool _sedangMenyimpan = false;
  String? _pesanGalat;

  PenilaianProvider(this._layanan);

  Map<int, int> get nilaiPerKeterampilan =>
      Map.unmodifiable(_nilaiPerKeterampilan);
  int? get waktuBelajarPerMinggu => _waktuBelajarPerMinggu;
  bool get sedangMemuat => _sedangMemuat;
  bool get sedangMenyimpan => _sedangMenyimpan;
  String? get pesanGalat => _pesanGalat;

  /// Mengambil penilaian keterampilan dan waktu belajar yang tersimpan.
  Future<void> muatData() async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      final hasil = await Future.wait([
        _layanan.penilaian.ambilPenilaianAktif(),
        _layanan.penilaian.ambilWaktuBelajarPerMinggu(),
      ]);
      final daftar = hasil[0] as List<PenilaianKeterampilan>;
      _nilaiPerKeterampilan = {
        for (final item in daftar) item.keterampilanId: item.tingkat,
      };
      _waktuBelajarPerMinggu = hasil[1] as int?;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
    } catch (e) {
      _pesanGalat = 'Gagal memuat data penilaian: $e';
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Memperbarui pilihan tingkat kemampuan sementara di formulir.
  void aturNilai(int keterampilanId, int tingkat) {
    _nilaiPerKeterampilan = {
      ..._nilaiPerKeterampilan,
      keterampilanId: tingkat,
    };
    _pesanGalat = null;
    notifyListeners();
  }

  /// Menyimpan seluruh penilaian keterampilan target aktif dan waktu belajar.
  Future<bool> simpan({
    required List<int> daftarKeterampilanIdWajib,
    required int waktuBelajarPerMinggu,
  }) async {
    for (final id in daftarKeterampilanIdWajib) {
      if (!_nilaiPerKeterampilan.containsKey(id)) {
        _pesanGalat =
            'Semua keterampilan pada karier aktif wajib dinilai sebelum menyimpan.';
        notifyListeners();
        return false;
      }
    }

    _sedangMenyimpan = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      final daftarPenilaian = daftarKeterampilanIdWajib
          .map(
            (id) => PenilaianKeterampilan(
              keterampilanId: id,
              tingkat: _nilaiPerKeterampilan[id]!,
            ),
          )
          .toList();

      await _layanan.penilaian.simpanPenilaian(
        daftarPenilaian: daftarPenilaian,
        waktuBelajarPerMinggu: waktuBelajarPerMinggu,
      );
      _waktuBelajarPerMinggu = waktuBelajarPerMinggu;
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal menyimpan penilaian: $e';
      return false;
    } finally {
      _sedangMenyimpan = false;
      notifyListeners();
    }
  }

  /// Membersihkan state lokal saat pengguna keluar akun.
  void bersihkan() {
    _nilaiPerKeterampilan = {};
    _waktuBelajarPerMinggu = null;
    _pesanGalat = null;
    _sedangMemuat = false;
    _sedangMenyimpan = false;
    notifyListeners();
  }
}
