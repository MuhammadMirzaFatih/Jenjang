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

  testWidgets('Alur masuk pengguna, pilih karier, penilaian, dan keluar', (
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

    // Tombol pratinjau F0 sudah tidak ada.
    expect(find.text('Pratinjau Halaman Pengguna'), findsNothing);
    expect(find.text('Masuk ke Jenjang'), findsOneWidget);

    // Uji masuk gagal dengan kata sandi salah.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'pengguna@jenjang.test',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata sandi'),
      'Salah12345',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);

    // Masuk dengan Pengguna A (pengguna@jenjang.test).
    await tester.ensureVisible(find.text('Pengguna A'));
    await tester.tap(find.text('Pengguna A'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Budi Santoso'), findsOneWidget);

    // Buka halaman Karier (harus menampilkan 5 karier dan target UI/UX Designer aktif).
    await tester.tap(find.text('Karier'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Target Karier'), findsOneWidget);
    expect(find.text('UI/UX Designer'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Frontend Developer'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Frontend Developer'), findsOneWidget);

    // Buka halaman Penilaian untuk target aktif.
    await tester.scrollUntilVisible(
      find.text('Pilih Target Karier'),
      -250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Nilai Keterampilan'));
    await tester.tap(find.text('Nilai Keterampilan'));
    await tester.pumpAndSettle();
    expect(find.text('Target Karier: UI/UX Designer'), findsOneWidget);
    expect(find.text('7 dari 7 keterampilan dinilai'), findsOneWidget);

    // Simpan penilaian.
    final tombolSimpan = find.text('Simpan Penilaian');
    await tester.scrollUntilVisible(
      tombolSimpan,
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(tombolSimpan);
    await tester.tap(tombolSimpan);
    await tester.pumpAndSettle();
    expect(
      find.text('Penilaian keterampilan dan waktu belajar berhasil disimpan.'),
      findsOneWidget,
    );

    // Buka Profil, pastikan label Mode data tiruan ada, lalu Keluar.
    await tester.tap(find.byTooltip('Profil dan pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Mode data tiruan'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Keluar'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Keluar'));
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Jenjang'), findsOneWidget);
  });

  testWidgets('Akun admin diarahkan ke Panel Admin dan daftar akun baru bekerja', (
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

    // Masuk sebagai Admin.
    await tester.ensureVisible(find.text('Admin'));
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Kelola Karier (5)'), findsOneWidget);

    // Keluar dan uji daftar akun baru.
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Belum punya akun? Daftar di sini'));
    await tester.tap(find.text('Belum punya akun? Daftar di sini'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Akun Baru'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama lengkap'),
      'Rina Putri',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'rina@jenjang.test',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata sandi'),
      'Rahasia123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi kata sandi'),
      'Rahasia123',
    );
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Rina Putri'), findsOneWidget);
  });

  testWidgets('Halaman Analisis dan Roadmap mingguan Pengguna A sesuai contoh 5.7', (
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

    // Masuk sebagai Pengguna A.
    await tester.ensureVisible(find.text('Pengguna A'));
    await tester.tap(find.text('Pengguna A'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    // Buka tab Analisis.
    await tester.tap(find.text('Analisis'));
    await tester.pumpAndSettle();
    expect(find.text('Analisis Kesenjangan'), findsWidgets);
    expect(find.text('51%'), findsOneWidget);
    expect(find.text('45 / 92'), findsOneWidget);
    expect(find.text('Pengujian kegunaan'), findsOneWidget);

    // Pindah ke tab Roadmap lewat tombol Susun Roadmap.
    await tester.tap(find.text('Susun Roadmap'));
    await tester.pumpAndSettle();
    expect(find.text('Siap Menyusun Roadmap UI/UX Designer'), findsOneWidget);

    await tester.ensureVisible(find.text('Buat roadmap'));
    await tester.tap(find.text('Buat roadmap'));
    await tester.pumpAndSettle();

    expect(find.text('10 tugas'), findsOneWidget);
    expect(find.text('38 jam total'), findsOneWidget);
    expect(find.text('5 minggu'), findsOneWidget);

    await tester.ensureVisible(find.text('Minggu 1'));
    expect(find.text('Minggu 1'), findsOneWidget);

    // Uji tombol Buat ulang dengan dialog konfirmasi.
    await tester.ensureVisible(find.text('Buat ulang'));
    await tester.tap(find.text('Buat ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Buat ulang roadmap?'), findsOneWidget);

    await tester.tap(find.text('Ya, buat ulang'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Arsip Roadmap (1)'));
    expect(find.text('Arsip Roadmap (1)'), findsOneWidget);
  });

  testWidgets('Pelacak tugas berurutan, kartu Langkah Berikutnya, dan Bukti Saya', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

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

    // Masuk sebagai Pengguna A.
    await tester.tap(find.text('Pengguna A'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    // Buka tab Roadmap dan buat roadmap.
    await tester.tap(find.text('Roadmap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat roadmap'));
    await tester.pumpAndSettle();

    // Pastikan kartu Langkah berikutnya dan progres awal 0% tampil.
    expect(find.text('Langkah berikutnya'), findsOneWidget);
    expect(find.text('Progres roadmap: 0% (0/10 tugas)'), findsOneWidget);
    expect(find.text('Kesiapan: 51%'), findsOneWidget);

    // Tandai tugas pertama selesai lewat tombol pada Langkah berikutnya.
    await tester.ensureVisible(find.text('Tandai selesai'));
    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();

    expect(find.text('Progres roadmap: 10% (1/10 tugas)'), findsOneWidget);
    expect(find.text('Kesiapan: 55%'), findsOneWidget);

    // Tambah bukti pada tugas pertama di roadmap.
    await tester.ensureVisible(find.text('Tambah bukti').first);
    await tester.tap(find.text('Tambah bukti').first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Judul bukti'),
      'Studi Kasus Uji Kegunaan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tautan (http atau https)'),
      'https://github.com/contoh/ux-case',
    );
    await tester.tap(find.text('Simpan Bukti'));
    await tester.pumpAndSettle();

    // Buka tab Bukti dan pastikan bukti dikelompokkan di Pengujian kegunaan.
    await tester.tap(find.text('Bukti'));
    await tester.pumpAndSettle();
    expect(find.text('Bukti Saya'), findsOneWidget);
    expect(find.text('Pengujian kegunaan'), findsOneWidget);
    expect(find.text('Studi Kasus Uji Kegunaan'), findsOneWidget);
  });

  testWidgets('Beranda menampilkan ringkasan, tugas minggu ini, dan grafik F4', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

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

    // Masuk sebagai Pengguna A.
    await tester.tap(find.text('Pengguna A'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    // Beranda awal: kesiapan 51% dan kedua grafik tampil.
    expect(find.text('Kesiapan Karier'), findsOneWidget);
    expect(find.text('51%'), findsOneWidget);
    expect(find.text('Perbandingan Tingkat Keterampilan'), findsOneWidget);
    expect(find.text('Riwayat Kesiapan dari Waktu ke Waktu'), findsOneWidget);

    // Buat roadmap lalu kembali ke Beranda dan verifikasi tugas minggu ini + langkah berikutnya.
    await tester.tap(find.text('Roadmap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat roadmap'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();

    expect(find.text('0%'), findsWidgets);
    expect(find.text('0 dari 10 tugas selesai'), findsOneWidget);
    expect(find.text('Langkah berikutnya'), findsOneWidget);
    expect(find.text('Tugas Minggu Ini (Minggu 1)'), findsOneWidget);
  });

  testWidgets('Panel Admin penuh serta ubah nama dan mode gelap di Profil F5', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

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

    // Masuk sebagai Admin.
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    // Pastikan 4 tab Panel Admin muncul.
    expect(find.text('Kelola Karier (5)'), findsOneWidget);
    await tester.tap(find.text('Keterampilan'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Keterampilan (21)'), findsOneWidget);

    await tester.tap(find.text('Pemetaan'));
    await tester.pumpAndSettle();
    expect(find.text('Pemetaan Karier & Keterampilan'), findsOneWidget);

    await tester.tap(find.text('Sumber Belajar'));
    await tester.pumpAndSettle();
    expect(find.text('Sumber Belajar (72)'), findsOneWidget);

    // Buka Profil, ubah nama, dan uji mode gelap.
    await tester.tap(find.byTooltip('Profil dan pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Mode data tiruan'), findsOneWidget);

    await tester.tap(find.text('Ubah Nama'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama lengkap'),
      'Admin Utama',
    );
    await tester.tap(find.text('Simpan Nama'));
    await tester.pumpAndSettle();
    expect(find.text('Admin Utama'), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(temaProvider.apakahGelap, isTrue);
  });
}
