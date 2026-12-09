-- Skema basis data MySQL untuk aplikasi Jenjang
-- Dapat dijalankan langsung dari kondisi basis data kosong.

CREATE DATABASE IF NOT EXISTS jenjang_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE jenjang_db;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS riwayat_kesiapan;
DROP TABLE IF EXISTS bukti_kompetensi;
DROP TABLE IF EXISTS tugas_roadmap;
DROP TABLE IF EXISTS roadmap;
DROP TABLE IF EXISTS penilaian_keterampilan;
DROP TABLE IF EXISTS target_karier_pengguna;
DROP TABLE IF EXISTS sumber_belajar;
DROP TABLE IF EXISTS karier_keterampilan;
DROP TABLE IF EXISTS keterampilan;
DROP TABLE IF EXISTS karier;
DROP TABLE IF EXISTS pengguna;

SET FOREIGN_KEY_CHECKS = 1;

-- 1. Tabel pengguna (peran: pengguna atau admin)
CREATE TABLE pengguna (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nama VARCHAR(120) NOT NULL,
  email VARCHAR(191) NOT NULL,
  kata_sandi_hash VARCHAR(255) NOT NULL,
  peran ENUM('pengguna', 'admin') NOT NULL DEFAULT 'pengguna',
  dibuat_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  diperbarui_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_pengguna_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Tabel karier
CREATE TABLE karier (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nama VARCHAR(120) NOT NULL,
  deskripsi TEXT NOT NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  dibuat_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  diperbarui_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_karier_nama (nama)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Tabel keterampilan
CREATE TABLE keterampilan (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nama VARCHAR(120) NOT NULL,
  kategori VARCHAR(60) NOT NULL,
  jam_per_tingkat TINYINT UNSIGNED NOT NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  dibuat_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  diperbarui_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_keterampilan_nama (nama),
  CONSTRAINT chk_jam_per_tingkat CHECK (jam_per_tingkat BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Tabel pemetaan karier dan keterampilan (tingkat_dibutuhkan 1..4, bobot 1..5)
CREATE TABLE karier_keterampilan (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  karier_id INT UNSIGNED NOT NULL,
  keterampilan_id INT UNSIGNED NOT NULL,
  tingkat_dibutuhkan TINYINT UNSIGNED NOT NULL,
  bobot TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_karier_keterampilan (karier_id, keterampilan_id),
  CONSTRAINT fk_kk_karier FOREIGN KEY (karier_id) REFERENCES karier (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_kk_keterampilan FOREIGN KEY (keterampilan_id) REFERENCES keterampilan (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_tingkat_dibutuhkan CHECK (tingkat_dibutuhkan BETWEEN 1 AND 4),
  CONSTRAINT chk_bobot CHECK (bobot BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Tabel target karier pengguna (menyimpan target aktif serta waktu belajar mingguan)
CREATE TABLE target_karier_pengguna (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pengguna_id INT UNSIGNED NOT NULL,
  karier_id INT UNSIGNED NOT NULL,
  waktu_belajar_per_minggu TINYINT UNSIGNED NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  dipilih_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_target_pengguna_aktif (pengguna_id, aktif),
  CONSTRAINT fk_target_pengguna FOREIGN KEY (pengguna_id) REFERENCES pengguna (id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_target_karier FOREIGN KEY (karier_id) REFERENCES karier (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_target_waktu_belajar CHECK (
    waktu_belajar_per_minggu IS NULL OR waktu_belajar_per_minggu BETWEEN 5 AND 40
  )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Tabel penilaian keterampilan awal pengguna (skala 0..4)
CREATE TABLE penilaian_keterampilan (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pengguna_id INT UNSIGNED NOT NULL,
  keterampilan_id INT UNSIGNED NOT NULL,
  tingkat TINYINT UNSIGNED NOT NULL,
  diperbarui_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_penilaian_pengguna_keterampilan (pengguna_id, keterampilan_id),
  CONSTRAINT fk_penilaian_pengguna FOREIGN KEY (pengguna_id) REFERENCES pengguna (id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_penilaian_keterampilan FOREIGN KEY (keterampilan_id) REFERENCES keterampilan (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_penilaian_tingkat CHECK (tingkat BETWEEN 0 AND 4)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Tabel roadmap belajar mingguan (status: aktif atau arsip)
CREATE TABLE roadmap (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pengguna_id INT UNSIGNED NOT NULL,
  karier_id INT UNSIGNED NOT NULL,
  status ENUM('aktif', 'arsip') NOT NULL DEFAULT 'aktif',
  waktu_belajar_per_minggu TINYINT UNSIGNED NOT NULL,
  tanggal_mulai DATE NOT NULL,
  dibuat_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_roadmap_pengguna_status (pengguna_id, status),
  CONSTRAINT fk_roadmap_pengguna FOREIGN KEY (pengguna_id) REFERENCES pengguna (id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_roadmap_karier FOREIGN KEY (karier_id) REFERENCES karier (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_roadmap_waktu_belajar CHECK (waktu_belajar_per_minggu BETWEEN 5 AND 40)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Tabel tugas pada roadmap mingguan
CREATE TABLE tugas_roadmap (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  roadmap_id INT UNSIGNED NOT NULL,
  keterampilan_id INT UNSIGNED NOT NULL,
  minggu SMALLINT UNSIGNED NOT NULL,
  urutan SMALLINT UNSIGNED NOT NULL,
  tingkat_target TINYINT UNSIGNED NOT NULL,
  judul VARCHAR(255) NOT NULL,
  estimasi_jam TINYINT UNSIGNED NOT NULL,
  selesai TINYINT(1) NOT NULL DEFAULT 0,
  waktu_selesai DATETIME NULL,
  PRIMARY KEY (id),
  KEY idx_tugas_roadmap_urutan (roadmap_id, urutan),
  CONSTRAINT fk_tugas_roadmap FOREIGN KEY (roadmap_id) REFERENCES roadmap (id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_tugas_keterampilan FOREIGN KEY (keterampilan_id) REFERENCES keterampilan (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_tugas_minggu CHECK (minggu >= 1),
  CONSTRAINT chk_tugas_urutan CHECK (urutan >= 1),
  CONSTRAINT chk_tugas_tingkat_target CHECK (tingkat_target BETWEEN 1 AND 4),
  CONSTRAINT chk_tugas_estimasi_jam CHECK (estimasi_jam BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Tabel sumber belajar per keterampilan dan tingkat target
CREATE TABLE sumber_belajar (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  keterampilan_id INT UNSIGNED NOT NULL,
  tingkat_target TINYINT UNSIGNED NOT NULL,
  judul VARCHAR(255) NOT NULL,
  tipe ENUM('dokumentasi', 'artikel', 'video', 'latihan') NOT NULL,
  tautan VARCHAR(500) NOT NULL,
  perlu_diverifikasi TINYINT(1) NOT NULL DEFAULT 0,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  dibuat_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_sumber_keterampilan_tingkat (keterampilan_id, tingkat_target, aktif),
  CONSTRAINT fk_sumber_keterampilan FOREIGN KEY (keterampilan_id) REFERENCES keterampilan (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_sumber_tingkat_target CHECK (tingkat_target BETWEEN 1 AND 4)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. Tabel bukti kompetensi yang ditautkan ke tugas roadmap
CREATE TABLE bukti_kompetensi (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pengguna_id INT UNSIGNED NOT NULL,
  tugas_roadmap_id INT UNSIGNED NOT NULL,
  jenis ENUM('proyek', 'sertifikat', 'lainnya') NOT NULL,
  judul VARCHAR(200) NOT NULL,
  tautan VARCHAR(500) NOT NULL,
  catatan TEXT NULL,
  dibuat_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  diperbarui_pada TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_bukti_pengguna_tugas (pengguna_id, tugas_roadmap_id),
  CONSTRAINT fk_bukti_pengguna FOREIGN KEY (pengguna_id) REFERENCES pengguna (id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_bukti_tugas FOREIGN KEY (tugas_roadmap_id) REFERENCES tugas_roadmap (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. Tabel riwayat kesiapan pengguna (bagian 5.6 PRD)
CREATE TABLE riwayat_kesiapan (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  pengguna_id INT UNSIGNED NOT NULL,
  karier_id INT UNSIGNED NOT NULL,
  kesiapan TINYINT UNSIGNED NOT NULL,
  waktu_catat DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_riwayat_pengguna_waktu (pengguna_id, waktu_catat),
  CONSTRAINT fk_riwayat_pengguna FOREIGN KEY (pengguna_id) REFERENCES pengguna (id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_riwayat_karier FOREIGN KEY (karier_id) REFERENCES karier (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_riwayat_kesiapan CHECK (kesiapan BETWEEN 0 AND 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
