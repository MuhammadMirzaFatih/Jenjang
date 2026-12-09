import 'package:go_router/go_router.dart';

import '../../providers/akun_provider.dart';
import '../../screens/admin/admin_screen.dart';
import '../../screens/analisis/analisis_screen.dart';
import '../../screens/auth/daftar_screen.dart';
import '../../screens/auth/masuk_screen.dart';
import '../../screens/beranda/beranda_screen.dart';
import '../../screens/bukti/bukti_screen.dart';
import '../../screens/karier/karier_screen.dart';
import '../../screens/penilaian/penilaian_screen.dart';
import '../../screens/profil/profil_screen.dart';
import '../../screens/roadmap/roadmap_screen.dart';
import '../../widgets/kerangka_navigasi.dart';

/// Konfigurasi rute navigasi aplikasi Jenjang dengan proteksi sesi dan peran.
class AppRouter {
  AppRouter._();

  static GoRouter buatRouter(AkunProvider akunProvider) {
    return GoRouter(
      initialLocation: '/masuk',
      refreshListenable: akunProvider,
      redirect: (context, state) {
        final sudahMasuk = akunProvider.apakahSudahMasuk;
        final apakahAdmin = akunProvider.apakahAdmin;
        final lokasi = state.matchedLocation;
        final diHalamanAuth = lokasi == '/masuk' || lokasi == '/daftar';

        // Belum masuk: paksa kembali ke halaman masuk kecuali sedang di /masuk atau /daftar.
        if (!sudahMasuk && !diHalamanAuth) {
          return '/masuk';
        }

        // Sudah masuk tapi masih di halaman auth: arahkan sesuai peran.
        if (sudahMasuk && diHalamanAuth) {
          return apakahAdmin ? '/admin' : '/beranda';
        }

        // Admin hanya mengakses panel admin dan halaman profil/pengaturan.
        if (sudahMasuk &&
            apakahAdmin &&
            lokasi != '/admin' &&
            lokasi != '/profil') {
          return '/admin';
        }

        // Pengguna biasa dilarang membuka halaman panel admin.
        if (sudahMasuk && !apakahAdmin && lokasi == '/admin') {
          return '/beranda';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/masuk',
          builder: (context, state) => const MasukScreen(),
        ),
        GoRoute(
          path: '/daftar',
          builder: (context, state) => const DaftarScreen(),
        ),
        GoRoute(
          path: '/penilaian',
          builder: (context, state) => const PenilaianScreen(),
        ),
        GoRoute(
          path: '/profil',
          builder: (context, state) => const ProfilScreen(),
        ),
        GoRoute(
          path: '/admin',
          builder: (context, state) => const AdminScreen(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return KerangkaNavigasi(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/beranda',
                  builder: (context, state) => const BerandaScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/karier',
                  builder: (context, state) => const KarierScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/analisis',
                  builder: (context, state) => const AnalisisScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/roadmap',
                  builder: (context, state) => const RoadmapScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/bukti',
                  builder: (context, state) => const BuktiScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
