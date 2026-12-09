import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/tingkat_kemampuan.dart';
import '../models/karier.dart';
import '../models/keterampilan.dart';
import '../models/sumber_belajar.dart';
import '../providers/admin_provider.dart';
import 'kotak_pesan.dart';

/// Kumpulan dialog tambah/ubah data master pada Panel Admin (Fitur 9 PRD).
Future<bool> tampilkanDialogKarier(
  BuildContext context, {
  Karier? karierLama,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (_) => _DialogKarier(karierLama: karierLama),
  );
  return hasil == true;
}

Future<bool> tampilkanDialogKeterampilan(
  BuildContext context, {
  Keterampilan? keterampilanLama,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (_) => _DialogKeterampilan(keterampilanLama: keterampilanLama),
  );
  return hasil == true;
}

Future<bool> tampilkanDialogPemetaan(
  BuildContext context, {
  required int karierId,
  required List<Keterampilan> daftarKeterampilan,
  KarierKeterampilan? pemetaanLama,
}) async {
  if (daftarKeterampilan.isEmpty) return false;
  final hasil = await showDialog<bool>(
    context: context,
    builder: (_) => _DialogPemetaan(
      karierId: karierId,
      daftarKeterampilan: daftarKeterampilan,
      pemetaanLama: pemetaanLama,
    ),
  );
  return hasil == true;
}

Future<bool> tampilkanDialogSumberBelajar(
  BuildContext context, {
  required List<Keterampilan> daftarKeterampilan,
  int? defaultKeterampilanId,
  SumberBelajar? sumberLama,
}) async {
  if (daftarKeterampilan.isEmpty) return false;
  final hasil = await showDialog<bool>(
    context: context,
    builder: (_) => _DialogSumberBelajar(
      daftarKeterampilan: daftarKeterampilan,
      defaultKeterampilanId: defaultKeterampilanId,
      sumberLama: sumberLama,
    ),
  );
  return hasil == true;
}

class _DialogKarier extends StatefulWidget {
  final Karier? karierLama;

  const _DialogKarier({this.karierLama});

  @override
  State<_DialogKarier> createState() => _DialogKarierState();
}

