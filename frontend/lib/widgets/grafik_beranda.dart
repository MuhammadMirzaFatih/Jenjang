import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/constants/tingkat_kemampuan.dart';
import '../core/theme/app_theme.dart';
import '../models/analisis.dart';
import '../models/riwayat_kesiapan.dart';

/// Grafik batang per keterampilan yang menampilkan tingkat awal, tingkat saat ini,
/// dan tingkat dibutuhkan (Fitur 8 PRD).
class GrafikBatangKeterampilan extends StatelessWidget {
  final List<ItemAnalisisKeterampilan> daftarItem;

  const GrafikBatangKeterampilan({
    super.key,
    required this.daftarItem,
  });

  static const Color _warnaAwal = Color(0xFF94A3B8);
  static const Color _warnaSaatIni = Color(0xFF0F62FE);
  static const Color _warnaDibutuhkan = AppTheme.warnaTerpenuhi;

  String _singkatNama(String nama) {
    if (nama.length <= 14) return nama;
    return '${nama.substring(0, 12)}..';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    if (daftarItem.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Belum ada data keterampilan untuk ditampilkan pada grafik batang.',
            style: tema.textTheme.bodyMedium?.copyWith(
              color: skema.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final lebarMinimal = max(520.0, daftarItem.length * 96.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Perbandingan Tingkat Keterampilan',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Skala 0 (Belum tahu) sampai 4 (Mahir) untuk tingkat awal, saat ini, dan dibutuhkan.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _ItemLegenda(warna: _warnaAwal, label: 'Tingkat awal'),
                _ItemLegenda(warna: _warnaSaatIni, label: 'Tingkat saat ini'),
                _ItemLegenda(
                  warna: _warnaDibutuhkan,
                  label: 'Tingkat dibutuhkan',
                ),
              ],
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: lebarMinimal,
                height: 250,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: 4,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 1,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: skema.outlineVariant.withValues(alpha: 0.4),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border(
                        left: BorderSide(color: skema.outlineVariant),
                        bottom: BorderSide(color: skema.outlineVariant),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final item = daftarItem[group.x];
                          final labelBatang = switch (rodIndex) {
                            0 => 'Awal',
                            1 => 'Saat ini',
                            _ => 'Dibutuhkan',
                          };
                          final tingkat = rod.toY.round();
                          return BarTooltipItem(
                            '${item.namaKeterampilan}\n$labelBatang: ${TingkatKemampuan.label(tingkat)} ($tingkat)',
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            return SideTitleWidget(
                              meta: meta,
                              child: Text(
                                '${value.toInt()}',
                                style: tema.textTheme.labelSmall,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx < 0 || idx >= daftarItem.length) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              meta: meta,
                              space: 6,
                              child: SizedBox(
                                width: 82,
                                child: Text(
                                  _singkatNama(daftarItem[idx].namaKeterampilan),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: tema.textTheme.labelSmall,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(daftarItem.length, (i) {
                      final item = daftarItem[i];
                      return BarChartGroupData(
                        x: i,
                        barsSpace: 4,
                        barRods: [
                          BarChartRodData(
                            toY: item.tingkatAwal.toDouble(),
                            width: 10,
                            color: _warnaAwal,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                          BarChartRodData(
                            toY: item.tingkatSaatIni.toDouble(),
                            width: 10,
                            color: _warnaSaatIni,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                          BarChartRodData(
                            toY: item.tingkatDibutuhkan.toDouble(),
                            width: 10,
                            color: _warnaDibutuhkan,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      );
                    }),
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

/// Grafik garis kesiapan karier dari waktu ke waktu berdasarkan riwayat 5.6 PRD.
class GrafikGarisKesiapan extends StatelessWidget {
  final List<RiwayatKesiapan> riwayat;

  const GrafikGarisKesiapan({
    super.key,
    required this.riwayat,
  });

  String _formatJam(DateTime waktu) {
    final jam = waktu.hour.toString().padLeft(2, '0');
    final menit = waktu.minute.toString().padLeft(2, '0');
    return '${waktu.day}/${waktu.month} $jam:$menit';
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat Kesiapan dari Waktu ke Waktu',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tercatat otomatis setiap kali penilaian disimpan atau tugas roadmap ditandai selesai/dibatalkan.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (riwayat.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Belum ada riwayat kesiapan tercatat. Simpan penilaian keterampilan untuk mulai mencatat riwayat.',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: skema.onSurfaceVariant,
                  ),
                ),
              )
            else
              SizedBox(
                height: 220,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: 100,
                    minX: riwayat.length == 1 ? -0.5 : 0,
                    maxX: riwayat.length == 1
                        ? 0.5
                        : (riwayat.length - 1).toDouble(),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 25,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: skema.outlineVariant.withValues(alpha: 0.4),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border(
                        left: BorderSide(color: skema.outlineVariant),
                        bottom: BorderSide(color: skema.outlineVariant),
                      ),
                    ),
                    lineTouchData: LineTouchData(
                      enabled: true,
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipItems: (spots) {
                          return spots.map((spot) {
                            final idx = spot.x.round();
                            final item = riwayat[idx];
                            return LineTooltipItem(
                              '${item.kesiapanPersen}%\n${_formatJam(item.waktuCatat)}',
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 25,
                          reservedSize: 38,
                          getTitlesWidget: (value, meta) {
                            return SideTitleWidget(
                              meta: meta,
                              child: Text(
                                '${value.toInt()}%',
                                style: tema.textTheme.labelSmall,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 30,
                          getTitlesWidget: (value, meta) {
                            if (value != value.roundToDouble()) {
                              return const SizedBox.shrink();
                            }
                            final idx = value.toInt();
                            if (idx < 0 || idx >= riwayat.length) {
                              return const SizedBox.shrink();
                            }
                            // Tampilkan label yang jarang jika titik riwayat sudah banyak.
                            if (riwayat.length > 6 &&
                                idx != 0 &&
                                idx != riwayat.length - 1 &&
                                idx % 2 != 0) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              meta: meta,
                              child: Text(
                                '#${idx + 1}',
                                style: tema.textTheme.labelSmall,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: List.generate(
                          riwayat.length,
                          (i) => FlSpot(
                            i.toDouble(),
                            riwayat[i].kesiapanPersen.toDouble(),
                          ),
                        ),
                        isCurved: false,
                        color: skema.primary,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: skema.primary.withValues(alpha: 0.12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemLegenda extends StatelessWidget {
  final Color warna;
  final String label;

  const _ItemLegenda({
    required this.warna,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
