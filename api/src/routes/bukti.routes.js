const express = require('express');
const { ApiError, tangkapAsync } = require('../middleware/error');
const { wajibPeran } = require('../middleware/auth');

const JENIS_VALID = new Set(['proyek', 'sertifikat', 'lainnya']);

/**
 * Memvalidasi isian bukti kompetensi (jenis, judul, dan tautan http/https).
 */
function validasiIsianBukti({ jenis, judul, tautan }) {
  if (!JENIS_VALID.has(jenis)) {
    throw new ApiError(
      400,
      'Jenis bukti harus berupa proyek, sertifikat, atau lainnya.'
    );
  }
  const judulBersih = String(judul || '').trim();
  if (!judulBersih) {
    throw new ApiError(400, 'Judul bukti wajib diisi.');
  }

  const tautanBersih = String(tautan || '').trim();
  let urlValid = false;
  try {
    const parsed = new URL(tautanBersih);
    urlValid =
      (parsed.protocol === 'http:' || parsed.protocol === 'https:') &&
      Boolean(parsed.hostname);
  } catch (_e) {
    urlValid = false;
  }

  if (!urlValid) {
    throw new ApiError(
      400,
      'Tautan bukti harus berupa alamat http atau https yang valid.'
    );
  }

  return { judulBersih, tautanBersih };
}

/**
 * Rute pengelolaan bukti kompetensi pengguna (Fitur 7 PRD):
 * - GET    /api/bukti
 * - GET    /api/bukti/tugas/:tugasId
 * - POST   /api/bukti
 * - PUT    /api/bukti/:id
 * - DELETE /api/bukti/:id
 */
