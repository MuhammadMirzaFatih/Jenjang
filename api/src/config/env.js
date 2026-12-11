const path = require('path');
const dotenv = require('dotenv');

// Muat variabel lingkungan dari api/.env jika tersedia.
dotenv.config({ path: path.resolve(__dirname, '../../.env') });

/**
 * Mengambil konfigurasi aplikasi dari environment variables.
 * Kunci rahasia JWT wajib disediakan melalui .env atau environment.
 */
function ambilKonfigurasiEnv() {
  const jwtSecret = process.env.JWT_SECRET;
  if (!jwtSecret || jwtSecret.trim() === '') {
    throw new Error('Variabel lingkungan JWT_SECRET wajib diisi.');
  }

  return {
    port: Number(process.env.PORT || 3000),
    nodeEnv: process.env.NODE_ENV || 'development',
    corsOrigin: process.env.CORS_ORIGIN || '*',
    jwtSecret,
    jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
    db: {
      host: process.env.DB_HOST || '127.0.0.1',
      port: Number(process.env.DB_PORT || 3306),
      user: process.env.DB_USER || 'root',
      password: process.env.DB_PASSWORD || '',
      database: process.env.DB_NAME || 'jenjang_db',
    },
  };
}

module.exports = { ambilKonfigurasiEnv };
