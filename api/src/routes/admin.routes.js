const express = require('express');
const { ApiError, tangkapAsync } = require('../middleware/error');
const { wajibPeran } = require('../middleware/auth');

const TIPE_SUMBER_VALID = new Set([
  'dokumentasi',
  'artikel',
  'video',
  'latihan',
]);

function validasiUrlHttp(tautan) {
  try {
    const u = new URL(String(tautan || '').trim());
    return (u.protocol === 'http:' || u.protocol === 'https:') && Boolean(u.hostname);
  } catch (_e) {
    return false;
  }
}

/**
 * Rute Panel Admin untuk mengelola karier, keterampilan, pemetaan, dan sumber belajar (Fitur 9 PRD).
 * Seluruh endpoint di bawah /api/admin wajib token dan wajib peran 'admin'.
 */
function buatRuteAdmin({ pool, wajibMasuk }) {
  const router = express.Router();
  router.use(wajibMasuk, wajibPeran('admin'));

  // ======================== KARIER ========================

  router.get(
    '/karier',
    tangkapAsync(async (_req, res) => {
      const [karierRows] = await pool.query(
        'SELECT id, nama, deskripsi, aktif FROM karier ORDER BY id ASC'
      );
      const [pemetaanRows] = await pool.query(
        `SELECT kk.id, kk.karier_id, kk.keterampilan_id, kk.tingkat_dibutuhkan, kk.bobot,
                kt.nama AS keterampilan_nama, kt.kategori, kt.jam_per_tingkat, kt.aktif AS keterampilan_aktif
         FROM karier_keterampilan kk
         JOIN keterampilan kt ON kt.id = kk.keterampilan_id
         ORDER BY kk.id ASC`
      );

      const peta = new Map();
      for (const row of pemetaanRows) {
        if (!peta.has(row.karier_id)) peta.set(row.karier_id, []);
        peta.get(row.karier_id).push({
          id: row.id,
          karier_id: row.karier_id,
          keterampilan_id: row.keterampilan_id,
          tingkat_dibutuhkan: row.tingkat_dibutuhkan,
          bobot: row.bobot,
          keterampilan: {
            id: row.keterampilan_id,
            nama: row.keterampilan_nama,
            kategori: row.kategori,
            jam_per_tingkat: row.jam_per_tingkat,
            aktif: Boolean(row.keterampilan_aktif),
          },
        });
      }

      const daftar = karierRows.map((k) => {
        const daftarPemetaan = peta.get(k.id) || [];
        return {
          id: k.id,
          nama: k.nama,
          deskripsi: k.deskripsi,
          aktif: Boolean(k.aktif),
          jumlah_keterampilan: daftarPemetaan.length,
          daftar_keterampilan: daftarPemetaan,
        };
      });

      return res.json({ daftar_karier: daftar });
    })
  );

  router.post(
    '/karier',
    tangkapAsync(async (req, res) => {
      const nama = String(req.body?.nama || '').trim();
      const deskripsi = String(req.body?.deskripsi || '').trim();
      if (!nama || !deskripsi) {
        throw new ApiError(400, 'Nama dan deskripsi karier wajib diisi.');
      }

      const [duplikat] = await pool.query(
        'SELECT id FROM karier WHERE LOWER(nama) = LOWER(?) LIMIT 1',
        [nama]
      );
      if (duplikat.length > 0) {
        throw new ApiError(409, 'Nama karier sudah terdaftar.');
      }

      const [hasil] = await pool.query(
        'INSERT INTO karier (nama, deskripsi, aktif) VALUES (?, ?, 1)',
        [nama, deskripsi]
      );
      return res.status(201).json({
        karier: {
          id: hasil.insertId,
          nama,
          deskripsi,
          aktif: true,
          jumlah_keterampilan: 0,
          daftar_keterampilan: [],
        },
      });
    })
  );

  router.put(
    '/karier/:id',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      const nama = String(req.body?.nama || '').trim();
      const deskripsi = String(req.body?.deskripsi || '').trim();
      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID karier tidak valid.');
      }
      if (!nama || !deskripsi) {
        throw new ApiError(400, 'Nama dan deskripsi karier wajib diisi.');
      }

      const [ada] = await pool.query(
        'SELECT id, aktif FROM karier WHERE id = ? LIMIT 1',
        [id]
      );
      if (ada.length === 0) {
        throw new ApiError(404, 'Karier tidak ditemukan.');
      }

      const [duplikat] = await pool.query(
        'SELECT id FROM karier WHERE LOWER(nama) = LOWER(?) AND id <> ? LIMIT 1',
        [nama, id]
      );
      if (duplikat.length > 0) {
        throw new ApiError(409, 'Nama karier sudah terdaftar.');
      }

      await pool.query(
        'UPDATE karier SET nama = ?, deskripsi = ? WHERE id = ?',
        [nama, deskripsi, id]
      );
      return res.json({
        karier: {
          id,
          nama,
          deskripsi,
          aktif: Boolean(ada[0].aktif),
        },
      });
    })
  );

  router.patch(
    '/karier/:id/status',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID karier tidak valid.');
      }
      if (typeof req.body?.aktif !== 'boolean') {
        throw new ApiError(400, 'Status aktif harus berupa boolean.');
      }

      const [hasil] = await pool.query(
        'UPDATE karier SET aktif = ? WHERE id = ?',
        [req.body.aktif ? 1 : 0, id]
      );
      if (hasil.affectedRows === 0) {
        throw new ApiError(404, 'Karier tidak ditemukan.');
      }
      return res.json({
        pesan: req.body.aktif ? 'Karier diaktifkan.' : 'Karier dinonaktifkan.',
      });
    })
  );

  router.delete(
    '/karier/:id',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID karier tidak valid.');
      }

      const [[dipakaiTarget]] = await pool.query(
        'SELECT COUNT(*) AS jumlah FROM target_karier_pengguna WHERE karier_id = ?',
        [id]
      );
      const [[dipakaiRoadmap]] = await pool.query(
        'SELECT COUNT(*) AS jumlah FROM roadmap WHERE karier_id = ?',
        [id]
      );
      const [[dipakaiPemetaan]] = await pool.query(
        'SELECT COUNT(*) AS jumlah FROM karier_keterampilan WHERE karier_id = ?',
        [id]
      );

      if (
        dipakaiTarget.jumlah > 0 ||
        dipakaiRoadmap.jumlah > 0 ||
        dipakaiPemetaan.jumlah > 0
      ) {
        throw new ApiError(
          409,
          'Karier sedang dipakai dan tidak boleh dihapus. Silakan nonaktifkan karier ini.'
        );
      }

      const [hasil] = await pool.query('DELETE FROM karier WHERE id = ?', [id]);
      if (hasil.affectedRows === 0) {
        throw new ApiError(404, 'Karier tidak ditemukan.');
      }
      return res.json({ pesan: 'Karier dihapus.' });
    })
  );

  // ======================== KETERAMPILAN ========================

  router.get(
    '/keterampilan',
    tangkapAsync(async (_req, res) => {
      const [rows] = await pool.query(
        'SELECT id, nama, kategori, jam_per_tingkat, aktif FROM keterampilan ORDER BY id ASC'
      );
      return res.json({
        daftar_keterampilan: rows.map((r) => ({
          ...r,
          aktif: Boolean(r.aktif),
        })),
      });
    })
  );

  router.post(
    '/keterampilan',
    tangkapAsync(async (req, res) => {
      const nama = String(req.body?.nama || '').trim();
      const kategori = String(req.body?.kategori || '').trim();
      const jamPerTingkat = Number(req.body?.jam_per_tingkat);

      if (!nama || !kategori) {
        throw new ApiError(400, 'Nama dan kategori keterampilan wajib diisi.');
      }
      if (
        !Number.isInteger(jamPerTingkat) ||
        jamPerTingkat < 1 ||
        jamPerTingkat > 5
      ) {
        throw new ApiError(400, 'Jam per tingkat harus antara 1 sampai 5 jam.');
      }

      const [duplikat] = await pool.query(
        'SELECT id FROM keterampilan WHERE LOWER(nama) = LOWER(?) LIMIT 1',
        [nama]
      );
      if (duplikat.length > 0) {
        throw new ApiError(409, 'Nama keterampilan sudah terdaftar.');
      }

      const [hasil] = await pool.query(
        'INSERT INTO keterampilan (nama, kategori, jam_per_tingkat, aktif) VALUES (?, ?, ?, 1)',
        [nama, kategori, jamPerTingkat]
      );
      return res.status(201).json({
        keterampilan: {
          id: hasil.insertId,
          nama,
          kategori,
          jam_per_tingkat: jamPerTingkat,
          aktif: true,
        },
      });
    })
  );

  router.put(
    '/keterampilan/:id',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      const nama = String(req.body?.nama || '').trim();
      const kategori = String(req.body?.kategori || '').trim();
      const jamPerTingkat = Number(req.body?.jam_per_tingkat);

      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID keterampilan tidak valid.');
      }
      if (!nama || !kategori) {
        throw new ApiError(400, 'Nama dan kategori keterampilan wajib diisi.');
      }
      if (
        !Number.isInteger(jamPerTingkat) ||
        jamPerTingkat < 1 ||
        jamPerTingkat > 5
      ) {
        throw new ApiError(400, 'Jam per tingkat harus antara 1 sampai 5 jam.');
      }

      const [ada] = await pool.query(
        'SELECT id, aktif FROM keterampilan WHERE id = ? LIMIT 1',
        [id]
      );
      if (ada.length === 0) {
        throw new ApiError(404, 'Keterampilan tidak ditemukan.');
      }

      const [duplikat] = await pool.query(
        'SELECT id FROM keterampilan WHERE LOWER(nama) = LOWER(?) AND id <> ? LIMIT 1',
        [nama, id]
      );
      if (duplikat.length > 0) {
        throw new ApiError(409, 'Nama keterampilan sudah terdaftar.');
      }

      await pool.query(
        'UPDATE keterampilan SET nama = ?, kategori = ?, jam_per_tingkat = ? WHERE id = ?',
        [nama, kategori, jamPerTingkat, id]
      );

      return res.json({
        keterampilan: {
          id,
          nama,
          kategori,
          jam_per_tingkat: jamPerTingkat,
          aktif: Boolean(ada[0].aktif),
        },
      });
    })
  );

  router.patch(
    '/keterampilan/:id/status',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID keterampilan tidak valid.');
      }
      if (typeof req.body?.aktif !== 'boolean') {
        throw new ApiError(400, 'Status aktif harus berupa boolean.');
      }

      const [hasil] = await pool.query(
        'UPDATE keterampilan SET aktif = ? WHERE id = ?',
        [req.body.aktif ? 1 : 0, id]
      );
      if (hasil.affectedRows === 0) {
        throw new ApiError(404, 'Keterampilan tidak ditemukan.');
      }
      return res.json({
        pesan: req.body.aktif
          ? 'Keterampilan diaktifkan.'
          : 'Keterampilan dinonaktifkan.',
      });
    })
  );

  router.delete(
    '/keterampilan/:id',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID keterampilan tidak valid.');
      }

      const [[dipakaiPenilaian]] = await pool.query(
        'SELECT COUNT(*) AS jumlah FROM penilaian_keterampilan WHERE keterampilan_id = ?',
        [id]
      );
      const [[dipakaiTugas]] = await pool.query(
        'SELECT COUNT(*) AS jumlah FROM tugas_roadmap WHERE keterampilan_id = ?',
        [id]
      );
      const [[dipakaiPemetaan]] = await pool.query(
        'SELECT COUNT(*) AS jumlah FROM karier_keterampilan WHERE keterampilan_id = ?',
        [id]
      );

      if (
        dipakaiPenilaian.jumlah > 0 ||
        dipakaiTugas.jumlah > 0 ||
        dipakaiPemetaan.jumlah > 0
      ) {
        throw new ApiError(
          409,
          'Keterampilan sedang dipakai dan tidak boleh dihapus. Silakan nonaktifkan keterampilan ini.'
        );
      }

      const [hasil] = await pool.query('DELETE FROM keterampilan WHERE id = ?', [
        id,
      ]);
      if (hasil.affectedRows === 0) {
        throw new ApiError(404, 'Keterampilan tidak ditemukan.');
      }
      return res.json({ pesan: 'Keterampilan dihapus.' });
    })
  );

  // ======================== PEMETAAN KARIER-KETERAMPILAN ========================

  router.get(
    '/karier/:karierId/pemetaan',
    tangkapAsync(async (req, res) => {
      const karierId = Number(req.params.karierId);
      if (!Number.isInteger(karierId) || karierId <= 0) {
        throw new ApiError(400, 'ID karier tidak valid.');
      }

      const [rows] = await pool.query(
        `SELECT kk.id, kk.karier_id, kk.keterampilan_id, kk.tingkat_dibutuhkan, kk.bobot,
                kt.nama AS keterampilan_nama, kt.kategori, kt.jam_per_tingkat, kt.aktif AS keterampilan_aktif
         FROM karier_keterampilan kk
         JOIN keterampilan kt ON kt.id = kk.keterampilan_id
         WHERE kk.karier_id = ?
         ORDER BY kk.id ASC`,
        [karierId]
      );

      return res.json({
        daftar_pemetaan: rows.map((r) => ({
          id: r.id,
          karier_id: r.karier_id,
          keterampilan_id: r.keterampilan_id,
          tingkat_dibutuhkan: r.tingkat_dibutuhkan,
          bobot: r.bobot,
          keterampilan: {
            id: r.keterampilan_id,
            nama: r.keterampilan_nama,
            kategori: r.kategori,
            jam_per_tingkat: r.jam_per_tingkat,
            aktif: Boolean(r.keterampilan_aktif),
          },
        })),
      });
    })
  );

  router.post(
    '/pemetaan',
    tangkapAsync(async (req, res) => {
      const karierId = Number(req.body?.karier_id);
      const keterampilanId = Number(req.body?.keterampilan_id);
      const tingkatDibutuhkan = Number(req.body?.tingkat_dibutuhkan);
      const bobot = Number(req.body?.bobot);

      if (
        !Number.isInteger(karierId) ||
        karierId <= 0 ||
        !Number.isInteger(keterampilanId) ||
        keterampilanId <= 0
      ) {
        throw new ApiError(400, 'ID karier dan keterampilan wajib valid.');
      }
      if (
        !Number.isInteger(tingkatDibutuhkan) ||
        tingkatDibutuhkan < 1 ||
        tingkatDibutuhkan > 4
      ) {
        throw new ApiError(400, 'Tingkat dibutuhkan harus antara 1 sampai 4.');
      }
      if (!Number.isInteger(bobot) || bobot < 1 || bobot > 5) {
        throw new ApiError(400, 'Bobot harus antara 1 sampai 5.');
      }

      const [karierRows] = await pool.query(
        'SELECT id FROM karier WHERE id = ? LIMIT 1',
        [karierId]
      );
      if (karierRows.length === 0) {
        throw new ApiError(404, 'Karier tidak ditemukan.');
      }

      const [ketRows] = await pool.query(
        'SELECT id, nama, kategori, jam_per_tingkat, aktif FROM keterampilan WHERE id = ? LIMIT 1',
        [keterampilanId]
      );
      if (ketRows.length === 0) {
        throw new ApiError(404, 'Keterampilan tidak ditemukan.');
      }

      const [duplikat] = await pool.query(
        'SELECT id FROM karier_keterampilan WHERE karier_id = ? AND keterampilan_id = ? LIMIT 1',
        [karierId, keterampilanId]
      );
      if (duplikat.length > 0) {
        throw new ApiError(
          409,
          'Keterampilan ini sudah ada dalam pemetaan karier tersebut.'
        );
      }

      const [hasil] = await pool.query(
        `INSERT INTO karier_keterampilan (karier_id, keterampilan_id, tingkat_dibutuhkan, bobot)
         VALUES (?, ?, ?, ?)`,
        [karierId, keterampilanId, tingkatDibutuhkan, bobot]
      );

      const kt = ketRows[0];
      return res.status(201).json({
        pemetaan: {
          id: hasil.insertId,
          karier_id: karierId,
          keterampilan_id: keterampilanId,
          tingkat_dibutuhkan: tingkatDibutuhkan,
          bobot,
          keterampilan: {
            id: kt.id,
            nama: kt.nama,
            kategori: kt.kategori,
            jam_per_tingkat: kt.jam_per_tingkat,
            aktif: Boolean(kt.aktif),
          },
        },
      });
    })
  );

  router.put(
    '/pemetaan/:id',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      const tingkatDibutuhkan = Number(req.body?.tingkat_dibutuhkan);
      const bobot = Number(req.body?.bobot);

      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID pemetaan tidak valid.');
      }
      if (
        !Number.isInteger(tingkatDibutuhkan) ||
        tingkatDibutuhkan < 1 ||
        tingkatDibutuhkan > 4
      ) {
        throw new ApiError(400, 'Tingkat dibutuhkan harus antara 1 sampai 4.');
      }
      if (!Number.isInteger(bobot) || bobot < 1 || bobot > 5) {
        throw new ApiError(400, 'Bobot harus antara 1 sampai 5.');
      }

      const [ada] = await pool.query(
        `SELECT kk.id, kk.karier_id, kk.keterampilan_id,
                kt.nama, kt.kategori, kt.jam_per_tingkat, kt.aktif
         FROM karier_keterampilan kk
         JOIN keterampilan kt ON kt.id = kk.keterampilan_id
         WHERE kk.id = ?
         LIMIT 1`,
        [id]
      );
      if (ada.length === 0) {
        throw new ApiError(404, 'Pemetaan tidak ditemukan.');
      }

      await pool.query(
        'UPDATE karier_keterampilan SET tingkat_dibutuhkan = ?, bobot = ? WHERE id = ?',
        [tingkatDibutuhkan, bobot, id]
      );

      const row = ada[0];
      return res.json({
        pemetaan: {
          id,
          karier_id: row.karier_id,
          keterampilan_id: row.keterampilan_id,
          tingkat_dibutuhkan: tingkatDibutuhkan,
          bobot,
          keterampilan: {
            id: row.keterampilan_id,
            nama: row.nama,
            kategori: row.kategori,
            jam_per_tingkat: row.jam_per_tingkat,
            aktif: Boolean(row.aktif),
          },
        },
      });
    })
  );

  router.delete(
    '/pemetaan/:id',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID pemetaan tidak valid.');
      }

      const [ada] = await pool.query(
        'SELECT id, karier_id, keterampilan_id FROM karier_keterampilan WHERE id = ? LIMIT 1',
        [id]
      );
      if (ada.length === 0) {
        throw new ApiError(404, 'Pemetaan tidak ditemukan.');
      }

      const { karier_id: karierId, keterampilan_id: keterampilanId } = ada[0];

      // Data yang sedang dipakai pengguna tidak boleh dihapus; tawarkan nonaktifkan (Fitur 9 PRD).
      const [[dipakaiTarget]] = await pool.query(
        'SELECT COUNT(*) AS jumlah FROM target_karier_pengguna WHERE karier_id = ?',
        [karierId]
      );
      const [[dipakaiPenilaian]] = await pool.query(
        'SELECT COUNT(*) AS jumlah FROM penilaian_keterampilan WHERE keterampilan_id = ?',
        [keterampilanId]
      );
      const [[dipakaiRoadmap]] = await pool.query(
        `SELECT COUNT(*) AS jumlah
         FROM roadmap r
         LEFT JOIN tugas_roadmap tr ON tr.roadmap_id = r.id
         WHERE r.karier_id = ? OR tr.keterampilan_id = ?`,
        [karierId, keterampilanId]
      );

      if (
        dipakaiTarget.jumlah > 0 ||
        dipakaiPenilaian.jumlah > 0 ||
        dipakaiRoadmap.jumlah > 0
      ) {
        throw new ApiError(
          409,
          'Pemetaan ini sedang dipakai oleh pengguna sehingga tidak dapat dihapus. Silakan nonaktifkan karier atau keterampilannya.'
        );
      }

      await pool.query('DELETE FROM karier_keterampilan WHERE id = ?', [id]);
      return res.json({ pesan: 'Pemetaan dihapus.' });
    })
  );

  // ======================== SUMBER BELAJAR ========================

  router.get(
    '/sumber-belajar',
    tangkapAsync(async (_req, res) => {
      const [rows] = await pool.query(
        `SELECT id, keterampilan_id, tingkat_target, judul, tipe, tautan, perlu_diverifikasi, aktif
         FROM sumber_belajar
         ORDER BY id ASC`
      );
      return res.json({
        daftar_sumber_belajar: rows.map((s) => ({
          ...s,
          perlu_diverifikasi: Boolean(s.perlu_diverifikasi),
          aktif: Boolean(s.aktif),
        })),
      });
    })
  );

  router.post(
    '/sumber-belajar',
    tangkapAsync(async (req, res) => {
      const keterampilanId = Number(req.body?.keterampilan_id);
      const tingkatTarget = Number(req.body?.tingkat_target);
      const judul = String(req.body?.judul || '').trim();
      const tipe = String(req.body?.tipe || '').trim();
      const tautan = String(req.body?.tautan || '').trim();
      const perluDiverifikasi = Boolean(req.body?.perlu_diverifikasi);

      if (!Number.isInteger(keterampilanId) || keterampilanId <= 0) {
        throw new ApiError(400, 'ID keterampilan wajib valid.');
      }
      if (
        !Number.isInteger(tingkatTarget) ||
        tingkatTarget < 1 ||
        tingkatTarget > 4
      ) {
        throw new ApiError(400, 'Tingkat target harus antara 1 sampai 4.');
      }
      if (!judul) {
        throw new ApiError(400, 'Judul sumber belajar wajib diisi.');
      }
      if (!TIPE_SUMBER_VALID.has(tipe)) {
        throw new ApiError(
          400,
          'Tipe harus dokumentasi, artikel, video, atau latihan.'
        );
      }
      if (!validasiUrlHttp(tautan)) {
        throw new ApiError(
          400,
          'Tautan harus berupa alamat http atau https yang valid.'
        );
      }

      const [ketRows] = await pool.query(
        'SELECT id FROM keterampilan WHERE id = ? LIMIT 1',
        [keterampilanId]
      );
      if (ketRows.length === 0) {
        throw new ApiError(404, 'Keterampilan tidak ditemukan.');
      }

      const [hasil] = await pool.query(
        `INSERT INTO sumber_belajar (keterampilan_id, tingkat_target, judul, tipe, tautan, perlu_diverifikasi, aktif)
         VALUES (?, ?, ?, ?, ?, ?, 1)`,
        [
          keterampilanId,
          tingkatTarget,
          judul,
          tipe,
          tautan,
          perluDiverifikasi ? 1 : 0,
        ]
      );

      return res.status(201).json({
        sumber_belajar: {
          id: hasil.insertId,
          keterampilan_id: keterampilanId,
          tingkat_target: tingkatTarget,
          judul,
          tipe,
          tautan,
          perlu_diverifikasi: perluDiverifikasi,
          aktif: true,
        },
      });
    })
  );

  router.put(
    '/sumber-belajar/:id',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      const keterampilanId = Number(req.body?.keterampilan_id);
      const tingkatTarget = Number(req.body?.tingkat_target);
      const judul = String(req.body?.judul || '').trim();
      const tipe = String(req.body?.tipe || '').trim();
      const tautan = String(req.body?.tautan || '').trim();
      const perluDiverifikasi = Boolean(req.body?.perlu_diverifikasi);

      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID sumber belajar tidak valid.');
      }
      if (!Number.isInteger(keterampilanId) || keterampilanId <= 0) {
        throw new ApiError(400, 'ID keterampilan wajib valid.');
      }
      if (
        !Number.isInteger(tingkatTarget) ||
        tingkatTarget < 1 ||
        tingkatTarget > 4
      ) {
        throw new ApiError(400, 'Tingkat target harus antara 1 sampai 4.');
      }
      if (!judul) {
        throw new ApiError(400, 'Judul sumber belajar wajib diisi.');
      }
      if (!TIPE_SUMBER_VALID.has(tipe)) {
        throw new ApiError(
          400,
          'Tipe harus dokumentasi, artikel, video, atau latihan.'
        );
      }
      if (!validasiUrlHttp(tautan)) {
        throw new ApiError(
          400,
          'Tautan harus berupa alamat http atau https yang valid.'
        );
      }

      const [ada] = await pool.query(
        'SELECT id, aktif FROM sumber_belajar WHERE id = ? LIMIT 1',
        [id]
      );
      if (ada.length === 0) {
        throw new ApiError(404, 'Sumber belajar tidak ditemukan.');
      }

      await pool.query(
        `UPDATE sumber_belajar
         SET keterampilan_id = ?, tingkat_target = ?, judul = ?, tipe = ?, tautan = ?, perlu_diverifikasi = ?
         WHERE id = ?`,
        [
          keterampilanId,
          tingkatTarget,
          judul,
          tipe,
          tautan,
          perluDiverifikasi ? 1 : 0,
          id,
        ]
      );

      return res.json({
        sumber_belajar: {
          id,
          keterampilan_id: keterampilanId,
          tingkat_target: tingkatTarget,
          judul,
          tipe,
          tautan,
          perlu_diverifikasi: perluDiverifikasi,
          aktif: Boolean(ada[0].aktif),
        },
      });
    })
  );

  router.patch(
    '/sumber-belajar/:id/status',
    tangkapAsync(async (req, res) => {
      const id = Number(req.params.id);
      if (!Number.isInteger(id) || id <= 0) {
        throw new ApiError(400, 'ID sumber belajar tidak valid.');
      }
      if (typeof req.body?.aktif !== 'boolean') {
        throw new ApiError(400, 'Status aktif harus berupa boolean.');
      }

      const [hasil] = await pool.query(
        'UPDATE sumber_belajar SET aktif = ? WHERE id = ?',
        [req.body.aktif ? 1 : 0, id]
      );
      if (hasil.affectedRows === 0) {
        throw new ApiError(404, 'Sumber belajar tidak ditemukan.');
      }
      return res.json({
        pesan: req.body.aktif
          ? 'Sumber belajar diaktifkan.'
          : 'Sumber belajar dinonaktifkan.',
      });
    })
  );

  return router;
}

module.exports = { buatRuteAdmin };