class _DialogKarierState extends State<_DialogKarier> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _deskripsiCtrl;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.karierLama?.nama ?? '');
    _deskripsiCtrl =
        TextEditingController(text: widget.karierLama?.deskripsi ?? '');
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _deskripsiCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final provider = context.read<AdminProvider>();
    final ok = await provider.simpanKarier(
      id: widget.karierLama?.id,
      nama: _namaCtrl.text,
      deskripsi: _deskripsiCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _galat = provider.pesanGalat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangMenyimpan = context.watch<AdminProvider>().sedangMenyimpan;
    return AlertDialog(
      title: Text(widget.karierLama == null ? 'Tambah Karier' : 'Ubah Karier'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_galat != null) ...[
                KotakPesan.galat(_galat!),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _namaCtrl,
                decoration: const InputDecoration(labelText: 'Nama karier'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskripsiCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi singkat (1 kalimat)',
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi.' : null,
              ),
            ],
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _DialogKeterampilan extends StatefulWidget {
  final Keterampilan? keterampilanLama;

  const _DialogKeterampilan({this.keterampilanLama});

  @override
  State<_DialogKeterampilan> createState() => _DialogKeterampilanState();
}

class _DialogKeterampilanState extends State<_DialogKeterampilan> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  final List<String> _daftarKategori = [
    'Desain',
    'Pemrograman',
    'Data',
    'Pemasaran',
    'Umum',
  ];
  late String _kategori;
  late int _jamPerTingkat;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _namaCtrl =
        TextEditingController(text: widget.keterampilanLama?.nama ?? '');
    _kategori = widget.keterampilanLama?.kategori ?? _daftarKategori.first;
    if (!_daftarKategori.contains(_kategori)) {
      _daftarKategori.add(_kategori);
    }
    _jamPerTingkat = widget.keterampilanLama?.jamPerTingkat ?? 4;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final provider = context.read<AdminProvider>();
    final ok = await provider.simpanKeterampilan(
      id: widget.keterampilanLama?.id,
      nama: _namaCtrl.text,
      kategori: _kategori,
      jamPerTingkat: _jamPerTingkat,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _galat = provider.pesanGalat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangMenyimpan = context.watch<AdminProvider>().sedangMenyimpan;
    return AlertDialog(
      title: Text(
        widget.keterampilanLama == null
            ? 'Tambah Keterampilan'
            : 'Ubah Keterampilan',
      ),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_galat != null) ...[
                KotakPesan.galat(_galat!),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _namaCtrl,
                decoration:
                    const InputDecoration(labelText: 'Nama keterampilan'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi.' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _kategori,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: _daftarKategori
                    .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                    .toList(),
                onChanged: (nilai) {
                  if (nilai != null) setState(() => _kategori = nilai);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: _jamPerTingkat,
                decoration: const InputDecoration(
                  labelText: 'Estimasi jam per tingkat (1–5 jam)',
                ),
                items: [1, 2, 3, 4, 5]
                    .map((j) => DropdownMenuItem(value: j, child: Text('$j jam')))
                    .toList(),
                onChanged: (nilai) {
                  if (nilai != null) setState(() => _jamPerTingkat = nilai);
                },
              ),
            ],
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _DialogPemetaan extends StatefulWidget {
  final int karierId;
  final List<Keterampilan> daftarKeterampilan;
  final KarierKeterampilan? pemetaanLama;

  const _DialogPemetaan({
    required this.karierId,
    required this.daftarKeterampilan,
    this.pemetaanLama,
  });

  @override
  State<_DialogPemetaan> createState() => _DialogPemetaanState();
}

class _DialogPemetaanState extends State<_DialogPemetaan> {
  late int _keterampilanId;
  late int _tingkatDibutuhkan;
  late int _bobot;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _keterampilanId =
        widget.pemetaanLama?.keterampilanId ?? widget.daftarKeterampilan.first.id;
    _tingkatDibutuhkan = widget.pemetaanLama?.tingkatDibutuhkan ?? 3;
    _bobot = widget.pemetaanLama?.bobot ?? 3;
  }

  Future<void> _simpan() async {
    final provider = context.read<AdminProvider>();
    final ok = await provider.simpanPemetaan(
      id: widget.pemetaanLama?.id,
      karierId: widget.karierId,
      keterampilanId: _keterampilanId,
      tingkatDibutuhkan: _tingkatDibutuhkan,
      bobot: _bobot,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _galat = provider.pesanGalat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangMenyimpan = context.watch<AdminProvider>().sedangMenyimpan;
    return AlertDialog(
      title: Text(
        widget.pemetaanLama == null
            ? 'Tambah Pemetaan'
            : 'Ubah Bobot & Kebutuhan',
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_galat != null) ...[
              KotakPesan.galat(_galat!),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _keterampilanId,
              decoration: const InputDecoration(labelText: 'Keterampilan'),
              items: widget.daftarKeterampilan
                  .map((k) => DropdownMenuItem(value: k.id, child: Text(k.nama)))
                  .toList(),
              onChanged: widget.pemetaanLama != null
                  ? null
                  : (nilai) {
                      if (nilai != null) setState(() => _keterampilanId = nilai);
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _tingkatDibutuhkan,
              decoration: const InputDecoration(labelText: 'Tingkat dibutuhkan'),
              items: [1, 2, 3, 4]
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text('$t • ${TingkatKemampuan.label(t)}'),
                    ),
                  )
                  .toList(),
              onChanged: (nilai) {
                if (nilai != null) setState(() => _tingkatDibutuhkan = nilai);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _bobot,
              decoration: const InputDecoration(labelText: 'Bobot (1–5)'),
              items: [1, 2, 3, 4, 5]
                  .map((b) => DropdownMenuItem(value: b, child: Text('$b')))
                  .toList(),
              onChanged: (nilai) {
                if (nilai != null) setState(() => _bobot = nilai);
              },
            ),
          ],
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _DialogSumberBelajar extends StatefulWidget {
  final List<Keterampilan> daftarKeterampilan;
  final int? defaultKeterampilanId;
  final SumberBelajar? sumberLama;

  const _DialogSumberBelajar({
    required this.daftarKeterampilan,
    this.defaultKeterampilanId,
    this.sumberLama,
  });

  @override
  State<_DialogSumberBelajar> createState() => _DialogSumberBelajarState();
}

class _DialogSumberBelajarState extends State<_DialogSumberBelajar> {
  final _formKey = GlobalKey<FormState>();
  late int _keterampilanId;
  late int _tingkatTarget;
  late TipeSumberBelajar _tipe;
  late bool _perluDiverifikasi;
  late final TextEditingController _judulCtrl;
  late final TextEditingController _tautanCtrl;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _keterampilanId = widget.sumberLama?.keterampilanId ??
        widget.defaultKeterampilanId ??
        widget.daftarKeterampilan.first.id;
    _tingkatTarget = widget.sumberLama?.tingkatTarget ?? 1;
    _tipe = widget.sumberLama?.tipe ?? TipeSumberBelajar.dokumentasi;
    _perluDiverifikasi = widget.sumberLama?.perluDiverifikasi ?? false;
    _judulCtrl = TextEditingController(text: widget.sumberLama?.judul ?? '');
    _tautanCtrl = TextEditingController(text: widget.sumberLama?.tautan ?? '');
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _tautanCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final provider = context.read<AdminProvider>();
    final ok = await provider.simpanSumberBelajar(
      id: widget.sumberLama?.id,
      keterampilanId: _keterampilanId,
      tingkatTarget: _tingkatTarget,
      judul: _judulCtrl.text,
      tipe: _tipe,
      tautan: _tautanCtrl.text,
      perluDiverifikasi: _perluDiverifikasi,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _galat = provider.pesanGalat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sedangMenyimpan = context.watch<AdminProvider>().sedangMenyimpan;
    return AlertDialog(
      title: Text(
        widget.sumberLama == null
            ? 'Tambah Sumber Belajar'
            : 'Ubah Sumber Belajar',
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_galat != null) ...[
                  KotakPesan.galat(_galat!),
                  const SizedBox(height: 12),
                ],
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _keterampilanId,
                  decoration: const InputDecoration(labelText: 'Keterampilan'),
                  items: widget.daftarKeterampilan
                      .map(
                        (k) => DropdownMenuItem(value: k.id, child: Text(k.nama)),
                      )
                      .toList(),
                  onChanged: (nilai) {
                    if (nilai != null) setState(() => _keterampilanId = nilai);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _tingkatTarget,
                  decoration: const InputDecoration(labelText: 'Tingkat target'),
                  items: [1, 2, 3, 4]
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text('$t • ${TingkatKemampuan.label(t)}'),
                        ),
                      )
                      .toList(),
                  onChanged: (nilai) {
                    if (nilai != null) setState(() => _tingkatTarget = nilai);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<TipeSumberBelajar>(
                  isExpanded: true,
                  initialValue: _tipe,
                  decoration: const InputDecoration(labelText: 'Tipe'),
                  items: TipeSumberBelajar.values
                      .map(
                        (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                      )
                      .toList(),
                  onChanged: (nilai) {
                    if (nilai != null) setState(() => _tipe = nilai);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _judulCtrl,
                  decoration: const InputDecoration(labelText: 'Judul'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Judul wajib diisi.' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tautanCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Tautan (http atau https)',
                  ),
                  validator: (v) {
                    final uri = Uri.tryParse((v ?? '').trim());
                    final valid = uri != null &&
                        (uri.scheme == 'http' || uri.scheme == 'https') &&
                        uri.host.isNotEmpty;
                    return valid
                        ? null
                        : 'Tautan harus berupa alamat http/https yang valid.';
                  },
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _perluDiverifikasi,
                  onChanged: (nilai) =>
                      setState(() => _perluDiverifikasi = nilai ?? false),
                  title: const Text('Perlu diverifikasi'),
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
