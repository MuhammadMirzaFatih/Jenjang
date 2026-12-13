import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../core/config/konfigurasi_api.dart';
import '../contracts/layanan_pengecualian.dart';

/// Kontrak penyimpanan token JWT sesi pengguna.
abstract class PenyimpanToken {
  Future<String?> bacaToken();
  Future<void> simpanToken(String token);
  Future<void> hapusToken();
}

/// Penyimpan token produksi menggunakan [FlutterSecureStorage].
class PenyimpanTokenAman implements PenyimpanToken {
  static const String _kunciToken = 'jenjang_token_jwt';
  final FlutterSecureStorage _storage;

  const PenyimpanTokenAman([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<String?> bacaToken() => _storage.read(key: _kunciToken);

  @override
  Future<void> simpanToken(String token) =>
      _storage.write(key: _kunciToken, value: token);

  @override
  Future<void> hapusToken() => _storage.delete(key: _kunciToken);
}

/// Penyimpan token di memori untuk kebutuhan pengujian unit dan widget.
class PenyimpanTokenMemori implements PenyimpanToken {
  String? _token;

  PenyimpanTokenMemori([this._token]);

  @override
  Future<String?> bacaToken() async => _token;

  @override
  Future<void> simpanToken(String token) async {
    _token = token;
  }

  @override
  Future<void> hapusToken() async {
    _token = null;
  }
}

/// Pembungkus panggilan HTTP JSON ke REST API Jenjang beserta manajemen token JWT.
class KlienApi {
  final String alamatDasar;
  final http.Client _httpClient;
  final PenyimpanToken _penyimpanToken;
  final Duration batasWaktu;

  KlienApi({
    String? alamatDasar,
    http.Client? httpClient,
    PenyimpanToken? penyimpanToken,
    this.batasWaktu = const Duration(seconds: 15),
  })  : alamatDasar = alamatDasar ?? KonfigurasiApi.alamatDasar,
        _httpClient = httpClient ?? http.Client(),
        _penyimpanToken = penyimpanToken ?? const PenyimpanTokenAman();

  Future<String?> bacaToken() => _penyimpanToken.bacaToken();

  Future<void> simpanToken(String token) => _penyimpanToken.simpanToken(token);

  Future<void> hapusToken() => _penyimpanToken.hapusToken();

  Future<Map<String, dynamic>> get(
    String path, {
    bool butuhToken = true,
  }) {
    return _kirim('GET', path, butuhToken: butuhToken);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool butuhToken = true,
  }) {
    return _kirim('POST', path, body: body, butuhToken: butuhToken);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool butuhToken = true,
  }) {
    return _kirim('PUT', path, body: body, butuhToken: butuhToken);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    bool butuhToken = true,
  }) {
    return _kirim('PATCH', path, body: body, butuhToken: butuhToken);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    bool butuhToken = true,
  }) {
    return _kirim('DELETE', path, butuhToken: butuhToken);
  }

  Future<Map<String, dynamic>> _kirim(
    String metode,
    String path, {
    Map<String, dynamic>? body,
    required bool butuhToken,
  }) async {
    final pathBersih = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$alamatDasar$pathBersih');

    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };

    if (butuhToken) {
      final token = await _penyimpanToken.bacaToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    late http.Response respons;
    try {
      final encodedBody = body != null ? jsonEncode(body) : null;
      switch (metode) {
        case 'GET':
          respons = await _httpClient.get(uri, headers: headers).timeout(batasWaktu);
          break;
        case 'POST':
          respons = await _httpClient
              .post(uri, headers: headers, body: encodedBody)
              .timeout(batasWaktu);
          break;
        case 'PUT':
          respons = await _httpClient
              .put(uri, headers: headers, body: encodedBody)
              .timeout(batasWaktu);
          break;
        case 'PATCH':
          respons = await _httpClient
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(batasWaktu);
          break;
        case 'DELETE':
          respons =
              await _httpClient.delete(uri, headers: headers).timeout(batasWaktu);
          break;
        default:
          throw const LayananPengecualian('Metode permintaan HTTP tidak dikenal.');
      }
    } on TimeoutException {
      throw const LayananPengecualian(
        'Waktu koneksi ke server habis. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const LayananPengecualian(
        'Tidak dapat terhubung ke server API. Pastikan server API sedang berjalan.',
      );
    } catch (_) {
      throw const LayananPengecualian(
        'Terjadi gangguan jaringan saat menghubungi server API.',
      );
    }

    Map<String, dynamic> dataJson = <String, dynamic>{};
    if (respons.body.trim().isNotEmpty) {
      try {
        final hasilDecode = jsonDecode(respons.body);
        if (hasilDecode is Map<String, dynamic>) {
          dataJson = hasilDecode;
        }
      } catch (_) {
        if (respons.statusCode >= 400) {
          throw LayananPengecualian(_pesanBawaanStatus(respons.statusCode));
        }
        throw const LayananPengecualian('Format respons server tidak valid.');
      }
    }

    if (respons.statusCode >= 400) {
      final pesanServer = dataJson['pesan'];
      if (pesanServer is String && pesanServer.trim().isNotEmpty) {
        throw LayananPengecualian(pesanServer.trim());
      }
      throw LayananPengecualian(_pesanBawaanStatus(respons.statusCode));
    }

    return dataJson;
  }

  String _pesanBawaanStatus(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Data yang dikirim belum valid.';
      case 401:
        return 'Sesi masuk tidak valid atau sudah berakhir.';
      case 403:
        return 'Anda tidak memiliki izin untuk mengakses tindakan ini.';
      case 404:
        return 'Data yang diminta tidak ditemukan.';
      case 409:
        return 'Data bentrok dengan catatan yang sudah ada.';
      default:
        return 'Terjadi kesalahan pada server ($statusCode).';
    }
  }
}
