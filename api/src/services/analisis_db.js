const { ApiError } = require('../middleware/error');
const { hitungAnalisisKesenjangan, hitungProgresRoadmap } = require('../hitung');

/**
 * Mengubah nilai DATE MySQL menjadi string YYYY-MM-DD tanpa pergeseran zona waktu.
 */
function formatTanggalSql(nilai) {
  if (!nilai) return null;
  if (typeof nilai === 'string') return nilai.slice(0, 10);
  const tahun = nilai.getFullYear();
  const bulan = String(nilai.getMonth() + 1).padStart(2, '0');
  const tanggal = String(nilai.getDate()).padStart(2, '0');
  return `${tahun}-${bulan}-${tanggal}`;
}

/**
 * Mengambil data target aktif, pemetaan keterampilan aktif, penilaian awal,
 * serta tugas selesai dari basis data lalu menghitung analisis kesenjangan via modul hitung.
 */
async function hitungAnalisisDariDb(db, penggunaId, { wajibLengkap = true } = {}) {
  const [targetRows] = await db.query(
    `SELECT tkp.id, tkp.karier_id, tkp.waktu_belajar_per_minggu, k.nama AS nama_karier
     FROM target_karier_pengguna tkp
     JOIN karier k ON k.id = tkp.karier_id
     WHERE tkp.pengguna_id = ? AND tkp.aktif = 1
     ORDER BY tkp.id DESC
     LIMIT 1`,
    [penggunaId]
  );

  if (targetRows.length === 0) {
    throw new ApiError(400, 'Pilih target karier terlebih dahulu.');
  }
  const target = targetRows[0];

  const [daftarPemetaan] = await db.query(
    `SELECT kk.keterampilan_id, kk.tingkat_dibutuhkan, kk.bobot,
            kt.nama, kt.kategori, kt.jam_per_tingkat
     FROM karier_keterampilan kk
     JOIN keterampilan kt ON kt.id = kk.keterampilan_id
     WHERE kk.karier_id = ? AND kt.aktif = 1
     ORDER BY kk.id ASC`,
    [target.karier_id]
  );

  const [penilaianRows] = await db.query(
    `SELECT keterampilan_id, tingkat
     FROM penilaian_keterampilan
     WHERE pengguna_id = ?`,
    [penggunaId]
  );
  const tingkatAwalMap = new Map(
    penilaianRows.map((r) => [r.keterampilan_id, r.tingkat])
  );

  if (wajibLengkap) {
    if (target.waktu_belajar_per_minggu == null) {
      throw new ApiError(
        400,
        'Isi waktu belajar per minggu dan penilaian keterampilan terlebih dahulu.'
      );
    }
    for (const item of daftarPemetaan) {
      if (!tingkatAwalMap.has(item.keterampilan_id)) {
        throw new ApiError(
          400,
          'Semua keterampilan pada target karier aktif wajib dinilai terlebih dahulu sebelum melihat analisis.'
        );
      }
    }
  }

  // Ambil tingkat tertinggi tugas yang sudah selesai pada roadmap aktif untuk karier ini.
  const [selesaiRows] = await db.query(
    `SELECT tr.keterampilan_id, MAX(tr.tingkat_target) AS tingkat_tertinggi
     FROM roadmap r
     JOIN tugas_roadmap tr ON tr.roadmap_id = r.id
     WHERE r.pengguna_id = ? AND r.karier_id = ? AND r.status = 'aktif' AND tr.selesai = 1
     GROUP BY tr.keterampilan_id`,
    [penggunaId, target.karier_id]
  );
  const tingkatSelesaiMap = new Map(
    selesaiRows.map((r) => [r.keterampilan_id, Number(r.tingkat_tertinggi)])
  );

  const analisis = hitungAnalisisKesenjangan({
    karierId: target.karier_id,
    namaKarier: target.nama_karier,
    daftarPemetaan,
    tingkatAwalMap,
    tingkatSelesaiMap,
  });

  return { target, analisis };
}

