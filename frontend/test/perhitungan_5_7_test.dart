import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:jenjang/models/analisis.dart';
import 'package:jenjang/models/penilaian.dart';
import 'package:jenjang/models/roadmap.dart';
import 'package:jenjang/services/contracts/layanan_pengecualian.dart';
import 'package:jenjang/services/tiruan/hitung_kesenjangan_tiruan.dart';
import 'package:jenjang/services/tiruan/layanan_akun_tiruan.dart';
import 'package:jenjang/services/tiruan/layanan_karier_tiruan.dart';
import 'package:jenjang/services/tiruan/layanan_penilaian_tiruan.dart';
import 'package:jenjang/services/tiruan/layanan_roadmap_tiruan.dart';
import 'package:jenjang/services/tiruan/penyimpanan_tiruan.dart';

void main() {
  final isiJsonAwal = File('assets/data/data_awal.json').readAsStringSync();

  PenyimpananTiruan buatPenyimpanan() {
    final penyimpanan = PenyimpananTiruan();
    penyimpanan.muatDariJsonString(isiJsonAwal);
    return penyimpanan;
  }

  test('Contoh uji 5.7 PRD: analisis dan roadmap UI/UX Designer Pengguna A', () async {
    final penyimpanan = buatPenyimpanan();
    final layananAkun = LayananAkunTiruan(penyimpanan);
    final layananRoadmap = LayananRoadmapTiruan(penyimpanan);

    await layananAkun.masuk(
      email: 'pengguna@jenjang.test',
      kataSandi: 'Pengguna12345',
    );

    final analisis = await layananRoadmap.ambilAnalisisKesenjangan();
    expect(analisis.namaKarier, 'UI/UX Designer');
    expect(analisis.totalMaksimum, 92);
    expect(analisis.totalKesenjangan, 45);
    expect(analisis.kesiapanPersen, 51);

    // Urutan prioritas (5.3 & 5.7 PRD)
    expect(
      analisis.prioritasBelajar.map((e) => e.namaKeterampilan).toList(),
      [
        'Pengujian kegunaan',
        'Riset pengguna',
        'Wireframe dan prototipe',
        'Penyusunan portofolio',
        'Desain antarmuka visual',
      ],
    );
    expect(
      analisis.prioritasBelajar.map((e) => e.skorKesenjangan).toList(),
      [12, 10, 10, 8, 5],
    );
    expect(
      analisis.prioritasBelajar.map((e) => e.status).toList(),
      [
        StatusPrioritas.tinggi,
        StatusPrioritas.tinggi,
        StatusPrioritas.tinggi,
        StatusPrioritas.sedang,
        StatusPrioritas.sedang,
      ],
    );

    // Keterampilan terpenuhi terpisah
    expect(
      analisis.sudahTerpenuhi.map((e) => e.namaKeterampilan).toList(),
      ['HTML dan CSS', 'Komunikasi dan presentasi'],
    );
    expect(
      analisis.sudahTerpenuhi.every((e) => e.status == StatusPrioritas.terpenuhi),
      isTrue,
    );

    // Susun roadmap dengan waktu belajar 10 jam/minggu
    final roadmap = await layananRoadmap.buatRoadmap();
    expect(roadmap.jumlahTugas, 10);
    expect(roadmap.totalJam, 38);
    expect(roadmap.jumlahMinggu, 5);
    expect(roadmap.status, StatusRoadmap.aktif);

    final tugasPerMinggu = <int, List<String>>{};
    for (final tugas in roadmap.daftarTugas) {
      tugasPerMinggu
          .putIfAbsent(tugas.minggu, () => [])
          .add('${tugas.namaKeterampilan}:${tugas.tingkatTarget}');
      expect(tugas.sumberBelajar, isNotEmpty);
    }

    expect(tugasPerMinggu[1], ['Pengujian kegunaan:1', 'Pengujian kegunaan:2']);
    expect(tugasPerMinggu[2], ['Pengujian kegunaan:3', 'Riset pengguna:2']);
    expect(tugasPerMinggu[3], ['Riset pengguna:3', 'Wireframe dan prototipe:3']);
    expect(tugasPerMinggu[4], [
      'Wireframe dan prototipe:4',
      'Penyusunan portofolio:2',
      'Penyusunan portofolio:3',
    ]);
    expect(tugasPerMinggu[5], ['Desain antarmuka visual:4']);

    // Membuat ulang roadmap mengarsipkan yang lama dan menjaga hanya 1 roadmap aktif.
    final roadmapBaru = await layananRoadmap.buatUlangRoadmap();
    expect(roadmapBaru.id, isNot(roadmap.id));
    expect(roadmapBaru.status, StatusRoadmap.aktif);
    final arsip = await layananRoadmap.ambilArsipRoadmap();
    expect(arsip.length, 1);
    expect(arsip.first.id, roadmap.id);
    expect(arsip.first.status, StatusRoadmap.arsip);
  });

  test('Total maksimum kelima karier sesuai bagian 6.2 PRD', () {
    final penyimpanan = buatPenyimpanan();
    final ekspektasi = {
      'UI/UX Designer': 92,
      'Frontend Developer': 83,
      'Data Analyst': 91,
      'Digital Marketer': 74,
      'Mobile Developer (Flutter)': 65,
    };

    for (final karier in penyimpanan.daftarKarier) {
      final pemetaan = penyimpanan.daftarPemetaan
          .where((p) => p.karierId == karier.id)
          .toList();
      final hasil = HitungKesenjanganTiruan.hitungAnalisis(
        karierId: karier.id,
        namaKarier: karier.nama,
        pemetaan: pemetaan,
        tingkatAwalPerKeterampilan: const {},
      );
      expect(hasil.totalMaksimum, ekspektasi[karier.nama]);
      expect(hasil.kesiapanPersen, 0);
    }
  });

  test('Kasus tepi: semua tingkat terpenuhi dan melebihi kebutuhan', () async {
    final penyimpanan = buatPenyimpanan();
    final layananAkun = LayananAkunTiruan(penyimpanan);
    final layananKarier = LayananKarierTiruan(penyimpanan);
    final layananPenilaian = LayananPenilaianTiruan(penyimpanan);
    final layananRoadmap = LayananRoadmapTiruan(penyimpanan);

    await layananAkun.masuk(
      email: 'baru@jenjang.test',
      kataSandi: 'Pengguna12345',
    );
    await layananKarier.pilihTargetKarier(1); // UI/UX Designer

    final pemetaan =
        penyimpanan.daftarPemetaan.where((p) => p.karierId == 1).toList();
    // Beri nilai tingkat 4 (melebihi kebutuhan beberapa keterampilan).
    await layananPenilaian.simpanPenilaian(
      daftarPenilaian: pemetaan
          .map(
            (p) => PenilaianKeterampilan(
              keterampilanId: p.keterampilanId,
              tingkat: 4,
            ),
          )
          .toList(),
      waktuBelajarPerMinggu: 10,
    );

    final analisis = await layananRoadmap.ambilAnalisisKesenjangan();
    expect(analisis.totalKesenjangan, 0);
    expect(analisis.kesiapanPersen, 100);
    expect(analisis.prioritasBelajar, isEmpty);
    expect(analisis.sudahTerpenuhi.length, pemetaan.length);
    for (final item in analisis.sudahTerpenuhi) {
      expect(item.selisih, 0);
      expect(item.skorKesenjangan, 0);
    }

    await expectLater(
      layananRoadmap.buatRoadmap(),
      throwsA(isA<LayananPengecualian>()),
    );
    expect(await layananRoadmap.ambilRoadmapAktif(), isNull);
  });

  test('Kasus tepi: waktu belajar 5 jam/minggu untuk tugas 5 jam dan pembulatan setengah ke atas', () async {
    // Uji pembulatan integer half-up:
    expect(
      HitungKesenjanganTiruan.hitungKesiapanPersen(
        totalMaksimum: 200,
        totalKesenjangan: 199,
      ),
      1, // 100 * 1 / 200 = 0.5 -> 1
    );
    expect(
      HitungKesenjanganTiruan.hitungKesiapanPersen(
        totalMaksimum: 200,
        totalKesenjangan: 101,
      ),
      50, // 100 * 99 / 200 = 49.5 -> 50
    );

    final penyimpanan = buatPenyimpanan();
    final layananAkun = LayananAkunTiruan(penyimpanan);
    final layananKarier = LayananKarierTiruan(penyimpanan);
    final layananPenilaian = LayananPenilaianTiruan(penyimpanan);
    final layananRoadmap = LayananRoadmapTiruan(penyimpanan);

    await layananAkun.masuk(
      email: 'baru@jenjang.test',
      kataSandi: 'Pengguna12345',
    );
    // Pilih Mobile Developer (Flutter) yang memiliki Dart dan Flutter (jam_per_tingkat = 5)
    await layananKarier.pilihTargetKarier(5);
    final pemetaan =
        penyimpanan.daftarPemetaan.where((p) => p.karierId == 5).toList();

    // Set semua keterampilan terpenuhi kecuali Dart dan Flutter (id 10) di tingkat 2 -> butuh tingkat 3 & 4 (masing-masing 5 jam)
    await layananPenilaian.simpanPenilaian(
      daftarPenilaian: pemetaan
          .map(
            (p) => PenilaianKeterampilan(
              keterampilanId: p.keterampilanId,
              tingkat: p.keterampilanId == 10 ? 2 : p.tingkatDibutuhkan,
            ),
          )
          .toList(),
      waktuBelajarPerMinggu: 5,
    );

    final roadmap = await layananRoadmap.buatRoadmap();
    expect(roadmap.jumlahTugas, 2);
    expect(roadmap.totalJam, 10);
    expect(roadmap.jumlahMinggu, 2);
    expect(roadmap.daftarTugas[0].minggu, 1);
    expect(roadmap.daftarTugas[0].estimasiJam, 5);
    expect(roadmap.daftarTugas[1].minggu, 2);
    expect(roadmap.daftarTugas[1].estimasiJam, 5);
  });
}
