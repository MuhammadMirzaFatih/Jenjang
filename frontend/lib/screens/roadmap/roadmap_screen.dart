import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format_tanggal.dart';
import '../../models/roadmap.dart';
import '../../models/sumber_belajar.dart';
import '../../providers/roadmap_provider.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/penanda_status.dart';

/// Halaman roadmap belajar mingguan, sumber belajar, dan arsip roadmap (Fitur 5 PRD).
/// Penandaan selesai tugas dan bukti kompetensi ditambahkan pada Tahap F3.
class RoadmapScreen extends StatefulWidget {
  const RoadmapScreen({super.key});

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<RoadmapProvider>().muatRoadmap();
      }
    });
  }

  Future<void> _buatRoadmap() async {
    final provider = context.read<RoadmapProvider>();
    final berhasil = await provider.buatRoadmap();
    if (!mounted) return;
    if (berhasil) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Roadmap belajar mingguan berhasil dibuat.')),
      );
    }
  }

  Future<void> _konfirmasiBuatUlang() async {
    final lanjut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Buat ulang roadmap?'),
        content: const Text(
          'Roadmap aktif saat ini akan disimpan ke daftar arsip, lalu roadmap baru disusun berdasarkan tingkat kemampuan Anda saat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, buat ulang'),
          ),
        ],
      ),
    );
    if (lanjut != true || !mounted) return;

    final provider = context.read<RoadmapProvider>();
    final berhasil = await provider.buatUlangRoadmap();
    if (!mounted) return;
    if (berhasil) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Roadmap lama diarsipkan dan roadmap baru berhasil disusun.'),
        ),
      );
    }
  }

  Future<void> _bukaTautan(String tautan) async {
    final uri = Uri.tryParse(tautan);
    if (uri == null) return;
    final berhasil = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!berhasil && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat membuka tautan: $tautan')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final provider = context.watch<RoadmapProvider>();

    if (provider.sedangMemuat &&
        provider.roadmapAktif == null &&
        provider.analisis == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final roadmapAktif = provider.roadmapAktif;
    final analisis = provider.analisis;
    final arsip = provider.arsipRoadmap;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Roadmap Mingguan',
                        style: tema.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Rencana belajar terurut berdasarkan prioritas kesenjangan dan waktu belajar per minggu.',
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Muat ulang roadmap',
                  onPressed: () => provider.muatRoadmap(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            if (provider.pesanGalat != null) ...[
              const SizedBox(height: 14),
              KotakPesan.galat(provider.pesanGalat!),
            ],
            const SizedBox(height: 16),
            if (roadmapAktif == null)
              _KartuBelumAdaRoadmap(
                analisisKosong: analisis == null,
                semuaTerpenuhi:
                    analisis != null && analisis.prioritasBelajar.isEmpty,
                namaKarier: analisis?.namaKarier,
                pesanGalat: provider.pesanGalat,
                sedangMemproses: provider.sedangMemproses,
                onBuatRoadmap: _buatRoadmap,
              )
            else ...[
              _KartuRingkasanRoadmap(
                roadmap: roadmapAktif,
                sedangMemproses: provider.sedangMemproses,
                onBuatUlang: _konfirmasiBuatUlang,
              ),
              const SizedBox(height: 18),
              ..._kelompokkanPerMinggu(roadmapAktif).entries.map((entry) {
                final minggu = entry.key;
                final daftarTugas = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _KartuMingguRoadmap(
                    minggu: minggu,
                    rentangTanggal: FormatTanggal.rentangMinggu(
                      roadmapAktif.tanggalMulai,
                      minggu,
                    ),
                    kapasitasMinggu: roadmapAktif.waktuBelajarPerMinggu,
                    daftarTugas: daftarTugas,
                    onBukaTautan: _bukaTautan,
                  ),
                );
              }),
            ],
            if (arsip.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Arsip Roadmap (${arsip.length})',
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...arsip.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _KartuArsipRoadmap(roadmap: item),
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Map<int, List<TugasRoadmap>> _kelompokkanPerMinggu(Roadmap roadmap) {
    final hasil = <int, List<TugasRoadmap>>{};
    for (final tugas in roadmap.daftarTugas) {
      hasil.putIfAbsent(tugas.minggu, () => []).add(tugas);
    }
    return hasil;
  }
}

class _KartuBelumAdaRoadmap extends StatelessWidget {
  final bool analisisKosong;
  final bool semuaTerpenuhi;
  final String? namaKarier;
  final String? pesanGalat;
  final bool sedangMemproses;
  final VoidCallback onBuatRoadmap;

  const _KartuBelumAdaRoadmap({
    required this.analisisKosong,
    required this.semuaTerpenuhi,
    required this.namaKarier,
    required this.pesanGalat,
    required this.sedangMemproses,
    required this.onBuatRoadmap,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    if (analisisKosong) {
      final butuhPenilaian =
          (pesanGalat ?? '').toLowerCase().contains('dinilai');
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(Icons.map_outlined, size: 42, color: skema.primary),
              const SizedBox(height: 12),
              Text(
                'Roadmap Belum Dapat Disusun',
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pilih target karier dan lengkapi penilaian keterampilan terlebih dahulu sebelum membuat roadmap mingguan.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: skema.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () =>
                    butuhPenilaian ? context.push('/penilaian') : context.go('/karier'),
                icon: Icon(
                  butuhPenilaian
                      ? Icons.tune_rounded
                      : Icons.work_outline_rounded,
                ),
                label: Text(
                  butuhPenilaian ? 'Isi Penilaian' : 'Pilih Target Karier',
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (semuaTerpenuhi) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(
                Icons.verified_outlined,
                size: 46,
                color: AppTheme.warnaTerpenuhi,
              ),
              const SizedBox(height: 12),
              Text(
                'Seluruh Keterampilan Sudah Terpenuhi',
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tidak ada kesenjangan pada target karier ${namaKarier ?? ''}, sehingga roadmap belajar tidak perlu dibuat.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: skema.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.route_outlined, size: 44, color: skema.primary),
            const SizedBox(height: 12),
            Text(
              'Siap Menyusun Roadmap ${namaKarier ?? ''}',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Klik tombol di bawah untuk menyusun jadwal tugas belajar mingguan sesuai prioritas kesenjangan dan waktu belajar Anda.',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: sedangMemproses ? null : onBuatRoadmap,
              icon: sedangMemproses
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_fix_high_rounded),
              label: const Text('Buat roadmap'),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuRingkasanRoadmap extends StatelessWidget {
  final Roadmap roadmap;
  final bool sedangMemproses;
  final VoidCallback onBuatUlang;

  const _KartuRingkasanRoadmap({
    required this.roadmap,
    required this.sedangMemproses,
    required this.onBuatUlang,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Card(
      color: skema.primaryContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PenandaStatus(
                      teks: 'Roadmap aktif',
                      ikon: Icons.play_circle_outline_rounded,
                      warna: skema.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      roadmap.namaKarier,
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mulai ${FormatTanggal.tanggalPendek(roadmap.tanggalMulai)} • ${roadmap.waktuBelajarPerMinggu} jam/minggu',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: skema.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: sedangMemproses ? null : onBuatUlang,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Buat ulang'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                PenandaStatus(
                  teks: '${roadmap.jumlahTugas} tugas',
                  ikon: Icons.task_alt_rounded,
                  warna: skema.primary,
                ),
                PenandaStatus(
                  teks: '${roadmap.totalJam} jam total',
                  ikon: Icons.schedule_rounded,
                  warna: skema.secondary,
                ),
                PenandaStatus(
                  teks: '${roadmap.jumlahMinggu} minggu',
                  ikon: Icons.calendar_month_outlined,
                  warna: AppTheme.warnaRendah,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuMingguRoadmap extends StatelessWidget {
  final int minggu;
  final String rentangTanggal;
  final int kapasitasMinggu;
  final List<TugasRoadmap> daftarTugas;
  final ValueChanged<String> onBukaTautan;

  const _KartuMingguRoadmap({
    required this.minggu,
    required this.rentangTanggal,
    required this.kapasitasMinggu,
    required this.daftarTugas,
    required this.onBukaTautan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final totalJamMinggu =
        daftarTugas.fold<int>(0, (acc, t) => acc + t.estimasiJam);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Minggu $minggu',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rentangTanggal,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: skema.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                PenandaStatus(
                  teks: '$totalJamMinggu / $kapasitasMinggu jam',
                  ikon: Icons.schedule_rounded,
                  warna: skema.secondary,
                ),
              ],
            ),
            const Divider(height: 22),
            ...daftarTugas.map(
              (tugas) => _ItemTugasRoadmap(
                tugas: tugas,
                onBukaTautan: onBukaTautan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemTugasRoadmap extends StatelessWidget {
  final TugasRoadmap tugas;
  final ValueChanged<String> onBukaTautan;

  const _ItemTugasRoadmap({
    required this.tugas,
    required this.onBukaTautan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: skema.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: skema.primary.withValues(alpha: 0.14),
                child: Text(
                  '${tugas.urutan}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: skema.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tugas.judul,
                      style: tema.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        PenandaStatus(
                          teks: '${tugas.estimasiJam} jam',
                          ikon: Icons.timer_outlined,
                          warna: skema.primary,
                        ),
                        PenandaStatus(
                          teks: tugas.selesai ? 'Selesai' : 'Belum selesai',
                          ikon: tugas.selesai
                              ? Icons.check_circle_outline_rounded
                              : Icons.radio_button_unchecked_rounded,
                          warna: tugas.selesai
                              ? AppTheme.warnaTerpenuhi
                              : skema.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (tugas.sumberBelajar.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Sumber belajar:',
              style: tema.textTheme.labelSmall?.copyWith(
                color: skema.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            ...tugas.sumberBelajar.map(
              (sumber) => _BarisSumberBelajar(
                sumber: sumber,
                onBukaTautan: onBukaTautan,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BarisSumberBelajar extends StatelessWidget {
  final SumberBelajar sumber;
  final ValueChanged<String> onBukaTautan;

  const _BarisSumberBelajar({
    required this.sumber,
    required this.onBukaTautan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => onBukaTautan(sumber.tautan),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
          child: Row(
            children: [
              Icon(Icons.open_in_new_rounded, size: 15, color: skema.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${sumber.judul} (${sumber.tipe.label})',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: skema.primary,
                    decoration: TextDecoration.underline,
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

class _KartuArsipRoadmap extends StatelessWidget {
  final Roadmap roadmap;

  const _KartuArsipRoadmap({required this.roadmap});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Card(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        shape: const Border(),
        title: Text(
          '${roadmap.namaKarier} • ${FormatTanggal.tanggalPendek(roadmap.tanggalMulai)}',
          style: tema.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${roadmap.jumlahTugas} tugas • ${roadmap.totalJam} jam • ${roadmap.jumlahMinggu} minggu',
          style: tema.textTheme.bodySmall?.copyWith(
            color: skema.onSurfaceVariant,
          ),
        ),
        trailing: PenandaStatus(
          teks: roadmap.status.label,
          ikon: Icons.inventory_2_outlined,
          warna: skema.onSurfaceVariant,
        ),
        children: roadmap.daftarTugas
            .map(
              (tugas) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Text(
                  'M${tugas.minggu}',
                  style: tema.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: skema.primary,
                  ),
                ),
                title: Text(tugas.judul, style: tema.textTheme.bodySmall),
                trailing: Text(
                  '${tugas.estimasiJam} jam',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: skema.onSurfaceVariant,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
