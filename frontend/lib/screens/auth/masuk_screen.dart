import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/tema_provider.dart';
import '../../widgets/logo_jenjang.dart';
import '../../widgets/penanda_status.dart';

/// Halaman masuk (kerangka F0). Form autentikasi penuh dikerjakan pada tahap F1.
class MasukScreen extends StatelessWidget {
  const MasukScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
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
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: LogoJenjang(ukuranIkon: 32, ukuranTeks: 24),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Masuk ke Jenjang',
                      style: tema.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Rencanakan target karier, nilai keterampilan, dan pantau kesiapan belajarmu.',
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: skema.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PenandaStatus(
                        teks: 'Kerangka F0 • Mode data tiruan',
                        ikon: Icons.science_outlined,
                        warna: skema.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Form masuk penuh dengan akun awal (pengguna@jenjang.test, baru@jenjang.test, admin@jenjang.test) akan aktif pada tahap F1. Gunakan tombol pratinjau di bawah untuk memeriksa navigasi dan tema.',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: skema.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => context.go('/beranda'),
                      icon: const Icon(Icons.explore_outlined),
                      label: const Text('Pratinjau Halaman Pengguna'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/admin'),
                      icon: const Icon(Icons.admin_panel_settings_outlined),
                      label: const Text('Pratinjau Panel Admin'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => context.go('/daftar'),
                      child: const Text('Belum punya akun? Daftar di sini'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
