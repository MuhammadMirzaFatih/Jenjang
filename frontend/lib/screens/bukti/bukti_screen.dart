import 'package:flutter/material.dart';

import '../../widgets/kartu_kerangka.dart';

/// Halaman Bukti Saya yang mengelompokkan bukti kompetensi per keterampilan (kerangka F0).
class BuktiScreen extends StatelessWidget {
  const BuktiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      child: KartuKerangka(
        ikon: Icons.folder_outlined,
        judul: 'Bukti Saya',
        tahapTarget: 'Tahap F3',
        deskripsi:
            'Menampilkan kumpulan bukti kompetensi (proyek, sertifikat, atau lainnya) yang dikelompokkan per keterampilan dan dapat dibuka tautannya.',
      ),
    );
  }
}
