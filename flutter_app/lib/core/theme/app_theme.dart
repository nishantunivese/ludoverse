import 'package:flutter/material.dart';

class AppTheme {
  // ── Royal Blue + Gold Palette ──────────────────────────────
  static const Color royalBlue      = Color(0xFF04194D);
  static const Color royalBlueMid   = Color(0xFF0A2A6E);
  static const Color royalBlueLight = Color(0xFF1A3F8F);
  static const Color gold           = Color(0xFFFFD700);
  static const Color goldDark       = Color(0xFFC8A000);
  static const Color goldLight      = Color(0xFFFFE855);
  static const Color white          = Color(0xFFFFFFFF);
  static const Color offWhite       = Color(0xFFF0F4FF);
  static const Color errorRed       = Color(0xFFFF3B30);
  static const Color successGreen   = Color(0xFF34C759);

  // Token colors
  static const Color tokenRed    = Color(0xFFE53935);
  static const Color tokenGreen  = Color(0xFF43A047);
  static const Color tokenBlue   = Color(0xFF1E88E5);
  static const Color tokenYellow = Color(0xFFFDD835);

  static ThemeData get darkTheme => dark;

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: royalBlue,
      primaryColor: royalBlueMid,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        secondary: goldLight,
        surface: royalBlueMid,
        background: royalBlue,
        error: errorRed,
        onPrimary: royalBlue,
        onSecondary: royalBlue,
        onSurface: white,
        onBackground: white,
      ),
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: gold, letterSpacing: 1.5),
        displayMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: gold),
        displaySmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: white),
        headlineLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: gold),
        headlineMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: white),
        bodyLarge: TextStyle(fontSize: 16, color: white),
        bodyMedium: TextStyle(fontSize: 14, color: offWhite),
        labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: royalBlue),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: royalBlueMid,
        foregroundColor: gold,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20, fontWeight: FontWeight.w800,
          color: gold, letterSpacing: 1.2,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: royalBlue,
          elevation: 6,
          shadowColor: goldDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
      ),
      cardTheme: const CardThemeData(
        color: royalBlueMid,
        elevation: 8,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: gold, width: 1.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: royalBlueLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: gold, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: gold, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: goldLight, width: 2),
        ),
        labelStyle: const TextStyle(color: offWhite),
        hintStyle: TextStyle(color: offWhite.withOpacity(0.5)),
        prefixIconColor: gold,
      ),
    );
  }
}

/// Backward-compatible color aliases mapped to the Royal Blue + Gold theme.
class AppColors {
  static const Color background = AppTheme.royalBlue;
  static const Color card = AppTheme.royalBlueMid;
  static const Color primary = AppTheme.gold;
  static const Color primaryLight = AppTheme.goldLight;
  static const Color secondary = AppTheme.goldDark;
  static const Color danger = AppTheme.errorRed;
  static const Color success = AppTheme.successGreen;
  static const Color textPrimary = AppTheme.white;
  static const Color textSecondary = AppTheme.offWhite;
  static const Color textMuted = Color(0x99F0F4FF);

  static const LinearGradient bgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppTheme.royalBlueMid, AppTheme.royalBlue, Color(0xFF020D2E)],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppTheme.gold, AppTheme.goldDark],
  );
}
