import 'package:flutter/material.dart';

import '../../widgets/kartu_kerangka.dart';

/// Halaman roadmap mingguan dan pelacak tugas (kerangka F0).
class RoadmapScreen extends StatelessWidget {
  const RoadmapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      child: KartuKerangka(
        ikon: Icons.map_outlined,
        judul: 'Roadmap Mingguan',
        tahapTarget: 'Tahap F2 & F3',
        deskripsi:
            'Menampilkan pembuatan roadmap belajar per minggu lengkap dengan rentang tanggal, sumber belajar, pelacakan penyelesaian tugas berurutan, serta riwayat arsip roadmap.',
      ),
    );
  }
}
