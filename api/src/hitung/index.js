/**
 * Modul perhitungan kesenjangan, prioritas belajar, dan penyusunan roadmap mingguan
 * sesuai Bagian 5 PRD Aplikasi Jenjang.
 *
 * Seluruh fungsi di modul ini bersifat murni (pure functions) dan terpisah dari rute Express.
 */

const NAMA_TINGKAT = {
  0: 'Belum tahu',
  1: 'Pemula',
  2: 'Dasar',
  3: 'Menengah',
  4: 'Mahir',
};

/**
 * Mengembalikan label bahasa Indonesia untuk skala tingkat kemampuan 0-4.
 */
function labelTingkat(tingkat) {
  return NAMA_TINGKAT[tingkat] || 'Tidak diketahui';
}

/**
 * Menghitung persentase kesiapan karier (0..100) dengan pembulatan ke bilangan
 * bulat terdekat (setengah dibulatkan ke atas) menggunakan aritmetika bilangan bulat.
 */
function hitungKesiapanPersen(totalMaksimum, totalKesenjangan) {
  if (totalMaksimum <= 0) return 100;
  const capaian = totalMaksimum - totalKesenjangan;
  if (capaian <= 0) return 0;
  const pembilang = 100 * capaian;
  return Math.floor((pembilang * 2 + totalMaksimum) / (2 * totalMaksimum));
}

/**
 * Menentukan status/label prioritas keterampilan sesuai aturan 5.2 PRD:
 * - "terpenuhi" jika selisih = 0
 * - "tinggi" jika skor >= 10
 * - "sedang" jika skor 5..9
 * - "rendah" jika skor 1..4
 */
function tentukanStatusPrioritas(selisih, skorKesenjangan) {
  if (selisih === 0) return 'terpenuhi';
  if (skorKesenjangan >= 10) return 'tinggi';
  if (skorKesenjangan >= 5) return 'sedang';
  return 'rendah';
}

/**
 * Menghitung analisis kesenjangan lengkap untuk sebuah karier (5.2 & 5.3 PRD).
 *
 * @param {Object} params
 * @param {number} params.karierId
 * @param {string} params.namaKarier
 * @param {Array<Object>} params.daftarPemetaan - item dengan { keterampilan_id, nama, kategori, jam_per_tingkat, tingkat_dibutuhkan, bobot }
 * @param {Map<number, number>|Object} params.tingkatAwalMap - penilaian awal pengguna
 * @param {Map<number, number>|Object} [params.tingkatSelesaiMap] - tingkat tertinggi tugas selesai pada roadmap aktif
 */
function hitungAnalisisKesenjangan({
  karierId,
  namaKarier,
  daftarPemetaan,
  tingkatAwalMap = {},
  tingkatSelesaiMap = {},
}) {
  const bacaMap = (sumber, kunci) => {
    if (sumber instanceof Map) return sumber.get(kunci) ?? 0;
    return sumber[kunci] ?? 0;
  };

  let totalKesenjangan = 0;
  let totalMaksimum = 0;
  const prioritasBelajar = [];
  const sudahTerpenuhi = [];

  for (const item of daftarPemetaan) {
    const tingkatAwal = Number(bacaMap(tingkatAwalMap, item.keterampilan_id));
    const tingkatSelesai = Number(bacaMap(tingkatSelesaiMap, item.keterampilan_id));
    // Aturan 5.5: tingkat_saat_ini = maksimum(penilaian awal, tingkat tertinggi tugas selesai)
    const tingkatSaatIni = Math.max(tingkatAwal, tingkatSelesai);

    // Aturan 5.2: selisih = max(0, tingkat_dibutuhkan - tingkat_saat_ini), tidak pernah negatif
    const selisih = Math.max(0, item.tingkat_dibutuhkan - tingkatSaatIni);
    const skorKesenjangan = selisih * item.bobot;

    totalKesenjangan += skorKesenjangan;
    totalMaksimum += item.tingkat_dibutuhkan * item.bobot;

    const hasilItem = {
      keterampilan_id: item.keterampilan_id,
      nama_keterampilan: item.nama,
      kategori: item.kategori,
      jam_per_tingkat: item.jam_per_tingkat,
      tingkat_awal: tingkatAwal,
      tingkat_saat_ini: tingkatSaatIni,
      tingkat_dibutuhkan: item.tingkat_dibutuhkan,
      bobot: item.bobot,
      selisih,
      skor_kesenjangan: skorKesenjangan,
      status: tentukanStatusPrioritas(selisih, skorKesenjangan),
    };

    if (selisih > 0) {
      prioritasBelajar.push(hasilItem);
    } else {
      sudahTerpenuhi.push(hasilItem);
    }
  }

  // Aturan 5.3: (1) skor_kesenjangan menurun, (2) bobot menurun, (3) nama menaik secara abjad
  prioritasBelajar.sort((a, b) => {
    if (b.skor_kesenjangan !== a.skor_kesenjangan) {
      return b.skor_kesenjangan - a.skor_kesenjangan;
    }
    if (b.bobot !== a.bobot) {
      return b.bobot - a.bobot;
    }
    const lowerA = a.nama_keterampilan.toLowerCase();
    const lowerB = b.nama_keterampilan.toLowerCase();
    if (lowerA < lowerB) return -1;
    if (lowerA > lowerB) return 1;
    return a.nama_keterampilan.localeCompare(b.nama_keterampilan);
  });

  sudahTerpenuhi.sort((a, b) => {
    const lowerA = a.nama_keterampilan.toLowerCase();
    const lowerB = b.nama_keterampilan.toLowerCase();
    if (lowerA < lowerB) return -1;
    if (lowerA > lowerB) return 1;
    return a.nama_keterampilan.localeCompare(b.nama_keterampilan);
  });

  return {
    karier_id: karierId,
    nama_karier: namaKarier,
    kesiapan_persen: hitungKesiapanPersen(totalMaksimum, totalKesenjangan),
    total_kesenjangan: totalKesenjangan,
    total_maksimum: totalMaksimum,
    prioritas_belajar: prioritasBelajar,
    sudah_terpenuhi: sudahTerpenuhi,
  };
}

