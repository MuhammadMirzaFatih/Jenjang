const express = require('express');
const { ApiError, tangkapAsync } = require('../middleware/error');
const { wajibPeran } = require('../middleware/auth');

/**
 * Mengambil pemetaan keterampilan aktif untuk daftar ID karier tertentu.
 */
async function ambilPemetaanKarier(pool, daftarKarierId) {
  if (daftarKarierId.length === 0) return new Map();

  const [baris] = await pool.query(
    `SELECT kk.id, kk.karier_id, kk.keterampilan_id, kk.tingkat_dibutuhkan, kk.bobot,
            kt.nama AS keterampilan_nama, kt.kategori, kt.jam_per_tingkat, kt.aktif AS keterampilan_aktif
     FROM karier_keterampilan kk
     JOIN keterampilan kt ON kt.id = kk.keterampilan_id
     WHERE kk.karier_id IN (?) AND kt.aktif = 1
     ORDER BY kk.id ASC`,
    [daftarKarierId]
  );

  const hasil = new Map();
  for (const row of baris) {
    if (!hasil.has(row.karier_id)) {
      hasil.set(row.karier_id, []);
    }
    hasil.get(row.karier_id).push({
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
  return hasil;
}

/**
 * Mengambil detail satu karier aktif beserta pemetaan keterampilannya.
 */
async function ambilDetailKarierAktif(pool, karierId, { wajibAktif = true } = {}) {
  const kondisiAktif = wajibAktif ? 'AND aktif = 1' : '';
  const [baris] = await pool.query(
    `SELECT id, nama, deskripsi, aktif FROM karier WHERE id = ? ${kondisiAktif} LIMIT 1`,
    [karierId]
  );
  if (baris.length === 0) return null;

  const k = baris[0];
  const peta = await ambilPemetaanKarier(pool, [k.id]);
  const daftarKeterampilan = peta.get(k.id) || [];

  return {
    id: k.id,
    nama: k.nama,
    deskripsi: k.deskripsi,
    aktif: Boolean(k.aktif),
    jumlah_keterampilan: daftarKeterampilan.length,
    daftar_keterampilan: daftarKeterampilan,
  };
}

/**
 * Rute daftar karier dan target karier aktif pengguna:
 * - GET /api/karier         (token)
 * - GET /api/karier/:id     (token)
 * - GET /api/target-karier  (token, peran pengguna)
 * - PUT /api/target-karier  (token, peran pengguna)
 */
function buatRuteKarier({ pool, wajibMasuk }) {
  const router = express.Router();

  // Daftar seluruh karier aktif beserta jumlah dan rincian keterampilannya.
  router.get(
    '/karier',
    wajibMasuk,
    tangkapAsync(async (_req, res) => {
      const [barisKarier] = await pool.query(
        'SELECT id, nama, deskripsi, aktif FROM karier WHERE aktif = 1 ORDER BY id ASC'
      );
      const peta = await ambilPemetaanKarier(
        pool,
        barisKarier.map((k) => k.id)
      );

      const daftar = barisKarier.map((k) => {
        const daftarKeterampilan = peta.get(k.id) || [];
        return {
          id: k.id,
          nama: k.nama,
          deskripsi: k.deskripsi,
          aktif: Boolean(k.aktif),
          jumlah_keterampilan: daftarKeterampilan.length,
          daftar_keterampilan: daftarKeterampilan,
        };
      });

      return res.json({ daftar_karier: daftar });
    })
  );

  // Detail satu karier aktif.
  router.get(
    '/karier/:id',
    wajibMasuk,
    tangkapAsync(async (req, res) => {
      const karierId = Number(req.params.id);
      if (!Number.isInteger(karierId) || karierId <= 0) {
        throw new ApiError(400, 'ID karier tidak valid.');
      }

      const karier = await ambilDetailKarierAktif(pool, karierId);
      if (!karier) {
        throw new ApiError(404, 'Karier tidak ditemukan.');
      }
      return res.json({ karier });
    })
  );

  // Mengambil target karier aktif pengguna saat ini.
  router.get(
    '/target-karier',
    wajibMasuk,
    wajibPeran('pengguna'),
    tangkapAsync(async (req, res) => {
      const [baris] = await pool.query(
        `SELECT pengguna_id, karier_id, waktu_belajar_per_minggu
         FROM target_karier_pengguna
         WHERE pengguna_id = ? AND aktif = 1
         ORDER BY id DESC
         LIMIT 1`,
        [req.pengguna.id]
      );

      if (baris.length === 0) {
        return res.json({ target: null });
      }

      const target = baris[0];
      const karier = await ambilDetailKarierAktif(pool, target.karier_id, {
        wajibAktif: false,
      });

      return res.json({
        target: {
          pengguna_id: target.pengguna_id,
          karier_id: target.karier_id,
          waktu_belajar_per_minggu: target.waktu_belajar_per_minggu,
          karier,
        },
      });
    })
  );

  // Memilih atau mengganti target karier aktif pengguna (mengarsipkan roadmap aktif jika ganti karier).
  router.put(
    '/target-karier',
    wajibMasuk,
    wajibPeran('pengguna'),
    tangkapAsync(async (req, res) => {
      const karierId = Number(req.body?.karier_id);
      if (!Number.isInteger(karierId) || karierId <= 0) {
        throw new ApiError(400, 'ID karier wajib diisi dengan benar.');
      }

      const karier = await ambilDetailKarierAktif(pool, karierId, {
        wajibAktif: true,
      });
      if (!karier) {
        throw new ApiError(404, 'Karier tidak ditemukan atau tidak aktif.');
      }

      const koneksi = await pool.getConnection();
      let waktuBelajar = null;
      try {
        await koneksi.beginTransaction();

        const [targetLamaRows] = await koneksi.query(
          `SELECT id, karier_id, waktu_belajar_per_minggu
           FROM target_karier_pengguna
           WHERE pengguna_id = ? AND aktif = 1
           ORDER BY id DESC
           LIMIT 1`,
          [req.pengguna.id]
        );

        const targetLama = targetLamaRows[0] || null;
        waktuBelajar = targetLama ? targetLama.waktu_belajar_per_minggu : null;

        if (!targetLama || targetLama.karier_id !== karierId) {
          if (targetLama) {
            // Mengganti target karier mengarsipkan roadmap aktif yang sebelumnya ada (Fitur 2 PRD).
            await koneksi.query(
              `UPDATE roadmap SET status = 'arsip' WHERE pengguna_id = ? AND status = 'aktif'`,
              [req.pengguna.id]
            );
            await koneksi.query(
              `UPDATE target_karier_pengguna SET aktif = 0 WHERE pengguna_id = ? AND aktif = 1`,
              [req.pengguna.id]
            );
          }

          await koneksi.query(
            `INSERT INTO target_karier_pengguna (pengguna_id, karier_id, waktu_belajar_per_minggu, aktif)
             VALUES (?, ?, ?, 1)`,
            [req.pengguna.id, karierId, waktuBelajar]
          );
        }

        await koneksi.commit();
      } catch (err) {
        await koneksi.rollback();
        throw err;
      } finally {
        koneksi.release();
      }

      return res.json({
        target: {
          pengguna_id: req.pengguna.id,
          karier_id: karierId,
          waktu_belajar_per_minggu: waktuBelajar,
          karier,
        },
      });
    })
  );

  return router;
}

module.exports = { buatRuteKarier, ambilDetailKarierAktif };
