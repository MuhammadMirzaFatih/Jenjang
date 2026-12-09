import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/tingkat_kemampuan.dart';
import '../../core/theme/app_theme.dart';
import '../../models/karier.dart';
import '../../models/keterampilan.dart';
import '../../providers/admin_provider.dart';
import '../../providers/akun_provider.dart';
import '../../providers/bukti_provider.dart';
import '../../providers/karier_provider.dart';
import '../../providers/penilaian_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../providers/tema_provider.dart';
import '../../widgets/dialog_admin.dart';
import '../../widgets/dialog_bukti.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/logo_jenjang.dart';
import '../../widgets/penanda_status.dart';

/// Panel Admin untuk mengelola karier, keterampilan, pemetaan, dan sumber belajar (Fitur 9 PRD).
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int? _filterKeterampilanSumberId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AdminProvider>().muatSemuaData();
      }
    });
  }

  Future<void> _keluar() async {
    context.read<KarierProvider>().bersihkan();
    context.read<PenilaianProvider>().bersihkan();
    context.read<RoadmapProvider>().bersihkan();
    context.read<BuktiProvider>().bersihkan();
    context.read<AdminProvider>().bersihkan();
    await context.read<AkunProvider>().keluar();
    if (mounted) {
      context.go('/masuk');
    }
  }

  Future<void> _hapusPemetaan(KarierKeterampilan pemetaan) async {
    final provider = context.read<AdminProvider>();
    final ok = await provider.hapusPemetaan(pemetaan.id);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pemetaan berhasil dihapus.')),
      );
      return;
    }

    // Jika sedang dipakai pengguna, tawarkan nonaktifkan keterampilan/karier.
    final keterampilan = pemetaan.keterampilan;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Data Sedang Dipakai Pengguna'),
        content: Text(
          provider.pesanGalat ??
              'Pemetaan sedang dipakai oleh pengguna sehingga tidak dapat dihapus. Nonaktifkan saja?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
          if (keterampilan != null && keterampilan.aktif)
            FilledButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await provider.ubahStatusKeterampilan(keterampilan.id, false);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Keterampilan "${keterampilan.nama}" dinonaktifkan.',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Nonaktifkan Keterampilan'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final temaProvider = context.watch<TemaProvider>();
    final adminProvider = context.watch<AdminProvider>();

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const LogoJenjang(),
          actions: [
            IconButton(
              tooltip: 'Muat ulang data',
              onPressed: () => adminProvider.muatSemuaData(),
              icon: const Icon(Icons.refresh_rounded),
            ),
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
            IconButton(
              tooltip: 'Profil dan pengaturan',
              onPressed: () => context.push('/profil'),
              icon: const Icon(Icons.account_circle_outlined),
            ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: _keluar,
              icon: const Icon(Icons.logout_rounded),
            ),
            const SizedBox(width: 8),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Karier'),
              Tab(text: 'Keterampilan'),
              Tab(text: 'Pemetaan'),
              Tab(text: 'Sumber Belajar'),
            ],
          ),
        ),
        body: adminProvider.sedangMemuat && adminProvider.daftarKarier.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _TabKarier(provider: adminProvider),
                  _TabKeterampilan(provider: adminProvider),
                  _TabPemetaan(
                    provider: adminProvider,
                    onHapusPemetaan: _hapusPemetaan,
                  ),
                  _TabSumberBelajar(
                    provider: adminProvider,
                    filterKeterampilanId: _filterKeterampilanSumberId,
                    onUbahFilter: (id) {
                      setState(() => _filterKeterampilanSumberId = id);
                    },
                  ),
                ],
              ),
      ),
    );
  }
}

class _TabKarier extends StatelessWidget {
  final AdminProvider provider;

