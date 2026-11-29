import 'contracts/layanan_admin.dart';
import 'contracts/layanan_akun.dart';
import 'contracts/layanan_bukti.dart';
import 'contracts/layanan_karier.dart';
import 'contracts/layanan_penilaian.dart';
import 'contracts/layanan_roadmap.dart';
import 'tiruan/layanan_admin_tiruan.dart';
import 'tiruan/layanan_akun_tiruan.dart';
import 'tiruan/layanan_bukti_tiruan.dart';
import 'tiruan/layanan_karier_tiruan.dart';
import 'tiruan/layanan_penilaian_tiruan.dart';
import 'tiruan/layanan_roadmap_tiruan.dart';
import 'tiruan/penyimpanan_tiruan.dart';

/// Pilihan sumber data aplikasi.
/// Ubah nilai [modeAktif] di berkas ini saja saat beralih dari data tiruan ke API.
enum ModeLayanan {
  tiruan,
  api,
}

/// Satu titik konfigurasi implementasi layanan di seluruh aplikasi.
class PenyediaLayanan {
  static const ModeLayanan modeAktif = ModeLayanan.tiruan;

  final LayananAkun akun;
  final LayananKarier karier;
  final LayananPenilaian penilaian;
  final LayananRoadmap roadmap;
  final LayananBukti bukti;
  final LayananAdmin admin;

  const PenyediaLayanan._({
    required this.akun,
    required this.karier,
    required this.penilaian,
    required this.roadmap,
    required this.bukti,
    required this.admin,
  });

  bool get apakahModeTiruan => modeAktif == ModeLayanan.tiruan;

  /// Membentuk seluruh layanan sesuai [modeAktif] yang dipilih.
  static Future<PenyediaLayanan> inisialisasi() async {
    // Selama Lapisan 1, hanya mode tiruan yang aktif.
    // Pada Lapisan 4, implementasi HTTP API akan dipasang di sini.
    final penyimpanan = PenyimpananTiruan();
    await penyimpanan.muatDariAset();

    return _buatDariPenyimpanan(penyimpanan);
  }

  /// Membentuk layanan tiruan langsung dari string JSON (berguna untuk uji unit/widget).
  static PenyediaLayanan inisialisasiDariJson(String isiJson) {
    final penyimpanan = PenyimpananTiruan();
    penyimpanan.muatDariJsonString(isiJson);
    return _buatDariPenyimpanan(penyimpanan);
  }

  static PenyediaLayanan _buatDariPenyimpanan(PenyimpananTiruan penyimpanan) {
    return PenyediaLayanan._(
      akun: LayananAkunTiruan(penyimpanan),
      karier: LayananKarierTiruan(penyimpanan),
      penilaian: LayananPenilaianTiruan(penyimpanan),
      roadmap: LayananRoadmapTiruan(penyimpanan),
      bukti: LayananBuktiTiruan(penyimpanan),
      admin: LayananAdminTiruan(penyimpanan),
    );
  }
}
