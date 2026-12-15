# Jenjang

**Jenjang** adalah aplikasi mobile untuk membantu mahasiswa serta pencari kerja pemula (khususnya di bidang teknologi informasi dan desain digital) merencanakan persiapan karier secara terukur. Aplikasi ini menghubungkan target karier, penilaian keterampilan, analisis kesenjangan berbobot, penyusunan roadmap belajar mingguan, pelacakan bukti kompetensi, grafik kesiapan, serta panel admin untuk pengelolaan data master.

## Struktur Repositori

- `frontend/` — Aplikasi Flutter memakai `provider`, `go_router`, `http`, `fl_chart`, `url_launcher`, `flutter_secure_storage`, dan `shared_preferences`.
- `api/` — REST API Node.js + Express (`mysql2` kueri SQL langsung, `bcrypt`, `jsonwebtoken`, dan `cors`) beserta modul perhitungan `api/src/hitung/` dan uji unit Node.js `api/tests/`.
- `db/` — Skema basis data MySQL (`db/schema.sql`) dan data awal terenkripsi (`db/seed.sql`).
- `docs/` — Dokumen PRD (`PRD.md`), rancangan teknis (`rancangan.md`), dan laporan hasil pengujian (`hasil-pengujian.md`).

---

## Cara Menjalankan dari Nol (Basis Data, API, dan Frontend di Chrome)

1. Pastikan perangkat sudah terpasang **MySQL 8+**, **Node.js 18+**, **Flutter SDK (stabil terbaru)**, dan **Google Chrome**.
2. Aktifkan layanan MySQL lokal Anda (misalnya melalui Laragon, XAMPP, atau layanan MySQL sistem).
3. Dari folder utama `Jenjang`, buat tabel dan muat data awal ke MySQL dari kondisi kosong:
   ```powershell
   mysql -u root < db/schema.sql
   mysql -u root < db/seed.sql
   ```
   *(Tambahkan `-p` jika akun `root` MySQL Anda memakai kata sandi. Pada Laragon Windows, biner `mysql.exe` biasanya berada di `C:\laragon\bin\mysql\mysql-8.4.3-winx64\bin\mysql.exe`.)*
4. Salin berkas contoh konfigurasi lingkungan API:
   ```powershell
   copy api\.env.example api\.env
   ```
   *(Di macOS/Linux gunakan `cp api/.env.example api/.env`. Sesuaikan `DB_USER`, `DB_PASSWORD`, `DB_PORT`, dan ganti `JWT_SECRET` di `api/.env` jika berbeda.)*
5. Pasang dependensi API Node.js:
   ```powershell
   cd api
   npm install
   ```
6. Jalankan server REST API (`http://localhost:3000`):
   ```powershell
   npm start
   ```
7. Buka terminal baru, masuk ke folder `frontend`, lalu unduh dependensi Flutter:
   ```powershell
   cd frontend
   flutter pub get
   ```
8. Jalankan aplikasi **Jenjang** di Google Chrome:
   ```powershell
   flutter run -d chrome
   ```
   *(Untuk emulator Android, jalankan `flutter run` tanpa `-d chrome`; alamat API otomatis mengarah ke `http://10.0.2.2:3000/api`, atau tentukan manual dengan `--dart-define=API_BASE_URL=http://ALAMAT_IP:3000/api`.)*

---

## Akun Awal untuk Pengujian

Seluruh kata sandi di `db/seed.sql` disimpan terenkripsi menggunakan `bcrypt`. Akun siap pakai untuk mencoba aplikasi:

| Peran | Email | Kata Sandi | Kondisi Awal |
| :--- | :--- | :--- | :--- |
| **Admin** | `admin@jenjang.test` | `Admin12345` | Mengelola karier, keterampilan, pemetaan karier-keterampilan, dan sumber belajar |
| **Pengguna A** | `pengguna@jenjang.test` | `Pengguna12345` | Target **UI/UX Designer**, waktu belajar **10 jam/minggu**, penilaian sesuai contoh uji 5.7 (kesiapan awal **51%**) |
| **Pengguna B** | `baru@jenjang.test` | `Pengguna12345` | Akun baru tanpa target karier maupun penilaian |

---

## Menjalankan Pengujian Otomatis

- **Pengujian API & Aturan Perhitungan Bagian 5** (di folder `api/`, membutuhkan koneksi MySQL di `.env` atau variabel lingkungan `DB_*`):
  ```powershell
  cd api
  npm test
  ```
- **Analisis Statis & Pengujian Widget/Layanan Frontend** (di folder `frontend/`):
  ```powershell
  cd frontend
  flutter analyze
  flutter test
  ```
