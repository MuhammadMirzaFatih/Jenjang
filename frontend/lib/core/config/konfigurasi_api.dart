import 'package:flutter/foundation.dart';

/// Konfigurasi alamat dasar API backend untuk aplikasi Jenjang.
///
/// Bisa ditimpa saat menjalankan atau build memakai:
/// `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000/api`
class KonfigurasiApi {
  KonfigurasiApi._();

  static const String _alamatDariEnv = String.fromEnvironment('API_BASE_URL');

  /// Alamat dasar API yang menyesuaikan platform saat berjalan secara lokal.
  static String get alamatDasar {
    if (_alamatDariEnv.isNotEmpty) {
      return _alamatDariEnv.endsWith('/')
          ? _alamatDariEnv.substring(0, _alamatDariEnv.length - 1)
          : _alamatDariEnv;
    }

    // Emulator Android mengakses host komputer melalui 10.0.2.2,
    // sedangkan Chrome (web) dan desktop memakai localhost.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api';
    }

    return 'http://localhost:3000/api';
  }
}
