import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kartu_kerangka.dart';
import '../../widgets/logo_jenjang.dart';

/// Halaman pendaftaran akun baru (kerangka F0).
class DaftarScreen extends StatelessWidget {
  const DaftarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const LogoJenjang(),
      ),
      body: KartuKerangka(
        ikon: Icons.person_add_alt_1_outlined,
        judul: 'Daftar Akun Baru',
        tahapTarget: 'Tahap F1',
        deskripsi:
            'Halaman ini akan memuat formulir pendaftaran (nama, email, kata sandi minimal 8 karakter) serta validasi input.',
        aksiTambahan: OutlinedButton.icon(
          onPressed: () => context.go('/masuk'),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Kembali ke Halaman Masuk'),
        ),
      ),
    );
  }
}
