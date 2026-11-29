import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kartu_kerangka.dart';

/// Halaman penilaian keterampilan dan waktu belajar mingguan (kerangka F0).
class PenilaianScreen extends StatelessWidget {
  const PenilaianScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Penilaian Keterampilan'),
      ),
      body: SingleChildScrollView(
        child: KartuKerangka(
          ikon: Icons.tune_rounded,
          judul: 'Penilaian & Waktu Belajar',
          tahapTarget: 'Tahap F1',
          deskripsi:
              'Pengguna menilai setiap keterampilan karier aktif pada skala 0 (Belum tahu) sampai 4 (Mahir) serta menentukan waktu belajar 5 sampai 40 jam per minggu.',
          aksiTambahan: OutlinedButton.icon(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Kembali'),
          ),
        ),
      ),
    );
  }
}
