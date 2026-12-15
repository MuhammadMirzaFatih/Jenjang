-- Data awal aplikasi Jenjang (Bagian 6 PRD)
-- Jalankan setelah db/schema.sql pada basis data jenjang_db.

USE jenjang_db;
SET NAMES utf8mb4;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE riwayat_kesiapan;
TRUNCATE TABLE bukti_kompetensi;
TRUNCATE TABLE tugas_roadmap;
TRUNCATE TABLE roadmap;
TRUNCATE TABLE penilaian_keterampilan;
TRUNCATE TABLE target_karier_pengguna;
TRUNCATE TABLE sumber_belajar;
TRUNCATE TABLE karier_keterampilan;
TRUNCATE TABLE keterampilan;
TRUNCATE TABLE karier;
TRUNCATE TABLE pengguna;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. Keterampilan (21)
INSERT INTO keterampilan (id, nama, kategori, jam_per_tingkat, aktif) VALUES
  (1, 'Riset pengguna', 'Desain', 4, 1),
  (2, 'Wireframe dan prototipe', 'Desain', 4, 1),
  (3, 'Desain antarmuka visual', 'Desain', 4, 1),
  (4, 'Pengujian kegunaan', 'Desain', 4, 1),
  (5, 'HTML dan CSS', 'Pemrograman', 4, 1),
  (6, 'JavaScript', 'Pemrograman', 5, 1),
  (7, 'Framework web (React)', 'Pemrograman', 5, 1),
  (8, 'Git dan GitHub', 'Pemrograman', 3, 1),
  (9, 'API dan integrasi data', 'Pemrograman', 4, 1),
  (10, 'Dart dan Flutter', 'Pemrograman', 5, 1),
  (11, 'Basis data dan SQL', 'Pemrograman', 4, 1),
  (12, 'Excel dan spreadsheet', 'Data', 3, 1),
  (13, 'Python untuk data', 'Data', 5, 1),
  (14, 'Statistik dasar', 'Data', 4, 1),
  (15, 'Visualisasi data', 'Data', 4, 1),
  (16, 'Dasar pemasaran digital', 'Pemasaran', 3, 1),
  (17, 'Pembuatan konten', 'Pemasaran', 4, 1),
  (18, 'Analitik media sosial dan iklan', 'Pemasaran', 4, 1),
  (19, 'SEO', 'Pemasaran', 4, 1),
  (20, 'Komunikasi dan presentasi', 'Umum', 3, 1),
  (21, 'Penyusunan portofolio', 'Umum', 3, 1);

-- 2. Karier (5)
INSERT INTO karier (id, nama, deskripsi, aktif) VALUES
  (1, 'UI/UX Designer', 'Merancang pengalaman dan antarmuka produk digital yang mudah digunakan, efektif, dan menarik secara visual.', 1),
  (2, 'Frontend Developer', 'Membangun antarmuka aplikasi web interaktif dan responsif menggunakan teknologi web modern.', 1),
  (3, 'Data Analyst', 'Mengolah, menganalisis, dan memvisualisasikan data untuk mendukung pengambilan keputusan bisnis.', 1),
  (4, 'Digital Marketer', 'Merencanakan dan mengevaluasi kampanye pemasaran digital melalui konten, SEO, dan analitik iklan.', 1),
  (5, 'Mobile Developer (Flutter)', 'Mengembangkan aplikasi mobile lintas platform Android dan iOS menggunakan kerangka kerja Flutter.', 1);

