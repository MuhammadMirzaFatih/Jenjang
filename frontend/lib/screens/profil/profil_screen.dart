import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/akun_provider.dart';
import '../../providers/bukti_provider.dart';
import '../../providers/karier_provider.dart';
import '../../providers/penilaian_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../providers/tema_provider.dart';
import '../../widgets/penanda_status.dart';

/// Halaman profil dan pengaturan tampilan (mode terang/gelap).
/// Menampilkan label kecil "Mode data tiruan" selama Lapisan 1.
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final temaProvider = context.watch<TemaProvider>();
    final akunProvider = context.watch<AkunProvider>();
    final pengguna = akunProvider.penggunaAktif;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Pengaturan'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor:
                                skema.primary.withValues(alpha: 0.14),
                            child: Icon(
                              Icons.person_outline_rounded,
                              color: skema.primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pengguna?.nama ?? '-',
                                  style: tema.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  pengguna?.email ?? '-',
                                  style: tema.textTheme.bodySmall?.copyWith(
                                    color: skema.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (akunProvider.apakahModeTiruan) ...[
                        const SizedBox(height: 16),
                        PenandaStatus(
                          teks: 'Mode data tiruan',
                          ikon: Icons.science_outlined,
                          warna: skema.secondary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: SwitchListTile(
                  value: temaProvider.apakahGelap,
                  onChanged: (nilai) => temaProvider.aturModeGelap(nilai),
                  secondary: Icon(
                    temaProvider.apakahGelap
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                  ),
                  title: const Text('Mode gelap'),
                  subtitle: const Text(
                    'Simpan pilihan tampilan terang atau gelap di perangkat',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pengelolaan Akun',
                        style: tema.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Fitur ubah nama dan ganti kata sandi akan ditambahkan pada tahap F5.',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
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
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
