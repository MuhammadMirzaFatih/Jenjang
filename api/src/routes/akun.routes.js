const express = require('express');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const { ApiError, tangkapAsync } = require('../middleware/error');

/**
 * Rute autentikasi dan pengelolaan profil akun:
 * - POST /api/akun/daftar (publik)
 * - POST /api/akun/masuk  (publik)
 * - GET  /api/akun/saya   (token)
 * - PUT  /api/akun/nama   (token)
 * - PUT  /api/akun/sandi  (token)
 */
function buatRuteAkun({ pool, config, wajibMasuk }) {
  const router = express.Router();

  function buatToken(pengguna) {
    return jwt.sign(
      { sub: pengguna.id, peran: pengguna.peran },
      config.jwtSecret,
      { expiresIn: config.jwtExpiresIn }
    );
  }

  // Pendaftaran akun baru (selalu berperan 'pengguna').
  router.post(
    '/daftar',
    tangkapAsync(async (req, res) => {
      const nama = String(req.body?.nama || '').trim();
      const email = String(req.body?.email || '').trim().toLowerCase();
      const kataSandi = String(req.body?.kata_sandi || '');

      if (!nama) {
        throw new ApiError(400, 'Nama wajib diisi.');
      }
      if (!email || !email.includes('@') || !email.includes('.')) {
        throw new ApiError(400, 'Format email tidak valid.');
      }
      if (kataSandi.length < 8) {
        throw new ApiError(400, 'Kata sandi minimal 8 karakter.');
      }

      const [ada] = await pool.query(
        'SELECT id FROM pengguna WHERE email = ? LIMIT 1',
        [email]
      );
      if (ada.length > 0) {
        throw new ApiError(409, 'Email sudah terdaftar.');
      }

      const hash = await bcrypt.hash(kataSandi, 10);
      const [hasil] = await pool.query(
        'INSERT INTO pengguna (nama, email, kata_sandi_hash, peran) VALUES (?, ?, ?, ?)',
        [nama, email, hash, 'pengguna']
      );

      const pengguna = {
        id: hasil.insertId,
        nama,
        email,
        peran: 'pengguna',
      };

      return res.status(201).json({
        token: buatToken(pengguna),
        pengguna,
      });
    })
  );

  // Masuk menggunakan email dan kata sandi.
  router.post(
    '/masuk',
    tangkapAsync(async (req, res) => {
      const email = String(req.body?.email || '').trim().toLowerCase();
      const kataSandi = String(req.body?.kata_sandi || '');

      if (!email || !kataSandi) {
        throw new ApiError(400, 'Email dan kata sandi wajib diisi.');
      }

      const [baris] = await pool.query(
        'SELECT id, nama, email, kata_sandi_hash, peran FROM pengguna WHERE email = ? LIMIT 1',
        [email]
      );
      if (baris.length === 0) {
        throw new ApiError(401, 'Email atau kata sandi salah.');
      }

      const akun = baris[0];
      const cocok = await bcrypt.compare(kataSandi, akun.kata_sandi_hash);
      if (!cocok) {
        throw new ApiError(401, 'Email atau kata sandi salah.');
      }

      const pengguna = {
        id: akun.id,
        nama: akun.nama,
        email: akun.email,
        peran: akun.peran,
      };

      return res.json({
        token: buatToken(pengguna),
        pengguna,
      });
    })
  );

  // Mengambil profil pengguna yang sedang masuk (tanpa kata sandi).
  router.get('/saya', wajibMasuk, (req, res) => {
    return res.json({ pengguna: req.pengguna });
  });

  // Mengubah nama pengguna yang sedang masuk.
  router.put(
    '/nama',
    wajibMasuk,
    tangkapAsync(async (req, res) => {
      const namaBaru = String(req.body?.nama || '').trim();
      if (!namaBaru) {
        throw new ApiError(400, 'Nama tidak boleh kosong.');
      }

      await pool.query('UPDATE pengguna SET nama = ? WHERE id = ?', [
        namaBaru,
        req.pengguna.id,
      ]);

      return res.json({
        pengguna: {
          ...req.pengguna,
          nama: namaBaru,
        },
      });
    })
  );

  // Mengganti kata sandi pengguna yang sedang masuk.
  router.put(
    '/sandi',
    wajibMasuk,
    tangkapAsync(async (req, res) => {
      const sandiLama = String(req.body?.kata_sandi_lama || '');
      const sandiBaru = String(req.body?.kata_sandi_baru || '');

      if (!sandiLama) {
        throw new ApiError(400, 'Kata sandi saat ini wajib diisi.');
      }
      if (sandiBaru.length < 8) {
        throw new ApiError(400, 'Kata sandi baru minimal 8 karakter.');
      }

      const [baris] = await pool.query(
        'SELECT kata_sandi_hash FROM pengguna WHERE id = ? LIMIT 1',
        [req.pengguna.id]
      );
      if (baris.length === 0) {
        throw new ApiError(404, 'Akun tidak ditemukan.');
      }

      const cocok = await bcrypt.compare(sandiLama, baris[0].kata_sandi_hash);
      if (!cocok) {
        throw new ApiError(400, 'Kata sandi lama tidak sesuai.');
      }

      const hashBaru = await bcrypt.hash(sandiBaru, 10);
      await pool.query('UPDATE pengguna SET kata_sandi_hash = ? WHERE id = ?', [
        hashBaru,
        req.pengguna.id,
      ]);

      return res.json({ pesan: 'Kata sandi berhasil diperbarui.' });
    })
  );

  return router;
}

module.exports = { buatRuteAkun };
