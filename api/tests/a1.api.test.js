const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');

const { buatPoolDb } = require('../src/config/db');
const { buatAplikasi } = require('../src/app');

describe('Uji Endpoint Tahap A1 (Akun, Peran, Karier, Target, dan Penilaian)', () => {
  let pool;
  let server;
  let baseUrl;
  const emailUjiBaru = `uji.a1.${Date.now()}@jenjang.test`;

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
      await pool.query('DELETE FROM pengguna WHERE email = ?', [emailUjiBaru]);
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
    return { status: res.status, headers: res.headers, data };
  }

  it('menolak akses tanpa token pada seluruh endpoint terproteksi dan mengaktifkan CORS', async () => {
    const r1 = await reqJson('/api/akun/saya');
    assert.equal(r1.status, 401);
    assert.ok(r1.headers.get('access-control-allow-origin'));

    const r2 = await reqJson('/api/karier');
    assert.equal(r2.status, 401);

    const r3 = await reqJson('/api/target-karier');
    assert.equal(r3.status, 401);

    const r4 = await reqJson('/api/penilaian');
    assert.equal(r4.status, 401);
  });

  it('masuk akun contoh A, tolak sandi salah, dan tidak mengembalikan kata sandi', async () => {
    const gagal = await reqJson('/api/akun/masuk', {
      method: 'POST',
      body: { email: 'pengguna@jenjang.test', kata_sandi: 'Salah12345' },
    });
    assert.equal(gagal.status, 401);

    const sukses = await reqJson('/api/akun/masuk', {
      method: 'POST',
      body: { email: 'pengguna@jenjang.test', kata_sandi: 'Pengguna12345' },
    });
    assert.equal(sukses.status, 200);
    assert.ok(sukses.data.token);
    assert.equal(sukses.data.pengguna.email, 'pengguna@jenjang.test');
    assert.equal(sukses.data.pengguna.kata_sandi, undefined);
    assert.equal(sukses.data.pengguna.kata_sandi_hash, undefined);

    const saya = await reqJson('/api/akun/saya', { token: sukses.data.token });
    assert.equal(saya.status, 200);
    assert.equal(saya.data.pengguna.nama, 'Budi Santoso');

    const target = await reqJson('/api/target-karier', {
      token: sukses.data.token,
    });
    assert.equal(target.status, 200);
    assert.equal(target.data.target.karier.nama, 'UI/UX Designer');
    assert.equal(target.data.target.waktu_belajar_per_minggu, 10);

    const penilaian = await reqJson('/api/penilaian', {
      token: sukses.data.token,
    });
    assert.equal(penilaian.status, 200);
    assert.equal(penilaian.data.daftar_penilaian.length, 7);
    assert.equal(penilaian.data.waktu_belajar_per_minggu, 10);
  });

  it('daftar akun baru, validasi input, pilih target, dan simpan penilaian dengan validasi batas', async () => {
    const sandiPendek = await reqJson('/api/akun/daftar', {
      method: 'POST',
      body: { nama: 'Tes', email: emailUjiBaru, kata_sandi: '12345' },
    });
    assert.equal(sandiPendek.status, 400);

    const daftar = await reqJson('/api/akun/daftar', {
      method: 'POST',
      body: { nama: 'Penguji A1', email: emailUjiBaru, kata_sandi: 'Rahasia123' },
    });
    assert.equal(daftar.status, 201);
    const token = daftar.data.token;
    assert.equal(daftar.data.pengguna.peran, 'pengguna');

    // Duplikat email ditolak
    const duplikat = await reqJson('/api/akun/daftar', {
      method: 'POST',
      body: { nama: 'Duplikat', email: emailUjiBaru, kata_sandi: 'Rahasia123' },
    });
    assert.equal(duplikat.status, 409);

    // Ubah nama & ganti kata sandi
    const ubahNama = await reqJson('/api/akun/nama', {
      method: 'PUT',
      token,
      body: { nama: 'Penguji A1 Baru' },
    });
    assert.equal(ubahNama.status, 200);
    assert.equal(ubahNama.data.pengguna.nama, 'Penguji A1 Baru');

    const ubahSandi = await reqJson('/api/akun/sandi', {
      method: 'PUT',
      token,
      body: { kata_sandi_lama: 'Rahasia123', kata_sandi_baru: 'SandiBaru99' },
    });
    assert.equal(ubahSandi.status, 200);

    // Ambil daftar 5 karier
    const daftarKarier = await reqJson('/api/karier', { token });
    assert.equal(daftarKarier.status, 200);
    assert.equal(daftarKarier.data.daftar_karier.length, 5);

    // Pilih target karier Mobile Developer (Flutter) (id 5, 6 keterampilan)
    const pilihTarget = await reqJson('/api/target-karier', {
      method: 'PUT',
      token,
      body: { karier_id: 5 },
    });
    assert.equal(pilihTarget.status, 200);
    assert.equal(pilihTarget.data.target.karier.nama, 'Mobile Developer (Flutter)');
    const daftarKeterampilan = pilihTarget.data.target.karier.daftar_keterampilan;
    assert.equal(daftarKeterampilan.length, 6);

    // Waktu belajar di luar 5..40 ditolak
    const jamTidakValid = await reqJson('/api/penilaian', {
      method: 'PUT',
      token,
      body: {
        waktu_belajar_per_minggu: 4,
        daftar_penilaian: daftarKeterampilan.map((k) => ({
          keterampilan_id: k.keterampilan_id,
          tingkat: 2,
        })),
      },
    });
    assert.equal(jamTidakValid.status, 400);

    // Penilaian tidak lengkap ditolak
    const penilaianKurang = await reqJson('/api/penilaian', {
      method: 'PUT',
      token,
      body: {
        waktu_belajar_per_minggu: 10,
        daftar_penilaian: [
          { keterampilan_id: daftarKeterampilan[0].keterampilan_id, tingkat: 2 },
        ],
      },
    });
    assert.equal(penilaianKurang.status, 400);

    // Simpan penilaian lengkap valid
    const simpanValid = await reqJson('/api/penilaian', {
      method: 'PUT',
      token,
      body: {
        waktu_belajar_per_minggu: 12,
        daftar_penilaian: daftarKeterampilan.map((k) => ({
          keterampilan_id: k.keterampilan_id,
          tingkat: 2,
        })),
      },
    });
    assert.equal(simpanValid.status, 200);
    assert.equal(simpanValid.data.waktu_belajar_per_minggu, 12);
  });

  it('memeriksa peran admin (admin tidak memiliki target karier maupun penilaian)', async () => {
    const masukAdmin = await reqJson('/api/akun/masuk', {
      method: 'POST',
      body: { email: 'admin@jenjang.test', kata_sandi: 'Admin12345' },
    });
    assert.equal(masukAdmin.status, 200);
    assert.equal(masukAdmin.data.pengguna.peran, 'admin');

    const aksesTarget = await reqJson('/api/target-karier', {
      token: masukAdmin.data.token,
    });
    assert.equal(aksesTarget.status, 403);

    const aksesPenilaian = await reqJson('/api/penilaian', {
      token: masukAdmin.data.token,
    });
    assert.equal(aksesPenilaian.status, 403);
  });
});
