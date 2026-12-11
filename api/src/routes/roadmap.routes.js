const express = require('express');
const { ApiError, tangkapAsync } = require('../middleware/error');
const { wajibPeran } = require('../middleware/auth');
const {
  susunTugasRoadmap,
  validasiPerubahanStatusTugas,
} = require('../hitung');
const {
  formatTanggalSql,
  hitungAnalisisDariDb,
  muatRoadmapLengkap,
} = require('../services/analisis_db');

/**
 * Rute analisis kesenjangan, roadmap mingguan, penyelesaian tugas, dan riwayat kesiapan:
 * - GET   /api/analisis
 * - GET   /api/roadmap/aktif
 * - GET   /api/roadmap/arsip
 * - POST  /api/roadmap
 * - POST  /api/roadmap/buat-ulang
 * - PATCH /api/tugas/:id/selesai
 * - GET   /api/riwayat-kesiapan
 */
function buatRuteRoadmap({ pool, wajibMasuk }) {
  const router = express.Router();
  const hanyaPengguna = [wajibMasuk, wajibPeran('pengguna')];

  // Menghitung analisis kesenjangan langsung dari data penilaian & tugas selesai terkini.
  router.get(
    '/analisis',
    ...hanyaPengguna,
    tangkapAsync(async (req, res) => {
      const { analisis } = await hitungAnalisisDariDb(pool, req.pengguna.id, {
        wajibLengkap: true,
      });
      return res.json({ analisis });
    })
  );

  // Mengambil roadmap aktif milik pengguna (atau null jika belum ada).
  router.get(
    '/roadmap/aktif',
    ...hanyaPengguna,
    tangkapAsync(async (req, res) => {
      const [rows] = await pool.query(
        `SELECT r.*, k.nama AS nama_karier
         FROM roadmap r
         JOIN karier k ON k.id = r.karier_id
         WHERE r.pengguna_id = ? AND r.status = 'aktif'
         ORDER BY r.id DESC
         LIMIT 1`,
        [req.pengguna.id]
      );
      if (rows.length === 0) {
        return res.json({ roadmap: null });
      }
      const roadmap = await muatRoadmapLengkap(pool, rows[0]);
      return res.json({ roadmap });
    })
  );

  // Mengambil daftar roadmap yang sudah diarsipkan milik pengguna.
  router.get(
    '/roadmap/arsip',
    ...hanyaPengguna,
    tangkapAsync(async (req, res) => {
      const [rows] = await pool.query(
        `SELECT r.*, k.nama AS nama_karier
         FROM roadmap r
         JOIN karier k ON k.id = r.karier_id
         WHERE r.pengguna_id = ? AND r.status = 'arsip'
         ORDER BY r.id DESC`,
        [req.pengguna.id]
      );

      const arsip = [];
      for (const row of rows) {
        arsip.push(await muatRoadmapLengkap(pool, row));
      }
      return res.json({ arsip });
    })
  );

  // Helper transaksi penyusunan roadmap baru sekaligus mengarsipkan roadmap aktif sebelumnya.
  async function prosesBuatRoadmap(penggunaId) {
    const koneksi = await pool.getConnection();
    let roadmapIdBaru;

    try {
      await koneksi.beginTransaction();

      const { target, analisis } = await hitungAnalisisDariDb(
        koneksi,
        penggunaId,
        { wajibLengkap: true }
      );

      if (analisis.prioritas_belajar.length === 0) {
        throw new ApiError(
          400,
          'Seluruh keterampilan karier sudah terpenuhi, roadmap belajar tidak diperlukan.'
        );
      }

      const waktuBelajar = Number(target.waktu_belajar_per_minggu);
      let susunan;
      try {
        susunan = susunTugasRoadmap({
          prioritasBelajar: analisis.prioritas_belajar,
          waktuBelajarPerMinggu: waktuBelajar,
        });
      } catch (err) {
        throw new ApiError(400, err.message);
      }

      // Arsipkan roadmap aktif yang lama agar hanya ada satu roadmap aktif (5.4 angka 6 PRD).
      await koneksi.query(
        `UPDATE roadmap SET status = 'arsip' WHERE pengguna_id = ? AND status = 'aktif'`,
        [penggunaId]
      );

      const tanggalMulai = formatTanggalSql(new Date());
      const [hasilRoadmap] = await koneksi.query(
        `INSERT INTO roadmap (pengguna_id, karier_id, status, waktu_belajar_per_minggu, tanggal_mulai)
         VALUES (?, ?, 'aktif', ?, ?)`,
        [penggunaId, target.karier_id, waktuBelajar, tanggalMulai]
      );
      roadmapIdBaru = hasilRoadmap.insertId;

      for (const tugas of susunan.daftar_tugas) {
        await koneksi.query(
          `INSERT INTO tugas_roadmap (roadmap_id, keterampilan_id, minggu, urutan, tingkat_target, judul, estimasi_jam, selesai)
           VALUES (?, ?, ?, ?, ?, ?, ?, 0)`,
          [
            roadmapIdBaru,
            tugas.keterampilan_id,
            tugas.minggu,
            tugas.urutan,
            tugas.tingkat_target,
            tugas.judul,
            tugas.estimasi_jam,
          ]
        );
      }

      await koneksi.commit();
    } catch (err) {
      await koneksi.rollback();
      throw err;
    } finally {
      koneksi.release();
    }

    const [rows] = await pool.query(
      `SELECT r.*, k.nama AS nama_karier
       FROM roadmap r
       JOIN karier k ON k.id = r.karier_id
       WHERE r.id = ?
       LIMIT 1`,
      [roadmapIdBaru]
    );
    return muatRoadmapLengkap(pool, rows[0]);
  }

  router.post(
    '/roadmap',
    ...hanyaPengguna,
    tangkapAsync(async (req, res) => {
      const roadmap = await prosesBuatRoadmap(req.pengguna.id);
      return res.status(201).json({ roadmap });
    })
  );

  router.post(
    '/roadmap/buat-ulang',
    ...hanyaPengguna,
    tangkapAsync(async (req, res) => {
      const roadmap = await prosesBuatRoadmap(req.pengguna.id);
      return res.status(201).json({ roadmap });
    })
  );

  // Menandai tugas selesai atau membatalkannya dengan menegakkan urutan wajib 5.5 PRD.
  router.patch(
    '/tugas/:id/selesai',
    ...hanyaPengguna,
    tangkapAsync(async (req, res) => {
      const tugasId = Number(req.params.id);
      if (!Number.isInteger(tugasId) || tugasId <= 0) {
        throw new ApiError(400, 'ID tugas tidak valid.');
      }

      if (typeof req.body?.selesai !== 'boolean') {
        throw new ApiError(400, 'Nilai selesai harus berupa boolean.');
      }
      const selesai = req.body.selesai;

      const koneksi = await pool.getConnection();
      let roadmapId;
      try {
        await koneksi.beginTransaction();

        const [tugasRows] = await koneksi.query(
          `SELECT tr.*, r.pengguna_id, r.karier_id, r.status AS status_roadmap
           FROM tugas_roadmap tr
           JOIN roadmap r ON r.id = tr.roadmap_id
           WHERE tr.id = ?
           LIMIT 1`,
          [tugasId]
        );

        if (tugasRows.length === 0) {
          throw new ApiError(404, 'Tugas roadmap tidak ditemukan.');
        }

        const targetTugas = tugasRows[0];
        if (targetTugas.pengguna_id !== req.pengguna.id) {
          throw new ApiError(
            403,
            'Anda tidak memiliki izin mengakses roadmap pengguna lain.'
          );
        }
        if (targetTugas.status_roadmap !== 'aktif') {
          throw new ApiError(
            400,
            'Tugas pada roadmap yang sudah diarsipkan tidak dapat diubah.'
          );
        }

        roadmapId = targetTugas.roadmap_id;
        if (Boolean(targetTugas.selesai) !== selesai) {
          const [semuaTugas] = await koneksi.query(
            `SELECT id, keterampilan_id, tingkat_target, selesai
             FROM tugas_roadmap
             WHERE roadmap_id = ?`,
            [roadmapId]
          );

          const cek = validasiPerubahanStatusTugas(
            semuaTugas,
            targetTugas,
            selesai
          );
          if (!cek.valid) {
            throw new ApiError(400, cek.pesan);
          }

          await koneksi.query(
            `UPDATE tugas_roadmap
             SET selesai = ?, waktu_selesai = ?
             WHERE id = ?`,
            [selesai ? 1 : 0, selesai ? new Date() : null, tugasId]
          );

          // Aturan 5.6: catat satu baris riwayat kesiapan setiap kali tugas ditandai selesai/dibatalkan.
          const { analisis } = await hitungAnalisisDariDb(
            koneksi,
            req.pengguna.id,
            { wajibLengkap: false }
          );
          await koneksi.query(
            `INSERT INTO riwayat_kesiapan (pengguna_id, karier_id, kesiapan)
             VALUES (?, ?, ?)`,
            [req.pengguna.id, targetTugas.karier_id, analisis.kesiapan_persen]
          );
        }

        await koneksi.commit();
      } catch (err) {
        await koneksi.rollback();
        throw err;
      } finally {
        koneksi.release();
      }

      const [roadmapRows] = await pool.query(
        `SELECT r.*, k.nama AS nama_karier
         FROM roadmap r
         JOIN karier k ON k.id = r.karier_id
         WHERE r.id = ?
         LIMIT 1`,
        [roadmapId]
      );
      const roadmap = await muatRoadmapLengkap(pool, roadmapRows[0]);
      return res.json({ roadmap });
    })
  );

  // Mengambil riwayat kesiapan milik pengguna untuk grafik garis (5.6 PRD).
  router.get(
    '/riwayat-kesiapan',
    ...hanyaPengguna,
    tangkapAsync(async (req, res) => {
      const [rows] = await pool.query(
        `SELECT rk.id, rk.pengguna_id, rk.karier_id, k.nama AS nama_karier,
                rk.kesiapan AS kesiapan_persen, rk.waktu_catat
         FROM riwayat_kesiapan rk
         JOIN karier k ON k.id = rk.karier_id
         WHERE rk.pengguna_id = ?
         ORDER BY rk.waktu_catat ASC, rk.id ASC`,
        [req.pengguna.id]
      );

      const riwayat = rows.map((r) => ({
        id: r.id,
        pengguna_id: r.pengguna_id,
        karier_id: r.karier_id,
        nama_karier: r.nama_karier,
        kesiapan_persen: r.kesiapan_persen,
        waktu_catat: new Date(r.waktu_catat).toISOString(),
      }));

      return res.json({ riwayat });
    })
  );

  return router;
}

module.exports = { buatRuteRoadmap };