/**
 * Memuat struktur lengkap satu roadmap beserta daftar tugas dan sumber belajar aktif.
 */
async function muatRoadmapLengkap(db, roadmapRow) {
  const [tugasRows] = await db.query(
    `SELECT tr.id, tr.roadmap_id, tr.keterampilan_id, kt.nama AS nama_keterampilan,
            tr.minggu, tr.urutan, tr.tingkat_target, tr.judul, tr.estimasi_jam,
            tr.selesai, tr.waktu_selesai
     FROM tugas_roadmap tr
     JOIN keterampilan kt ON kt.id = tr.keterampilan_id
     WHERE tr.roadmap_id = ?
     ORDER BY tr.urutan ASC`,
    [roadmapRow.id]
  );

  const keterampilanIds = [...new Set(tugasRows.map((t) => t.keterampilan_id))];
  const sumberMap = new Map();

  if (keterampilanIds.length > 0) {
    const [sumberRows] = await db.query(
      `SELECT id, keterampilan_id, tingkat_target, judul, tipe, tautan, perlu_diverifikasi, aktif
       FROM sumber_belajar
       WHERE aktif = 1 AND keterampilan_id IN (?)
       ORDER BY id ASC`,
      [keterampilanIds]
    );
    for (const s of sumberRows) {
      const kunci = `${s.keterampilan_id}:${s.tingkat_target}`;
      if (!sumberMap.has(kunci)) sumberMap.set(kunci, []);
      sumberMap.get(kunci).push({
        id: s.id,
        keterampilan_id: s.keterampilan_id,
        tingkat_target: s.tingkat_target,
        judul: s.judul,
        tipe: s.tipe,
        tautan: s.tautan,
        perlu_diverifikasi: Boolean(s.perlu_diverifikasi),
        aktif: Boolean(s.aktif),
      });
    }
  }

  const daftarTugas = tugasRows.map((t) => ({
    id: t.id,
    roadmap_id: t.roadmap_id,
    keterampilan_id: t.keterampilan_id,
    nama_keterampilan: t.nama_keterampilan,
    minggu: t.minggu,
    urutan: t.urutan,
    tingkat_target: t.tingkat_target,
    judul: t.judul,
    estimasi_jam: t.estimasi_jam,
    selesai: Boolean(t.selesai),
    waktu_selesai: t.waktu_selesai ? new Date(t.waktu_selesai).toISOString() : null,
    sumber_belajar: sumberMap.get(`${t.keterampilan_id}:${t.tingkat_target}`) || [],
  }));

  const tugasSelesai = daftarTugas.filter((t) => t.selesai).length;
  const totalJam = daftarTugas.reduce((acc, t) => acc + t.estimasi_jam, 0);
  const jumlahMinggu =
    daftarTugas.length > 0
      ? Math.max(...daftarTugas.map((t) => t.minggu))
      : 0;
  const langkahBerikutnya = daftarTugas.find((t) => !t.selesai) || null;

  return {
    id: roadmapRow.id,
    pengguna_id: roadmapRow.pengguna_id,
    karier_id: roadmapRow.karier_id,
    nama_karier: roadmapRow.nama_karier,
    status: roadmapRow.status,
    waktu_belajar_per_minggu: roadmapRow.waktu_belajar_per_minggu,
    tanggal_mulai: formatTanggalSql(roadmapRow.tanggal_mulai),
    jumlah_tugas: daftarTugas.length,
    tugas_selesai: tugasSelesai,
    total_jam: totalJam,
    jumlah_minggu: jumlahMinggu,
    progres_persen: hitungProgresRoadmap(daftarTugas),
    langkah_berikutnya: langkahBerikutnya,
    daftar_tugas: daftarTugas,
  };
}

module.exports = {
  formatTanggalSql,
  hitungAnalisisDariDb,
  muatRoadmapLengkap,
};
