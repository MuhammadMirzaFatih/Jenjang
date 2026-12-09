import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/akun_provider.dart';
import '../../providers/karier_provider.dart';
import '../../widgets/kartu_kerangka.dart';

/// Halaman beranda pengguna. Grafik & ringkasan roadmap lengkap dibangun di Tahap F4.
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<KarierProvider>().muatData();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pengguna = context.watch<AkunProvider>().penggunaAktif;
    final target = context.watch<KarierProvider>().targetAktif;

    final infoTarget = target?.karier != null
        ? 'Target karier aktif saat ini: ${target!.karier!.nama}'
            '${target.waktuBelajarPerMinggu != null ? ' (${target.waktuBelajarPerMinggu} jam/minggu).' : '.'}'
        : 'Anda belum memilih target karier. Mulai dengan memilih target karier dan mengisi penilaian keterampilan.';

    return SingleChildScrollView(
      child: KartuKerangka(
        ikon: Icons.home_outlined,
        judul: 'Halo, ${pengguna?.nama ?? 'Pengguna'}',
        tahapTarget: 'Tahap F4',
        deskripsi:
            '$infoTarget Grafik kesiapan, langkah berikutnya, dan tugas minggu ini akan ditambahkan pada tahap F4.',
        aksiTambahan: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: () => context.go('/karier'),
              icon: const Icon(Icons.work_outline_rounded),
              label: const Text('Target Karier'),
            ),
            OutlinedButton.icon(
              onPressed: () => context.push('/penilaian'),
              icon: const Icon(Icons.tune_rounded),
              label: const Text('Penilaian Keterampilan'),
            ),
          ],
        ),
      ),
    );
  }
}