-- 3. Pemetaan Karier - Keterampilan (33)
INSERT INTO karier_keterampilan (id, karier_id, keterampilan_id, tingkat_dibutuhkan, bobot) VALUES
  (1, 1, 1, 3, 5),
  (2, 1, 2, 4, 5),
  (3, 1, 3, 4, 5),
  (4, 1, 4, 3, 4),
  (5, 1, 5, 2, 2),
  (6, 1, 20, 3, 3),
  (7, 1, 21, 3, 4),
  (8, 2, 5, 4, 5),
  (9, 2, 6, 4, 5),
  (10, 2, 7, 3, 4),
  (11, 2, 8, 3, 3),
  (12, 2, 9, 3, 3),
  (13, 2, 3, 2, 2),
  (14, 2, 21, 3, 3),
  (15, 3, 12, 3, 3),
  (16, 3, 11, 4, 5),
  (17, 3, 13, 3, 4),
  (18, 3, 14, 3, 4),
  (19, 3, 15, 4, 5),
  (20, 3, 20, 3, 3),
  (21, 3, 21, 3, 3),
  (22, 4, 16, 4, 5),
  (23, 4, 17, 4, 5),
  (24, 4, 18, 3, 4),
  (25, 4, 19, 3, 3),
  (26, 4, 20, 3, 3),
  (27, 4, 21, 2, 2),
  (28, 5, 10, 4, 5),
  (29, 5, 9, 3, 4),
  (30, 5, 11, 3, 3),
  (31, 5, 8, 3, 3),
  (32, 5, 3, 2, 3),
  (33, 5, 21, 3, 3);

