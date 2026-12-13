import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:jenjang/core/config/konfigurasi_api.dart';
import 'package:jenjang/models/analisis.dart';
import 'package:jenjang/models/bukti_kompetensi.dart';
import 'package:jenjang/models/penilaian.dart';
import 'package:jenjang/models/pengguna.dart';
import 'package:jenjang/models/roadmap.dart';
import 'package:jenjang/models/sumber_belajar.dart';
import 'package:jenjang/services/api/klien_api.dart';
import 'package:jenjang/services/api/layanan_admin_api.dart';
import 'package:jenjang/services/api/layanan_akun_api.dart';
import 'package:jenjang/services/api/layanan_bukti_api.dart';
import 'package:jenjang/services/api/layanan_karier_api.dart';
import 'package:jenjang/services/api/layanan_penilaian_api.dart';
import 'package:jenjang/services/api/layanan_roadmap_api.dart';
import 'package:jenjang/services/contracts/layanan_pengecualian.dart';

void main() {
  test('KonfigurasiApi mengembalikan alamat dasar localhost pada desktop/web', () {
    expect(KonfigurasiApi.alamatDasar, isNotEmpty);
    expect(KonfigurasiApi.alamatDasar.endsWith('/api'), isTrue);
  });

  group('KlienApi dan LayananAkunApi', () {
    test('masuk menyimpan token dan memetakan Pengguna', () async {
      final penyimpanToken = PenyimpanTokenMemori();
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/akun/masuk');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], 'pengguna@jenjang.test');
        return http.Response(
          jsonEncode({
            'token': 'jwt-token-contoh',
            'pengguna': {
              'id': 2,
              'nama': 'Budi Santoso',
              'email': 'pengguna@jenjang.test',
              'peran': 'pengguna',
            },
          }),
          200,
        );
      });

      final klien = KlienApi(
        alamatDasar: 'http://localhost:3000/api',
        httpClient: mockClient,
        penyimpanToken: penyimpanToken,
      );
      final layananAkun = LayananAkunApi(klien);

      final pengguna = await layananAkun.masuk(
        email: 'pengguna@jenjang.test',
        kataSandi: 'Pengguna12345',
      );

      expect(pengguna.id, 2);
      expect(pengguna.nama, 'Budi Santoso');
      expect(pengguna.peran, PeranPengguna.pengguna);
      expect(await penyimpanToken.bacaToken(), 'jwt-token-contoh');
    });

    test('ambilSesiAktif menghapus token jika server mengembalikan 401', () async {
      final penyimpanToken = PenyimpanTokenMemori('token-kedaluwarsa');
      final mockClient = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer token-kedaluwarsa');
        return http.Response(
          jsonEncode({'pesan': 'Token tidak valid.'}),
          401,
        );
      });

      final klien = KlienApi(
        alamatDasar: 'http://localhost:3000/api',
        httpClient: mockClient,
        penyimpanToken: penyimpanToken,
      );
      final layananAkun = LayananAkunApi(klien);

      final sesi = await layananAkun.ambilSesiAktif();
      expect(sesi, isNull);
      expect(await penyimpanToken.bacaToken(), isNull);
    });

    test('KlienApi melempar LayananPengecualian saat koneksi gagal atau timeout', () async {
      final klienGagalKoneksi = KlienApi(
        alamatDasar: 'http://localhost:3000/api',
        httpClient: MockClient((_) async {
          throw http.ClientException('Connection refused');
        }),
        penyimpanToken: PenyimpanTokenMemori(),
      );

      await expectLater(
        () => klienGagalKoneksi.get('/karier'),
        throwsA(
          isA<LayananPengecualian>().having(
            (e) => e.pesan,
            'pesan',
            contains('Tidak dapat terhubung ke server API'),
          ),
        ),
      );

      final klienTimeout = KlienApi(
        alamatDasar: 'http://localhost:3000/api',
        httpClient: MockClient((_) async {
          throw TimeoutException('Timed out');
        }),
        penyimpanToken: PenyimpanTokenMemori(),
      );

      await expectLater(
        () => klienTimeout.get('/karier'),
        throwsA(
          isA<LayananPengecualian>().having(
            (e) => e.pesan,
            'pesan',
            contains('Waktu koneksi ke server habis'),
          ),
        ),
      );
    });
  });

  group('LayananKarierApi dan LayananPenilaianApi', () {
    test('mengambil daftar karier beserta target aktif dan menyimpan penilaian', () async {
      Map<String, dynamic>? bodySimpanPenilaian;
      final klien = KlienApi(
        alamatDasar: 'http://localhost:3000/api',
        penyimpanToken: PenyimpanTokenMemori('token-pengguna'),
        httpClient: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer token-pengguna');
          if (request.method == 'GET' && request.url.path == '/api/karier') {
            return http.Response(
              jsonEncode({
                'daftar_karier': [
                  {
                    'id': 1,
                    'nama': 'UI/UX Designer',
                    'deskripsi': 'Merancang riset dan antarmuka produk digital.',
                    'aktif': true,
                    'jumlah_keterampilan': 1,
                    'daftar_keterampilan': [
                      {
                        'id': 10,
                        'karier_id': 1,
                        'keterampilan_id': 4,
                        'tingkat_dibutuhkan': 3,
                        'bobot': 4,
                        'keterampilan': {
                          'id': 4,
                          'nama': 'Pengujian kegunaan',
                          'kategori': 'Desain',
                          'jam_per_tingkat': 4,
                          'aktif': true,
                        },
                      },
                    ],
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'GET' && request.url.path == '/api/target-karier') {
            return http.Response(
              jsonEncode({
                'target': {
                  'pengguna_id': 2,
                  'karier_id': 1,
                  'waktu_belajar_per_minggu': 10,
                  'karier': {
                    'id': 1,
                    'nama': 'UI/UX Designer',
                    'deskripsi': 'Merancang riset dan antarmuka produk digital.',
                    'aktif': true,
                    'jumlah_keterampilan': 1,
                    'daftar_keterampilan': [],
                  },
                },
              }),
              200,
            );
          }
          if (request.method == 'PUT' && request.url.path == '/api/penilaian') {
            bodySimpanPenilaian = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(jsonEncode({'pesan': 'Tersimpan'}), 200);
          }
          return http.Response(jsonEncode({'pesan': 'Tidak ditemukan'}), 404);
        }),
      );

      final layananKarier = LayananKarierApi(klien);
      final layananPenilaian = LayananPenilaianApi(klien);

      final daftarKarier = await layananKarier.ambilDaftarKarier();
      expect(daftarKarier.length, 1);
      expect(daftarKarier.first.daftarKeterampilan.length, 1);
      expect(
        daftarKarier.first.daftarKeterampilan.first.keterampilan?.nama,
        'Pengujian kegunaan',
      );

      final target = await layananKarier.ambilTargetAktif();
      expect(target?.karierId, 1);
      expect(target?.waktuBelajarPerMinggu, 10);

      await layananPenilaian.simpanPenilaian(
        daftarPenilaian: const [
          PenilaianKeterampilan(keterampilanId: 4, tingkat: 1),
        ],
        waktuBelajarPerMinggu: 12,
      );
      expect(bodySimpanPenilaian?['waktu_belajar_per_minggu'], 12);
    });
  });

  group('LayananRoadmapApi, LayananBuktiApi, dan LayananAdminApi', () {
    test('memetakan analisis, roadmap, riwayat, bukti, dan pemetaan admin dengan benar', () async {
      final klien = KlienApi(
        alamatDasar: 'http://localhost:3000/api',
        penyimpanToken: PenyimpanTokenMemori('token-uji'),
        httpClient: MockClient((request) async {
          switch ('${request.method} ${request.url.path}') {
            case 'GET /api/analisis':
              return http.Response(
                jsonEncode({
                  'analisis': {
                    'karier_id': 1,
                    'nama_karier': 'UI/UX Designer',
                    'kesiapan_persen': 51,
                    'total_kesenjangan': 45,
                    'total_maksimum': 92,
                    'prioritas_belajar': [
                      {
                        'keterampilan_id': 4,
                        'nama_keterampilan': 'Pengujian kegunaan',
                        'kategori': 'Desain',
                        'jam_per_tingkat': 4,
                        'tingkat_awal': 0,
                        'tingkat_saat_ini': 0,
                        'tingkat_dibutuhkan': 3,
                        'bobot': 4,
                        'selisih': 3,
                        'skor_kesenjangan': 12,
                        'status': 'tinggi',
                      },
                    ],
                    'sudah_terpenuhi': [],
                  },
                }),
                200,
              );
            case 'POST /api/roadmap':
              return http.Response(
                jsonEncode({
                  'roadmap': {
                    'id': 9,
                    'pengguna_id': 2,
                    'karier_id': 1,
                    'nama_karier': 'UI/UX Designer',
                    'status': 'aktif',
                    'waktu_belajar_per_minggu': 10,
                    'tanggal_mulai': '2026-12-12',
                    'daftar_tugas': [
                      {
                        'id': 101,
                        'roadmap_id': 9,
                        'keterampilan_id': 4,
                        'nama_keterampilan': 'Pengujian kegunaan',
                        'minggu': 1,
                        'urutan': 1,
                        'tingkat_target': 1,
                        'judul': 'Naik ke tingkat Pemula: Pengujian kegunaan',
                        'estimasi_jam': 4,
                        'selesai': false,
                        'waktu_selesai': null,
                        'sumber_belajar': [
                          {
                            'id': 5,
                            'keterampilan_id': 4,
                            'tingkat_target': 1,
                            'judul': 'Panduan Usability Testing',
                            'tipe': 'artikel',
                            'tautan': 'https://www.nngroup.com/',
                            'perlu_diverifikasi': false,
                            'aktif': true,
                          },
                        ],
                      },
                    ],
                  },
                }),
                201,
              );
            case 'GET /api/riwayat-kesiapan':
              return http.Response(
                jsonEncode({
                  'riwayat': [
                    {
                      'id': 1,
                      'pengguna_id': 2,
                      'karier_id': 1,
                      'nama_karier': 'UI/UX Designer',
                      'kesiapan_persen': 51,
                      'waktu_catat': '2026-12-12T10:00:00.000Z',
                    },
                  ],
                }),
                200,
              );
            case 'POST /api/bukti':
              return http.Response(
                jsonEncode({
                  'bukti': {
                    'id': 77,
                    'pengguna_id': 2,
                    'tugas_roadmap_id': 101,
                    'keterampilan_id': 4,
                    'nama_keterampilan': 'Pengujian kegunaan',
                    'judul_tugas': 'Naik ke tingkat Pemula: Pengujian kegunaan',
                    'jenis': 'proyek',
                    'judul': 'Laporan Uji Kegunaan',
                    'tautan': 'https://github.com/contoh/uji',
                    'catatan': 'Catatan singkat',
                    'dibuat_pada': '2026-12-12T10:05:00.000Z',
                  },
                }),
                201,
              );
            case 'POST /api/admin/sumber-belajar':
              return http.Response(
                jsonEncode({
                  'sumber_belajar': {
                    'id': 88,
                    'keterampilan_id': 4,
                    'tingkat_target': 1,
                    'judul': 'Dokumentasi Flutter',
                    'tipe': 'dokumentasi',
                    'tautan': 'https://docs.flutter.dev/',
                    'perlu_diverifikasi': true,
                    'aktif': true,
                  },
                }),
                201,
              );
            default:
              return http.Response(jsonEncode({'pesan': 'Tidak ditemukan'}), 404);
          }
        }),
      );

      final layananRoadmap = LayananRoadmapApi(klien);
      final layananBukti = LayananBuktiApi(klien);
      final layananAdmin = LayananAdminApi(klien);

      final analisis = await layananRoadmap.ambilAnalisisKesenjangan();
      expect(analisis.kesiapanPersen, 51);
      expect(analisis.prioritasBelajar.first.status, StatusPrioritas.tinggi);

      final roadmap = await layananRoadmap.buatRoadmap();
      expect(roadmap.status, StatusRoadmap.aktif);
      expect(roadmap.daftarTugas.first.sumberBelajar.first.judul, 'Panduan Usability Testing');

      final riwayat = await layananRoadmap.ambilRiwayatKesiapan();
      expect(riwayat.single.kesiapanPersen, 51);

      final bukti = await layananBukti.tambahBukti(
        tugasRoadmapId: 101,
        jenis: JenisBukti.proyek,
        judul: 'Laporan Uji Kegunaan',
        tautan: 'https://github.com/contoh/uji',
        catatan: 'Catatan singkat',
      );
      expect(bukti.jenis, JenisBukti.proyek);

      final sumber = await layananAdmin.simpanSumberBelajar(
        keterampilanId: 4,
        tingkatTarget: 1,
        judul: 'Dokumentasi Flutter',
        tipe: TipeSumberBelajar.dokumentasi,
        tautan: 'https://docs.flutter.dev/',
        perluDiverifikasi: true,
      );
      expect(sumber.tipe, TipeSumberBelajar.dokumentasi);
      expect(sumber.perluDiverifikasi, isTrue);
    });
  });
}
