import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format_tanggal.dart';
import '../../models/analisis.dart';
import '../../models/bukti_kompetensi.dart';
import '../../models/roadmap.dart';
import '../../models/sumber_belajar.dart';
import '../../providers/bukti_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../widgets/dialog_bukti.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/penanda_status.dart';

/// Halaman roadmap mingguan, pelacak tugas berurutan, dan bukti per tugas (Fitur 5–7 PRD).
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
        _muatUlangSemua();
      }
    });
  }

  Future<void> _muatUlangSemua() async {
    await Future.wait([
      context.read<RoadmapProvider>().muatRoadmap(),
      context.read<BuktiProvider>().muatSemua(),
    ]);
  }

  Future<void> _buatRoadmap() async {
    final provider = context.read<RoadmapProvider>();
    final berhasil = await provider.buatRoadmap();
    if (!mounted) return;
    if (berhasil) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Roadmap belajar mingguan berhasil dibuat.'),
        ),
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
          content: Text(
            'Roadmap lama diarsipkan dan roadmap baru berhasil disusun.',
          ),
        ),
      );
    }
  }

  Future<void> _toggleTugas(TugasRoadmap tugas, bool selesai) async {
    final provider = context.read<RoadmapProvider>();
    final berhasil = await provider.tandaiTugas(tugas.id, selesai);
    if (!mounted) return;
    if (!berhasil) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.pesanGalat ?? 'Tidak dapat mengubah status tugas.',
          ),
        ),
      );
    }
  }

  Future<void> _tambahAtauUbahBukti(
    TugasRoadmap tugas, {
    BuktiKompetensi? buktiLama,
  }) async {
    final berhasil = await tampilkanDialogBukti(
      context: context,
      tugasRoadmapId: tugas.id,
      judulTugas: tugas.judul,
      buktiLama: buktiLama,
    );
    if (!mounted || !berhasil) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          buktiLama == null
              ? 'Bukti kompetensi berhasil ditambahkan.'
              : 'Bukti kompetensi berhasil diperbarui.',
        ),
      ),
    );
  }

  Future<void> _hapusBukti(BuktiKompetensi bukti) async {
    final setuju = await konfirmasiHapusBukti(context, bukti.judul);
    if (!setuju || !mounted) return;
    final berhasil = await context.read<BuktiProvider>().hapusBukti(bukti.id);
    if (!mounted) return;
    if (berhasil) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bukti kompetensi dihapus.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final roadmapProvider = context.watch<RoadmapProvider>();
    final buktiProvider = context.watch<BuktiProvider>();

    if (roadmapProvider.sedangMemuat &&
        roadmapProvider.roadmapAktif == null &&
        roadmapProvider.analisis == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final roadmapAktif = roadmapProvider.roadmapAktif;
    final analisis = roadmapProvider.analisis;
    final arsip = roadmapProvider.arsipRoadmap;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        'Selesaikan tugas secara berurutan per keterampilan dan lampirkan bukti kompetensi.',
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Muat ulang roadmap',
                  onPressed: _muatUlangSemua,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            if (roadmapProvider.pesanGalat != null) ...[
              const SizedBox(height: 14),
              KotakPesan.galat(roadmapProvider.pesanGalat!),
            ],
            const SizedBox(height: 16),
            if (roadmapAktif == null)
              _KartuBelumAdaRoadmap(
                analisisKosong: analisis == null,
                semuaTerpenuhi:
                    analisis != null && analisis.prioritasBelajar.isEmpty,
                namaKarier: analisis?.namaKarier,
                pesanGalat: roadmapProvider.pesanGalat,
                sedangMemproses: roadmapProvider.sedangMemproses,
                onBuatRoadmap: _buatRoadmap,
              )
            else ...[
              _KartuRingkasanRoadmap(
                roadmap: roadmapAktif,
                analisis: analisis,
                sedangMemproses: roadmapProvider.sedangMemproses,
                onBuatUlang: _konfirmasiBuatUlang,
              ),
              const SizedBox(height: 14),
              _KartuLangkahBerikutnya(
                roadmap: roadmapAktif,
                sedangMemproses: roadmapProvider.sedangMemproses,
                onTandaiSelesai: (tugas) => _toggleTugas(tugas, true),
                onBukaTautan: (tautan) => bukaTautanEksternal(context, tautan),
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
                    semuaTugasRoadmap: roadmapAktif.daftarTugas,
                    sedangMemproses: roadmapProvider.sedangMemproses,
                    buktiUntukTugas: buktiProvider.buktiUntukTugas,
                    onToggleTugas: _toggleTugas,
                    onBukaTautan: (tautan) =>
                        bukaTautanEksternal(context, tautan),
                    onTambahBukti: (tugas) => _tambahAtauUbahBukti(tugas),
                    onUbahBukti: (tugas, bukti) =>
                        _tambahAtauUbahBukti(tugas, buktiLama: bukti),
                    onHapusBukti: _hapusBukti,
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
                onPressed: () => butuhPenilaian
                    ? context.push('/penilaian')
                    : context.go('/karier'),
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
  final HasilAnalisisKesenjangan? analisis;
  final bool sedangMemproses;
  final VoidCallback onBuatUlang;

  const _KartuRingkasanRoadmap({
    required this.roadmap,
    required this.analisis,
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Progres roadmap: ${roadmap.progresPersen}% (${roadmap.tugasSelesai}/${roadmap.jumlahTugas} tugas)',
                  style: tema.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (analisis != null)
                  Text(
                    'Kesiapan: ${analisis!.kesiapanPersen}%',
                    style: tema.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: skema.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: roadmap.progresPersen / 100,
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 14),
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

class _KartuLangkahBerikutnya extends StatelessWidget {
  final Roadmap roadmap;
  final bool sedangMemproses;
  final ValueChanged<TugasRoadmap> onTandaiSelesai;
  final ValueChanged<String> onBukaTautan;

  const _KartuLangkahBerikutnya({
    required this.roadmap,
    required this.sedangMemproses,
    required this.onTandaiSelesai,
    required this.onBukaTautan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final tugas = roadmap.langkahBerikutnya;

    if (tugas == null) {
      return Card(
        color: AppTheme.warnaTerpenuhi.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(
                Icons.celebration_rounded,
                color: AppTheme.warnaTerpenuhi,
                size: 32,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat! Semua Tugas Selesai',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.warnaTerpenuhi,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Anda telah menyelesaikan seluruh tugas pada roadmap ${roadmap.namaKarier}.',
                      style: tema.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PenandaStatus(
                  teks: 'Langkah berikutnya',
                  ikon: Icons.arrow_forward_rounded,
                  warna: skema.secondary,
                ),
                Text(
                  'Minggu ${tugas.minggu} • ${tugas.estimasiJam} jam',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: skema.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              tugas.judul,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (tugas.sumberBelajar.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...tugas.sumberBelajar.map(
                (sumber) => _BarisSumberBelajar(
                  sumber: sumber,
                  onBukaTautan: onBukaTautan,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed:
                    sedangMemproses ? null : () => onTandaiSelesai(tugas),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Tandai selesai'),
              ),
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
  final List<TugasRoadmap> semuaTugasRoadmap;
  final bool sedangMemproses;
  final List<BuktiKompetensi> Function(int tugasId) buktiUntukTugas;
  final void Function(TugasRoadmap tugas, bool selesai) onToggleTugas;
  final ValueChanged<String> onBukaTautan;
  final ValueChanged<TugasRoadmap> onTambahBukti;
  final void Function(TugasRoadmap tugas, BuktiKompetensi bukti) onUbahBukti;
  final ValueChanged<BuktiKompetensi> onHapusBukti;

  const _KartuMingguRoadmap({
    required this.minggu,
    required this.rentangTanggal,
    required this.kapasitasMinggu,
    required this.daftarTugas,
    required this.semuaTugasRoadmap,
    required this.sedangMemproses,
    required this.buktiUntukTugas,
    required this.onToggleTugas,
    required this.onBukaTautan,
    required this.onTambahBukti,
    required this.onUbahBukti,
    required this.onHapusBukti,
  });

  bool _adaPrasyaratBelumSelesai(TugasRoadmap tugas) {
    return semuaTugasRoadmap.any(
      (t) =>
          t.keterampilanId == tugas.keterampilanId &&
          t.tingkatTarget < tugas.tingkatTarget &&
          !t.selesai,
    );
  }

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
                terkunciUrutan:
                    !tugas.selesai && _adaPrasyaratBelumSelesai(tugas),
                sedangMemproses: sedangMemproses,
                daftarBukti: buktiUntukTugas(tugas.id),
                onToggle: (nilai) => onToggleTugas(tugas, nilai),
                onBukaTautan: onBukaTautan,
                onTambahBukti: () => onTambahBukti(tugas),
                onUbahBukti: (bukti) => onUbahBukti(tugas, bukti),
                onHapusBukti: onHapusBukti,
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
  final bool terkunciUrutan;
  final bool sedangMemproses;
  final List<BuktiKompetensi> daftarBukti;
  final ValueChanged<bool> onToggle;
  final ValueChanged<String> onBukaTautan;
  final VoidCallback onTambahBukti;
  final ValueChanged<BuktiKompetensi> onUbahBukti;
  final ValueChanged<BuktiKompetensi> onHapusBukti;

  const _ItemTugasRoadmap({
    required this.tugas,
    required this.terkunciUrutan,
    required this.sedangMemproses,
    required this.daftarBukti,
    required this.onToggle,
    required this.onBukaTautan,
    required this.onTambahBukti,
    required this.onUbahBukti,
    required this.onHapusBukti,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tugas.selesai
            ? AppTheme.warnaTerpenuhi.withValues(alpha: 0.08)
            : skema.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: tugas.selesai
              ? AppTheme.warnaTerpenuhi.withValues(alpha: 0.35)
              : Colors.transparent,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: tugas.selesai,
                onChanged: sedangMemproses
                    ? null
                    : (nilai) => onToggle(nilai ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tugas.urutan}. ${tugas.judul}',
                      style: tema.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration:
                            tugas.selesai ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 6),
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
                          teks: tugas.selesai
                              ? 'Selesai'
                              : (terkunciUrutan
                                  ? 'Tunggu tingkat sebelumnya'
                                  : 'Belum selesai'),
                          ikon: tugas.selesai
                              ? Icons.check_circle_outline_rounded
                              : (terkunciUrutan
                                  ? Icons.lock_outline_rounded
                                  : Icons.radio_button_unchecked_rounded),
                          warna: tugas.selesai
                              ? AppTheme.warnaTerpenuhi
                              : (terkunciUrutan
                                  ? AppTheme.warnaSedang
                                  : skema.onSurfaceVariant),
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
            const SizedBox(height: 4),
            ...tugas.sumberBelajar.map(
              (sumber) => _BarisSumberBelajar(
                sumber: sumber,
                onBukaTautan: onBukaTautan,
              ),
            ),
          ],
          const Divider(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bukti kompetensi (${daftarBukti.length})',
                style: tema.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton.icon(
                onPressed: onTambahBukti,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah bukti'),
              ),
            ],
          ),
          if (daftarBukti.isNotEmpty)
            ...daftarBukti.map(
              (bukti) => Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: skema.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: skema.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        penandaJenisBukti(bukti.jenis),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Ubah bukti',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => onUbahBukti(bukti),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                        ),
                        IconButton(
                          tooltip: 'Hapus bukti',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => onHapusBukti(bukti),
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bukti.judul,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (bukti.catatan.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        bukti.catatan,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => onBukaTautan(bukti.tautan),
                      child: Row(
                        children: [
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 14,
                            color: skema.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              bukti.tautan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tema.textTheme.bodySmall?.copyWith(
                                color: skema.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
