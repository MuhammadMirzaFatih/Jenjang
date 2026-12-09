import 'package:flutter/foundation.dart';

import '../models/analisis.dart';
import '../models/riwayat_kesiapan.dart';
import '../models/roadmap.dart';
import '../services/contracts/layanan_pengecualian.dart';
import '../services/penyedia_layanan.dart';

/// Mengelola state analisis kesenjangan, roadmap mingguan aktif, arsip, dan riwayat kesiapan.
class RoadmapProvider extends ChangeNotifier {
  final PenyediaLayanan _layanan;

  HasilAnalisisKesenjangan? _analisis;
  Roadmap? _roadmapAktif;
  List<Roadmap> _arsipRoadmap = [];
  List<RiwayatKesiapan> _riwayatKesiapan = [];
  bool _sedangMemuat = false;
  bool _sedangMemproses = false;
  String? _pesanGalat;

  RoadmapProvider(this._layanan);

  HasilAnalisisKesenjangan? get analisis => _analisis;
  Roadmap? get roadmapAktif => _roadmapAktif;
  List<Roadmap> get arsipRoadmap => List.unmodifiable(_arsipRoadmap);
  List<RiwayatKesiapan> get riwayatKesiapan =>
      List.unmodifiable(_riwayatKesiapan);
  bool get sedangMemuat => _sedangMemuat;
  bool get sedangMemproses => _sedangMemproses;
  String? get pesanGalat => _pesanGalat;

  /// Memuat hasil analisis kesenjangan langsung dari data penilaian terkini.
  Future<void> muatAnalisis() async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _analisis = await _layanan.roadmap.ambilAnalisisKesenjangan();
    } on LayananPengecualian catch (e) {
      _analisis = null;
      _pesanGalat = e.pesan;
    } catch (e) {
      _analisis = null;
      _pesanGalat = 'Gagal memuat analisis kesenjangan: $e';
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Memuat roadmap aktif, daftar arsip, riwayat kesiapan, dan analisis terkini.
  Future<void> muatRoadmap() async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      final hasil = await Future.wait([
        _layanan.roadmap.ambilRoadmapAktif(),
        _layanan.roadmap.ambilArsipRoadmap(),
        _layanan.roadmap.ambilRiwayatKesiapan(),
      ]);
      _roadmapAktif = hasil[0] as Roadmap?;
      _arsipRoadmap = hasil[1] as List<Roadmap>;
      _riwayatKesiapan = hasil[2] as List<RiwayatKesiapan>;

      try {
        _analisis = await _layanan.roadmap.ambilAnalisisKesenjangan();
      } on LayananPengecualian catch (e) {
        _analisis = null;
        if (_roadmapAktif == null) {
          _pesanGalat = e.pesan;
        }
      }
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
    } catch (e) {
      _pesanGalat = 'Gagal memuat roadmap: $e';
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  /// Menyusun roadmap mingguan baru sesuai analisis dan waktu belajar terkini.
  Future<bool> buatRoadmap() async {
    _sedangMemproses = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _roadmapAktif = await _layanan.roadmap.buatRoadmap();
      _arsipRoadmap = await _layanan.roadmap.ambilArsipRoadmap();
      _analisis = await _layanan.roadmap.ambilAnalisisKesenjangan();
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal membuat roadmap: $e';
      return false;
    } finally {
      _sedangMemproses = false;
      notifyListeners();
    }
  }

  /// Mengarsipkan roadmap aktif lama lalu menyusun roadmap baru.
  Future<bool> buatUlangRoadmap() async {
    _sedangMemproses = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _roadmapAktif = await _layanan.roadmap.buatUlangRoadmap();
      _arsipRoadmap = await _layanan.roadmap.ambilArsipRoadmap();
      _analisis = await _layanan.roadmap.ambilAnalisisKesenjangan();
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal membuat ulang roadmap: $e';
      return false;
    } finally {
      _sedangMemproses = false;
      notifyListeners();
    }
  }

  /// Menandai atau membatalkan status selesai suatu tugas sesuai urutan wajib 5.5 PRD.
  Future<bool> tandaiTugas(int tugasId, bool selesai) async {
    _sedangMemproses = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _roadmapAktif = await _layanan.roadmap.tandaiTugasSelesai(tugasId, selesai);
      _analisis = await _layanan.roadmap.ambilAnalisisKesenjangan();
      _riwayatKesiapan = await _layanan.roadmap.ambilRiwayatKesiapan();
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal memperbarui status tugas: $e';
      return false;
    } finally {
      _sedangMemproses = false;
      notifyListeners();
    }
  }

  /// Membersihkan state lokal saat berganti akun atau keluar.
  void bersihkan() {
    _analisis = null;
    _roadmapAktif = null;
    _arsipRoadmap = [];
    _riwayatKesiapan = [];
    _pesanGalat = null;
    _sedangMemuat = false;
    _sedangMemproses = false;
    notifyListeners();
  }
}
