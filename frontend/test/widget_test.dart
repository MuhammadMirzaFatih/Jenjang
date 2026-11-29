import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jenjang/main.dart';
import 'package:jenjang/providers/tema_provider.dart';
import 'package:jenjang/services/penyedia_layanan.dart';
import 'package:jenjang/services/tiruan/penyimpanan_tiruan.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final isiJsonAwal = File('assets/data/data_awal.json').readAsStringSync();

  test('Data awal bagian 6 PRD lengkap dan konsisten', () async {
    final penyimpanan = PenyimpananTiruan();
    penyimpanan.muatDariJsonString(isiJsonAwal);

    expect(penyimpanan.daftarKeterampilan.length, 21);
    expect(penyimpanan.daftarKarier.length, 5);
    expect(penyimpanan.daftarAkun.length, 3);

    // Pastikan total_maksimum tiap karier sesuai bagian 6.2 PRD.
    final ekspektasiMaksimum = <String, int>{
      'UI/UX Designer': 92,
      'Frontend Developer': 83,
      'Data Analyst': 91,
      'Digital Marketer': 74,
      'Mobile Developer (Flutter)': 65,
    };

    for (final karier in penyimpanan.daftarKarier) {
      final pemetaan = penyimpanan.daftarPemetaan
          .where((p) => p.karierId == karier.id)
          .toList();
      final totalMaks = pemetaan.fold<int>(
        0,
        (acc, p) => acc + (p.tingkatDibutuhkan * p.bobot),
      );
      expect(totalMaks, ekspektasiMaksimum[karier.nama]);
    }

    // Pastikan setiap keterampilan memiliki sumber belajar dari tingkat 1
    // sampai tingkat tertinggi yang dibutuhkan oleh karier mana pun.
    for (final keterampilan in penyimpanan.daftarKeterampilan) {
      final tingkatDibutuhkan = penyimpanan.daftarPemetaan
          .where((p) => p.keterampilanId == keterampilan.id)
          .map((p) => p.tingkatDibutuhkan);
      if (tingkatDibutuhkan.isEmpty) continue;
      final tingkatTertinggi =
          tingkatDibutuhkan.reduce((a, b) => a > b ? a : b);

      for (var tingkat = 1; tingkat <= tingkatTertinggi; tingkat++) {
        final adaSumber = penyimpanan.daftarSumberBelajar.any(
          (s) =>
              s.keterampilanId == keterampilan.id &&
              s.tingkatTarget == tingkat,
        );
        expect(
          adaSumber,
          isTrue,
          reason:
              'Sumber belajar ${keterampilan.nama} tingkat $tingkat belum tersedia',
        );
      }
    }
  });

  testWidgets('Kerangka aplikasi menampilkan Jenjang dan navigasi dasar', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final penyediaLayanan = PenyediaLayanan.inisialisasiDariJson(isiJsonAwal);
    final temaProvider = TemaProvider();
    await temaProvider.muatPreferensi();

    await tester.pumpWidget(
      JenjangApp(
        penyediaLayanan: penyediaLayanan,
        temaProvider: temaProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jenjang'), findsWidgets);
    expect(find.text('Masuk ke Jenjang'), findsOneWidget);

    await tester.tap(find.text('Pratinjau Halaman Pengguna'));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsWidgets);

    await tester.tap(find.byTooltip('Profil dan pengaturan'));
    await tester.pumpAndSettle();

    expect(find.text('Mode data tiruan'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
  });
}
