const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');

const { buatPoolDb } = require('../src/config/db');
const { buatAplikasi } = require('../src/app');

describe('Uji Endpoint Admin & Keamanan Lengkap (Bagian 10 PRD)', () => {
  let pool;
  let server;
  let baseUrl;
  const emailUjiA = `uji.a3.a.${Date.now()}@jenjang.test`;
  const emailUji = `uji.a3.b.${Date.now()}@jenjang.test`;
  let idKarierUji = null;
  let idKeterampilanUji = null;
  let idSumberUji = null;
  let pemetaanRisetId = null;

  before(async () => {
    const dbConfig = {
      host: process.env.DB_HOST || '127.0.0.1',
      port: Number(process.env.DB_PORT || 3306),
      user: process.env.DB_USER || 'root',
      password: process.env.DB_PASSWORD || '',
      database: process.env.DB_NAME || 'jenjang_db',
    };
    const config = {
      port: 0,
      nodeEnv: 'test',
      corsOrigin: '*',
      jwtSecret: process.env.JWT_SECRET || crypto.randomBytes(24).toString('hex'),
      jwtExpiresIn: '1h',
      db: dbConfig,
    };

    pool = buatPoolDb(dbConfig);
    await pool.query('SELECT 1');

    const app = buatAplikasi({ pool, config });
    await new Promise((resolve) => {
      server = app.listen(0, '127.0.0.1', () => {
        const addr = server.address();
        baseUrl = `http://127.0.0.1:${addr.port}`;
        resolve();
      });
    });
  });

  after(async () => {
    if (pool) {
      // Kembalikan pemetaan Riset pengguna ke nilai seed (tingkat 3, bobot 5) jika diubah saat tes.
      if (pemetaanRisetId) {
        await pool.query(
          'UPDATE karier_keterampilan SET tingkat_dibutuhkan = 3, bobot = 5 WHERE id = ?',
          [pemetaanRisetId]
        );
      }
      await pool.query('DELETE FROM roadmap WHERE pengguna_id = 2');
      if (idSumberUji) {
        await pool.query('DELETE FROM sumber_belajar WHERE id = ?', [idSumberUji]);
      }
      if (idKarierUji) {
        await pool.query('DELETE FROM karier_keterampilan WHERE karier_id = ?', [
          idKarierUji,
        ]);
        await pool.query('DELETE FROM karier WHERE id = ?', [idKarierUji]);
      }
      if (idKeterampilanUji) {
        await pool.query('DELETE FROM keterampilan WHERE id = ?', [
          idKeterampilanUji,
        ]);
      }
      await pool.query('DELETE FROM pengguna WHERE email IN (?, ?)', [
        emailUjiA,
        emailUji,
      ]);
      await pool.end();
    }
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
  });

  async function reqJson(jalur, { method = 'GET', token, body } = {}) {
    const headers = {};
    if (token) headers.Authorization = `Bearer ${token}`;
    if (body !== undefined) headers['Content-Type'] = 'application/json';

    const res = await fetch(`${baseUrl}${jalur}`, {
      method,
      headers,
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
    const data = await res.json();
    return { status: res.status, data };
  }

  it('menolak akses tanpa token dan menolak pengguna biasa ke endpoint admin', async () => {
    const endpointAdmin = [
      { method: 'GET', path: '/api/admin/karier' },
      { method: 'POST', path: '/api/admin/karier' },
      { method: 'GET', path: '/api/admin/keterampilan' },
      { method: 'GET', path: '/api/admin/sumber-belajar' },
      { method: 'GET', path: '/api/admin/karier/1/pemetaan' },
      { method: 'GET', path: '/api/analisis' },
      { method: 'GET', path: '/api/roadmap/aktif' },
      { method: 'GET', path: '/api/bukti' },
    ];

    for (const ep of endpointAdmin) {
      const tanpaToken = await reqJson(ep.path, { method: ep.method });
      assert.equal(
        tanpaToken.status,
        401,
        `Endpoint ${ep.method} ${ep.path} wajib menolak akses tanpa token`
      );
    }

    // Masuk sebagai pengguna biasa
    const masukPengguna = await reqJson('/api/akun/masuk', {
      method: 'POST',
      body: { email: 'pengguna@jenjang.test', kata_sandi: 'Pengguna12345' },
    });
    assert.equal(masukPengguna.status, 200);
    const tokenPengguna = masukPengguna.data.token;

    const adminChecks = [
      await reqJson('/api/admin/karier', { token: tokenPengguna }),
      await reqJson('/api/admin/karier', {
        method: 'POST',
        token: tokenPengguna,
        body: { nama: 'Ilegal', deskripsi: 'Ilegal' },
      }),
      await reqJson('/api/admin/keterampilan', { token: tokenPengguna }),
      await reqJson('/api/admin/sumber-belajar', { token: tokenPengguna }),
      await reqJson('/api/admin/pemetaan/1', {
        method: 'DELETE',
        token: tokenPengguna,
      }),
    ];
    for (const res of adminChecks) {
      assert.equal(res.status, 403);
    }
  });

  it('admin CRUD data master, tolak hapus data terpakai, dan perubahan bobot tidak mengubah roadmap tersimpan', async () => {
    // Buat pengguna terpisah untuk tes ini agar paralel dengan a2.api.test.js tetap terisolasi.
    const daftarA = await reqJson('/api/akun/daftar', {
      method: 'POST',
      body: { nama: 'Penguji A3', email: emailUjiA, kata_sandi: 'Rahasia123' },
    });
    assert.equal(daftarA.status, 201);
    const tokenA = daftarA.data.token;

    await reqJson('/api/target-karier', {
      method: 'PUT',
      token: tokenA,
      body: { karier_id: 1 },
    });
    await reqJson('/api/penilaian', {
      method: 'PUT',
      token: tokenA,
      body: {
        waktu_belajar_per_minggu: 10,
        daftar_penilaian: [
          { keterampilan_id: 1, tingkat: 1 },
          { keterampilan_id: 2, tingkat: 2 },
          { keterampilan_id: 3, tingkat: 3 },
          { keterampilan_id: 4, tingkat: 0 },
          { keterampilan_id: 5, tingkat: 2 },
          { keterampilan_id: 20, tingkat: 3 },
          { keterampilan_id: 21, tingkat: 1 },
        ],
      },
    });
    const roadmapRes = await reqJson('/api/roadmap', {
      method: 'POST',
      token: tokenA,
    });
    assert.equal(roadmapRes.status, 201);
    assert.equal(roadmapRes.data.roadmap.jumlah_tugas, 10);

    // Pengguna B mendaftar dan tidak boleh mengakses bukti/tugas milik A
    const daftarB = await reqJson('/api/akun/daftar', {
      method: 'POST',
      body: { nama: 'Penguji B', email: emailUji, kata_sandi: 'Rahasia123' },
    });
    assert.equal(daftarB.status, 201);
    const tokenB = daftarB.data.token;
    const tugasIdA = roadmapRes.data.roadmap.daftar_tugas[0].id;

    const buktiTugasA = await reqJson(`/api/bukti/tugas/${tugasIdA}`, {
      token: tokenB,
    });
    assert.equal(buktiTugasA.status, 403);

    // Admin masuk
    const masukAdmin = await reqJson('/api/akun/masuk', {
      method: 'POST',
      body: { email: 'admin@jenjang.test', kata_sandi: 'Admin12345' },
    });
    assert.equal(masukAdmin.status, 200);
    const tokenAdmin = masukAdmin.data.token;

    // 1. Admin tambah & ubah & nonaktifkan karier baru
    const tambahKarier = await reqJson('/api/admin/karier', {
      method: 'POST',
      token: tokenAdmin,
      body: {
        nama: `DevOps Uji ${Date.now()}`,
        deskripsi: 'Mengelola otomasi infrastruktur dan deployment.',
      },
    });
    assert.equal(tambahKarier.status, 201);
    idKarierUji = tambahKarier.data.karier.id;

    const nonaktifKarier = await reqJson(
      `/api/admin/karier/${idKarierUji}/status`,
      {
        method: 'PATCH',
        token: tokenAdmin,
        body: { aktif: false },
      }
    );
    assert.equal(nonaktifKarier.status, 200);

    // 2. Admin tambah keterampilan baru & sumber belajar baru
    const tambahKeterampilan = await reqJson('/api/admin/keterampilan', {
      method: 'POST',
      token: tokenAdmin,
      body: {
        nama: `Docker Uji ${Date.now()}`,
        kategori: 'Pemrograman',
        jam_per_tingkat: 4,
      },
    });
    assert.equal(tambahKeterampilan.status, 201);
    idKeterampilanUji = tambahKeterampilan.data.keterampilan.id;

    const tambahSumber = await reqJson('/api/admin/sumber-belajar', {
      method: 'POST',
      token: tokenAdmin,
      body: {
        keterampilan_id: idKeterampilanUji,
        tingkat_target: 1,
        judul: 'Dokumentasi Docker',
        tipe: 'dokumentasi',
        tautan: 'https://docs.docker.com/',
        perlu_diverifikasi: true,
      },
    });
    assert.equal(tambahSumber.status, 201);
    idSumberUji = tambahSumber.data.sumber_belajar.id;

    // 3. Pemetaan yang dipakai pengguna tidak boleh dihapus (ditolak 409)
    const pemetaanUiUx = await reqJson('/api/admin/karier/1/pemetaan', {
      token: tokenAdmin,
    });
    assert.equal(pemetaanUiUx.status, 200);
    const risetPemetaan = pemetaanUiUx.data.daftar_pemetaan.find(
      (p) => p.keterampilan_id === 1
    );
    pemetaanRisetId = risetPemetaan.id;

    const hapusDipakai = await reqJson(`/api/admin/pemetaan/${pemetaanRisetId}`, {
      method: 'DELETE',
      token: tokenAdmin,
    });
    assert.equal(hapusDipakai.status, 409);
    assert.match(hapusDipakai.data.pesan, /nonaktifkan/i);

    const hapusKarierDipakai = await reqJson('/api/admin/karier/1', {
      method: 'DELETE',
      token: tokenAdmin,
    });
    assert.equal(hapusKarierDipakai.status, 409);

    // 4. Ubah kebutuhan & bobot Riset pengguna: memengaruhi analisis berikutnya tapi TIDAK mengubah roadmap tersimpan
    const ubahPemetaan = await reqJson(`/api/admin/pemetaan/${pemetaanRisetId}`, {
      method: 'PUT',
      token: tokenAdmin,
      body: { tingkat_dibutuhkan: 4, bobot: 5 },
    });
    assert.equal(ubahPemetaan.status, 200);

    const roadmapSetelah = await reqJson('/api/roadmap/aktif', { token: tokenA });
    assert.equal(roadmapSetelah.status, 200);
    assert.equal(roadmapSetelah.data.roadmap.jumlah_tugas, 10);

    const analisisSetelah = await reqJson('/api/analisis', { token: tokenA });
    assert.equal(analisisSetelah.status, 200);
    assert.equal(analisisSetelah.data.analisis.total_maksimum, 97);
  });
});
