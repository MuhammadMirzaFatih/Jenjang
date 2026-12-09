import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:jenjang/models/analisis.dart';
import 'package:jenjang/models/bukti_kompetensi.dart';
import 'package:jenjang/models/penilaian.dart';
import 'package:jenjang/models/roadmap.dart';
import 'package:jenjang/services/contracts/layanan_pengecualian.dart';
import 'package:jenjang/services/tiruan/hitung_kesenjangan_tiruan.dart';
import 'package:jenjang/services/tiruan/layanan_admin_tiruan.dart';
import 'package:jenjang/services/tiruan/layanan_akun_tiruan.dart';
import 'package:jenjang/services/tiruan/layanan_bukti_tiruan.dart';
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

  test('Aturan 5.5 & 5.6: urutan wajib tugas, pembatalan, progres, kesiapan naik, dan riwayat', () async {
    final penyimpanan = buatPenyimpanan();
    final layananAkun = LayananAkunTiruan(penyimpanan);
    final layananRoadmap = LayananRoadmapTiruan(penyimpanan);

    await layananAkun.masuk(
      email: 'pengguna@jenjang.test',
      kataSandi: 'Pengguna12345',
    );
    final roadmap = await layananRoadmap.buatRoadmap();
    final tugasPengujian1 = roadmap.daftarTugas[0]; // Pengujian kegunaan tingkat 1
    final tugasPengujian2 = roadmap.daftarTugas[1]; // Pengujian kegunaan tingkat 2

    // Tidak boleh menyelesaikan tingkat 2 sebelum tingkat 1 selesai.
    await expectLater(
      layananRoadmap.tandaiTugasSelesai(tugasPengujian2.id, true),
      throwsA(isA<LayananPengecualian>()),
    );

    // Selesaikan tingkat 1 lalu tingkat 2 secara berurutan.
    var terbaru = await layananRoadmap.tandaiTugasSelesai(tugasPengujian1.id, true);
    expect(terbaru.progresPersen, 10); // floor(100 * 1 / 10) = 10
    expect(terbaru.langkahBerikutnya?.id, tugasPengujian2.id);

    terbaru = await layananRoadmap.tandaiTugasSelesai(tugasPengujian2.id, true);
    expect(terbaru.progresPersen, 20);
    final analisisSetelah2 = await layananRoadmap.ambilAnalisisKesenjangan();
    // Pengujian kegunaan naik dari 0 -> 2 (selisih turun 2 * bobot 4 = 8; kesenjangan 45 -> 37; kesiapan 55/92 -> 60%)
    expect(analisisSetelah2.totalKesenjangan, 37);
    expect(analisisSetelah2.kesiapanPersen, 60);

    // Tidak boleh membatalkan tingkat 1 saat tingkat 2 masih selesai.
    await expectLater(
      layananRoadmap.tandaiTugasSelesai(tugasPengujian1.id, false),
      throwsA(isA<LayananPengecualian>()),
    );

    // Batalkan tingkat 2 dulu, baru tingkat 1 diperbolehkan.
    terbaru = await layananRoadmap.tandaiTugasSelesai(tugasPengujian2.id, false);
    terbaru = await layananRoadmap.tandaiTugasSelesai(tugasPengujian1.id, false);
    expect(terbaru.progresPersen, 0);

    // Riwayat kesiapan tercatat: 1 awal + 4 aksi toggle = 5 baris.
    final riwayat = await layananRoadmap.ambilRiwayatKesiapan();
    expect(riwayat.length, 5);
    expect(riwayat.first.kesiapanPersen, 51);
  });

  test('Fitur 7: tambah, validasi tautan, ubah, dan hapus bukti kompetensi', () async {
    final penyimpanan = buatPenyimpanan();
    final layananAkun = LayananAkunTiruan(penyimpanan);
    final layananRoadmap = LayananRoadmapTiruan(penyimpanan);
    final layananBukti = LayananBuktiTiruan(penyimpanan);

    await layananAkun.masuk(
      email: 'pengguna@jenjang.test',
      kataSandi: 'Pengguna12345',
    );
    final roadmap = await layananRoadmap.buatRoadmap();
    final tugasId = roadmap.daftarTugas.first.id;

    // Tautan tidak valid ditolak.
    await expectLater(
      layananBukti.tambahBukti(
        tugasRoadmapId: tugasId,
        jenis: JenisBukti.proyek,
        judul: 'Proyek Salah',
        tautan: 'bukan-url',
        catatan: '',
      ),
      throwsA(isA<LayananPengecualian>()),
    );

    final bukti = await layananBukti.tambahBukti(
      tugasRoadmapId: tugasId,
      jenis: JenisBukti.proyek,
      judul: 'Laporan Uji Kegunaan',
      tautan: 'https://github.com/contoh/laporan-ux',
      catatan: 'Pengujian 5 pengguna',
    );
    expect(bukti.namaKeterampilan, 'Pengujian kegunaan');
    expect((await layananBukti.ambilSemuaBukti()).length, 1);

    final diubah = await layananBukti.ubahBukti(
      id: bukti.id,
      jenis: JenisBukti.sertifikat,
      judul: 'Sertifikat UX Testing',
      tautan: 'https://example.com/sertifikat',
      catatan: 'Lulus',
    );
    expect(diubah.jenis, JenisBukti.sertifikat);
    expect(diubah.judul, 'Sertifikat UX Testing');

    await layananBukti.hapusBukti(bukti.id);
    expect(await layananBukti.ambilSemuaBukti(), isEmpty);
  });

  test('Fitur 9 & 10: admin ubah bobot memengaruhi analisis baru tanpa ubah roadmap tersimpan, blokir hapus dipakai, dan profil', () async {
    final penyimpanan = buatPenyimpanan();
    final layananAkun = LayananAkunTiruan(penyimpanan);
    final layananRoadmap = LayananRoadmapTiruan(penyimpanan);
    final layananAdmin = LayananAdminTiruan(penyimpanan);

    // Pengguna A membuat roadmap lebih dulu (10 tugas, 38 jam).
    await layananAkun.masuk(
      email: 'pengguna@jenjang.test',
      kataSandi: 'Pengguna12345',
    );
    final roadmapAwal = await layananRoadmap.buatRoadmap();
    expect(roadmapAwal.jumlahTugas, 10);

    // Ubah nama & ganti kata sandi pengguna.
    final diperbarui = await layananAkun.ubahNama('Budi Baru');
    expect(diperbarui.nama, 'Budi Baru');
    await layananAkun.gantiKataSandi(
      kataSandiLama: 'Pengguna12345',
      kataSandiBaru: 'SandiBaru123',
    );
    await layananAkun.keluar();

    // Masuk kembali memakai kata sandi baru.
    final masukLagi = await layananAkun.masuk(
      email: 'pengguna@jenjang.test',
      kataSandi: 'SandiBaru123',
    );
    expect(masukLagi.nama, 'Budi Baru');
    await layananAkun.keluar();

    // Admin masuk, mencoba menghapus pemetaan yang sedang dipakai pengguna (harus ditolak).
    await layananAkun.masuk(
      email: 'admin@jenjang.test',
      kataSandi: 'Admin12345',
    );
    final pemetaanUiUx = await layananAdmin.ambilPemetaanKarier(1);
    await expectLater(
      layananAdmin.hapusPemetaan(pemetaanUiUx.first.id),
      throwsA(isA<LayananPengecualian>()),
    );

    // Admin mengubah bobot & kebutuhan pada salah satu pemetaan UI/UX Designer (Riset pengguna: tingkat 4, bobot 5).
    final pemetaanRiset = pemetaanUiUx.firstWhere((p) => p.keterampilanId == 1);
    await layananAdmin.simpanPemetaan(
      id: pemetaanRiset.id,
      karierId: 1,
      keterampilanId: 1,
      tingkatDibutuhkan: 4,
      bobot: 5,
    );
    await layananAkun.keluar();

    // Pengguna A masuk kembali: roadmap lama tetap 10 tugas, analisis baru berubah (totalMaksimum 92 -> 97).
    await layananAkun.masuk(
      email: 'pengguna@jenjang.test',
      kataSandi: 'SandiBaru123',
    );
    final roadmapTersimpan = await layananRoadmap.ambilRoadmapAktif();
    expect(roadmapTersimpan?.jumlahTugas, 10);
    final analisisSetelah = await layananRoadmap.ambilAnalisisKesenjangan();
    expect(analisisSetelah.totalMaksimum, 97);
  });
}