-- 4. Sumber Belajar (72)
INSERT INTO sumber_belajar (id, keterampilan_id, tingkat_target, judul, tipe, tautan, perlu_diverifikasi, aktif) VALUES
  (1, 1, 1, 'Pengenalan Riset Pengguna (UX Research) - Nielsen Norman Group', 'artikel', 'https://www.nngroup.com/', 1, 1),
  (2, 1, 2, 'Dasar Wawancara dan Survei Pengguna - Interaction Design Foundation', 'artikel', 'https://www.interaction-design.org/', 1, 1),
  (3, 1, 3, 'Sintesis Riset dan Pembuatan Persona - Coursera UX Design', 'video', 'https://www.coursera.org/', 1, 1),
  (4, 2, 1, 'Pengenalan Wireframe dan Alur Pengguna - Figma Learn Design', 'artikel', 'https://www.figma.com/', 1, 1),
  (5, 2, 2, 'Membuat Wireframe Low-Fidelity di Figma - Figma Help Center', 'dokumentasi', 'https://help.figma.com/hc/en-us', 1, 1),
  (6, 2, 3, 'Prototipe Interaktif dan Komponen - Figma Help Center', 'latihan', 'https://help.figma.com/hc/en-us', 1, 1),
  (7, 2, 4, 'Sistem Desain dan Prototipe Lanjut - Figma Community', 'latihan', 'https://www.figma.com/', 1, 1),
  (8, 3, 1, 'Prinsip Dasar Tata Letak dan Tipografi - Material Design', 'dokumentasi', 'https://m3.material.io/', 1, 1),
  (9, 3, 2, 'Sistem Warna dan Kontras Aksesibilitas - Material Design', 'dokumentasi', 'https://m3.material.io/', 1, 1),
  (10, 3, 3, 'Desain Responsif dan Hierarki Visual - web.dev', 'artikel', 'https://web.dev/', 1, 1),
  (11, 3, 4, 'Membangun Design System Terstruktur - Material Design', 'dokumentasi', 'https://m3.material.io/', 1, 1),
  (12, 4, 1, 'Dasar Usability Testing - Nielsen Norman Group', 'artikel', 'https://www.nngroup.com/', 1, 1),
  (13, 4, 2, 'Menyusun Skenario Tugas Pengujian - Usability.gov / Digital.gov', 'dokumentasi', 'https://digital.gov/', 1, 1),
  (14, 4, 3, 'Evaluasi Heuristik dan Laporan Temuan UX - Nielsen Norman Group', 'artikel', 'https://www.nngroup.com/', 1, 1),
  (15, 5, 1, 'Dasar HTML Semantik - MDN Web Docs', 'dokumentasi', 'https://developer.mozilla.org/', 0, 1),
  (16, 5, 2, 'Dasar Styling CSS dan Box Model - MDN Web Docs', 'dokumentasi', 'https://developer.mozilla.org/', 0, 1),
  (17, 5, 3, 'Flexbox, Grid, dan Desain Responsif - web.dev', 'latihan', 'https://web.dev/', 1, 1),
  (18, 5, 4, 'Aksesibilitas Web dan Performa CSS - freeCodeCamp', 'latihan', 'https://www.freecodecamp.org/', 1, 1),
  (19, 6, 1, 'Sintaks Dasar dan Tipe Data JavaScript - MDN Web Docs', 'dokumentasi', 'https://developer.mozilla.org/', 0, 1),
  (20, 6, 2, 'Fungsi, Array, Objek, dan Manipulasi DOM - javascript.info', 'artikel', 'https://javascript.info/', 1, 1),
  (21, 6, 3, 'JavaScript Asinkron (Promise & Async/Await) - javascript.info', 'artikel', 'https://javascript.info/', 1, 1),
  (22, 6, 4, 'Pola Desain dan Algoritma JavaScript - freeCodeCamp', 'latihan', 'https://www.freecodecamp.org/', 1, 1),
  (23, 7, 1, 'Mulai Cepat Komponen dan JSX - Dokumentasi Resmi React', 'dokumentasi', 'https://react.dev/', 0, 1),
  (24, 7, 2, 'Mengelola State dan Interaktivitas - Dokumentasi Resmi React', 'dokumentasi', 'https://react.dev/', 0, 1),
  (25, 7, 3, 'Custom Hooks, Routing, dan Optimasi React - Dokumentasi Resmi React', 'dokumentasi', 'https://react.dev/', 0, 1),
  (26, 8, 1, 'Dasar Repositori, Commit, dan Branch - Dokumentasi Git', 'dokumentasi', 'https://git-scm.com/', 0, 1),
  (27, 8, 2, 'Kolaborasi dengan Pull Request di GitHub - GitHub Docs', 'dokumentasi', 'https://docs.github.com/', 0, 1),
  (28, 8, 3, 'Menangani Konflik Merge dan Alur Kerja Tim - GitHub Skills', 'latihan', 'https://skills.github.com/', 1, 1),
  (29, 9, 1, 'Mengenal HTTP, REST, dan JSON - MDN Web Docs', 'dokumentasi', 'https://developer.mozilla.org/', 0, 1),
  (30, 9, 2, 'Mengambil Data API dengan Fetch dan Penanganan Galat - MDN Web Docs', 'dokumentasi', 'https://developer.mozilla.org/', 0, 1),
  (31, 9, 3, 'Autentikasi Token dan Integrasi API Produksi - roadmap.sh', 'artikel', 'https://roadmap.sh/', 1, 1),
  (32, 10, 1, 'Dasar Bahasa Dart dan Null Safety - Dokumentasi Dart', 'dokumentasi', 'https://dart.dev/', 0, 1),
  (33, 10, 2, 'Pengenalan Widget dan Tata Letak Flutter - Dokumentasi Flutter', 'dokumentasi', 'https://docs.flutter.dev/', 0, 1),
  (34, 10, 3, 'Navigasi, State Management, dan HTTP di Flutter - Dokumentasi Flutter', 'dokumentasi', 'https://docs.flutter.dev/', 0, 1),
  (35, 10, 4, 'Arsitektur Bersih dan Pengujian Aplikasi Flutter - Dokumentasi Flutter', 'dokumentasi', 'https://docs.flutter.dev/', 0, 1),
  (36, 11, 1, 'Konsep Basis Data Relasional dan Kueri SELECT - W3Schools SQL', 'latihan', 'https://www.w3schools.com/', 1, 1),
  (37, 11, 2, 'Filter, Agregasi, dan Pengurutan SQL - SQLBolt', 'latihan', 'https://sqlbolt.com/', 1, 1),
  (38, 11, 3, 'Relasi Tabel, JOIN, dan Subquery - Dokumentasi MySQL', 'dokumentasi', 'https://dev.mysql.com/doc/', 1, 1),
  (39, 11, 4, 'Desain Skema, Indeks, dan Optimasi Kueri - Dokumentasi MySQL', 'dokumentasi', 'https://dev.mysql.com/doc/', 1, 1),
  (40, 12, 1, 'Dasar Lembar Kerja dan Rumus Dasar - Bantuan Microsoft Excel', 'dokumentasi', 'https://support.microsoft.com/', 1, 1),
  (41, 12, 2, 'Fungsi Logika, Pencarian (VLOOKUP/XLOOKUP), dan Pembersihan Data - ExcelJet', 'artikel', 'https://exceljet.net/', 1, 1),
  (42, 12, 3, 'PivotTable dan Ringkasan Data Interaktif - Bantuan Microsoft Excel', 'latihan', 'https://support.microsoft.com/', 1, 1),
  (43, 13, 1, 'Dasar Pemrograman Python - Dokumentasi Resmi Python', 'dokumentasi', 'https://docs.python.org/', 0, 1),
  (44, 13, 2, 'Manipulasi Data dengan Pandas - Kaggle Learn', 'latihan', 'https://www.kaggle.com/learn/pandas', 0, 1),
  (45, 13, 3, 'Pembersihan dan Analisis Data Eksploratif dengan Python - Dokumentasi Pandas', 'dokumentasi', 'https://pandas.pydata.org/', 0, 1),
  (46, 14, 1, 'Statistika Deskriptif: Rata-rata, Median, dan Sebaran - Khan Academy', 'video', 'https://www.khanacademy.org/', 0, 1),
  (47, 14, 2, 'Probabilitas dan Distribusi Data - Khan Academy', 'video', 'https://www.khanacademy.org/', 0, 1),
  (48, 14, 3, 'Uji Hipotesis dan Korelasi untuk Analisis Data - Khan Academy', 'latihan', 'https://www.khanacademy.org/', 0, 1),
  (49, 15, 1, 'Memilih Jenis Grafik yang Tepat - Data Viz Catalogue', 'artikel', 'https://datavizcatalogue.com/', 1, 1),
  (50, 15, 2, 'Membuat Grafik dengan Matplotlib/Seaborn - Kaggle Learn', 'latihan', 'https://www.kaggle.com/learn/data-visualization', 0, 1),
  (51, 15, 3, 'Merancang Dasbor Analitik di Looker Studio - Google Looker Studio', 'dokumentasi', 'https://lookerstudio.google.com/', 1, 1),
  (52, 15, 4, 'Bercerita dengan Data (Data Storytelling) - Coursera', 'video', 'https://www.coursera.org/', 1, 1),
  (53, 16, 1, 'Dasar-Dasar Pemasaran Digital - Google Skillshop', 'video', 'https://skillshop.withgoogle.com/', 1, 1),
  (54, 16, 2, 'Corong Pemasaran (Marketing Funnel) dan Persona Pelanggan - HubSpot Academy', 'artikel', 'https://academy.hubspot.com/', 1, 1),
  (55, 16, 3, 'Strategi Kampanye Multi-Kanal - HubSpot Academy', 'video', 'https://academy.hubspot.com/', 1, 1),
  (56, 16, 4, 'Perencanaan Anggaran dan ROI Pemasaran Digital - Google Skillshop', 'latihan', 'https://skillshop.withgoogle.com/', 1, 1),
  (57, 17, 1, 'Dasar Content Marketing dan Copywriting - HubSpot Academy', 'artikel', 'https://academy.hubspot.com/', 1, 1),
  (58, 17, 2, 'Menyusun Kalender Editorial dan Format Konten - HubSpot Academy', 'latihan', 'https://academy.hubspot.com/', 1, 1),
  (59, 17, 3, 'Desain Visual Konten Sosial Media - Canva Design School', 'video', 'https://www.canva.com/', 1, 1),
  (60, 17, 4, 'Distribusi Konten dan Optimasi Konversi - HubSpot Academy', 'artikel', 'https://academy.hubspot.com/', 1, 1),
  (61, 18, 1, 'Pengenalan Google Analytics - Google Skillshop', 'video', 'https://skillshop.withgoogle.com/', 1, 1),
  (62, 18, 2, 'Membaca Metrik Iklan dan Keterlibatan Media Sosial - Meta Blueprint', 'artikel', 'https://www.facebook.com/business/learn', 1, 1),
  (63, 18, 3, 'Pengujian A/B dan Optimasi Kampanye Iklan - Google Skillshop', 'latihan', 'https://skillshop.withgoogle.com/', 1, 1),
  (64, 19, 1, 'Panduan Pemula SEO - Google Search Central', 'dokumentasi', 'https://developers.google.com/search/docs', 1, 1),
  (65, 19, 2, 'Riset Kata Kunci dan SEO On-Page - Moz Learn SEO', 'artikel', 'https://moz.com/learn/seo', 1, 1),
  (66, 19, 3, 'SEO Teknis dan Pemantauan di Search Console - Google Search Central', 'dokumentasi', 'https://developers.google.com/search/docs', 1, 1),
  (67, 20, 1, 'Dasar Komunikasi Efektif di Tempat Kerja - Coursera', 'video', 'https://www.coursera.org/', 1, 1),
  (68, 20, 2, 'Menyusun Struktur Presentasi yang Jelas - TED Tips', 'artikel', 'https://www.ted.com/', 1, 1),
  (69, 20, 3, 'Presentasi Proyek ke Pemangku Kepentingan - Coursera', 'video', 'https://www.coursera.org/', 1, 1),
  (70, 21, 1, 'Menentukan Proyek dan Studi Kasus Awal - freeCodeCamp', 'artikel', 'https://www.freecodecamp.org/', 1, 1),
  (71, 21, 2, 'Menulis Studi Kasus dan Dokumentasi README di GitHub - GitHub Docs', 'dokumentasi', 'https://docs.github.com/', 0, 1),
  (72, 21, 3, 'Menyajikan Portofolio Siap Rekrutmen - roadmap.sh', 'artikel', 'https://roadmap.sh/', 1, 1);

