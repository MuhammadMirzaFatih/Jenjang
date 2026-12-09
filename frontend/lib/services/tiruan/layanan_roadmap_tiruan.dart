import '../../models/analisis.dart';
import '../../models/riwayat_kesiapan.dart';
import '../../models/roadmap.dart';
import '../contracts/layanan_pengecualian.dart';
import '../contracts/layanan_roadmap.dart';
import 'hitung_kesenjangan_tiruan.dart';
import 'penyimpanan_tiruan.dart';

/// Implementasi tiruan untuk analisis kesenjangan dan roadmap mingguan.
class LayananRoadmapTiruan implements LayananRoadmap {
  final PenyimpananTiruan _penyimpanan;

  LayananRoadmapTiruan(this._penyimpanan);

  @override
  Future<HasilAnalisisKesenjangan> ambilAnalisisKesenjangan() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) {
      throw const LayananPengecualian('Silakan masuk terlebih dahulu.');
    }

    final target = _penyimpanan.targetKarierPengguna[penggunaId];
    if (target == null) {
      throw const LayananPengecualian('Pilih target karier terlebih dahulu.');
    }

    final karier = _penyimpanan.daftarKarier.firstWhere(
      (k) => k.id == target.karierId,
      orElse: () => throw const LayananPengecualian('Karier tidak ditemukan.'),
    );

    final pemetaan = _penyimpanan.daftarPemetaan
        .where(
          (p) => p.karierId == karier.id && (p.keterampilan?.aktif ?? true),
        )
        .toList();

    final penilaianMap = _penyimpanan.penilaianPengguna[penggunaId] ?? {};
    final keterampilanWajib = pemetaan.map((p) => p.keterampilanId).toSet();
    if (!penilaianMap.keys.toSet().containsAll(keterampilanWajib) ||
        target.waktuBelajarPerMinggu == null) {
      throw const LayananPengecualian(
        'Semua keterampilan pada target karier wajib dinilai terlebih dahulu sebelum melihat analisis.',
      );
    }

    final tingkatAwal = <int, int>{
      for (final entry in penilaianMap.entries) entry.key: entry.value.tingkat,
    };

    // Hitung tingkat tertinggi dari tugas yang sudah selesai pada roadmap aktif.
    final tingkatSelesai = <int, int>{};
    final roadmapAktif = await ambilRoadmapAktif();
    if (roadmapAktif != null && roadmapAktif.karierId == karier.id) {
      for (final tugas in roadmapAktif.daftarTugas) {
        if (tugas.selesai) {
          final sebelumnya = tingkatSelesai[tugas.keterampilanId] ?? 0;
          if (tugas.tingkatTarget > sebelumnya) {
            tingkatSelesai[tugas.keterampilanId] = tugas.tingkatTarget;
          }
        }
      }
    }

    return HitungKesenjanganTiruan.hitungAnalisis(
      karierId: karier.id,
      namaKarier: karier.nama,
      pemetaan: pemetaan,
      tingkatAwalPerKeterampilan: tingkatAwal,
      tingkatSelesaiTertinggiPerKeterampilan: tingkatSelesai,
    );
  }

  @override
  Future<Roadmap?> ambilRoadmapAktif() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return null;
    final daftar = _penyimpanan.roadmapPengguna[penggunaId] ?? [];
    for (final roadmap in daftar) {
      if (roadmap.status == StatusRoadmap.aktif) return roadmap;
    }
    return null;
  }

  @override
  Future<List<Roadmap>> ambilArsipRoadmap() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return [];
    final daftar = _penyimpanan.roadmapPengguna[penggunaId] ?? [];
    return daftar
        .where((r) => r.status == StatusRoadmap.arsip)
        .toList()
        .reversed
        .toList();
  }

  @override
  Future<Roadmap> buatRoadmap() async {
    return _buatRoadmapInternal();
  }

  @override
  Future<Roadmap> buatUlangRoadmap() async {
    return _buatRoadmapInternal();
  }

  Future<Roadmap> _buatRoadmapInternal() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) {
      throw const LayananPengecualian('Silakan masuk terlebih dahulu.');
    }

    final target = _penyimpanan.targetKarierPengguna[penggunaId];
    if (target == null) {
      throw const LayananPengecualian('Pilih target karier terlebih dahulu.');
    }

    final waktuBelajar = target.waktuBelajarPerMinggu;
    if (waktuBelajar == null) {
      throw const LayananPengecualian(
        'Isi waktu belajar per minggu pada halaman penilaian terlebih dahulu.',
      );
    }

    final analisis = await ambilAnalisisKesenjangan();

    final roadmapBaru = HitungKesenjanganTiruan.susunRoadmap(
      roadmapId: _penyimpanan.buatIdBaru(),
      penggunaId: penggunaId,
      analisis: analisis,
      waktuBelajarPerMinggu: waktuBelajar,
      semuaSumberBelajar: _penyimpanan.daftarSumberBelajar,
      buatIdTugas: _penyimpanan.buatIdBaru,
    );

    // Arsipkan roadmap aktif sebelumnya agar hanya ada satu roadmap aktif.
    final daftar = _penyimpanan.roadmapPengguna.putIfAbsent(
      penggunaId,
      () => [],
    );
    for (var i = 0; i < daftar.length; i++) {
      if (daftar[i].status == StatusRoadmap.aktif) {
        daftar[i] = daftar[i].salinDengan(status: StatusRoadmap.arsip);
      }
    }
    daftar.add(roadmapBaru);
    return roadmapBaru;
  }

  @override
  Future<Roadmap> tandaiTugasSelesai(int tugasId, bool selesai) async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) {
      throw const LayananPengecualian('Silakan masuk terlebih dahulu.');
    }

    final daftarRoadmap = _penyimpanan.roadmapPengguna[penggunaId] ?? [];
    final indeksRoadmap = daftarRoadmap.indexWhere(
      (r) => r.status == StatusRoadmap.aktif,
    );
    if (indeksRoadmap == -1) {
      throw const LayananPengecualian('Roadmap aktif tidak ditemukan.');
    }

    final roadmap = daftarRoadmap[indeksRoadmap];
    final indeksTugas = roadmap.daftarTugas.indexWhere((t) => t.id == tugasId);
    if (indeksTugas == -1) {
      throw const LayananPengecualian('Tugas roadmap tidak ditemukan.');
    }

    final targetTugas = roadmap.daftarTugas[indeksTugas];
    if (targetTugas.selesai == selesai) {
      return roadmap;
    }

    if (selesai) {
      // Aturan 5.5: tugas tingkat sebelumnya pada keterampilan sama harus selesai.
      final adaSebelumnyaBelumSelesai = roadmap.daftarTugas.any(
        (t) =>
            t.keterampilanId == targetTugas.keterampilanId &&
            t.tingkatTarget < targetTugas.tingkatTarget &&
            !t.selesai,
      );
      if (adaSebelumnyaBelumSelesai) {
        throw const LayananPengecualian(
          'Selesaikan tugas tingkat sebelumnya pada keterampilan ini terlebih dahulu.',
        );
      }
    } else {
      // Aturan 5.5: tidak boleh dibatalkan jika tingkat lebih tinggi masih selesai.
      final adaSesudahnyaMasihSelesai = roadmap.daftarTugas.any(
        (t) =>
            t.keterampilanId == targetTugas.keterampilanId &&
            t.tingkatTarget > targetTugas.tingkatTarget &&
            t.selesai,
      );
      if (adaSesudahnyaMasihSelesai) {
        throw const LayananPengecualian(
          'Batalkan tanda selesai pada tugas tingkat lebih tinggi terlebih dahulu.',
        );
      }
    }

    final daftarTugasBaru = List<TugasRoadmap>.from(roadmap.daftarTugas);
    daftarTugasBaru[indeksTugas] = targetTugas.salinDengan(
      selesai: selesai,
      waktuSelesai: selesai ? DateTime.now() : null,
      hapusWaktuSelesai: !selesai,
    );

    final roadmapDiperbarui = roadmap.salinDengan(daftarTugas: daftarTugasBaru);
    daftarRoadmap[indeksRoadmap] = roadmapDiperbarui;

    // Aturan 5.6: catat riwayat kesiapan setiap kali tugas ditandai selesai/dibatalkan.
    final analisisTerkini = await ambilAnalisisKesenjangan();
    _penyimpanan.riwayatPengguna.putIfAbsent(penggunaId, () => []).add(
          RiwayatKesiapan(
            id: _penyimpanan.buatIdBaru(),
            penggunaId: penggunaId,
            karierId: analisisTerkini.karierId,
            namaKarier: analisisTerkini.namaKarier,
            kesiapanPersen: analisisTerkini.kesiapanPersen,
            waktuCatat: DateTime.now(),
          ),
        );

    return roadmapDiperbarui;
  }

  @override
  Future<List<RiwayatKesiapan>> ambilRiwayatKesiapan() async {
    final penggunaId = _penyimpanan.penggunaAktifId;
    if (penggunaId == null) return [];
    return List<RiwayatKesiapan>.from(
      _penyimpanan.riwayatPengguna[penggunaId] ?? [],
    );
  }
}
