import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/tema_provider.dart';
import '../../widgets/kartu_kerangka.dart';
import '../../widgets/logo_jenjang.dart';

/// Panel admin untuk mengelola data master (kerangka F0).
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final temaProvider = context.watch<TemaProvider>();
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
          judul: 'Panel Admin',
          tahapTarget: 'Tahap F5',
          deskripsi:
              'Halaman ini akan digunakan oleh admin untuk menambah, mengubah, dan menonaktifkan karier, keterampilan, pemetaan bobot/tingkat, serta sumber belajar.',
          aksiTambahan: OutlinedButton.icon(
            onPressed: () => context.go('/masuk'),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Kembali ke Halaman Masuk'),
          ),
        ),
      ),
    );
  }
}
