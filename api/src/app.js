const express = require('express');
const cors = require('cors');

const { buatWajibMasuk } = require('./middleware/auth');
const { penanganGalat } = require('./middleware/error');
const { buatRuteAdmin } = require('./routes/admin.routes');
const { buatRuteAkun } = require('./routes/akun.routes');
const { buatRuteBukti } = require('./routes/bukti.routes');
const { buatRuteKarier } = require('./routes/karier.routes');
const { buatRutePenilaian } = require('./routes/penilaian.routes');
const { buatRuteRoadmap } = require('./routes/roadmap.routes');

/**
 * Membangun instance aplikasi Express lengkap dengan CORS, middleware token, dan seluruh rute.
 */
function buatAplikasi({ pool, config }) {
  const app = express();

  app.use(
    cors({
      origin: config.corsOrigin === '*' ? '*' : config.corsOrigin.split(','),
      credentials: false,
    })
  );
  app.use(express.json());

  const wajibMasuk = buatWajibMasuk({
    pool,
    jwtSecret: config.jwtSecret,
  });

  app.use('/api/akun', buatRuteAkun({ pool, config, wajibMasuk }));
  app.use('/api', buatRuteKarier({ pool, wajibMasuk }));
  app.use('/api/penilaian', buatRutePenilaian({ pool, wajibMasuk }));
  app.use('/api', buatRuteRoadmap({ pool, wajibMasuk }));
  app.use('/api/bukti', buatRuteBukti({ pool, wajibMasuk }));
  app.use('/api/admin', buatRuteAdmin({ pool, wajibMasuk }));

  app.use((_req, res) => {
    res.status(404).json({ pesan: 'Endpoint tidak ditemukan.' });
  });

  app.use(penanganGalat);

  return app;
}

module.exports = { buatAplikasi };