-- 5. Akun Awal (kata sandi terenkripsi bcrypt; kata sandi asli tercantum di README.md)
INSERT INTO pengguna (id, nama, email, kata_sandi_hash, peran) VALUES
  (1, 'Admin Jenjang', 'admin@jenjang.test', '$2b$10$TGdlJD9LEk3NeV/lTw3Wn.i5rWITJjhZb8WKUA3WGu4xEKv6ut0Lq', 'admin'),
  (2, 'Budi Santoso', 'pengguna@jenjang.test', '$2b$10$flRP23Rgwwts1m94xiLN4.HerRAmaZWmUnppn94nSe4e7Xap2BTIi', 'pengguna'),
  (3, 'Siti Aminah', 'baru@jenjang.test', '$2b$10$/W6Q9UYXilzRx2ar/fyn4uhTsmYIqfH7FOTKB.bYxsCYx9JI8prHi', 'pengguna');

-- 6. Target Karier Awal Pengguna A
INSERT INTO target_karier_pengguna (pengguna_id, karier_id, waktu_belajar_per_minggu, aktif) VALUES
  (2, 1, 10, 1);

-- 7. Penilaian Awal Pengguna A (sesuai contoh uji 5.7 PRD)
INSERT INTO penilaian_keterampilan (pengguna_id, keterampilan_id, tingkat) VALUES
  (2, 1, 1),
  (2, 2, 2),
  (2, 3, 3),
  (2, 4, 0),
  (2, 5, 2),
  (2, 20, 3),
  (2, 21, 1);

-- 8. Riwayat Kesiapan Awal Pengguna A (51% sesuai contoh uji 5.7 PRD)
INSERT INTO riwayat_kesiapan (pengguna_id, karier_id, kesiapan) VALUES
  (2, 1, 51);
