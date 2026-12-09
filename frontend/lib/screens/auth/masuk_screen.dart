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

/// Halaman masuk dengan autentikasi email dan kata sandi.
class MasukScreen extends StatefulWidget {
  const MasukScreen({super.key});

  @override
  State<MasukScreen> createState() => _MasukScreenState();
}

class _MasukScreenState extends State<MasukScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _sandiController = TextEditingController();
  bool _sembunyikanSandi = true;

  @override
  void dispose() {
    _emailController.dispose();
    _sandiController.dispose();
    super.dispose();
  }

  Future<void> _kirimMasuk() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final akunProvider = context.read<AkunProvider>();
    final karierProvider = context.read<KarierProvider>();
    final penilaianProvider = context.read<PenilaianProvider>();
    final roadmapProvider = context.read<RoadmapProvider>();
    final buktiProvider = context.read<BuktiProvider>();
    final adminProvider = context.read<AdminProvider>();

    final berhasil = await akunProvider.masuk(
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

  void _isiAkunContoh(String email, String sandi) {
    _emailController.text = email;
    _sandiController.text = sandi;
    context.read<AkunProvider>().bersihkanGalat();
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
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: LogoJenjang(ukuranIkon: 32, ukuranTeks: 24),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Masuk ke Jenjang',
                        style: tema.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Masuk untuk mengelola target karier, penilaian keterampilan, dan rencana belajarmu.',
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
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'contoh@jenjang.test',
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
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _kirimMasuk(),
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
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
                          if (nilai == null || nilai.isEmpty) {
                            return 'Kata sandi wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed:
                            akunProvider.sedangMemuat ? null : _kirimMasuk,
                        child: akunProvider.sedangMemuat
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Masuk'),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: akunProvider.sedangMemuat
                            ? null
                            : () {
                                akunProvider.bersihkanGalat();
                                context.go('/daftar');
                              },
                        child: const Text('Belum punya akun? Daftar di sini'),
                      ),
                      if (akunProvider.apakahModeTiruan) ...[
                        const Divider(height: 28),
                        Text(
                          'Akun awal (mode data tiruan):',
                          style: tema.textTheme.labelMedium?.copyWith(
                            color: skema.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.person_outline, size: 16),
                              label: const Text('Pengguna A'),
                              onPressed: () => _isiAkunContoh(
                                'pengguna@jenjang.test',
                                'Pengguna12345',
                              ),
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.person_add_alt, size: 16),
                              label: const Text('Pengguna B'),
                              onPressed: () => _isiAkunContoh(
                                'baru@jenjang.test',
                                'Pengguna12345',
                              ),
                            ),
                            ActionChip(
                              avatar: const Icon(
                                Icons.admin_panel_settings_outlined,
                                size: 16,
                              ),
                              label: const Text('Admin'),
                              onPressed: () => _isiAkunContoh(
                                'admin@jenjang.test',
                                'Admin12345',
                              ),
                            ),
                          ],
                        ),
                      ],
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
