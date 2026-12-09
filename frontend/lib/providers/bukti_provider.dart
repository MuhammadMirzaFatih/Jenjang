import 'package:flutter/foundation.dart';

import '../models/bukti_kompetensi.dart';
import '../services/contracts/layanan_pengecualian.dart';
import '../services/penyedia_layanan.dart';

/// Mengelola state daftar bukti kompetensi pengguna (per tugas dan per keterampilan).
class BuktiProvider extends ChangeNotifier {
  final PenyediaLayanan _layanan;

  List<BuktiKompetensi> _semuaBukti = [];
  bool _sedangMemuat = false;
  bool _sedangMenyimpan = false;
  String? _pesanGalat;

  BuktiProvider(this._layanan);

  List<BuktiKompetensi> get semuaBukti => List.unmodifiable(_semuaBukti);
  bool get sedangMemuat => _sedangMemuat;
  bool get sedangMenyimpan => _sedangMenyimpan;
  String? get pesanGalat => _pesanGalat;

  /// Mengembalikan daftar bukti yang melekat pada tugas roadmap tertentu.
  List<BuktiKompetensi> buktiUntukTugas(int tugasRoadmapId) {
    return _semuaBukti
        .where((b) => b.tugasRoadmapId == tugasRoadmapId)
        .toList();
  }

  /// Mengelompokkan seluruh bukti berdasarkan nama keterampilan (urut abjad).
  Map<String, List<BuktiKompetensi>> get buktiPerKeterampilan {
    final kelompok = <String, List<BuktiKompetensi>>{};
    for (final item in _semuaBukti) {
      final kunci =
          item.namaKeterampilan.isEmpty ? 'Lainnya' : item.namaKeterampilan;
      kelompok.putIfAbsent(kunci, () => []).add(item);
    }
    final kunciUrut = kelompok.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return {
      for (final kunci in kunciUrut) kunci: kelompok[kunci]!,
    };
  }

  Future<void> muatSemua() async {
    _sedangMemuat = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      _semuaBukti = await _layanan.bukti.ambilSemuaBukti();
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
    } catch (e) {
      _pesanGalat = 'Gagal memuat bukti kompetensi: $e';
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<bool> tambahBukti({
    required int tugasRoadmapId,
    required JenisBukti jenis,
    required String judul,
    required String tautan,
    required String catatan,
  }) async {
    _sedangMenyimpan = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      final baru = await _layanan.bukti.tambahBukti(
        tugasRoadmapId: tugasRoadmapId,
        jenis: jenis,
        judul: judul,
        tautan: tautan,
        catatan: catatan,
      );
      _semuaBukti = [..._semuaBukti, baru];
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal menambah bukti: $e';
      return false;
    } finally {
      _sedangMenyimpan = false;
      notifyListeners();
    }
  }

  Future<bool> ubahBukti({
    required int id,
    required JenisBukti jenis,
    required String judul,
    required String tautan,
    required String catatan,
  }) async {
    _sedangMenyimpan = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      final diperbarui = await _layanan.bukti.ubahBukti(
        id: id,
        jenis: jenis,
        judul: judul,
        tautan: tautan,
        catatan: catatan,
      );
      _semuaBukti = _semuaBukti
          .map((item) => item.id == id ? diperbarui : item)
          .toList();
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal memperbarui bukti: $e';
      return false;
    } finally {
      _sedangMenyimpan = false;
      notifyListeners();
    }
  }

  Future<bool> hapusBukti(int id) async {
    _sedangMenyimpan = true;
    _pesanGalat = null;
    notifyListeners();
    try {
      await _layanan.bukti.hapusBukti(id);
      _semuaBukti = _semuaBukti.where((item) => item.id != id).toList();
      return true;
    } on LayananPengecualian catch (e) {
      _pesanGalat = e.pesan;
      return false;
    } catch (e) {
      _pesanGalat = 'Gagal menghapus bukti: $e';
      return false;
    } finally {
      _sedangMenyimpan = false;
      notifyListeners();
    }
  }

  void bersihkan() {
    _semuaBukti = [];
    _pesanGalat = null;
    _sedangMemuat = false;
    _sedangMenyimpan = false;
    notifyListeners();
  }
}
