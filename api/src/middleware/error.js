/**
 * Kelas kesalahan HTTP dengan pesan yang ramah untuk antarmuka pengguna.
 */
class ApiError extends Error {
  constructor(status, pesan) {
    super(pesan);
    this.status = status;
    this.pesan = pesan;
  }
}

/**
 * Pembungkus handler async Express agar pengecualian diteruskan ke middleware error.
 */
function tangkapAsync(handler) {
  return (req, res, next) => {
    Promise.resolve(handler(req, res, next)).catch(next);
  };
}

/**
 * Middleware penangan galat terpusat agar format respons selalu konsisten.
 */
function penanganGalat(err, req, res, _next) {
  if (err instanceof ApiError) {
    return res.status(err.status).json({ pesan: err.pesan });
  }

  // Galat sintaks JSON pada body request
  if (err instanceof SyntaxError && err.status === 400 && 'body' in err) {
    return res.status(400).json({ pesan: 'Format JSON permintaan tidak valid.' });
  }

  console.error('Galat server:', err);
  return res.status(500).json({ pesan: 'Terjadi kesalahan pada server.' });
}

module.exports = { ApiError, tangkapAsync, penanganGalat };
