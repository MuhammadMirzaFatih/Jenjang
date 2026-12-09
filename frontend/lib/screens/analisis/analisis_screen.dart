import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/tingkat_kemampuan.dart';
import '../../core/theme/app_theme.dart';
import '../../models/analisis.dart';
import '../../providers/roadmap_provider.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/penanda_status.dart';

/// Halaman hasil analisis kesenjangan berbobot dan urutan prioritas belajar (Fitur 4 PRD).
class AnalisisScreen extends StatefulWidget {
  const AnalisisScreen({super.key});

  @override
  State<AnalisisScreen> createState() => _AnalisisScreenState();
}

class _AnalisisScreenState extends State<AnalisisScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<RoadmapProvider>().muatAnalisis();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final provider = context.watch<RoadmapProvider>();

    if (provider.sedangMemuat && provider.analisis == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final analisis = provider.analisis;
    if (analisis == null) {
      final pesan = provider.pesanGalat ??
          'Pilih target karier dan lengkapi penilaian keterampilan untuk melihat analisis.';
      final butuhPenilaian = pesan.toLowerCase().contains('dinilai');

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.analytics_outlined,
                      size: 44,
                      color: skema.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Analisis Belum Tersedia',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    KotakPesan.info(pesan, skema.primary),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        if (butuhPenilaian)
                          FilledButton.icon(
                            onPressed: () => context.push('/penilaian'),
                            icon: const Icon(Icons.tune_rounded),
                            label: const Text('Isi Penilaian'),
                          )
                        else
                          FilledButton.icon(
                            onPressed: () => context.go('/karier'),
                            icon: const Icon(Icons.work_outline_rounded),
                            label: const Text('Pilih Target Karier'),
                          ),
                        OutlinedButton.icon(
                          onPressed: () => provider.muatAnalisis(),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Muat ulang'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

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
                        'Analisis Kesenjangan',
                        style: tema.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Target karier: ${analisis.namaKarier}',
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Hitung ulang dari data terkini',
                  onPressed: () => provider.muatAnalisis(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _KartuRingkasanAnalisis(analisis: analisis),
            const SizedBox(height: 22),
            Text(
              'Urutan Prioritas Belajar (${analisis.prioritasBelajar.length})',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            if (analisis.prioritasBelajar.isEmpty)
              KotakPesan.info(
                'Seluruh keterampilan pada karier ${analisis.namaKarier} sudah terpenuhi.',
                AppTheme.warnaTerpenuhi,
              )
            else ...[
              Text(
                'Diurutkan berdasarkan skor kesenjangan tertinggi, bobot tertinggi, lalu abjad.',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: skema.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              ...List.generate(analisis.prioritasBelajar.length, (indeks) {
                final item = analisis.prioritasBelajar[indeks];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _KartuItemAnalisis(
                    nomor: indeks + 1,
                    item: item,
                  ),
                );
              }),
            ],
            const SizedBox(height: 18),
            Text(
              'Keterampilan Terpenuhi (${analisis.sudahTerpenuhi.length})',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (analisis.sudahTerpenuhi.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Belum ada keterampilan yang memenuhi tingkat kebutuhan target.',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: skema.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              ...analisis.sudahTerpenuhi.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _KartuItemAnalisis(item: item),
                ),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _KartuRingkasanAnalisis extends StatelessWidget {
  final HasilAnalisisKesenjangan analisis;

  const _KartuRingkasanAnalisis({required this.analisis});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final semuaTerpenuhi = analisis.prioritasBelajar.isEmpty;

    return Card(
      color: skema.primaryContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 20,
              runSpacing: 16,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kesiapan Karier',
                      style: tema.textTheme.labelLarge?.copyWith(
                        color: skema.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${analisis.kesiapanPersen}%',
                      style: tema.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: skema.primary,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Skor Kesenjangan',
                      style: tema.textTheme.labelLarge?.copyWith(
                        color: skema.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${analisis.totalKesenjangan} / ${analisis.totalMaksimum}',
                      style: tema.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => context.go('/roadmap'),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(
                    semuaTerpenuhi ? 'Lihat Roadmap' : 'Susun Roadmap',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: analisis.kesiapanPersen / 100,
                minHeight: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuItemAnalisis extends StatelessWidget {
  final int? nomor;
  final ItemAnalisisKeterampilan item;

  const _KartuItemAnalisis({
    this.nomor,
    required this.item,
  });

  (Color, IconData) _gayaStatus(StatusPrioritas status) {
    switch (status) {
      case StatusPrioritas.terpenuhi:
        return (AppTheme.warnaTerpenuhi, Icons.check_circle_outline_rounded);
      case StatusPrioritas.tinggi:
        return (AppTheme.warnaTinggi, Icons.priority_high_rounded);
      case StatusPrioritas.sedang:
        return (AppTheme.warnaSedang, Icons.trending_up_rounded);
      case StatusPrioritas.rendah:
        return (AppTheme.warnaRendah, Icons.low_priority_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final (warna, ikon) = _gayaStatus(item.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (nomor != null) ...[
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: skema.primary.withValues(alpha: 0.14),
                    child: Text(
                      '$nomor',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: skema.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.namaKeterampilan,
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.kategori} • Bobot ${item.bobot}',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PenandaStatus(
                  teks: item.status.label,
                  ikon: ikon,
                  warna: warna,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _InfoMetrik(
                  label: 'Saat ini',
                  nilai:
                      '${TingkatKemampuan.label(item.tingkatSaatIni)} (${item.tingkatSaatIni})',
                ),
                _InfoMetrik(
                  label: 'Dibutuhkan',
                  nilai:
                      '${TingkatKemampuan.label(item.tingkatDibutuhkan)} (${item.tingkatDibutuhkan})',
                ),
                _InfoMetrik(
                  label: 'Selisih',
                  nilai: '${item.selisih}',
                ),
                _InfoMetrik(
                  label: 'Skor kesenjangan',
                  nilai: '${item.skorKesenjangan}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoMetrik extends StatelessWidget {
  final String label;
  final String nilai;

  const _InfoMetrik({
    required this.label,
    required this.nilai,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: tema.textTheme.labelSmall?.copyWith(
            color: skema.onSurfaceVariant,
          ),
        ),
        Text(
          nilai,
          style: tema.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
