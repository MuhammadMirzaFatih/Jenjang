import 'sumber_belajar.dart';

/// Status roadmap belajar pengguna.
enum StatusRoadmap {
  aktif,
  arsip;

  String get label => this == StatusRoadmap.aktif ? 'Aktif' : 'Arsip';
}

/// Satu tugas peningkatan tingkat pada roadmap mingguan.
class TugasRoadmap {
  final int id;
  final int roadmapId;
  final int keterampilanId;
  final String namaKeterampilan;
  final int minggu;
  final int urutan;
  final int tingkatTarget;
  final String judul;
  final int estimasiJam;
  final bool selesai;
  final DateTime? waktuSelesai;
  final List<SumberBelajar> sumberBelajar;

  const TugasRoadmap({
    required this.id,
    required this.roadmapId,
    required this.keterampilanId,
    required this.namaKeterampilan,
    required this.minggu,
    required this.urutan,
    required this.tingkatTarget,
    required this.judul,
    required this.estimasiJam,
    this.selesai = false,
    this.waktuSelesai,
    this.sumberBelajar = const [],
  });

  TugasRoadmap salinDengan({
    bool? selesai,
    DateTime? waktuSelesai,
    bool hapusWaktuSelesai = false,
    List<SumberBelajar>? sumberBelajar,
  }) {
    return TugasRoadmap(
      id: id,
      roadmapId: roadmapId,
      keterampilanId: keterampilanId,
      namaKeterampilan: namaKeterampilan,
      minggu: minggu,
      urutan: urutan,
      tingkatTarget: tingkatTarget,
      judul: judul,
      estimasiJam: estimasiJam,
      selesai: selesai ?? this.selesai,
      waktuSelesai:
          hapusWaktuSelesai ? null : (waktuSelesai ?? this.waktuSelesai),
      sumberBelajar: sumberBelajar ?? this.sumberBelajar,
    );
  }
}

/// Rencana belajar mingguan milik pengguna.
class Roadmap {
  final int id;
  final int penggunaId;
  final int karierId;
  final String namaKarier;
  final StatusRoadmap status;
  final int waktuBelajarPerMinggu;
  final DateTime tanggalMulai;
  final List<TugasRoadmap> daftarTugas;

  const Roadmap({
    required this.id,
    required this.penggunaId,
    required this.karierId,
    required this.namaKarier,
    required this.status,
    required this.waktuBelajarPerMinggu,
    required this.tanggalMulai,
    required this.daftarTugas,
  });

  int get jumlahTugas => daftarTugas.length;
  int get tugasSelesai => daftarTugas.where((t) => t.selesai).length;
  int get totalJam => daftarTugas.fold(0, (acc, t) => acc + t.estimasiJam);
  int get jumlahMinggu =>
      daftarTugas.isEmpty ? 0 : daftarTugas.map((t) => t.minggu).reduce((a, b) => a > b ? a : b);

  /// Progres roadmap (persen) = pembulatan ke bawah dari 100 x tugas selesai / jumlah tugas.
  int get progresPersen =>
      jumlahTugas == 0 ? 0 : (100 * tugasSelesai) ~/ jumlahTugas;

  /// Tugas pertama yang belum selesai sesuai urutan penyusunan.
  TugasRoadmap? get langkahBerikutnya {
    for (final tugas in daftarTugas) {
      if (!tugas.selesai) return tugas;
    }
    return null;
  }

  Roadmap salinDengan({
    StatusRoadmap? status,
    List<TugasRoadmap>? daftarTugas,
  }) {
    return Roadmap(
      id: id,
      penggunaId: penggunaId,
      karierId: karierId,
      namaKarier: namaKarier,
      status: status ?? this.status,
      waktuBelajarPerMinggu: waktuBelajarPerMinggu,
      tanggalMulai: tanggalMulai,
      daftarTugas: daftarTugas ?? this.daftarTugas,
    );
  }
}
