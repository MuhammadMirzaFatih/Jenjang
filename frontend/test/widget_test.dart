import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jenjang/main.dart';
import 'package:jenjang/providers/tema_provider.dart';
import 'package:jenjang/services/api/klien_api.dart';
import 'package:jenjang/services/penyedia_layanan.dart';

/// Membentuk [PenyediaLayanan] berbasis [KlienApi] dengan [MockClient] untuk
/// menguji seluruh alur UI + HTTP client + deserialisasi JSON tanpa server nyata.
PenyediaLayanan _buatPenyediaMockApi() {
  var penggunaAktif = <String, dynamic>{
    'id': 2,
    'nama': 'Budi Santoso',
    'email': 'pengguna@jenjang.test',
    'peran': 'pengguna',
  };
  final adminAkun = <String, dynamic>{
    'id': 1,
    'nama': 'Admin Jenjang',
    'email': 'admin@jenjang.test',
    'peran': 'admin',
  };

  Map<String, dynamic> akunSaatIni = penggunaAktif;
  int? targetKarierId = 1;
  int waktuBelajar = 10;

  final daftarKeterampilan = List<Map<String, dynamic>>.generate(21, (i) {
    final namaList = [
      'Riset pengguna',
      'Wireframe dan prototipe',
      'Desain antarmuka visual',
      'Pengujian kegunaan',
      'HTML dan CSS',
      'JavaScript',
      'Framework web (React)',
      'Git dan GitHub',
      'API dan integrasi data',
      'Dart dan Flutter',
      'Basis data dan SQL',
      'Excel dan spreadsheet',
      'Python untuk data',
      'Statistik dasar',
      'Visualisasi data',
      'Dasar pemasaran digital',
      'Pembuatan konten',
      'Analitik media sosial dan iklan',
      'SEO',
      'Komunikasi dan presentasi',
      'Penyusunan portofolio',
    ];
    return {
      'id': i + 1,
      'nama': namaList[i],
      'kategori': i < 4 ? 'Desain' : (i < 11 ? 'Pemrograman' : 'Umum'),
      'jam_per_tingkat': i == 19 || i == 20 ? 3 : 4,
      'aktif': true,
    };
  });

  final pemetaanUiUx = [
    {'id': 1, 'karier_id': 1, 'keterampilan_id': 1, 'tingkat_dibutuhkan': 3, 'bobot': 5, 'keterampilan': daftarKeterampilan[0]},
    {'id': 2, 'karier_id': 1, 'keterampilan_id': 2, 'tingkat_dibutuhkan': 4, 'bobot': 5, 'keterampilan': daftarKeterampilan[1]},
    {'id': 3, 'karier_id': 1, 'keterampilan_id': 3, 'tingkat_dibutuhkan': 4, 'bobot': 5, 'keterampilan': daftarKeterampilan[2]},
    {'id': 4, 'karier_id': 1, 'keterampilan_id': 4, 'tingkat_dibutuhkan': 3, 'bobot': 4, 'keterampilan': daftarKeterampilan[3]},
    {'id': 5, 'karier_id': 1, 'keterampilan_id': 5, 'tingkat_dibutuhkan': 2, 'bobot': 2, 'keterampilan': daftarKeterampilan[4]},
    {'id': 6, 'karier_id': 1, 'keterampilan_id': 20, 'tingkat_dibutuhkan': 3, 'bobot': 3, 'keterampilan': daftarKeterampilan[19]},
    {'id': 7, 'karier_id': 1, 'keterampilan_id': 21, 'tingkat_dibutuhkan': 3, 'bobot': 4, 'keterampilan': daftarKeterampilan[20]},
  ];

  final daftarKarier = [
    {
      'id': 1,
      'nama': 'UI/UX Designer',
      'deskripsi': 'Merancang pengalaman dan antarmuka produk digital.',
      'aktif': true,
      'jumlah_keterampilan': 7,
      'daftar_keterampilan': pemetaanUiUx,
    },
    {
      'id': 2,
      'nama': 'Frontend Developer',
      'deskripsi': 'Membangun antarmuka aplikasi web interaktif.',
      'aktif': true,
      'jumlah_keterampilan': 7,
      'daftar_keterampilan': [],
    },
    {
      'id': 3,
      'nama': 'Data Analyst',
      'deskripsi': 'Mengolah data menjadi wawasan bisnis.',
      'aktif': true,
      'jumlah_keterampilan': 7,
      'daftar_keterampilan': [],
    },
    {
      'id': 4,
      'nama': 'Digital Marketer',
      'deskripsi': 'Mengelola kampanye digital dan konversi.',
      'aktif': true,
      'jumlah_keterampilan': 6,
      'daftar_keterampilan': [],
    },
    {
      'id': 5,
      'nama': 'Mobile Developer (Flutter)',
      'deskripsi': 'Mengembangkan aplikasi mobile lintas platform.',
      'aktif': true,
      'jumlah_keterampilan': 6,
      'daftar_keterampilan': [],
    },
  ];

  final daftarSumber = List<Map<String, dynamic>>.generate(72, (i) {
    return {
      'id': i + 1,
      'keterampilan_id': (i % 21) + 1,
      'tingkat_target': (i % 3) + 1,
      'judul': 'Materi Belajar ${i + 1}',
      'tipe': 'artikel',
      'tautan': 'https://developer.mozilla.org/',
      'perlu_diverifikasi': false,
      'aktif': true,
    };
  });

  final penilaian = [
    {'keterampilan_id': 1, 'tingkat': 1},
    {'keterampilan_id': 2, 'tingkat': 2},
    {'keterampilan_id': 3, 'tingkat': 3},
    {'keterampilan_id': 4, 'tingkat': 0},
    {'keterampilan_id': 5, 'tingkat': 2},
    {'keterampilan_id': 20, 'tingkat': 3},
    {'keterampilan_id': 21, 'tingkat': 1},
  ];

  Map<String, dynamic>? roadmapAktif;
  final arsipRoadmap = <Map<String, dynamic>>[];
  final daftarBukti = <Map<String, dynamic>>[];
  int seqRoadmap = 1;

  List<Map<String, dynamic>> buatTugas57(int roadmapId) {
    final spec = [
      (4, 'Pengujian kegunaan', 1, 1, 'Naik ke tingkat Pemula: Pengujian kegunaan', 4),
      (4, 'Pengujian kegunaan', 1, 2, 'Naik ke tingkat Dasar: Pengujian kegunaan', 4),
      (4, 'Pengujian kegunaan', 2, 3, 'Naik ke tingkat Menengah: Pengujian kegunaan', 4),
      (1, 'Riset pengguna', 2, 2, 'Naik ke tingkat Dasar: Riset pengguna', 4),
      (1, 'Riset pengguna', 3, 3, 'Naik ke tingkat Menengah: Riset pengguna', 4),
      (2, 'Wireframe dan prototipe', 3, 3, 'Naik ke tingkat Menengah: Wireframe dan prototipe', 4),
      (2, 'Wireframe dan prototipe', 4, 4, 'Naik ke tingkat Mahir: Wireframe dan prototipe', 4),
      (21, 'Penyusunan portofolio', 4, 2, 'Naik ke tingkat Dasar: Penyusunan portofolio', 3),
      (21, 'Penyusunan portofolio', 4, 3, 'Naik ke tingkat Menengah: Penyusunan portofolio', 3),
      (3, 'Desain antarmuka visual', 5, 4, 'Naik ke tingkat Mahir: Desain antarmuka visual', 4),
    ];
    return List<Map<String, dynamic>>.generate(spec.length, (idx) {
      final s = spec[idx];
      return {
        'id': roadmapId * 100 + idx + 1,
        'roadmap_id': roadmapId,
        'keterampilan_id': s.$1,
        'nama_keterampilan': s.$2,
        'minggu': s.$3,
        'urutan': idx + 1,
        'tingkat_target': s.$4,
        'judul': s.$5,
        'estimasi_jam': s.$6,
        'selesai': false,
        'waktu_selesai': null,
        'sumber_belajar': [daftarSumber[idx]],
      };
    });
  }

  final riwayat = <Map<String, dynamic>>[
    {
      'id': 1,
      'pengguna_id': 2,
      'karier_id': 1,
      'nama_karier': 'UI/UX Designer',
      'kesiapan_persen': 51,
      'waktu_catat': '2026-12-10T09:00:00.000Z',
    },
  ];

  final mockClient = MockClient((request) async {
    final path = request.url.path;
    final key = '${request.method} $path';
    final body = request.body.trim().isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;

    if (key == 'POST /api/akun/masuk') {
      final email = (body['email'] as String).trim().toLowerCase();
      final sandi = body['kata_sandi'] as String;
      if (email == 'pengguna@jenjang.test' && sandi == 'Pengguna12345') {
        akunSaatIni = penggunaAktif;
        return http.Response(
          jsonEncode({'token': 'token-pengguna', 'pengguna': akunSaatIni}),
          200,
        );
      }
      if (email == 'admin@jenjang.test' && sandi == 'Admin12345') {
        akunSaatIni = adminAkun;
        return http.Response(
          jsonEncode({'token': 'token-admin', 'pengguna': akunSaatIni}),
          200,
        );
      }
      return http.Response(
        jsonEncode({'pesan': 'Email atau kata sandi salah.'}),
        401,
      );
    }

    if (key == 'POST /api/akun/daftar') {
      akunSaatIni = {
        'id': 3,
        'nama': body['nama'],
        'email': body['email'],
        'peran': 'pengguna',
      };
      targetKarierId = null;
      return http.Response(
        jsonEncode({'token': 'token-baru', 'pengguna': akunSaatIni}),
        201,
      );
    }

    if (key == 'GET /api/akun/saya') {
      return http.Response(jsonEncode({'pengguna': akunSaatIni}), 200);
    }

    if (key == 'PUT /api/akun/nama') {
      akunSaatIni = {...akunSaatIni, 'nama': body['nama']};
      return http.Response(jsonEncode({'pengguna': akunSaatIni}), 200);
    }

    if (key == 'GET /api/karier') {
      return http.Response(jsonEncode({'daftar_karier': daftarKarier}), 200);
    }

    if (key == 'GET /api/target-karier') {
      if (targetKarierId == null) {
        return http.Response(jsonEncode({'target': null}), 200);
      }
      return http.Response(
        jsonEncode({
          'target': {
            'pengguna_id': akunSaatIni['id'],
            'karier_id': targetKarierId,
            'waktu_belajar_per_minggu': waktuBelajar,
            'karier': daftarKarier.firstWhere((k) => k['id'] == targetKarierId),
          },
        }),
        200,
      );
    }

    if (key == 'PUT /api/target-karier') {
      targetKarierId = body['karier_id'] as int;
      return http.Response(
        jsonEncode({
          'target': {
            'pengguna_id': akunSaatIni['id'],
            'karier_id': targetKarierId,
            'waktu_belajar_per_minggu': waktuBelajar,
            'karier': daftarKarier.firstWhere((k) => k['id'] == targetKarierId),
          },
        }),
        200,
      );
    }

    if (key == 'GET /api/penilaian') {
      return http.Response(
        jsonEncode({
          'daftar_penilaian': penilaian,
          'waktu_belajar_per_minggu': waktuBelajar,
        }),
        200,
      );
    }

    if (key == 'PUT /api/penilaian') {
      waktuBelajar = body['waktu_belajar_per_minggu'] as int;
      return http.Response(
        jsonEncode({
          'pesan': 'Penilaian keterampilan berhasil disimpan.',
          'daftar_penilaian': penilaian,
          'waktu_belajar_per_minggu': waktuBelajar,
        }),
        200,
      );
    }

    if (key == 'GET /api/analisis') {
      final tugasPertamaSelesai = roadmapAktif != null &&
          ((roadmapAktif!['daftar_tugas'] as List).first as Map)['selesai'] == true;
      final kesiapan = tugasPertamaSelesai ? 55 : 51;
      final totalGap = tugasPertamaSelesai ? 41 : 45;
      return http.Response(
        jsonEncode({
          'analisis': {
            'karier_id': 1,
            'nama_karier': 'UI/UX Designer',
            'kesiapan_persen': kesiapan,
            'total_kesenjangan': totalGap,
            'total_maksimum': 92,
            'prioritas_belajar': [
              {
                'keterampilan_id': 4,
                'nama_keterampilan': 'Pengujian kegunaan',
                'kategori': 'Desain',
                'jam_per_tingkat': 4,
                'tingkat_awal': 0,
                'tingkat_saat_ini': tugasPertamaSelesai ? 1 : 0,
                'tingkat_dibutuhkan': 3,
                'bobot': 4,
                'selisih': tugasPertamaSelesai ? 2 : 3,
                'skor_kesenjangan': tugasPertamaSelesai ? 8 : 12,
                'status': tugasPertamaSelesai ? 'sedang' : 'tinggi',
              },
            ],
            'sudah_terpenuhi': [
              {
                'keterampilan_id': 5,
                'nama_keterampilan': 'HTML dan CSS',
                'kategori': 'Pemrograman',
                'jam_per_tingkat': 4,
                'tingkat_awal': 2,
                'tingkat_saat_ini': 2,
                'tingkat_dibutuhkan': 2,
                'bobot': 2,
                'selisih': 0,
                'skor_kesenjangan': 0,
                'status': 'terpenuhi',
              },
            ],
          },
        }),
        200,
      );
    }

    if (key == 'GET /api/roadmap/aktif') {
      return http.Response(jsonEncode({'roadmap': roadmapAktif}), 200);
    }

    if (key == 'GET /api/roadmap/arsip') {
      return http.Response(jsonEncode({'arsip': arsipRoadmap}), 200);
    }

    if (key == 'POST /api/roadmap' || key == 'POST /api/roadmap/buat-ulang') {
      if (roadmapAktif != null) {
        arsipRoadmap.insert(0, {...roadmapAktif!, 'status': 'arsip'});
      }
      final idBaru = seqRoadmap++;
      roadmapAktif = {
        'id': idBaru,
        'pengguna_id': akunSaatIni['id'],
        'karier_id': 1,
        'nama_karier': 'UI/UX Designer',
        'status': 'aktif',
        'waktu_belajar_per_minggu': waktuBelajar,
        'tanggal_mulai': '2026-12-12',
        'daftar_tugas': buatTugas57(idBaru),
      };
      return http.Response(jsonEncode({'roadmap': roadmapAktif}), 201);
    }

    if (request.method == 'PATCH' &&
        path.startsWith('/api/tugas/') &&
        path.endsWith('/selesai')) {
      final tugasId = int.parse(path.split('/')[3]);
      final selesai = body['selesai'] as bool;
      final daftar = (roadmapAktif!['daftar_tugas'] as List<Map<String, dynamic>>);
      for (final tugas in daftar) {
        if (tugas['id'] == tugasId) {
          tugas['selesai'] = selesai;
          tugas['waktu_selesai'] =
              selesai ? DateTime(2026, 12, 12, 11, 0).toIso8601String() : null;
        }
      }
      riwayat.add({
        'id': riwayat.length + 1,
        'pengguna_id': akunSaatIni['id'],
        'karier_id': 1,
        'nama_karier': 'UI/UX Designer',
        'kesiapan_persen': 55,
        'waktu_catat': '2026-12-12T11:00:00.000Z',
      });
      return http.Response(jsonEncode({'roadmap': roadmapAktif}), 200);
    }

    if (key == 'GET /api/riwayat-kesiapan') {
      return http.Response(jsonEncode({'riwayat': riwayat}), 200);
    }

    if (key == 'GET /api/bukti') {
      return http.Response(jsonEncode({'daftar_bukti': daftarBukti}), 200);
    }

    if (key == 'POST /api/bukti') {
      final buktiBaru = {
        'id': daftarBukti.length + 1,
        'pengguna_id': akunSaatIni['id'],
        'tugas_roadmap_id': body['tugas_roadmap_id'],
        'keterampilan_id': 4,
        'nama_keterampilan': 'Pengujian kegunaan',
        'judul_tugas': 'Naik ke tingkat Pemula: Pengujian kegunaan',
        'jenis': body['jenis'],
        'judul': body['judul'],
        'tautan': body['tautan'],
        'catatan': body['catatan'] ?? '',
        'dibuat_pada': '2026-12-12T11:10:00.000Z',
      };
      daftarBukti.add(buktiBaru);
      return http.Response(jsonEncode({'bukti': buktiBaru}), 201);
    }

    if (key == 'GET /api/admin/karier') {
      return http.Response(jsonEncode({'daftar_karier': daftarKarier}), 200);
    }

    if (key == 'GET /api/admin/keterampilan') {
      return http.Response(
        jsonEncode({'daftar_keterampilan': daftarKeterampilan}),
        200,
      );
    }

    if (request.method == 'GET' && path.endsWith('/pemetaan')) {
      return http.Response(jsonEncode({'daftar_pemetaan': pemetaanUiUx}), 200);
    }

    if (key == 'GET /api/admin/sumber-belajar') {
      return http.Response(
        jsonEncode({'daftar_sumber_belajar': daftarSumber}),
        200,
      );
    }

    return http.Response(jsonEncode({'pesan': 'Endpoint tidak ditemukan.'}), 404);
  });

  return PenyediaLayanan.dariKlienApi(
    KlienApi(
      alamatDasar: 'http://localhost:3000/api',
      httpClient: mockClient,
      penyimpanToken: PenyimpanTokenMemori(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Alur masuk pengguna, pilih karier, penilaian, dan keluar via API', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final penyediaLayanan = _buatPenyediaMockApi();
    final temaProvider = TemaProvider();
    await temaProvider.muatPreferensi();

    await tester.pumpWidget(
      JenjangApp(
        penyediaLayanan: penyediaLayanan,
        temaProvider: temaProvider,
      ),
    );
    await tester.pumpAndSettle();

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

    // Buka halaman Karier.
    await tester.tap(find.text('Karier'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Target Karier'), findsOneWidget);
    expect(find.text('UI/UX Designer'), findsWidgets);

    // Buka halaman Penilaian untuk target aktif.
    await tester.ensureVisible(find.text('Nilai Keterampilan'));
    await tester.tap(find.text('Nilai Keterampilan'));
    await tester.pumpAndSettle();
    expect(find.text('Target Karier: UI/UX Designer'), findsOneWidget);
    expect(find.text('7 dari 7 keterampilan dinilai'), findsOneWidget);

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

    // Buka Profil, pastikan label "Mode data tiruan" sudah dihapus, lalu Keluar.
    await tester.tap(find.byTooltip('Profil dan pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Mode data tiruan'), findsNothing);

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
    final penyediaLayanan = _buatPenyediaMockApi();
    final temaProvider = TemaProvider();
    await temaProvider.muatPreferensi();

    await tester.pumpWidget(
      JenjangApp(
        penyediaLayanan: penyediaLayanan,
        temaProvider: temaProvider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Admin'));
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Kelola Karier (5)'), findsOneWidget);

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

  testWidgets('Halaman Analisis, Roadmap mingguan, Langkah Berikutnya, dan Bukti Saya', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    SharedPreferences.setMockInitialValues({});
    final penyediaLayanan = _buatPenyediaMockApi();
    final temaProvider = TemaProvider();
    await temaProvider.muatPreferensi();

    await tester.pumpWidget(
      JenjangApp(
        penyediaLayanan: penyediaLayanan,
        temaProvider: temaProvider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pengguna A'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    // Beranda awal: kesiapan 51% dan kedua grafik tampil.
    expect(find.text('Kesiapan Karier'), findsOneWidget);
    expect(find.text('51%'), findsOneWidget);
    expect(find.text('Perbandingan Tingkat Keterampilan'), findsOneWidget);
    expect(find.text('Riwayat Kesiapan dari Waktu ke Waktu'), findsOneWidget);

    // Tab Analisis.
    await tester.tap(find.text('Analisis'));
    await tester.pumpAndSettle();
    expect(find.text('Analisis Kesenjangan'), findsWidgets);
    expect(find.text('45 / 92'), findsOneWidget);
    expect(find.text('Pengujian kegunaan'), findsOneWidget);

    // Susun Roadmap.
    await tester.tap(find.text('Susun Roadmap'));
    await tester.pumpAndSettle();
    expect(find.text('Siap Menyusun Roadmap UI/UX Designer'), findsOneWidget);

    await tester.tap(find.text('Buat roadmap'));
    await tester.pumpAndSettle();
    expect(find.text('10 tugas'), findsOneWidget);
    expect(find.text('38 jam total'), findsOneWidget);
    expect(find.text('5 minggu'), findsOneWidget);

    // Buat ulang roadmap -> arsip bertambah 1.
    await tester.ensureVisible(find.text('Buat ulang'));
    await tester.tap(find.text('Buat ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Buat ulang roadmap?'), findsOneWidget);
    await tester.tap(find.text('Ya, buat ulang'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Arsip Roadmap (1)'));
    expect(find.text('Arsip Roadmap (1)'), findsOneWidget);

    // Tandai tugas pertama selesai lewat kartu Langkah berikutnya -> kesiapan naik ke 55%.
    expect(find.text('Progres roadmap: 0% (0/10 tugas)'), findsOneWidget);
    await tester.ensureVisible(find.text('Tandai selesai'));
    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();

    expect(find.text('Progres roadmap: 10% (1/10 tugas)'), findsOneWidget);
    expect(find.text('Kesiapan: 55%'), findsOneWidget);

    // Tambah bukti kompetensi dan cek tab Bukti Saya.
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

    await tester.tap(find.text('Bukti'));
    await tester.pumpAndSettle();
    expect(find.text('Bukti Saya'), findsOneWidget);
    expect(find.text('Pengujian kegunaan'), findsOneWidget);
    expect(find.text('Studi Kasus Uji Kegunaan'), findsOneWidget);
  });

  testWidgets('Panel Admin penuh serta ubah nama dan mode gelap di Profil', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    SharedPreferences.setMockInitialValues({});
    final penyediaLayanan = _buatPenyediaMockApi();
    final temaProvider = TemaProvider();
    await temaProvider.muatPreferensi();

    await tester.pumpWidget(
      JenjangApp(
        penyediaLayanan: penyediaLayanan,
        temaProvider: temaProvider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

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

    // Profil tanpa label Mode data tiruan + ubah nama + mode gelap.
    await tester.tap(find.byTooltip('Profil dan pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Mode data tiruan'), findsNothing);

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