function buatRuteBukti({ pool, wajibMasuk }) {
  const router = express.Router();
  router.use(wajibMasuk, wajibPeran('pengguna'));

  const sqlSelectBukti = `
    SELECT b.id, b.pengguna_id, b.tugas_roadmap_id, tr.keterampilan_id,
           kt.nama AS nama_keterampilan, tr.judul AS judul_tugas,
           b.jenis, b.judul, b.tautan, COALESCE(b.catatan, '') AS catatan, b.dibuat_pada
    FROM bukti_kompetensi b
    JOIN tugas_roadmap tr ON tr.id = b.tugas_roadmap_id
    JOIN keterampilan kt ON kt.id = tr.keterampilan_id
  `;

  function formatBukti(row) {
    return {
      id: row.id,
      pengguna_id: row.pengguna_id,
      tugas_roadmap_id: row.tugas_roadmap_id,
      keterampilan_id: row.keterampilan_id,
      nama_keterampilan: row.nama_keterampilan,
      judul_tugas: row.judul_tugas,
      jenis: row.jenis,
      judul: row.judul,
      tautan: row.tautan,
      catatan: row.catatan || '',
      dibuat_pada: new Date(row.dibuat_pada).toISOString(),
    };
  }

  router.get(
    '/',
    tangkapAsync(async (req, res) => {
      const [rows] = await pool.query(
        `${sqlSelectBukti} WHERE b.pengguna_id = ? ORDER BY b.id DESC`,
        [req.pengguna.id]
      );
      return res.json({ daftar_bukti: rows.map(formatBukti) });
    })
  );

  router.get(
    '/tugas/:tugasId',
    tangkapAsync(async (req, res) => {
      const tugasId = Number(req.params.tugasId);
      if (!Number.isInteger(tugasId) || tugasId <= 0) {
        throw new ApiError(400, 'ID tugas roadmap tidak valid.');
      }

      const [tugasRows] = await pool.query(
        `SELECT r.pengguna_id
         FROM tugas_roadmap tr
         JOIN roadmap r ON r.id = tr.roadmap_id
         WHERE tr.id = ?
         LIMIT 1`,
        [tugasId]
      );
      if (tugasRows.length === 0) {
        throw new ApiError(404, 'Tugas roadmap tidak ditemukan.');
      }
      if (tugasRows[0].pengguna_id !== req.pengguna.id) {
        throw new ApiError(
          403,
          'Anda tidak memiliki izin mengakses bukti tugas pengguna lain.'
        );
      }

      const [rows] = await pool.query(
        `${sqlSelectBukti} WHERE b.pengguna_id = ? AND b.tugas_roadmap_id = ? ORDER BY b.id DESC`,
        [req.pengguna.id, tugasId]
      );
      return res.json({ daftar_bukti: rows.map(formatBukti) });
    })
  );

  router.post(
    '/',
    tangkapAsync(async (req, res) => {
      const tugasRoadmapId = Number(req.body?.tugas_roadmap_id);
      if (!Number.isInteger(tugasRoadmapId) || tugasRoadmapId <= 0) {
        throw new ApiError(400, 'ID tugas roadmap wajib valid.');
      }

      const jenis = String(req.body?.jenis || '').trim();
      const catatan = String(req.body?.catatan || '').trim();
      const { judulBersih, tautanBersih } = validasiIsianBukti({
        jenis,
        judul: req.body?.judul,
        tautan: req.body?.tautan,
      });

      const [tugasRows] = await pool.query(
        `SELECT r.pengguna_id
         FROM tugas_roadmap tr
         JOIN roadmap r ON r.id = tr.roadmap_id
         WHERE tr.id = ?
         LIMIT 1`,
        [tugasRoadmapId]
      );
      if (tugasRows.length === 0) {
        throw new ApiError(404, 'Tugas roadmap tidak ditemukan.');
      }
      if (tugasRows[0].pengguna_id !== req.pengguna.id) {
        throw new ApiError(
          403,
          'Anda tidak memiliki izin menambah bukti pada tugas pengguna lain.'
        );
      }

      const [hasil] = await pool.query(
        `INSERT INTO bukti_kompetensi (pengguna_id, tugas_roadmap_id, jenis, judul, tautan, catatan)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [req.pengguna.id, tugasRoadmapId, jenis, judulBersih, tautanBersih, catatan]
      );

      const [rows] = await pool.query(
        `${sqlSelectBukti} WHERE b.id = ? LIMIT 1`,
        [hasil.insertId]
      );
      return res.status(201).json({ bukti: formatBukti(rows[0]) });
    })
  );

  router.put(
    '/:id',
    tangkapAsync(async (req, res) => {
      const buktiId = Number(req.params.id);
      if (!Number.isInteger(buktiId) || buktiId <= 0) {
        throw new ApiError(400, 'ID bukti tidak valid.');
      }

      const [ada] = await pool.query(
        'SELECT id, pengguna_id FROM bukti_kompetensi WHERE id = ? LIMIT 1',
        [buktiId]
      );
      if (ada.length === 0) {
        throw new ApiError(404, 'Bukti tidak ditemukan.');
      }
      if (ada[0].pengguna_id !== req.pengguna.id) {
        throw new ApiError(
          403,
          'Anda tidak memiliki izin mengubah bukti milik pengguna lain.'
        );
      }

      const jenis = String(req.body?.jenis || '').trim();
      const catatan = String(req.body?.catatan || '').trim();
      const { judulBersih, tautanBersih } = validasiIsianBukti({
        jenis,
        judul: req.body?.judul,
        tautan: req.body?.tautan,
      });

      await pool.query(
        `UPDATE bukti_kompetensi
         SET jenis = ?, judul = ?, tautan = ?, catatan = ?
         WHERE id = ?`,
        [jenis, judulBersih, tautanBersih, catatan, buktiId]
      );

      const [rows] = await pool.query(
        `${sqlSelectBukti} WHERE b.id = ? LIMIT 1`,
        [buktiId]
      );
      return res.json({ bukti: formatBukti(rows[0]) });
    })
  );

  router.delete(
    '/:id',
    tangkapAsync(async (req, res) => {
      const buktiId = Number(req.params.id);
      if (!Number.isInteger(buktiId) || buktiId <= 0) {
        throw new ApiError(400, 'ID bukti tidak valid.');
      }

      const [ada] = await pool.query(
        'SELECT id, pengguna_id FROM bukti_kompetensi WHERE id = ? LIMIT 1',
        [buktiId]
      );
      if (ada.length === 0) {
        throw new ApiError(404, 'Bukti tidak ditemukan.');
      }
      if (ada[0].pengguna_id !== req.pengguna.id) {
        throw new ApiError(
          403,
          'Anda tidak memiliki izin menghapus bukti milik pengguna lain.'
        );
      }

      await pool.query('DELETE FROM bukti_kompetensi WHERE id = ?', [buktiId]);
      return res.json({ pesan: 'Bukti kompetensi dihapus.' });
    })
  );

  return router;
}

module.exports = { buatRuteBukti };
