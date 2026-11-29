import 'package:flutter/material.dart';

import '../../widgets/kartu_kerangka.dart';

/// Halaman analisis kesenjangan berbobot (kerangka F0).
class AnalisisScreen extends StatelessWidget {
  const AnalisisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      child: KartuKerangka(
        ikon: Icons.analytics_outlined,
        judul: 'Analisis Kesenjangan',
        tahapTarget: 'Tahap F2',
        deskripsi:
            'Menampilkan persentase kesiapan, total skor kesenjangan, daftar keterampilan prioritas (Tinggi, Sedang, Rendah), serta daftar keterampilan yang sudah terpenuhi.',
      ),
    );
  }
}
