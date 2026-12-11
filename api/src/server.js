const { ambilKonfigurasiEnv } = require('./config/env');
const { buatPoolDb } = require('./config/db');
const { buatAplikasi } = require('./app');

async function mulai() {
  const config = ambilKonfigurasiEnv();
  const pool = buatPoolDb(config.db);

  // Pastikan koneksi ke MySQL berhasil sebelum melayani permintaan.
  await pool.query('SELECT 1');

  const app = buatAplikasi({ pool, config });
  app.listen(config.port, () => {
    console.log(`Server API Jenjang berjalan di http://localhost:${config.port}`);
  });
}

mulai().catch((err) => {
  console.error('Gagal menjalankan Server API Jenjang:', err.message);
  process.exit(1);
});
