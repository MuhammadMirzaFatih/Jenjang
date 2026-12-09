import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_theme.dart';
import '../models/bukti_kompetensi.dart';
import '../providers/bukti_provider.dart';
import 'kotak_pesan.dart';
import 'penanda_status.dart';

/// Membuka tautan http/https di browser atau aplikasi eksternal.
Future<void> bukaTautanEksternal(BuildContext context, String tautan) async {
  final uri = Uri.tryParse(tautan.trim());
  if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan tidak valid.')),
      );
    }
    return;
  }
  final berhasil = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!berhasil && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tidak dapat membuka tautan: $tautan')),
    );
  }
}

/// Mengembalikan penanda status (ikon, teks, warna) untuk jenis bukti kompetensi.
Widget penandaJenisBukti(JenisBukti jenis) {
  switch (jenis) {
    case JenisBukti.proyek:
      return const PenandaStatus(
        teks: 'Proyek',
        ikon: Icons.code_rounded,
        warna: Color(0xFF0F62FE),
      );
    case JenisBukti.sertifikat:
      return const PenandaStatus(
        teks: 'Sertifikat',
        ikon: Icons.workspace_premium_outlined,
        warna: AppTheme.warnaTerpenuhi,
      );
    case JenisBukti.lainnya:
      return const PenandaStatus(
        teks: 'Lainnya',
        ikon: Icons.attach_file_rounded,
        warna: Color(0xFF0D9488),
      );
  }
}

/// Menampilkan dialog konfirmasi sebelum menghapus bukti kompetensi.
Future<bool> konfirmasiHapusBukti(BuildContext context, String judul) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hapus bukti kompetensi?'),
      content: Text('Bukti "$judul" akan dihapus permanen.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return hasil == true;
}

/// Menampilkan dialog tambah atau ubah bukti kompetensi pada suatu tugas roadmap.
Future<bool> tampilkanDialogBukti({
  required BuildContext context,
  required int tugasRoadmapId,
  required String judulTugas,
  BuktiKompetensi? buktiLama,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (_) => _DialogFormBukti(
      tugasRoadmapId: tugasRoadmapId,
      judulTugas: judulTugas,
      buktiLama: buktiLama,
    ),
  );
  return hasil == true;
}

class _DialogFormBukti extends StatefulWidget {
  final int tugasRoadmapId;
  final String judulTugas;
  final BuktiKompetensi? buktiLama;

  const _DialogFormBukti({
    required this.tugasRoadmapId,
    required this.judulTugas,
    this.buktiLama,
  });

  @override
  State<_DialogFormBukti> createState() => _DialogFormBuktiState();
}

class _DialogFormBuktiState extends State<_DialogFormBukti> {
  final _formKey = GlobalKey<FormState>();
  late JenisBukti _jenis;
  late final TextEditingController _judulController;
  late final TextEditingController _tautanController;
  late final TextEditingController _catatanController;
  String? _pesanGalat;

  @override
  void initState() {
    super.initState();
    _jenis = widget.buktiLama?.jenis ?? JenisBukti.proyek;
    _judulController = TextEditingController(
      text: widget.buktiLama?.judul ?? '',
    );
    _tautanController = TextEditingController(
      text: widget.buktiLama?.tautan ?? '',
    );
    _catatanController = TextEditingController(
      text: widget.buktiLama?.catatan ?? '',
    );
  }

  @override
  void dispose() {
    _judulController.dispose();
    _tautanController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final provider = context.read<BuktiProvider>();
    final bool berhasil;
    if (widget.buktiLama == null) {
      berhasil = await provider.tambahBukti(
        tugasRoadmapId: widget.tugasRoadmapId,
        jenis: _jenis,
        judul: _judulController.text,
        tautan: _tautanController.text,
        catatan: _catatanController.text,
      );
    } else {
      berhasil = await provider.ubahBukti(
        id: widget.buktiLama!.id,
        jenis: _jenis,
        judul: _judulController.text,
        tautan: _tautanController.text,
        catatan: _catatanController.text,
      );
    }

    if (!mounted) return;
    if (berhasil) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _pesanGalat = provider.pesanGalat ?? 'Gagal menyimpan bukti.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    final sedangMenyimpan = context.watch<BuktiProvider>().sedangMenyimpan;
    final apakahEdit = widget.buktiLama != null;

    return AlertDialog(
      title: Text(apakahEdit ? 'Ubah Bukti Kompetensi' : 'Tambah Bukti Kompetensi'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.judulTugas,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: skema.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_pesanGalat != null) ...[
                  const SizedBox(height: 12),
                  KotakPesan.galat(_pesanGalat!),
                ],
                const SizedBox(height: 14),
                DropdownButtonFormField<JenisBukti>(
                  initialValue: _jenis,
                  decoration: const InputDecoration(labelText: 'Jenis bukti'),
                  items: JenisBukti.values
                      .map(
                        (j) => DropdownMenuItem(
                          value: j,
                          child: Text(j.label),
                        ),
                      )
                      .toList(),
                  onChanged: (nilai) {
                    if (nilai != null) {
                      setState(() => _jenis = nilai);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _judulController,
                  decoration: const InputDecoration(
                    labelText: 'Judul bukti',
                    hintText: 'Contoh: Desain Prototipe Aplikasi Kasir',
                  ),
                  validator: (nilai) {
                    if (nilai == null || nilai.trim().isEmpty) {
                      return 'Judul bukti wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tautanController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Tautan (http atau https)',
                    hintText: 'https://github.com/...',
                  ),
                  validator: (nilai) {
                    final teks = (nilai ?? '').trim();
                    final uri = Uri.tryParse(teks);
                    final valid = uri != null &&
                        (uri.scheme == 'http' || uri.scheme == 'https') &&
                        uri.host.isNotEmpty;
                    if (!valid) {
                      return 'Masukkan tautan http atau https yang valid.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _catatanController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'Ringkasan hasil belajar atau fitur proyek',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              sedangMenyimpan ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: sedangMenyimpan ? null : _simpan,
          child: sedangMenyimpan
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(apakahEdit ? 'Simpan Perubahan' : 'Simpan Bukti'),
        ),
      ],
    );
  }
}
