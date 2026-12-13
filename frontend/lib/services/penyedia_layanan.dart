import 'api/klien_api.dart';
import 'api/layanan_admin_api.dart';
import 'api/layanan_akun_api.dart';
import 'api/layanan_bukti_api.dart';
import 'api/layanan_karier_api.dart';
import 'api/layanan_penilaian_api.dart';
import 'api/layanan_roadmap_api.dart';
import 'contracts/layanan_admin.dart';
import 'contracts/layanan_akun.dart';
import 'contracts/layanan_bukti.dart';
import 'contracts/layanan_karier.dart';
import 'contracts/layanan_penilaian.dart';
import 'contracts/layanan_roadmap.dart';

/// Satu titik konfigurasi implementasi layanan di seluruh aplikasi.
///
/// Seluruh pemanggilan data memakai implementasi HTTP yang terhubung ke REST API
/// serta menyuntikkan [KlienApi] yang membawa token JWT sesi aktif.
class PenyediaLayanan {
  final LayananAkun akun;
  final LayananKarier karier;
  final LayananPenilaian penilaian;
  final LayananRoadmap roadmap;
  final LayananBukti bukti;
  final LayananAdmin admin;

  const PenyediaLayanan({
    required this.akun,
    required this.karier,
    required this.penilaian,
    required this.roadmap,
    required this.bukti,
    required this.admin,
  });

  /// Membentuk seluruh layanan yang terhubung ke REST API Jenjang.
  static Future<PenyediaLayanan> inisialisasi({KlienApi? klienApi}) async {
    return PenyediaLayanan.dariKlienApi(klienApi ?? KlienApi());
  }

  /// Membentuk instance layanan dari [KlienApi] tertentu (berguna untuk pengujian).
  factory PenyediaLayanan.dariKlienApi(KlienApi klien) {
    return PenyediaLayanan(
      akun: LayananAkunApi(klien),
      karier: LayananKarierApi(klien),
      penilaian: LayananPenilaianApi(klien),
      roadmap: LayananRoadmapApi(klien),
      bukti: LayananBuktiApi(klien),
      admin: LayananAdminApi(klien),
    );
  }
}