/**
 * Menyusun daftar tugas roadmap mingguan sesuai aturan 5.4 PRD.
 * Tidak memecah tugas dan tidak menukar urutan prioritas walaupun ada sisa ruang minggu.
 */
function susunTugasRoadmap({ prioritasBelajar, waktuBelajarPerMinggu }) {
  if (
    !Number.isInteger(waktuBelajarPerMinggu) ||
    waktuBelajarPerMinggu < 5 ||
    waktuBelajarPerMinggu > 40
  ) {
    throw new Error('Waktu belajar per minggu wajib antara 5 sampai 40 jam.');
  }

  if (!Array.isArray(prioritasBelajar) || prioritasBelajar.length === 0) {
    throw new Error(
      'Seluruh keterampilan karier sudah terpenuhi, roadmap belajar tidak diperlukan.'
    );
  }

  const daftarTugas = [];
  let minggu = 1;
  let sisaKapasitas = waktuBelajarPerMinggu;
  let urutan = 1;

  for (const item of prioritasBelajar) {
    for (
      let tingkat = item.tingkat_saat_ini + 1;
      tingkat <= item.tingkat_dibutuhkan;
      tingkat++
    ) {
      const estimasiJam = item.jam_per_tingkat;
      if (estimasiJam > waktuBelajarPerMinggu) {
        throw new Error(
          `Estimasi jam keterampilan ${item.nama_keterampilan} (${estimasiJam} jam) melebihi waktu belajar per minggu.`
        );
      }

      if (estimasiJam > sisaKapasitas) {
        minggu += 1;
        sisaKapasitas = waktuBelajarPerMinggu;
      }
      sisaKapasitas -= estimasiJam;

      daftarTugas.push({
        keterampilan_id: item.keterampilan_id,
        nama_keterampilan: item.nama_keterampilan,
        minggu,
        urutan: urutan++,
        tingkat_target: tingkat,
        judul: `Naik ke tingkat ${labelTingkat(tingkat)}: ${item.nama_keterampilan}`,
        estimasi_jam: estimasiJam,
      });
    }
  }

  const totalJam = daftarTugas.reduce((acc, t) => acc + t.estimasi_jam, 0);
  const jumlahMinggu = daftarTugas.length > 0 ? daftarTugas[daftarTugas.length - 1].minggu : 0;

  return {
    daftar_tugas: daftarTugas,
    jumlah_tugas: daftarTugas.length,
    total_jam: totalJam,
    jumlah_minggu: jumlahMinggu,
  };
}

/**
 * Memvalidasi aturan urutan penyelesaian atau pembatalan tugas (5.5 PRD).
 * Mengembalikan { valid: true } atau { valid: false, pesan: '...' }.
 */
function validasiPerubahanStatusTugas(semuaTugasRoadmap, targetTugas, selesai) {
  if (selesai) {
    const adaSebelumnyaBelumSelesai = semuaTugasRoadmap.some(
      (t) =>
        t.keterampilan_id === targetTugas.keterampilan_id &&
        t.tingkat_target < targetTugas.tingkat_target &&
        !t.selesai
    );
    if (adaSebelumnyaBelumSelesai) {
      return {
        valid: false,
        pesan:
          'Selesaikan tugas tingkat sebelumnya pada keterampilan ini terlebih dahulu.',
      };
    }
  } else {
    const adaSesudahnyaMasihSelesai = semuaTugasRoadmap.some(
      (t) =>
        t.keterampilan_id === targetTugas.keterampilan_id &&
        t.tingkat_target > targetTugas.tingkat_target &&
        Boolean(t.selesai)
    );
    if (adaSesudahnyaMasihSelesai) {
      return {
        valid: false,
        pesan:
          'Batalkan tanda selesai pada tugas tingkat lebih tinggi terlebih dahulu.',
      };
    }
  }
  return { valid: true };
}

/**
 * Menghitung progres roadmap (pembulatan ke bawah dari 100 x tugas selesai / jumlah tugas).
 */
function hitungProgresRoadmap(daftarTugas) {
  if (!Array.isArray(daftarTugas) || daftarTugas.length === 0) return 0;
  const selesai = daftarTugas.filter((t) => Boolean(t.selesai)).length;
  return Math.floor((100 * selesai) / daftarTugas.length);
}

module.exports = {
  NAMA_TINGKAT,
  labelTingkat,
  hitungKesiapanPersen,
  tentukanStatusPrioritas,
  hitungAnalisisKesenjangan,
  susunTugasRoadmap,
  validasiPerubahanStatusTugas,
  hitungProgresRoadmap,
};
