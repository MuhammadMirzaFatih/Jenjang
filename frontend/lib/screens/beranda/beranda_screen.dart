import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kartu_kerangka.dart';

/// Halaman beranda pengguna (kerangka F0).
class BerandaScreen extends StatelessWidget {
  const BerandaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: KartuKerangka(
        ikon: Icons.home_outlined,
        judul: 'Beranda',
        tahapTarget: 'Tahap F4',
        deskripsi:
            'Halaman ini akan menampilkan ringkasan kesiapan karier, progres roadmap, kartu Langkah Berikutnya, tugas minggu ini, grafik batang keterampilan, dan grafik garis riwayat kesiapan.',
        aksiTambahan: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: () => context.go('/karier'),
              icon: const Icon(Icons.work_outline_rounded),
              label: const Text('Buka Target Karier'),
            ),
            OutlinedButton.icon(
              onPressed: () => context.push('/profil'),
              icon: const Icon(Icons.person_outline_rounded),
              label: const Text('Buka Profil'),
            ),
          ],
        ),
      ),
    );
  }
}
