import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengelola pilihan mode tampilan (terang atau gelap) dan menyimpannya secara lokal.
class TemaProvider extends ChangeNotifier {
  static const String _kunciModeGelap = 'jenjang_mode_gelap';

  bool _apakahGelap = false;

  bool get apakahGelap => _apakahGelap;
  ThemeMode get modeTema => _apakahGelap ? ThemeMode.dark : ThemeMode.light;

  /// Memuat preferensi mode gelap dari SharedPreferences saat aplikasi dibuka.
  Future<void> muatPreferensi() async {
    final prefs = await SharedPreferences.getInstance();
    _apakahGelap = prefs.getBool(_kunciModeGelap) ?? false;
    notifyListeners();
  }

  /// Mengubah dan menyimpan pilihan mode gelap.
  Future<void> aturModeGelap(bool nilai) async {
    if (_apakahGelap == nilai) return;
    _apakahGelap = nilai;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kunciModeGelap, nilai);
  }
}
