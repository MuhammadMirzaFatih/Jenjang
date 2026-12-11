const express = require('express');
const { ApiError, tangkapAsync } = require('../middleware/error');
const { wajibPeran } = require('../middleware/auth');
const { hitungAnalisisDariDb } = require('../services/analisis_db');

/**
 * Rute penilaian keterampilan dan waktu belajar mingguan:
 * - GET /api/penilaian (token, peran pengguna)
 * - PUT /api/penilaian (token, peran pengguna)
 */
function buatRutePenilaian({ pool, wajibMasuk }) {
  const router = express.Router();

  // Mengambil penilaian keterampilan dan waktu belajar mingguan milik pengguna aktif.
  router.get(
    '/',
    wajibMasuk,
    wajibPeran('pengguna'),
    tangkapAsync(async (req, res) => {
      const [barisPenilaian] = await pool.query(
        `SELECT keterampilan_id, tingkat
         FROM penilaian_keterampilan
         WHERE pengguna_id = ?
         ORDER BY keterampilan_id ASC`,
        [req.pengguna.id]
      );

      const [barisTarget] = await pool.query(
        `SELECT waktu_belajar_per_minggu
         FROM target_karier_pengguna
         WHERE pengguna_id = ? AND aktif = 1
         ORDER BY id DESC
         LIMIT 1`,
        [req.pengguna.id]
      );

      return res.json({
        daftar_penilaian: barisPenilaian,
        waktu_belajar_per_minggu:
          barisTarget.length > 0 ? barisTarget[0].waktu_belajar_per_minggu : null,
      });
    })
  );

  // Menyimpan penilaian seluruh keterampilan target karier aktif dan waktu belajar (5-40 jam).
  router.put(
    '/',
    wajibMasuk,
    wajibPeran('pengguna'),
    tangkapAsync(async (req, res) => {
      const daftarPenilaian = req.body?.daftar_penilaian;
      const waktuBelajar = Number(req.body?.waktu_belajar_per_minggu);

      if (
        !Number.isInteger(waktuBelajar) ||
        waktuBelajar < 5 ||
        waktuBelajar > 40
      ) {
        throw new ApiError(
          400,
          'Waktu belajar per minggu harus bilangan bulat antara 5 sampai 40 jam.'
        );
      }

      if (!Array.isArray(daftarPenilaian) || daftarPenilaian.length === 0) {
        throw new ApiError(400, 'Daftar penilaian keterampilan wajib diisi.');
      }

      const [targetRows] = await pool.query(
        `SELECT id, karier_id
         FROM target_karier_pengguna
         WHERE pengguna_id = ? AND aktif = 1
         ORDER BY id DESC
         LIMIT 1`,
        [req.pengguna.id]
      );
      if (targetRows.length === 0) {
        throw new ApiError(
          400,
          'Pilih target karier sebelum menyimpan penilaian.'
        );
      }
      const target = targetRows[0];

      // Ambil daftar keterampilan aktif yang wajib dinilai untuk target karier aktif.
      const [wajibRows] = await pool.query(
        `SELECT kk.keterampilan_id
         FROM karier_keterampilan kk
         JOIN keterampilan kt ON kt.id = kk.keterampilan_id
         WHERE kk.karier_id = ? AND kt.aktif = 1`,
        [target.karier_id]
      );
      const keterampilanWajib = new Set(wajibRows.map((r) => r.keterampilan_id));

      const petaInput = new Map();
      for (const item of daftarPenilaian) {
        const keterampilanId = Number(item?.keterampilan_id);
        const tingkat = Number(item?.tingkat);
        if (!Number.isInteger(keterampilanId) || keterampilanId <= 0) {
          throw new ApiError(400, 'ID keterampilan pada penilaian tidak valid.');
        }
        if (!Number.isInteger(tingkat) || tingkat < 0 || tingkat > 4) {
          throw new ApiError(
            400,
            'Tingkat kemampuan harus bilangan bulat antara 0 sampai 4.'
          );
        }
        petaInput.set(keterampilanId, tingkat);
      }

      for (const idWajib of keterampilanWajib) {
        if (!petaInput.has(idWajib)) {
          throw new ApiError(
            400,
            'Semua keterampilan pada target karier aktif wajib dinilai.'
          );
        }
      }

      const koneksi = await pool.getConnection();
      try {
        await koneksi.beginTransaction();

        for (const [keterampilanId, tingkat] of petaInput.entries()) {
          await koneksi.query(
            `INSERT INTO penilaian_keterampilan (pengguna_id, keterampilan_id, tingkat)
             VALUES (?, ?, ?)
             ON DUPLICATE KEY UPDATE tingkat = VALUES(tingkat)`,
            [req.pengguna.id, keterampilanId, tingkat]
          );
        }

        await koneksi.query(
          `UPDATE target_karier_pengguna
           SET waktu_belajar_per_minggu = ?
           WHERE id = ?`,
          [waktuBelajar, target.id]
        );

        // Catat satu baris riwayat kesiapan setiap kali penilaian disimpan (5.6 PRD).
        const { analisis } = await hitungAnalisisDariDb(
          koneksi,
          req.pengguna.id,
          { wajibLengkap: false }
        );
        await koneksi.query(
          `INSERT INTO riwayat_kesiapan (pengguna_id, karier_id, kesiapan)
           VALUES (?, ?, ?)`,
          [req.pengguna.id, target.karier_id, analisis.kesiapan_persen]
        );

        await koneksi.commit();
      } catch (err) {
        await koneksi.rollback();
        throw err;
      } finally {
        koneksi.release();
      }

      const hasilPenilaian = Array.from(petaInput.entries()).map(
        ([keterampilan_id, tingkat]) => ({
          keterampilan_id,
          tingkat,
        })
      );

      return res.json({
        pesan: 'Penilaian keterampilan berhasil disimpan.',
        daftar_penilaian: hasilPenilaian,
        waktu_belajar_per_minggu: waktuBelajar,
      });
    })
  );

  return router;
}

module.exports = { buatRutePenilaian };