  const _TabKarier({required this.provider});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Kelola Karier (${provider.daftarKarier.length})',
                  style: tema.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => tampilkanDialogKarier(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tambah Karier'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...provider.daftarKarier.map(
              (karier) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    karier.nama,
                                    style: tema.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    karier.deskripsi,
                                    style: tema.textTheme.bodySmall?.copyWith(
                                      color: skema.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            _BadgeStatusAktif(aktif: karier.aktif),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            PenandaStatus(
                              teks: '${karier.jumlahKeterampilan} keterampilan',
                              ikon: Icons.checklist_rounded,
                              warna: skema.primary,
                            ),
                            OutlinedButton.icon(
                              onPressed: () => tampilkanDialogKarier(
                                context,
                                karierLama: karier,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Ubah'),
                            ),
                            TextButton.icon(
                              onPressed: () => provider.ubahStatusKarier(
                                karier.id,
                                !karier.aktif,
                              ),
                              icon: Icon(
                                karier.aktif
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 18,
                              ),
                              label: Text(
                                karier.aktif ? 'Nonaktifkan' : 'Aktifkan',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabKeterampilan extends StatelessWidget {
  final AdminProvider provider;

  const _TabKeterampilan({required this.provider});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Kelola Keterampilan (${provider.daftarKeterampilan.length})',
                  style: tema.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => tampilkanDialogKeterampilan(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tambah Keterampilan'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...provider.daftarKeterampilan.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.nama,
                              style: tema.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.kategori} • ${item.jamPerTingkat} jam/tingkat',
                              style: tema.textTheme.bodySmall?.copyWith(
                                color: skema.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _BadgeStatusAktif(aktif: item.aktif),
                            OutlinedButton.icon(
                              onPressed: () => tampilkanDialogKeterampilan(
                                context,
                                keterampilanLama: item,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Ubah'),
                            ),
                            TextButton(
                              onPressed: () => provider.ubahStatusKeterampilan(
                                item.id,
                                !item.aktif,
                              ),
                              child: Text(
                                item.aktif ? 'Nonaktifkan' : 'Aktifkan',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPemetaan extends StatelessWidget {
  final AdminProvider provider;
  final Future<void> Function(KarierKeterampilan) onHapusPemetaan;

  const _TabPemetaan({
    required this.provider,
    required this.onHapusPemetaan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final karierId = provider.karierTerpilihId;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Pemetaan Karier & Keterampilan',
              style: tema.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Perubahan bobot atau tingkat kebutuhan memengaruhi analisis berikutnya tanpa mengubah roadmap yang sudah tersimpan.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (provider.daftarKarier.isEmpty)
              KotakPesan.info('Tambahkan karier terlebih dahulu.', skema.primary)
            else ...[
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 320,
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: karierId,
                      decoration: const InputDecoration(
                        labelText: 'Pilih karier',
                      ),
                      items: provider.daftarKarier
                          .map(
                            (k) => DropdownMenuItem(
                              value: k.id,
                              child: Text(k.nama),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        if (id != null) {
                          provider.pilihKarierPemetaan(id);
                        }
                      },
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: karierId == null
                        ? null
                        : () => tampilkanDialogPemetaan(
                              context,
                              karierId: karierId,
                              daftarKeterampilan: provider.daftarKeterampilan,
                            ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Tambah Pemetaan'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (provider.pemetaanAktif.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Belum ada keterampilan dipetakan pada karier ini.'),
                  ),
                )
              else
                ...provider.pemetaanAktif.map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.keterampilan?.nama ?? '-',
                                  style: tema.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Dibutuhkan: ${TingkatKemampuan.label(p.tingkatDibutuhkan)} (${p.tingkatDibutuhkan}) • Bobot: ${p.bobot}',
                                  style: tema.textTheme.bodySmall?.copyWith(
                                    color: skema.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: karierId == null
                                      ? null
                                      : () => tampilkanDialogPemetaan(
                                            context,
                                            karierId: karierId,
                                            daftarKeterampilan:
                                                provider.daftarKeterampilan,
                                            pemetaanLama: p,
                                          ),
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 18),
                                  label: const Text('Ubah'),
                                ),
                                TextButton.icon(
                                  onPressed: () => onHapusPemetaan(p),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Hapus'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TabSumberBelajar extends StatelessWidget {
  final AdminProvider provider;
  final int? filterKeterampilanId;
  final ValueChanged<int?> onUbahFilter;

  const _TabSumberBelajar({
    required this.provider,
    required this.filterKeterampilanId,
    required this.onUbahFilter,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    final petaKeterampilan = <int, Keterampilan>{
      for (final k in provider.daftarKeterampilan) k.id: k,
    };
    final daftarTampil = filterKeterampilanId == null
        ? provider.daftarSumberBelajar
        : provider.daftarSumberBelajar
            .where((s) => s.keterampilanId == filterKeterampilanId)
            .toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Sumber Belajar (${daftarTampil.length})',
                  style: tema.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => tampilkanDialogSumberBelajar(
                    context,
                    daftarKeterampilan: provider.daftarKeterampilan,
                    defaultKeterampilanId: filterKeterampilanId,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tambah Sumber'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 340,
              child: DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: filterKeterampilanId,
                decoration:
                    const InputDecoration(labelText: 'Filter keterampilan'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Semua keterampilan'),
                  ),
                  ...provider.daftarKeterampilan.map(
                    (k) => DropdownMenuItem<int?>(
                      value: k.id,
                      child: Text(k.nama),
                    ),
                  ),
                ],
                onChanged: onUbahFilter,
              ),
            ),
            const SizedBox(height: 16),
            ...daftarTampil.map((sumber) {
              final namaKeterampilan =
                  petaKeterampilan[sumber.keterampilanId]?.nama ?? '-';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sumber.judul,
                                    style: tema.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$namaKeterampilan • Tingkat ${sumber.tingkatTarget} (${TingkatKemampuan.label(sumber.tingkatTarget)}) • ${sumber.tipe.label}',
                                    style: tema.textTheme.bodySmall?.copyWith(
                                      color: skema.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _BadgeStatusAktif(aktif: sumber.aktif),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (sumber.perluDiverifikasi)
                              const PenandaStatus(
                                teks: 'Perlu diverifikasi',
                                ikon: Icons.fact_check_outlined,
                                warna: AppTheme.warnaSedang,
                              ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  bukaTautanEksternal(context, sumber.tautan),
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 16,
                              ),
                              label: const Text('Buka tautan'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => tampilkanDialogSumberBelajar(
                                context,
                                daftarKeterampilan: provider.daftarKeterampilan,
                                sumberLama: sumber,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Ubah'),
                            ),
                            TextButton(
                              onPressed: () => provider.ubahStatusSumberBelajar(
                                sumber.id,
                                !sumber.aktif,
                              ),
                              child: Text(
                                sumber.aktif ? 'Nonaktifkan' : 'Aktifkan',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _BadgeStatusAktif extends StatelessWidget {
  final bool aktif;

  const _BadgeStatusAktif({required this.aktif});

  @override
  Widget build(BuildContext context) {
    return PenandaStatus(
      teks: aktif ? 'Aktif' : 'Nonaktif',
      ikon: aktif ? Icons.check_circle_outline_rounded : Icons.block_rounded,
      warna: aktif ? AppTheme.warnaTerpenuhi : const Color(0xFF64748B),
    );
  }
}
