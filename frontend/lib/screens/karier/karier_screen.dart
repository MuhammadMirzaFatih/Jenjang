import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kartu_kerangka.dart';

/// Halaman pemilihan target karier (kerangka F0).
class KarierScreen extends StatelessWidget {
  const KarierScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: KartuKerangka(
        ikon: Icons.work_outline_rounded,
        judul: 'Target Karier',
        tahapTarget: 'Tahap F1',
        deskripsi:
            'Menampilkan 5 pilihan karier (UI/UX Designer, Frontend Developer, Data Analyst, Digital Marketer, Mobile Developer Flutter) beserta deskripsi dan jumlah keterampilannya.',
        aksiTambahan: FilledButton.icon(
          onPressed: () => context.push('/penilaian'),
          icon: const Icon(Icons.tune_rounded),
          label: const Text('Pratinjau Halaman Penilaian'),
        ),
      ),
    );
  }
}
