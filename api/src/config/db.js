const mysql = require('mysql2/promise');

/**
 * Membuat pool koneksi mysql2 dengan kueri SQL langsung (tanpa ORM).
 */
function buatPoolDb(dbConfig) {
  return mysql.createPool({
    host: dbConfig.host,
    port: dbConfig.port,
    user: dbConfig.user,
    password: dbConfig.password,
    database: dbConfig.database,
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
    charset: 'utf8mb4',
  });
}

module.exports = { buatPoolDb };
