import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

import '../../models/bukti_kompetensi.dart';
import '../../models/karier.dart';
import '../../models/keterampilan.dart';
import '../../models/penilaian.dart';
import '../../models/pengguna.dart';
import '../../models/riwayat_kesiapan.dart';
import '../../models/roadmap.dart';
import '../../models/sumber_belajar.dart';
import 'hitung_kesenjangan_tiruan.dart';

/// Catatan pengguna internal di memori (menyimpan kata sandi untuk validasi tiruan).
class AkunTiruan {
  Pengguna pengguna;
  String kataSandi;

  AkunTiruan({
    required this.pengguna,
    required this.kataSandi,
  });
}

/// Penyimpanan data tiruan di memori yang dimuat dari aset JSON bagian 6 PRD.
/// Semua perubahan selama sesi berjalan disimpan di memori dan kembali ke
/// data awal saat aplikasi dimulai ulang.
class PenyimpananTiruan {
  final List<Keterampilan> daftarKeterampilan = [];
  final List<Karier> daftarKarier = [];
  final List<KarierKeterampilan> daftarPemetaan = [];
  final List<SumberBelajar> daftarSumberBelajar = [];
  final List<AkunTiruan> daftarAkun = [];

  // Data per pengguna_id di memori
  final Map<int, TargetKarierPengguna> targetKarierPengguna = {};
  final Map<int, Map<int, PenilaianKeterampilan>> penilaianPengguna = {};
  final Map<int, List<Roadmap>> roadmapPengguna = {};
  final Map<int, List<BuktiKompetensi>> buktiPengguna = {};
  final Map<int, List<RiwayatKesiapan>> riwayatPengguna = {};

  int? penggunaAktifId;
  int _penghitungIdBerikutnya = 1000;

  int buatIdBaru() => ++_penghitungIdBerikutnya;

  Pengguna? get penggunaAktif {
    if (penggunaAktifId == null) return null;
    for (final akun in daftarAkun) {
      if (akun.pengguna.id == penggunaAktifId) {
        return akun.pengguna;
      }
    }
    return null;
  }

  /// Memuat data awal dari berkas aset aplikasi.
  Future<void> muatDariAset([String path = 'assets/data/data_awal.json']) async {
    final isiJson = await rootBundle.loadString(path);
    muatDariJsonString(isiJson);
  }

  /// Mengisi ulang memori dari string JSON (juga memudahkan pengujian unit).
  void muatDariJsonString(String isiJson) {
    daftarKeterampilan.clear();
    daftarKarier.clear();
    daftarPemetaan.clear();
    daftarSumberBelajar.clear();
    daftarAkun.clear();
    targetKarierPengguna.clear();
    penilaianPengguna.clear();
    roadmapPengguna.clear();
    buktiPengguna.clear();
    riwayatPengguna.clear();
    penggunaAktifId = null;

    final data = jsonDecode(isiJson) as Map<String, dynamic>;

    for (final item in (data['keterampilan'] as List<dynamic>)) {
      daftarKeterampilan.add(
        Keterampilan.dariJson(item as Map<String, dynamic>),
      );
    }

    for (final item in (data['karier'] as List<dynamic>)) {
      daftarKarier.add(Karier.dariJson(item as Map<String, dynamic>));
    }

    for (final item in (data['karier_keterampilan'] as List<dynamic>)) {
      final map = item as Map<String, dynamic>;
      final keterampilanId = map['keterampilan_id'] as int;
      final keterampilan = daftarKeterampilan.firstWhere(
        (k) => k.id == keterampilanId,
      );
      daftarPemetaan.add(
        KarierKeterampilan.dariJson(map, keterampilan: keterampilan),
      );
    }

    for (final item in (data['sumber_belajar'] as List<dynamic>)) {
      daftarSumberBelajar.add(
        SumberBelajar.dariJson(item as Map<String, dynamic>),
      );
    }

    for (final item in (data['pengguna'] as List<dynamic>)) {
      final map = item as Map<String, dynamic>;
      daftarAkun.add(
        AkunTiruan(
          pengguna: Pengguna.dariJson(map),
          kataSandi: map['kata_sandi'] as String,
        ),
      );
    }

    for (final item in (data['target_karier_awal'] as List<dynamic>)) {
      final map = item as Map<String, dynamic>;
      final penggunaId = map['pengguna_id'] as int;
      final karierId = map['karier_id'] as int;
      final waktuBelajar = map['waktu_belajar_per_minggu'] as int?;
      final karier = daftarKarier.firstWhere((k) => k.id == karierId);
      targetKarierPengguna[penggunaId] = TargetKarierPengguna(
        penggunaId: penggunaId,
        karierId: karierId,
        karier: karier,
        waktuBelajarPerMinggu: waktuBelajar,
      );
    }

    for (final item in (data['penilaian_awal'] as List<dynamic>)) {
      final map = item as Map<String, dynamic>;
      final penggunaId = map['pengguna_id'] as int;
      final penilaian = PenilaianKeterampilan.dariJson(map);
      penilaianPengguna.putIfAbsent(penggunaId, () => {});
      penilaianPengguna[penggunaId]![penilaian.keterampilanId] = penilaian;
    }

    // Catat titik riwayat awal bagi akun contoh yang sudah memiliki penilaian awal.
    for (final entry in targetKarierPengguna.entries) {
      final penggunaId = entry.key;
      final target = entry.value;
      final nilaiMap = penilaianPengguna[penggunaId];
      if (nilaiMap == null || nilaiMap.isEmpty) continue;
      final pemetaan =
          daftarPemetaan.where((p) => p.karierId == target.karierId).toList();
      final karier = daftarKarier.firstWhere((k) => k.id == target.karierId);
      final tingkatAwal = <int, int>{
        for (final p in nilaiMap.entries) p.key: p.value.tingkat,
      };
      final analisis = HitungKesenjanganTiruan.hitungAnalisis(
        karierId: karier.id,
        namaKarier: karier.nama,
        pemetaan: pemetaan,
        tingkatAwalPerKeterampilan: tingkatAwal,
      );
      riwayatPengguna.putIfAbsent(penggunaId, () => []).add(
            RiwayatKesiapan(
              id: buatIdBaru(),
              penggunaId: penggunaId,
              karierId: karier.id,
              namaKarier: karier.nama,
              kesiapanPersen: analisis.kesiapanPersen,
              waktuCatat: DateTime.now(),
            ),
          );
    }
  }
}
