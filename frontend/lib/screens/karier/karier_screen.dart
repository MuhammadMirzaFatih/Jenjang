import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/tingkat_kemampuan.dart';
import '../../models/karier.dart';
import '../../providers/karier_provider.dart';
import '../../providers/penilaian_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/penanda_status.dart';

/// Halaman pemilihan target karier (Fitur 2 PRD).
class KarierScreen extends StatefulWidget {
  const KarierScreen({super.key});

  @override
  State<KarierScreen> createState() => _KarierScreenState();
}

class _KarierScreenState extends State<KarierScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<KarierProvider>().muatData();
      }
    });
  }

  Future<void> _konfirmasiPilihKarier(
    BuildContext context,
    Karier karier,
    TargetKarierPengguna? targetSaatIni,
  ) async {
    final provider = context.read<KarierProvider>();

    if (targetSaatIni != null && targetSaatIni.karierId != karier.id) {
      final lanjut = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Ganti target karier?'),
          content: Text(
            'Mengganti target dari "${targetSaatIni.karier?.nama ?? '-'}" ke "${karier.nama}" akan mengarsipkan roadmap aktif yang sedang berjalan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Ya, ganti target'),
            ),
          ],
        ),
      );
      if (lanjut != true || !context.mounted) return;
    }

    final berhasil = await provider.pilihTarget(karier.id);
    if (!context.mounted) return;
    if (berhasil) {
      context.read<PenilaianProvider>().bersihkan();
      await context.read<RoadmapProvider>().muatRoadmap();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Target karier "${karier.nama}" berhasil dipilih.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final karierProvider = context.watch<KarierProvider>();

    if (karierProvider.sedangMemuat && karierProvider.daftarKarier.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (karierProvider.pesanGalat != null &&
        karierProvider.daftarKarier.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                KotakPesan.galat(karierProvider.pesanGalat!),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => karierProvider.muatData(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final daftarKarier = karierProvider.daftarKarier;
    final targetAktif = karierProvider.targetAktif;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Pilih Target Karier',
              style: tema.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih satu jalur karier utama untuk menilai keterampilan dan menyusun roadmap belajarmu.',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            if (karierProvider.pesanGalat != null) ...[
              const SizedBox(height: 14),
              KotakPesan.galat(karierProvider.pesanGalat!),
            ],
            const SizedBox(height: 16),
            _BannerTargetAktif(targetAktif: targetAktif),
            const SizedBox(height: 18),
            if (daftarKarier.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.work_off_outlined,
                        size: 40,
                        color: skema.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      const Text('Belum ada pilihan karier aktif tersedia.'),
                    ],
                  ),
                ),
              )
            else
              ...daftarKarier.map((karier) {
                final apakahAktif = targetAktif?.karierId == karier.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _KartuKarier(
                    karier: karier,
                    apakahAktif: apakahAktif,
                    sedangMenyimpan: karierProvider.sedangMenyimpan,
                    onPilih: () =>
                        _konfirmasiPilihKarier(context, karier, targetAktif),
                    onNilai: () => context.push('/penilaian'),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _BannerTargetAktif extends StatelessWidget {
  final TargetKarierPengguna? targetAktif;

  const _BannerTargetAktif({required this.targetAktif});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    if (targetAktif == null || targetAktif!.karier == null) {
      return KotakPesan.info(
        'Anda belum memilih target karier. Pilih salah satu karier di bawah untuk mulai menilai keterampilan.',
        skema.primary,
      );
    }

    final karier = targetAktif!.karier!;
    return Card(
      color: skema.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PenandaStatus(
                  teks: 'Target aktif saat ini',
                  ikon: Icons.flag_rounded,
                  warna: skema.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  karier.nama,
                  style: tema.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${karier.jumlahKeterampilan} keterampilan'
                  '${targetAktif!.waktuBelajarPerMinggu != null ? ' • Waktu belajar: ${targetAktif!.waktuBelajarPerMinggu} jam/minggu' : ''}',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: skema.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: () => context.push('/penilaian'),
              icon: const Icon(Icons.tune_rounded),
              label: const Text('Nilai Keterampilan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuKarier extends StatelessWidget {
  final Karier karier;
  final bool apakahAktif;
  final bool sedangMenyimpan;
  final VoidCallback onPilih;
  final VoidCallback onNilai;

  const _KartuKarier({
    required this.karier,
    required this.apakahAktif,
    required this.sedangMenyimpan,
    required this.onPilih,
    required this.onNilai,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: apakahAktif
              ? skema.primary
              : skema.outlineVariant.withValues(alpha: 0.6),
          width: apakahAktif ? 1.8 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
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
                      const SizedBox(height: 6),
                      Text(
                        karier.deskripsi,
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: skema.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (apakahAktif)
                  PenandaStatus(
                    teks: 'Dipilih',
                    ikon: Icons.check_circle_rounded,
                    warna: skema.primary,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                PenandaStatus(
                  teks: '${karier.jumlahKeterampilan} keterampilan',
                  ikon: Icons.checklist_rounded,
                  warna: skema.secondary,
                ),
              ],
            ),
            if (karier.daftarKeterampilan.isNotEmpty) ...[
              const SizedBox(height: 12),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                shape: const Border(),
                title: Text(
                  'Lihat rincian keterampilan & bobot',
                  style: tema.textTheme.labelLarge?.copyWith(
                    color: skema.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                children: karier.daftarKeterampilan.map((item) {
                  final namaKeterampilan = item.keterampilan?.nama ?? '-';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 6,
                          color: skema.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            namaKeterampilan,
                            style: tema.textTheme.bodySmall,
                          ),
                        ),
                        Text(
                          'Target: ${TingkatKemampuan.label(item.tingkatDibutuhkan)} (${item.tingkatDibutuhkan}) • Bobot ${item.bobot}',
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: skema.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: apakahAktif
                  ? OutlinedButton.icon(
                      onPressed: onNilai,
                      icon: const Icon(Icons.tune_rounded),
                      label: const Text('Isi / Ubah Penilaian'),
                    )
                  : FilledButton.icon(
                      onPressed: sedangMenyimpan ? null : onPilih,
                      icon: const Icon(Icons.flag_outlined),
                      label: const Text('Pilih Target Ini'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
