const jwt = require('jsonwebtoken');
const { ApiError } = require('./error');

/**
 * Middleware untuk memverifikasi token JWT pada header Authorization: Bearer <token>.
 * Memeriksa keaktifan akun di basis data dan menempelkan data pengguna ke req.pengguna.
 */
function buatWajibMasuk({ pool, jwtSecret }) {
  return async (req, _res, next) => {
    try {
      const header = req.headers.authorization || '';
      if (!header.startsWith('Bearer ')) {
        throw new ApiError(401, 'Akses ditolak. Token masuk wajib disertakan.');
      }

      const token = header.slice(7).trim();
      if (!token) {
        throw new ApiError(401, 'Akses ditolak. Token tidak ditemukan.');
      }

      let payload;
      try {
        payload = jwt.verify(token, jwtSecret);
      } catch (_e) {
        throw new ApiError(401, 'Token tidak valid atau sudah kedaluwarsa.');
      }

      const [baris] = await pool.query(
        'SELECT id, nama, email, peran FROM pengguna WHERE id = ? LIMIT 1',
        [payload.sub]
      );
      if (baris.length === 0) {
        throw new ApiError(401, 'Akun pengguna tidak ditemukan.');
      }

      req.pengguna = baris[0];
      return next();
    } catch (err) {
      return next(err);
    }
  };
}

/**
 * Middleware untuk membatasi akses berdasarkan peran akun ('pengguna' atau 'admin').
 */
function wajibPeran(...peranDiizinkan) {
  return (req, _res, next) => {
    if (!req.pengguna) {
      return next(new ApiError(401, 'Silakan masuk terlebih dahulu.'));
    }
    if (!peranDiizinkan.includes(req.pengguna.peran)) {
      return next(
        new ApiError(403, 'Anda tidak memiliki izin untuk mengakses fitur ini.')
      );
    }
    return next();
  };
}

module.exports = { buatWajibMasuk, wajibPeran };
