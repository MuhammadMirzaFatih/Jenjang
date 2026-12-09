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

/// Halaman penilaian tingkat keterampilan (0–4) dan waktu belajar mingguan (Fitur 3 PRD).
class PenilaianScreen extends StatefulWidget {
  const PenilaianScreen({super.key});

  @override
  State<PenilaianScreen> createState() => _PenilaianScreenState();
}

class _PenilaianScreenState extends State<PenilaianScreen> {
  final _formKey = GlobalKey<FormState>();
  final _waktuBelajarController = TextEditingController();
  bool _sudahInisialisasi = false;
  bool _tampilkanPeringatanBelumLengkap = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _muatAwal());
  }

  @override
  void dispose() {
    _waktuBelajarController.dispose();
    super.dispose();
  }

  Future<void> _muatAwal() async {
    if (!mounted) return;
    final karierProvider = context.read<KarierProvider>();
    final penilaianProvider = context.read<PenilaianProvider>();

    await Future.wait([
      karierProvider.muatData(),
      penilaianProvider.muatData(),
    ]);

    if (!mounted) return;
    final jamTersimpan = penilaianProvider.waktuBelajarPerMinggu;
    if (!_sudahInisialisasi) {
      _waktuBelajarController.text = (jamTersimpan ?? 10).toString();
      _sudahInisialisasi = true;
    }
  }

  void _ubahJam(int delta) {
    final saatIni = int.tryParse(_waktuBelajarController.text.trim()) ?? 10;
    final hasil = (saatIni + delta).clamp(
      BatasWaktuBelajar.minimumJam,
      BatasWaktuBelajar.maksimumJam,
    );
    _waktuBelajarController.text = hasil.toString();
  }

  Future<void> _simpan(Karier karier) async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final penilaianProvider = context.read<PenilaianProvider>();
    final karierProvider = context.read<KarierProvider>();
    final daftarWajib =
        karier.daftarKeterampilan.map((e) => e.keterampilanId).toList();

    final belumLengkap = daftarWajib.any(
      (id) => !penilaianProvider.nilaiPerKeterampilan.containsKey(id),
    );
    if (belumLengkap) {
      setState(() {
        _tampilkanPeringatanBelumLengkap = true;
      });
    }

    final jam = int.parse(_waktuBelajarController.text.trim());
    final berhasil = await penilaianProvider.simpan(
      daftarKeterampilanIdWajib: daftarWajib,
      waktuBelajarPerMinggu: jam,
    );

    if (!mounted) return;
    if (berhasil) {
      setState(() {
        _tampilkanPeringatanBelumLengkap = false;
      });
      await karierProvider.muatData();
      if (!mounted) return;
      await context.read<RoadmapProvider>().muatRoadmap();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Penilaian keterampilan dan waktu belajar berhasil disimpan.',
          ),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/karier');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final karierProvider = context.watch<KarierProvider>();
    final penilaianProvider = context.watch<PenilaianProvider>();

    final targetAktif = karierProvider.targetAktif;
    final karier = targetAktif?.karier;
    final sedangMemuat =
        karierProvider.sedangMemuat || penilaianProvider.sedangMemuat;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Penilaian Keterampilan'),
      ),
      body: sedangMemuat && karier == null
          ? const Center(child: CircularProgressIndicator())
          : karier == null
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.work_outline_rounded,
                                size: 42,
                                color: skema.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Belum ada target karier aktif',
                                style: tema.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pilih target karier terlebih dahulu sebelum menilai keterampilan.',
                                textAlign: TextAlign.center,
                                style: tema.textTheme.bodyMedium?.copyWith(
                                  color: skema.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 18),
                              FilledButton.icon(
                                onPressed: () => context.go('/karier'),
                                icon: const Icon(Icons.work_outline_rounded),
                                label: const Text('Pilih Target Karier'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          _HeaderPenilaian(
                            karier: karier,
                            jumlahSudahDinilai: karier.daftarKeterampilan
                                .where(
                                  (k) => penilaianProvider.nilaiPerKeterampilan
                                      .containsKey(k.keterampilanId),
                                )
                                .length,
                          ),
                          if (penilaianProvider.pesanGalat != null) ...[
                            const SizedBox(height: 14),
                            KotakPesan.galat(penilaianProvider.pesanGalat!),
                          ],
                          const SizedBox(height: 16),
                          _KartuWaktuBelajar(
                            controller: _waktuBelajarController,
                            onKurang: () => _ubahJam(-1),
                            onTambah: () => _ubahJam(1),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Nilai Kemampuan Saat Ini (Skala 0–4)',
                            style: tema.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '0: Belum tahu • 1: Pemula • 2: Dasar • 3: Menengah • 4: Mahir',
                            style: tema.textTheme.bodySmall?.copyWith(
                              color: skema.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...karier.daftarKeterampilan.map((item) {
                            final nilaiTerpilih = penilaianProvider
                                .nilaiPerKeterampilan[item.keterampilanId];
                            final sorotKosong =
                                _tampilkanPeringatanBelumLengkap &&
                                    nilaiTerpilih == null;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _KartuNilaiKeterampilan(
                                item: item,
                                nilaiTerpilih: nilaiTerpilih,
                                sorotKosong: sorotKosong,
                                onUbahNilai: (tingkat) {
                                  penilaianProvider.aturNilai(
                                    item.keterampilanId,
                                    tingkat,
                                  );
                                },
                              ),
                            );
                          }),
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: penilaianProvider.sedangMenyimpan
                                ? null
                                : () => _simpan(karier),
                            icon: penilaianProvider.sedangMenyimpan
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: const Text('Simpan Penilaian'),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}

class _HeaderPenilaian extends StatelessWidget {
  final Karier karier;
  final int jumlahSudahDinilai;

  const _HeaderPenilaian({
    required this.karier,
    required this.jumlahSudahDinilai,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final total = karier.daftarKeterampilan.length;
    final lengkap = jumlahSudahDinilai == total && total > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Target Karier: ${karier.nama}',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Seluruh keterampilan wajib dinilai sebelum melakukan analisis kesenjangan.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            PenandaStatus(
              teks: '$jumlahSudahDinilai dari $total keterampilan dinilai',
              ikon: lengkap
                  ? Icons.check_circle_outline_rounded
                  : Icons.pending_outlined,
              warna: lengkap ? const Color(0xFF15803D) : skema.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuWaktuBelajar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onKurang;
  final VoidCallback onTambah;

  const _KartuWaktuBelajar({
    required this.controller,
    required this.onKurang,
    required this.onTambah,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Waktu Belajar per Minggu',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Masukkan antara ${BatasWaktuBelajar.minimumJam} sampai ${BatasWaktuBelajar.maksimumJam} jam per minggu.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton.outlined(
                  tooltip: 'Kurangi 1 jam',
                  onPressed: onKurang,
                  icon: const Icon(Icons.remove_rounded),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Jam belajar per minggu',
                      suffixText: 'jam',
                    ),
                    validator: (nilai) {
                      final angka = int.tryParse((nilai ?? '').trim());
                      if (angka == null) {
                        return 'Masukkan angka bulat yang valid.';
                      }
                      if (angka < BatasWaktuBelajar.minimumJam ||
                          angka > BatasWaktuBelajar.maksimumJam) {
                        return 'Waktu belajar harus antara ${BatasWaktuBelajar.minimumJam} sampai ${BatasWaktuBelajar.maksimumJam} jam.';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: 'Tambah 1 jam',
                  onPressed: onTambah,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuNilaiKeterampilan extends StatelessWidget {
  final KarierKeterampilan item;
  final int? nilaiTerpilih;
  final bool sorotKosong;
  final ValueChanged<int> onUbahNilai;

  const _KartuNilaiKeterampilan({
    required this.item,
    required this.nilaiTerpilih,
    required this.sorotKosong,
    required this.onUbahNilai,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final keterampilan = item.keterampilan;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: sorotKosong
              ? const Color(0xFFDC2626)
              : skema.outlineVariant.withValues(alpha: 0.6),
          width: sorotKosong ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  keterampilan?.nama ?? '-',
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (keterampilan != null)
                  Chip(
                    label: Text(keterampilan.kategori),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Kebutuhan target: ${TingkatKemampuan.label(item.tingkatDibutuhkan)} (${item.tingkatDibutuhkan}) • Bobot ${item.bobot}',
              style: tema.textTheme.bodySmall?.copyWith(
                color: skema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(5, (tingkat) {
                final dipilih = nilaiTerpilih == tingkat;
                return ChoiceChip(
                  selected: dipilih,
                  label: Text(
                    '$tingkat • ${TingkatKemampuan.label(tingkat)}',
                  ),
                  onSelected: (_) => onUbahNilai(tingkat),
                );
              }),
            ),
            if (sorotKosong) ...[
              const SizedBox(height: 8),
              const Text(
                'Wajib pilih salah satu tingkat kemampuan.',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
