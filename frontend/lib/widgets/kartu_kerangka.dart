import 'package:flutter/material.dart';

/// Komponen kartu placeholder untuk kerangka halaman pada tahap F0.
class KartuKerangka extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String deskripsi;
  final String tahapTarget;
  final Widget? aksiTambahan;

  const KartuKerangka({
    super.key,
    required this.ikon,
    required this.judul,
    required this.deskripsi,
    required this.tahapTarget,
    this.aksiTambahan,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: skema.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(ikon, color: skema.primary, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              judul,
                              style: tema.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Kerangka siap • Diisi penuh pada $tahapTarget',
                              style: tema.textTheme.bodySmall?.copyWith(
                                color: skema.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    deskripsi,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: skema.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  if (aksiTambahan != null) ...[
                    const SizedBox(height: 20),
                    aksiTambahan!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
