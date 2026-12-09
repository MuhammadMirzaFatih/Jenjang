import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/pengguna.dart';
import '../../providers/admin_provider.dart';
import '../../providers/akun_provider.dart';
import '../../providers/bukti_provider.dart';
import '../../providers/karier_provider.dart';
import '../../providers/penilaian_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../providers/tema_provider.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/penanda_status.dart';

/// Halaman profil, pengaturan mode gelap, ubah nama, ganti kata sandi, dan keluar (Fitur 10 PRD).
/// Menampilkan label kecil "Mode data tiruan" selama Lapisan 1.
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  Future<void> _tampilkanDialogUbahNama(
    BuildContext context,
    String namaSaatIni,
  ) async {
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogUbahNama(namaSaatIni: namaSaatIni),
    );
    if (berhasil == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama profil berhasil diperbarui.')),
      );
    }
  }

  Future<void> _tampilkanDialogGantiSandi(BuildContext context) async {
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (_) => const _DialogGantiSandi(),
    );
    if (berhasil == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diperbarui.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final temaProvider = context.watch<TemaProvider>();
    final akunProvider = context.watch<AkunProvider>();
    final pengguna = akunProvider.penggunaAktif;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Pengaturan'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor:
                                skema.primary.withValues(alpha: 0.14),
                            child: Icon(
                              Icons.person_outline_rounded,
                              color: skema.primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pengguna?.nama ?? '-',
                                  style: tema.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  pengguna?.email ?? '-',
                                  style: tema.textTheme.bodySmall?.copyWith(
                                    color: skema.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          PenandaStatus(
                            teks: pengguna?.peran == PeranPengguna.admin
                                ? 'Peran: Admin'
                                : 'Peran: Pengguna',
                            ikon: pengguna?.peran == PeranPengguna.admin
                                ? Icons.admin_panel_settings_outlined
                                : Icons.badge_outlined,
                            warna: skema.primary,
                          ),
                          if (akunProvider.apakahModeTiruan)
                            PenandaStatus(
                              teks: 'Mode data tiruan',
                              ikon: Icons.science_outlined,
                              warna: skema.secondary,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: SwitchListTile(
                  value: temaProvider.apakahGelap,
                  onChanged: (nilai) => temaProvider.aturModeGelap(nilai),
                  secondary: Icon(
                    temaProvider.apakahGelap
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                  ),
                  title: const Text('Mode gelap'),
                  subtitle: const Text(
                    'Simpan pilihan tampilan terang atau gelap di perangkat',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Pengelolaan Akun',
                        style: tema.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: pengguna == null
                                ? null
                                : () => _tampilkanDialogUbahNama(
                                      context,
                                      pengguna.nama,
                                    ),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Ubah Nama'),
                          ),
                          OutlinedButton.icon(
                            onPressed: pengguna == null
                                ? null
                                : () => _tampilkanDialogGantiSandi(context),
                            icon: const Icon(Icons.lock_reset_rounded),
                            label: const Text('Ganti Kata Sandi'),
                          ),
                        ],
                      ),
                      const Divider(height: 28),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            context.read<KarierProvider>().bersihkan();
                            context.read<PenilaianProvider>().bersihkan();
                            context.read<RoadmapProvider>().bersihkan();
                            context.read<BuktiProvider>().bersihkan();
                            context.read<AdminProvider>().bersihkan();
                            await akunProvider.keluar();
                            if (context.mounted) {
                              context.go('/masuk');
                            }
                          },
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Keluar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogUbahNama extends StatefulWidget {
  final String namaSaatIni;

  const _DialogUbahNama({required this.namaSaatIni});

  @override
  State<_DialogUbahNama> createState() => _DialogUbahNamaState();
}

class _DialogUbahNamaState extends State<_DialogUbahNama> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.namaSaatIni);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final akun = context.read<AkunProvider>();
    final ok = await akun.ubahNama(_controller.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _galat = akun.pesanGalat ?? 'Gagal mengubah nama.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<AkunProvider>().sedangMemuat;
    return AlertDialog(
      title: const Text('Ubah Nama'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_galat != null) ...[
                KotakPesan.galat(_galat!),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _controller,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                validator: (nilai) {
                  if (nilai == null || nilai.trim().isEmpty) {
                    return 'Nama tidak boleh kosong.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              sedangMemuat ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: sedangMemuat ? null : _simpan,
          child: const Text('Simpan Nama'),
        ),
      ],
    );
  }
}

class _DialogGantiSandi extends StatefulWidget {
  const _DialogGantiSandi();

  @override
  State<_DialogGantiSandi> createState() => _DialogGantiSandiState();
}

class _DialogGantiSandiState extends State<_DialogGantiSandi> {
  final _formKey = GlobalKey<FormState>();
  final _sandiLamaCtrl = TextEditingController();
  final _sandiBaruCtrl = TextEditingController();
  final _konfirmasiCtrl = TextEditingController();
  String? _galat;

  @override
  void dispose() {
    _sandiLamaCtrl.dispose();
    _sandiBaruCtrl.dispose();
    _konfirmasiCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final akun = context.read<AkunProvider>();
    final ok = await akun.gantiKataSandi(
      kataSandiLama: _sandiLamaCtrl.text,
      kataSandiBaru: _sandiBaruCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _galat = akun.pesanGalat ?? 'Gagal mengganti kata sandi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<AkunProvider>().sedangMemuat;
    return AlertDialog(
      title: const Text('Ganti Kata Sandi'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_galat != null) ...[
                  KotakPesan.galat(_galat!),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _sandiLamaCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata sandi saat ini',
                  ),
                  validator: (nilai) {
                    if (nilai == null || nilai.isEmpty) {
                      return 'Kata sandi saat ini wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _sandiBaruCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata sandi baru (min. 8 karakter)',
                  ),
                  validator: (nilai) {
                    if (nilai == null || nilai.length < 8) {
                      return 'Kata sandi baru minimal 8 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _konfirmasiCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi kata sandi baru',
                  ),
                  validator: (nilai) {
                    if (nilai != _sandiBaruCtrl.text) {
                      return 'Konfirmasi kata sandi baru tidak sama.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              sedangMemuat ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: sedangMemuat ? null : _simpan,
          child: const Text('Simpan Kata Sandi'),
        ),
      ],
    );
  }
}
