import 'dart:math';

import '../../core/constants/tingkat_kemampuan.dart';
import '../../models/analisis.dart';
import '../../models/karier.dart';
import '../../models/roadmap.dart';
import '../../models/sumber_belajar.dart';
import '../contracts/layanan_pengecualian.dart';

/// Modul perhitungan kesenjangan dan penyusunan roadmap sementara untuk Lapisan 1
/// (mode data tiruan) sesuai aturan Bagian 5 PRD.
/// Modul ini akan dihapus pada Lapisan 4 saat frontend terhubung ke API.
class HitungKesenjanganTiruan {
  HitungKesenjanganTiruan._();

  /// Menghitung persentase kesiapan (pembulatan ke bilangan bulat terdekat,
  /// setengah dibulatkan ke atas) dengan aritmetika bilangan bulat.
  static int hitungKesiapanPersen({
    required int totalMaksimum,
    required int totalKesenjangan,
  }) {
    if (totalMaksimum <= 0) return 100;
    final selisihCapaian = totalMaksimum - totalKesenjangan;
    if (selisihCapaian <= 0) return 0;
    final pembilang = 100 * selisihCapaian;
    return (pembilang * 2 + totalMaksimum) ~/ (2 * totalMaksimum);
  }

  /// Menentukan label prioritas berdasarkan selisih dan skor kesenjangan (5.2 PRD).
  static StatusPrioritas tentukanStatus({
    required int selisih,
    required int skorKesenjangan,
  }) {
    if (selisih == 0) return StatusPrioritas.terpenuhi;
    if (skorKesenjangan >= 10) return StatusPrioritas.tinggi;
    if (skorKesenjangan >= 5) return StatusPrioritas.sedang;
    return StatusPrioritas.rendah;
  }

  /// Menghitung analisis kesenjangan lengkap untuk sebuah karier (5.2 & 5.3 PRD).
  static HasilAnalisisKesenjangan hitungAnalisis({
    required int karierId,
    required String namaKarier,
    required List<KarierKeterampilan> pemetaan,
    required Map<int, int> tingkatAwalPerKeterampilan,
    Map<int, int> tingkatSelesaiTertinggiPerKeterampilan = const {},
  }) {
    var totalKesenjangan = 0;
    var totalMaksimum = 0;
    final prioritasBelajar = <ItemAnalisisKeterampilan>[];
    final sudahTerpenuhi = <ItemAnalisisKeterampilan>[];

    for (final item in pemetaan) {
      final keterampilan = item.keterampilan;
      if (keterampilan == null) continue;

      final tingkatAwal = tingkatAwalPerKeterampilan[item.keterampilanId] ?? 0;
      final tingkatSelesai =
          tingkatSelesaiTertinggiPerKeterampilan[item.keterampilanId] ?? 0;
      final tingkatSaatIni = max(tingkatAwal, tingkatSelesai);

      final selisih = max(0, item.tingkatDibutuhkan - tingkatSaatIni);
      final skor = selisih * item.bobot;

      totalKesenjangan += skor;
      totalMaksimum += item.tingkatDibutuhkan * item.bobot;

      final hasilItem = ItemAnalisisKeterampilan(
        keterampilanId: item.keterampilanId,
        namaKeterampilan: keterampilan.nama,
        kategori: keterampilan.kategori,
        jamPerTingkat: keterampilan.jamPerTingkat,
        tingkatAwal: tingkatAwal,
        tingkatSaatIni: tingkatSaatIni,
        tingkatDibutuhkan: item.tingkatDibutuhkan,
        bobot: item.bobot,
        selisih: selisih,
        skorKesenjangan: skor,
        status: tentukanStatus(selisih: selisih, skorKesenjangan: skor),
      );

      if (selisih > 0) {
        prioritasBelajar.add(hasilItem);
      } else {
        sudahTerpenuhi.add(hasilItem);
      }
    }

    // Urutan prioritas (5.3): skor_kesenjangan menurun, bobot menurun, nama menaik.
    prioritasBelajar.sort((a, b) {
      final cmpSkor = b.skorKesenjangan.compareTo(a.skorKesenjangan);
      if (cmpSkor != 0) return cmpSkor;
      final cmpBobot = b.bobot.compareTo(a.bobot);
      if (cmpBobot != 0) return cmpBobot;
      final cmpNamaLower = a.namaKeterampilan
          .toLowerCase()
          .compareTo(b.namaKeterampilan.toLowerCase());
      if (cmpNamaLower != 0) return cmpNamaLower;
      return a.namaKeterampilan.compareTo(b.namaKeterampilan);
    });

    sudahTerpenuhi.sort(
      (a, b) => a.namaKeterampilan
          .toLowerCase()
          .compareTo(b.namaKeterampilan.toLowerCase()),
    );

    final kesiapan = hitungKesiapanPersen(
      totalMaksimum: totalMaksimum,
      totalKesenjangan: totalKesenjangan,
    );

    return HasilAnalisisKesenjangan(
      karierId: karierId,
      namaKarier: namaKarier,
      kesiapanPersen: kesiapan,
      totalKesenjangan: totalKesenjangan,
      totalMaksimum: totalMaksimum,
      prioritasBelajar: prioritasBelajar,
      sudahTerpenuhi: sudahTerpenuhi,
    );
  }

