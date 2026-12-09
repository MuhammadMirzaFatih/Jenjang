import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format_tanggal.dart';
import '../../models/analisis.dart';
import '../../models/roadmap.dart';
import '../../providers/akun_provider.dart';
import '../../providers/karier_provider.dart';
import '../../providers/roadmap_provider.dart';
import '../../widgets/dialog_bukti.dart';
import '../../widgets/grafik_beranda.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/penanda_status.dart';

/// Halaman beranda pengguna yang memuat kesiapan, progres roadmap, langkah berikutnya,
/// tugas minggu ini, grafik batang keterampilan, dan grafik garis riwayat kesiapan (Fitur 8 PRD).
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _muatSemua();
      }
    });
  }

  Future<void> _muatSemua() async {
    await Future.wait([
      context.read<KarierProvider>().muatData(),
      context.read<RoadmapProvider>().muatRoadmap(),
    ]);
  }

  int _hitungMingguBerjalan(Roadmap roadmap) {
    final sekarang = DateTime.now();
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
    final mulai = DateTime(
      roadmap.tanggalMulai.year,
      roadmap.tanggalMulai.month,
      roadmap.tanggalMulai.day,
    );
    final selisihHari = hariIni.difference(mulai).inDays;
    final minggu = selisihHari <= 0 ? 1 : (selisihHari ~/ 7) + 1;
    final maksMinggu = roadmap.jumlahMinggu <= 0 ? 1 : roadmap.jumlahMinggu;
    return minggu.clamp(1, maksMinggu);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final pengguna = context.watch<AkunProvider>().penggunaAktif;
    final karierProvider = context.watch<KarierProvider>();
    final roadmapProvider = context.watch<RoadmapProvider>();

    final targetAktif = karierProvider.targetAktif;
    final analisis = roadmapProvider.analisis;
    final roadmap = roadmapProvider.roadmapAktif;
    final sedangMemuat =
        (karierProvider.sedangMemuat || roadmapProvider.sedangMemuat) &&
            targetAktif == null;

    if (sedangMemuat) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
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
                          'Halo, ${pengguna?.nama ?? 'Pengguna'}',
                          style: tema.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          targetAktif?.karier != null
                              ? 'Target aktif: ${targetAktif!.karier!.nama}'
                                  '${targetAktif.waktuBelajarPerMinggu != null ? ' • ${targetAktif.waktuBelajarPerMinggu} jam/minggu' : ''}'
                              : 'Belum ada target karier aktif.',
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: skema.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Muat ulang beranda',
                    onPressed: _muatSemua,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (targetAktif?.karier == null)
                _KartuOnboarding(
                  ikon: Icons.work_outline_rounded,
                  judul: 'Pilih Target Karier Terlebih Dahulu',
                  pesan:
                      'Tentukan karier tujuan Anda untuk menilai keterampilan, melihat grafik kesiapan, dan menyusun roadmap belajar.',
                  teksTombol: 'Pilih Target Karier',
                  onTekan: () => context.go('/karier'),
                )
              else if (analisis == null)
                _KartuOnboarding(
                  ikon: Icons.tune_rounded,
                  judul: 'Lengkapi Penilaian Keterampilan',
                  pesan: roadmapProvider.pesanGalat ??
                      'Nilai tingkat kemampuan Anda pada seluruh keterampilan ${targetAktif!.karier!.nama} agar analisis dan grafik kesiapan dapat ditampilkan.',
                  teksTombol: 'Isi Penilaian Sekarang',
                  onTekan: () => context.push('/penilaian'),
                )
              else ...[
                _BagianRingkasanAtas(
                  analisis: analisis,
                  roadmap: roadmap,
                ),
                const SizedBox(height: 16),
                if (roadmap != null) ...[
                  _KartuLangkahBerikutnyaBeranda(
                    roadmap: roadmap,
                    onBukaTautan: (tautan) =>
                        bukaTautanEksternal(context, tautan),
                    onBukaRoadmap: () => context.go('/roadmap'),
                  ),
                  const SizedBox(height: 16),
                  _KartuTugasMingguIni(
                    roadmap: roadmap,
                    mingguBerjalan: _hitungMingguBerjalan(roadmap),
                    onBukaRoadmap: () => context.go('/roadmap'),
                  ),
                  const SizedBox(height: 16),
                ] else if (analisis.prioritasBelajar.isNotEmpty) ...[
                  KotakPesan.info(
                    'Roadmap mingguan belum dibuat. Buat roadmap di halaman Roadmap untuk melihat langkah berikutnya dan tugas minggu ini.',
                    skema.primary,
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: () => context.go('/roadmap'),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Buat Roadmap Sekarang'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                GrafikBatangKeterampilan(
                  daftarItem: [
                    ...analisis.prioritasBelajar,
                    ...analisis.sudahTerpenuhi,
                  ],
                ),
                const SizedBox(height: 16),
                GrafikGarisKesiapan(
                  riwayat: roadmapProvider.riwayatKesiapan,
                ),
              ],
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _KartuOnboarding extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String pesan;
  final String teksTombol;
  final VoidCallback onTekan;

  const _KartuOnboarding({
    required this.ikon,
    required this.judul,
    required this.pesan,
    required this.teksTombol,
    required this.onTekan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(ikon, size: 46, color: skema.primary),
            const SizedBox(height: 12),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onTekan,
              icon: Icon(ikon),
              label: Text(teksTombol),
            ),
          ],
        ),
      ),
    );
  }
}

