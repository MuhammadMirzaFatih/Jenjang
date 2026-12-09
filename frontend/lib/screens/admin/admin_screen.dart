import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/akun_provider.dart';
import '../../providers/bukti_provider.dart';
import '../../providers/karier_provider.dart';
import '../../providers/penilaian_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../providers/tema_provider.dart';
import '../../widgets/kartu_kerangka.dart';
import '../../widgets/logo_jenjang.dart';

/// Panel admin untuk mengelola data master. Pengelolaan penuh dikerjakan pada Tahap F5.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final temaProvider = context.watch<TemaProvider>();
    final akunProvider = context.watch<AkunProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const LogoJenjang(),
        actions: [
          IconButton(
            tooltip: temaProvider.apakahGelap
                ? 'Ganti ke mode terang'
                : 'Ganti ke mode gelap',
            onPressed: () =>
                temaProvider.aturModeGelap(!temaProvider.apakahGelap),
            icon: Icon(
              temaProvider.apakahGelap
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Profil dan pengaturan',
            onPressed: () => context.push('/profil'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: KartuKerangka(
          ikon: Icons.admin_panel_settings_outlined,
          judul: 'Panel Admin (${akunProvider.penggunaAktif?.nama ?? 'Admin'})',
          tahapTarget: 'Tahap F5',
          deskripsi:
              'Anda masuk sebagai admin. Halaman ini akan digunakan untuk menambah, mengubah, dan menonaktifkan karier, keterampilan, pemetaan bobot/tingkat, serta sumber belajar.',
          aksiTambahan: OutlinedButton.icon(
            onPressed: () async {
              context.read<KarierProvider>().bersihkan();
              context.read<PenilaianProvider>().bersihkan();
              context.read<RoadmapProvider>().bersihkan();
              context.read<BuktiProvider>().bersihkan();
              await akunProvider.keluar();
              if (context.mounted) {
                context.go('/masuk');
              }
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar'),
          ),
        ),
      ),
    );
  }
}