  /// Menyusun roadmap mingguan berurutan sesuai aturan 5.4 PRD.
  static Roadmap susunRoadmap({
    required int roadmapId,
    required int penggunaId,
    required HasilAnalisisKesenjangan analisis,
    required int waktuBelajarPerMinggu,
    required List<SumberBelajar> semuaSumberBelajar,
    required int Function() buatIdTugas,
    DateTime? tanggalMulai,
  }) {
    if (waktuBelajarPerMinggu < BatasWaktuBelajar.minimumJam ||
        waktuBelajarPerMinggu > BatasWaktuBelajar.maksimumJam) {
      throw const LayananPengecualian(
        'Waktu belajar per minggu harus antara 5 sampai 40 jam.',
      );
    }

    if (analisis.prioritasBelajar.isEmpty) {
      throw const LayananPengecualian(
        'Seluruh keterampilan karier sudah terpenuhi, roadmap belajar tidak diperlukan.',
      );
    }

    final daftarTugas = <TugasRoadmap>[];
    var minggu = 1;
    var sisaKapasitas = waktuBelajarPerMinggu;
    var urutan = 1;

    for (final item in analisis.prioritasBelajar) {
      for (var tingkat = item.tingkatSaatIni + 1;
          tingkat <= item.tingkatDibutuhkan;
          tingkat++) {
        final estimasiJam = item.jamPerTingkat;
        if (estimasiJam > waktuBelajarPerMinggu) {
          throw LayananPengecualian(
            'Estimasi jam keterampilan ${item.namaKeterampilan} ($estimasiJam jam) melebihi waktu belajar per minggu ($waktuBelajarPerMinggu jam).',
          );
        }

        if (estimasiJam > sisaKapasitas) {
          minggu += 1;
          sisaKapasitas = waktuBelajarPerMinggu;
        }
        sisaKapasitas -= estimasiJam;

        final sumberTerkait = semuaSumberBelajar
            .where(
              (s) =>
                  s.aktif &&
                  s.keterampilanId == item.keterampilanId &&
                  s.tingkatTarget == tingkat,
            )
            .toList();

        daftarTugas.add(
          TugasRoadmap(
            id: buatIdTugas(),
            roadmapId: roadmapId,
            keterampilanId: item.keterampilanId,
            namaKeterampilan: item.namaKeterampilan,
            minggu: minggu,
            urutan: urutan++,
            tingkatTarget: tingkat,
            judul:
                'Naik ke tingkat ${TingkatKemampuan.label(tingkat)}: ${item.namaKeterampilan}',
            estimasiJam: estimasiJam,
            selesai: false,
            sumberBelajar: sumberTerkait,
          ),
        );
      }
    }

    final mulai = tanggalMulai ?? DateTime.now();
    final tanggalMulaiBersih = DateTime(mulai.year, mulai.month, mulai.day);

    return Roadmap(
      id: roadmapId,
      penggunaId: penggunaId,
      karierId: analisis.karierId,
      namaKarier: analisis.namaKarier,
      status: StatusRoadmap.aktif,
      waktuBelajarPerMinggu: waktuBelajarPerMinggu,
      tanggalMulai: tanggalMulaiBersih,
      daftarTugas: daftarTugas,
    );
  }
}
