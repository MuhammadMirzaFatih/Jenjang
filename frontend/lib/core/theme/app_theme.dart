import 'package:flutter/material.dart';

/// Konfigurasi tema terang dan gelap aplikasi Jenjang menggunakan Material 3.
class AppTheme {
  AppTheme._();

  static const Color _warnaUtama = Color(0xFF0F62FE);
  static const Color _warnaSekunder = Color(0xFF0D9488);

  // Warna status yang selalu dipasangkan dengan ikon dan teks.
  static const Color warnaTerpenuhi = Color(0xFF15803D);
  static const Color warnaTinggi = Color(0xFFDC2626);
  static const Color warnaSedang = Color(0xFFD97706);
  static const Color warnaRendah = Color(0xFF0284C7);

  static ThemeData get terang {
    final skema = ColorScheme.fromSeed(
      seedColor: _warnaUtama,
      secondary: _warnaSekunder,
      brightness: Brightness.light,
    );
    return _bangunTema(skema, Brightness.light);
  }

  static ThemeData get gelap {
    final skema = ColorScheme.fromSeed(
      seedColor: _warnaUtama,
      secondary: _warnaSekunder,
      brightness: Brightness.dark,
    );
    return _bangunTema(skema, Brightness.dark);
  }

  static ThemeData _bangunTema(ColorScheme skema, Brightness kecerahan) {
    final apakahGelap = kecerahan == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: skema,
      scaffoldBackgroundColor:
          apakahGelap ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      cardTheme: CardThemeData(
        elevation: 0,
        color: apakahGelap ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: skema.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: apakahGelap
            ? const Color(0xFF1E293B)
            : const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: skema.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: skema.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor:
            apakahGelap ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      ),
    );
  }
}
