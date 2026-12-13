const { describe, it } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const {
  hitungKesiapanPersen,
  tentukanStatusPrioritas,
  hitungAnalisisKesenjangan,
  susunTugasRoadmap,
  validasiPerubahanStatusTugas,
  hitungProgresRoadmap,
} = require('../src/hitung');

// Muat data awal Bagian 6 langsung dari db/seed.sql agar konsisten setelah aset tiruan frontend dihapus.
const isiSeedSql = fs.readFileSync(
  path.resolve(__dirname, '../../db/seed.sql'),
  'utf8'
);

function parseBlokSeed(namaTabel) {
  const polaBlok = new RegExp(
    `INSERT INTO ${namaTabel}[^;]*?VALUES\\s*([\\s\\S]*?);`,
    'i'
  );
  const hasil = isiSeedSql.match(polaBlok);
  if (!hasil) {
    throw new Error(`Blok seed untuk tabel ${namaTabel} tidak ditemukan.`);
  }
  return hasil[1];
}

const dataAwal = (() => {
  const keterampilan = [];
  const polaKeterampilan =
    /\((\d+),\s*'([^']*)',\s*'([^']*)',\s*(\d+),\s*\d+\)/g;
  for (const m of parseBlokSeed('keterampilan').matchAll(polaKeterampilan)) {
    keterampilan.push({
      id: Number(m[1]),
      nama: m[2],
      kategori: m[3],
      jam_per_tingkat: Number(m[4]),
    });
  }

  const karier = [];
  const polaKarier = /\((\d+),\s*'([^']*)',\s*'([^']*)',\s*\d+\)/g;
  for (const m of parseBlokSeed('karier').matchAll(polaKarier)) {
    karier.push({
      id: Number(m[1]),
      nama: m[2],
      deskripsi: m[3],
    });
  }

  const karier_keterampilan = [];
  const polaPemetaan = /\((\d+),\s*(\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)/g;
  for (const m of parseBlokSeed('karier_keterampilan').matchAll(polaPemetaan)) {
    karier_keterampilan.push({
      id: Number(m[1]),
      karier_id: Number(m[2]),
      keterampilan_id: Number(m[3]),
      tingkat_dibutuhkan: Number(m[4]),
      bobot: Number(m[5]),
    });
  }

  return { keterampilan, karier, karier_keterampilan };
})();

function ambilPemetaanKarier(karierId) {
  const petaKeterampilan = new Map(
    dataAwal.keterampilan.map((k) => [k.id, k])
  );
  return dataAwal.karier_keterampilan
    .filter((p) => p.karier_id === karierId)
    .map((p) => {
      const k = petaKeterampilan.get(p.keterampilan_id);
      return {
        keterampilan_id: p.keterampilan_id,
        nama: k.nama,
        kategori: k.kategori,
        jam_per_tingkat: k.jam_per_tingkat,
        tingkat_dibutuhkan: p.tingkat_dibutuhkan,
        bobot: p.bobot,
      };
    });
}

describe('Uji Unit Modul Perhitungan API (Bagian 5 PRD)', () => {
  it('memverifikasi total_maksimum kelima karier (92, 83, 91, 74, 65)', () => {
    const ekspektasi = {
      'UI/UX Designer': 92,
      'Frontend Developer': 83,
      'Data Analyst': 91,
      'Digital Marketer': 74,
      'Mobile Developer (Flutter)': 65,
    };

    for (const karier of dataAwal.karier) {
      const analisis = hitungAnalisisKesenjangan({
        karierId: karier.id,
        namaKarier: karier.nama,
        daftarPemetaan: ambilPemetaanKarier(karier.id),
        tingkatAwalMap: {},
      });
      assert.equal(analisis.total_maksimum, ekspektasi[karier.nama]);
      assert.equal(analisis.kesiapan_persen, 0);
    }
  });

  it('lulus persis contoh uji 5.7 PRD untuk UI/UX Designer dan roadmap 10 jam/minggu', () => {
    const pemetaanUiUx = ambilPemetaanKarier(1);
    const tingkatAwal = {
      1: 1, // Riset pengguna 1
      2: 2, // Wireframe dan prototipe 2
      3: 3, // Desain antarmuka visual 3
      4: 0, // Pengujian kegunaan 0
      5: 2, // HTML dan CSS 2
      20: 3, // Komunikasi dan presentasi 3
      21: 1, // Penyusunan portofolio 1
    };

    const analisis = hitungAnalisisKesenjangan({
      karierId: 1,
      namaKarier: 'UI/UX Designer',
      daftarPemetaan: pemetaanUiUx,
      tingkatAwalMap: tingkatAwal,
    });

    assert.equal(analisis.total_maksimum, 92);
    assert.equal(analisis.total_kesenjangan, 45);
    assert.equal(analisis.kesiapan_persen, 51);

    assert.deepEqual(
      analisis.prioritas_belajar.map((e) => e.nama_keterampilan),
      [
        'Pengujian kegunaan',
        'Riset pengguna',
        'Wireframe dan prototipe',
        'Penyusunan portofolio',
        'Desain antarmuka visual',
      ]
    );
    assert.deepEqual(
      analisis.prioritas_belajar.map((e) => e.skor_kesenjangan),
      [12, 10, 10, 8, 5]
    );
    assert.deepEqual(
      analisis.prioritas_belajar.map((e) => e.status),
      ['tinggi', 'tinggi', 'tinggi', 'sedang', 'sedang']
    );
    assert.deepEqual(
      analisis.sudah_terpenuhi.map((e) => e.nama_keterampilan),
      ['HTML dan CSS', 'Komunikasi dan presentasi']
    );

    const roadmap = susunTugasRoadmap({
      prioritasBelajar: analisis.prioritas_belajar,
      waktuBelajarPerMinggu: 10,
    });

    assert.equal(roadmap.jumlah_tugas, 10);
    assert.equal(roadmap.total_jam, 38);
    assert.equal(roadmap.jumlah_minggu, 5);

    const perMinggu = new Map();
    for (const t of roadmap.daftar_tugas) {
      if (!perMinggu.has(t.minggu)) perMinggu.set(t.minggu, []);
      perMinggu.get(t.minggu).push(`${t.nama_keterampilan}:${t.tingkat_target}`);
    }

    assert.deepEqual(perMinggu.get(1), [
      'Pengujian kegunaan:1',
      'Pengujian kegunaan:2',
    ]);
    assert.deepEqual(perMinggu.get(2), [
      'Pengujian kegunaan:3',
      'Riset pengguna:2',
    ]);
    assert.deepEqual(perMinggu.get(3), [
      'Riset pengguna:3',
      'Wireframe dan prototipe:3',
    ]);
    assert.deepEqual(perMinggu.get(4), [
      'Wireframe dan prototipe:4',
      'Penyusunan portofolio:2',
      'Penyusunan portofolio:3',
    ]);
    assert.deepEqual(perMinggu.get(5), ['Desain antarmuka visual:4']);
    assert.equal(
      roadmap.daftar_tugas[0].judul,
      'Naik ke tingkat Pemula: Pengujian kegunaan'
    );
  });

  it('menangani kasus tepi: semua terpenuhi, melebihi kebutuhan, waktu belajar 5 jam, dan pembulatan setengah ke atas', () => {
    // Pembulatan setengah ke atas (integer math)
    assert.equal(hitungKesiapanPersen(200, 199), 1); // 0.5 -> 1
    assert.equal(hitungKesiapanPersen(200, 101), 50); // 49.5 -> 50
    assert.equal(hitungKesiapanPersen(200, 102), 49); // 49.0 -> 49
    assert.equal(tentukanStatusPrioritas(0, 0), 'terpenuhi');
    assert.equal(tentukanStatusPrioritas(1, 3), 'rendah');

    // Semua tingkat terpenuhi & melebihi kebutuhan (tingkat 4 pada semua keterampilan)
    const pemetaanUiUx = ambilPemetaanKarier(1);
    const semuaMahir = Object.fromEntries(
      pemetaanUiUx.map((p) => [p.keterampilan_id, 4])
    );
    const analisisPenuh = hitungAnalisisKesenjangan({
      karierId: 1,
      namaKarier: 'UI/UX Designer',
      daftarPemetaan: pemetaanUiUx,
      tingkatAwalMap: semuaMahir,
    });
    assert.equal(analisisPenuh.total_kesenjangan, 0);
    assert.equal(analisisPenuh.kesiapan_persen, 100);
    assert.equal(analisisPenuh.prioritas_belajar.length, 0);
    for (const item of analisisPenuh.sudah_terpenuhi) {
      assert.equal(item.selisih, 0);
      assert.equal(item.skor_kesenjangan, 0);
    }

    assert.throws(
      () =>
        susunTugasRoadmap({
          prioritasBelajar: analisisPenuh.prioritas_belajar,
          waktuBelajarPerMinggu: 10,
        }),
      /sudah terpenuhi/
    );

    // Waktu belajar 5 jam per minggu: tugas 5 jam tepat muat dalam 1 minggu
    const pemetaanMobile = ambilPemetaanKarier(5); // Dart dan Flutter (id 10) = 5 jam/tingkat
    const tingkatMobile = Object.fromEntries(
      pemetaanMobile.map((p) => [
        p.keterampilan_id,
        p.keterampilan_id === 10 ? 2 : p.tingkat_dibutuhkan,
      ])
    );
    const analisisMobile = hitungAnalisisKesenjangan({
      karierId: 5,
      namaKarier: 'Mobile Developer (Flutter)',
      daftarPemetaan: pemetaanMobile,
      tingkatAwalMap: tingkatMobile,
    });
    const roadmap5Jam = susunTugasRoadmap({
      prioritasBelajar: analisisMobile.prioritas_belajar,
      waktuBelajarPerMinggu: 5,
    });
    assert.equal(roadmap5Jam.jumlah_tugas, 2);
    assert.equal(roadmap5Jam.total_jam, 10);
    assert.equal(roadmap5Jam.jumlah_minggu, 2);
    assert.equal(roadmap5Jam.daftar_tugas[0].minggu, 1);
    assert.equal(roadmap5Jam.daftar_tugas[1].minggu, 2);

    // Waktu belajar di luar 5..40 ditolak
    assert.throws(
      () =>
        susunTugasRoadmap({
          prioritasBelajar: analisisMobile.prioritas_belajar,
          waktuBelajarPerMinggu: 4,
        }),
      /5 sampai 40/
    );
  });

  it('memvalidasi urutan wajib penyelesaian/pembatalan tugas dan progres pembulatan ke bawah', () => {
    const tugas = [
      { id: 1, keterampilan_id: 4, tingkat_target: 1, selesai: false },
      { id: 2, keterampilan_id: 4, tingkat_target: 2, selesai: false },
      { id: 3, keterampilan_id: 4, tingkat_target: 3, selesai: false },
    ];

    assert.equal(
      validasiPerubahanStatusTugas(tugas, tugas[1], true).valid,
      false
    );
    assert.equal(
      validasiPerubahanStatusTugas(tugas, tugas[0], true).valid,
      true
    );

    tugas[0].selesai = true;
    tugas[1].selesai = true;
    assert.equal(hitungProgresRoadmap(tugas), 66); // floor(200 / 3) = 66

    // Tidak boleh membatalkan tingkat 1 saat tingkat 2 masih selesai
    assert.equal(
      validasiPerubahanStatusTugas(tugas, tugas[0], false).valid,
      false
    );
    assert.equal(
      validasiPerubahanStatusTugas(tugas, tugas[1], false).valid,
      true
    );
  });
});
