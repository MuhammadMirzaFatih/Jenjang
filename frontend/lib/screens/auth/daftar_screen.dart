import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../providers/akun_provider.dart';
import '../../providers/bukti_provider.dart';
import '../../providers/karier_provider.dart';
import '../../providers/penilaian_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../providers/tema_provider.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/logo_jenjang.dart';

/// Halaman pendaftaran akun pengguna baru.
class DaftarScreen extends StatefulWidget {
  const DaftarScreen({super.key});

  @override
  State<DaftarScreen> createState() => _DaftarScreenState();
}

class _DaftarScreenState extends State<DaftarScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _sandiController = TextEditingController();
  final _konfirmasiController = TextEditingController();
  bool _sembunyikanSandi = true;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _sandiController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  Future<void> _kirimDaftar() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final akunProvider = context.read<AkunProvider>();
    final karierProvider = context.read<KarierProvider>();
    final penilaianProvider = context.read<PenilaianProvider>();
    final roadmapProvider = context.read<RoadmapProvider>();
    final buktiProvider = context.read<BuktiProvider>();
    final adminProvider = context.read<AdminProvider>();

    final berhasil = await akunProvider.daftar(
      nama: _namaController.text,
      email: _emailController.text,
      kataSandi: _sandiController.text,
    );

    if (!mounted || !berhasil) return;
    karierProvider.bersihkan();
    penilaianProvider.bersihkan();
    roadmapProvider.bersihkan();
    buktiProvider.bersihkan();
    adminProvider.bersihkan();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final temaProvider = context.watch<TemaProvider>();
    final akunProvider = context.watch<AkunProvider>();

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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Daftar Akun Baru',
                        style: tema.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Buat akun untuk mulai memilih target karier dan menyusun roadmap belajarmu.',
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                      if (akunProvider.pesanGalat != null) ...[
                        const SizedBox(height: 16),
                        KotakPesan.galat(akunProvider.pesanGalat!),
                      ],
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _namaController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nama lengkap',
                          hintText: 'Masukkan nama Anda',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (nilai) {
                          if (nilai == null || nilai.trim().isEmpty) {
                            return 'Nama lengkap wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'nama@email.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (nilai) {
                          final teks = nilai?.trim() ?? '';
                          if (teks.isEmpty) {
                            return 'Email wajib diisi.';
                          }
                          if (!teks.contains('@') || !teks.contains('.')) {
                            return 'Format email tidak valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _sandiController,
                        obscureText: _sembunyikanSandi,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
                          hintText: 'Minimal 8 karakter',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _sembunyikanSandi
                                ? 'Tampilkan kata sandi'
                                : 'Sembunyikan kata sandi',
                            onPressed: () {
                              setState(() {
                                _sembunyikanSandi = !_sembunyikanSandi;
                              });
                            },
                            icon: Icon(
                              _sembunyikanSandi
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (nilai) {
                          if (nilai == null || nilai.length < 8) {
                            return 'Kata sandi minimal 8 karakter.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _konfirmasiController,
                        obscureText: _sembunyikanSandi,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _kirimDaftar(),
                        decoration: const InputDecoration(
                          labelText: 'Konfirmasi kata sandi',
                          prefixIcon: Icon(Icons.lock_reset_rounded),
                        ),
                        validator: (nilai) {
                          if (nilai != _sandiController.text) {
                            return 'Konfirmasi kata sandi tidak sama.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed:
                            akunProvider.sedangMemuat ? null : _kirimDaftar,
                        child: akunProvider.sedangMemuat
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Daftar'),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: akunProvider.sedangMemuat
                            ? null
                            : () {
                                akunProvider.bersihkanGalat();
                                context.go('/masuk');
                              },
                        child: const Text('Sudah punya akun? Masuk di sini'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
