import 'package:go_router/go_router.dart';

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

/// Konfigurasi rute navigasi aplikasi Jenjang menggunakan go_router.
class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: '/masuk',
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