class _BagianRingkasanAtas extends StatelessWidget {
  final HasilAnalisisKesenjangan analisis;
  final Roadmap? roadmap;

  const _BagianRingkasanAtas({
    required this.analisis,
    required this.roadmap,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final duaKolom = constraints.maxWidth >= 640;
        final kartuKesiapan = Card(
          color: skema.primaryContainer.withValues(alpha: 0.35),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kesiapan Karier',
                  style: tema.textTheme.labelLarge?.copyWith(
                    color: skema.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${analisis.kesiapanPersen}%',
                      style: tema.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: skema.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Kesenjangan ${analisis.totalKesenjangan} / ${analisis.totalMaksimum}',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: analisis.kesiapanPersen / 100,
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),
        );

        final kartuProgres = Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Progres Roadmap',
                  style: tema.textTheme.labelLarge?.copyWith(
                    color: skema.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                if (roadmap == null) ...[
                  Text(
                    analisis.prioritasBelajar.isEmpty
                        ? '100% Terpenuhi'
                        : 'Belum dibuat',
                    style: tema.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    analisis.prioritasBelajar.isEmpty
                        ? 'Seluruh keterampilan karier Anda sudah memenuhi target.'
                        : 'Buka tab Roadmap untuk membuat jadwal mingguan.',
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: skema.onSurfaceVariant,
                    ),
                  ),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${roadmap!.progresPersen}%',
                        style: tema.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: skema.secondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${roadmap!.tugasSelesai} dari ${roadmap!.jumlahTugas} tugas selesai',
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: skema.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: roadmap!.progresPersen / 100,
                      minHeight: 8,
                      color: skema.secondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );

        if (duaKolom) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: kartuKesiapan),
              const SizedBox(width: 16),
              Expanded(child: kartuProgres),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            kartuKesiapan,
            const SizedBox(height: 14),
            kartuProgres,
          ],
        );
      },
    );
  }
}

class _KartuLangkahBerikutnyaBeranda extends StatelessWidget {
  final Roadmap roadmap;
  final ValueChanged<String> onBukaTautan;
  final VoidCallback onBukaRoadmap;

  const _KartuLangkahBerikutnyaBeranda({
    required this.roadmap,
    required this.onBukaTautan,
    required this.onBukaRoadmap,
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
                      'Selamat! Semua Tugas Roadmap Selesai',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.warnaTerpenuhi,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Seluruh target pada roadmap ${roadmap.namaKarier} telah diselesaikan.',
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
              runSpacing: 6,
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
              ...tugas.sumberBelajar.take(2).map(
                    (sumber) => InkWell(
                      onTap: () => onBukaTautan(sumber.tautan),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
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
                  ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onBukaRoadmap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Kelola di Roadmap'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuTugasMingguIni extends StatelessWidget {
  final Roadmap roadmap;
  final int mingguBerjalan;
  final VoidCallback onBukaRoadmap;

  const _KartuTugasMingguIni({
    required this.roadmap,
    required this.mingguBerjalan,
    required this.onBukaRoadmap,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final tugasMingguIni = roadmap.daftarTugas
        .where((t) => t.minggu == mingguBerjalan)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tugas Minggu Ini (Minggu $mingguBerjalan)',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      FormatTanggal.rentangMinggu(
                        roadmap.tanggalMulai,
                        mingguBerjalan,
                      ),
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: skema.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: onBukaRoadmap,
                  child: const Text('Lihat semua'),
                ),
              ],
            ),
            const Divider(height: 18),
            if (tugasMingguIni.isEmpty)
              const Text('Tidak ada tugas dijadwalkan untuk minggu ini.')
            else
              ...tugasMingguIni.map(
                (tugas) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    tugas.selesai
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: tugas.selesai
                        ? AppTheme.warnaTerpenuhi
                        : skema.onSurfaceVariant,
                  ),
                  title: Text(
                    tugas.judul,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      decoration:
                          tugas.selesai ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  trailing: PenandaStatus(
                    teks: '${tugas.estimasiJam} jam',
                    ikon: Icons.timer_outlined,
                    warna: skema.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
