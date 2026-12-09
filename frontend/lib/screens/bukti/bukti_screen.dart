import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/bukti_kompetensi.dart';
import '../../providers/bukti_provider.dart';
import '../../widgets/dialog_bukti.dart';
import '../../widgets/kotak_pesan.dart';
import '../../widgets/penanda_status.dart';

/// Halaman Bukti Saya yang mengelompokkan seluruh bukti kompetensi per keterampilan (Fitur 7 PRD).
class BuktiScreen extends StatefulWidget {
  const BuktiScreen({super.key});

  @override
  State<BuktiScreen> createState() => _BuktiScreenState();
}

class _BuktiScreenState extends State<BuktiScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<BuktiProvider>().muatSemua();
      }
    });
  }

  Future<void> _ubahBukti(BuktiKompetensi bukti) async {
    final berhasil = await tampilkanDialogBukti(
      context: context,
      tugasRoadmapId: bukti.tugasRoadmapId,
      judulTugas: bukti.judulTugas,
      buktiLama: bukti,
    );
    if (!mounted || !berhasil) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bukti kompetensi berhasil diperbarui.')),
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
    final provider = context.watch<BuktiProvider>();

    if (provider.sedangMemuat && provider.semuaBukti.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final kelompok = provider.buktiPerKeterampilan;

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
                        'Bukti Saya',
                        style: tema.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kumpulan proyek, sertifikat, dan tautan bukti kompetensi yang dikelompokkan per keterampilan.',
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Muat ulang bukti',
                  onPressed: () => provider.muatSemua(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            if (provider.pesanGalat != null) ...[
              const SizedBox(height: 14),
              KotakPesan.galat(provider.pesanGalat!),
            ],
            const SizedBox(height: 16),
            if (kelompok.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.folder_open_rounded,
                        size: 44,
                        color: skema.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Belum Ada Bukti Kompetensi',
                        style: tema.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tambahkan bukti proyek atau sertifikat melalui setiap tugas di halaman Roadmap.',
                        textAlign: TextAlign.center,
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: skema.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: () => context.go('/roadmap'),
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Buka Roadmap'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Align(
                alignment: Alignment.centerLeft,
                child: PenandaStatus(
                  teks: '${provider.semuaBukti.length} bukti tersimpan',
                  ikon: Icons.folder_copy_outlined,
                  warna: skema.primary,
                ),
              ),
              const SizedBox(height: 16),
              ...kelompok.entries.map((entry) {
                final namaKeterampilan = entry.key;
                final daftar = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  namaKeterampilan,
                                  style: tema.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              PenandaStatus(
                                teks: '${daftar.length} bukti',
                                ikon: Icons.bookmark_outline_rounded,
                                warna: skema.secondary,
                              ),
                            ],
                          ),
                          const Divider(height: 22),
                          ...daftar.map(
                            (bukti) => _KartuBuktiSaya(
                              bukti: bukti,
                              onBukaTautan: () =>
                                  bukaTautanEksternal(context, bukti.tautan),
                              onUbah: () => _ubahBukti(bukti),
                              onHapus: () => _hapusBukti(bukti),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

class _KartuBuktiSaya extends StatelessWidget {
  final BuktiKompetensi bukti;
  final VoidCallback onBukaTautan;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  const _KartuBuktiSaya({
    required this.bukti,
    required this.onBukaTautan,
    required this.onUbah,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: skema.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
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
                onPressed: onUbah,
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
              IconButton(
                tooltip: 'Hapus bukti',
                visualDensity: VisualDensity.compact,
                onPressed: onHapus,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            bukti.judul,
            style: tema.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (bukti.judulTugas.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Tugas: ${bukti.judulTugas}',
              style: tema.textTheme.bodySmall?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
          ],
          if (bukti.catatan.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              bukti.catatan,
              style: tema.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onBukaTautan,
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: const Text('Buka tautan'),
          ),
        ],
      ),
    );
  }
}
