const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');

const { buatPoolDb } = require('../src/config/db');
const { buatAplikasi } = require('../src/app');

describe('Uji Endpoint Tahap A2 (Analisis, Roadmap, Tugas, Bukti, dan Riwayat)', () => {
  let pool;
  let server;
  let baseUrl;
  const emailUjiB = `uji.a2.${Date.now()}@jenjang.test`;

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
      await pool.query(
        'DELETE FROM riwayat_kesiapan WHERE pengguna_id = 2 AND id > 1'
      );
      await pool.query('DELETE FROM roadmap WHERE pengguna_id = 2');
      await pool.query('DELETE FROM pengguna WHERE email = ?', [emailUjiB]);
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

  it('menghitung analisis 5.7, membuat & mengarsipkan roadmap, menegakkan urutan tugas, riwayat, bukti, dan isolasi antar-pengguna', async () => {
    // 1. Masuk sebagai Pengguna A (contoh 5.7)
    const masukA = await reqJson('/api/akun/masuk', {
      method: 'POST',
      body: { email: 'pengguna@jenjang.test', kata_sandi: 'Pengguna12345' },
    });
    assert.equal(masukA.status, 200);
    const tokenA = masukA.data.token;

    const analisisAwal = await reqJson('/api/analisis', { token: tokenA });
    assert.equal(analisisAwal.status, 200);
    assert.equal(analisisAwal.data.analisis.total_maksimum, 92);
    assert.equal(analisisAwal.data.analisis.total_kesenjangan, 45);
    assert.equal(analisisAwal.data.analisis.kesiapan_persen, 51);

    // 2. Buat roadmap pertama (10 tugas, 38 jam, 5 minggu)
    const buat1 = await reqJson('/api/roadmap', {
      method: 'POST',
      token: tokenA,
    });
    assert.equal(buat1.status, 201);
    const roadmap1 = buat1.data.roadmap;
    assert.equal(roadmap1.jumlah_tugas, 10);
    assert.equal(roadmap1.total_jam, 38);
    assert.equal(roadmap1.jumlah_minggu, 5);
    assert.equal(roadmap1.progres_persen, 0);
    assert.ok(roadmap1.daftar_tugas[0].sumber_belajar.length > 0);

    // 3. Buat ulang roadmap -> roadmap1 diarsipkan
    const buatUlang = await reqJson('/api/roadmap/buat-ulang', {
      method: 'POST',
      token: tokenA,
    });
    assert.equal(buatUlang.status, 201);
    const roadmapAktif = buatUlang.data.roadmap;
    assert.notEqual(roadmapAktif.id, roadmap1.id);

    const arsip = await reqJson('/api/roadmap/arsip', { token: tokenA });
    assert.equal(arsip.status, 200);
    assert.ok(arsip.data.arsip.some((r) => r.id === roadmap1.id));

    // 4. Pelacakan tugas berurutan (5.5 PRD)
    const tugas1 = roadmapAktif.daftar_tugas[0]; // Pengujian kegunaan 1
    const tugas2 = roadmapAktif.daftar_tugas[1]; // Pengujian kegunaan 2

    // Melompati urutan ditolak 400
    const lompat = await reqJson(`/api/tugas/${tugas2.id}/selesai`, {
      method: 'PATCH',
      token: tokenA,
      body: { selesai: true },
    });
    assert.equal(lompat.status, 400);

    // Selesaikan tugas 1
    const selesai1 = await reqJson(`/api/tugas/${tugas1.id}/selesai`, {
      method: 'PATCH',
      token: tokenA,
      body: { selesai: true },
    });
    assert.equal(selesai1.status, 200);
    assert.equal(selesai1.data.roadmap.progres_persen, 10);
    assert.equal(selesai1.data.roadmap.langkah_berikutnya.id, tugas2.id);

    // Analisis otomatis naik dari 51% -> 55%
    const analisisNaik = await reqJson('/api/analisis', { token: tokenA });
    assert.equal(analisisNaik.status, 200);
    assert.equal(analisisNaik.data.analisis.kesiapan_persen, 55);

    // Riwayat kesiapan bertambah (51 awal + 55 setelah tugas 1)
    const riwayat = await reqJson('/api/riwayat-kesiapan', { token: tokenA });
    assert.equal(riwayat.status, 200);
    assert.ok(riwayat.data.riwayat.length >= 2);
    assert.equal(
      riwayat.data.riwayat[riwayat.data.riwayat.length - 1].kesiapan_persen,
      55
    );

    // 5. Bukti kompetensi: tolak tautan tidak valid, lalu tambah/ubah/hapus
    const buktiIlegal = await reqJson('/api/bukti', {
      method: 'POST',
      token: tokenA,
      body: {
        tugas_roadmap_id: tugas1.id,
        jenis: 'proyek',
        judul: 'Salah URL',
        tautan: 'bukan-url',
      },
    });
    assert.equal(buktiIlegal.status, 400);

    const tambahBukti = await reqJson('/api/bukti', {
      method: 'POST',
      token: tokenA,
      body: {
        tugas_roadmap_id: tugas1.id,
        jenis: 'proyek',
        judul: 'Laporan Pengujian',
        tautan: 'https://github.com/contoh/uji-ux',
        catatan: '5 responden',
      },
    });
    assert.equal(tambahBukti.status, 201);
    const buktiId = tambahBukti.data.bukti.id;

    // 6. Daftar Pengguna B dan verifikasi isolasi data antar-pengguna (403)
    const daftarB = await reqJson('/api/akun/daftar', {
      method: 'POST',
      body: { nama: 'Pengguna B Uji', email: emailUjiB, kata_sandi: 'Rahasia123' },
    });
    assert.equal(daftarB.status, 201);
    const tokenB = daftarB.data.token;

    // Pengguna B tidak boleh mengubah tugas milik Pengguna A
    const aksesTugasA = await reqJson(`/api/tugas/${tugas1.id}/selesai`, {
      method: 'PATCH',
      token: tokenB,
      body: { selesai: false },
    });
    assert.equal(aksesTugasA.status, 403);

    // Pengguna B tidak boleh melihat/mengubah bukti milik Pengguna A
    const aksesBuktiA = await reqJson(`/api/bukti/${buktiId}`, {
      method: 'PUT',
      token: tokenB,
      body: {
        jenis: 'lainnya',
        judul: 'Retas',
        tautan: 'https://example.com',
      },
    });
    assert.equal(aksesBuktiA.status, 403);

    // Pengguna A ubah dan hapus buktinya sendiri
    const ubahBukti = await reqJson(`/api/bukti/${buktiId}`, {
      method: 'PUT',
      token: tokenA,
      body: {
        jenis: 'sertifikat',
        judul: 'Sertifikat UX',
        tautan: 'https://example.com/sertif',
        catatan: 'Lulus',
      },
    });
    assert.equal(ubahBukti.status, 200);
    assert.equal(ubahBukti.data.bukti.jenis, 'sertifikat');

    const hapusBukti = await reqJson(`/api/bukti/${buktiId}`, {
      method: 'DELETE',
      token: tokenA,
    });
    assert.equal(hapusBukti.status, 200);
  });
});
