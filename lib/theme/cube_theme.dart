import 'package:flutter/material.dart';

abstract final class CubeColors {
  static const background = Color(0xFF080A18);
  static const surface = Color(0xFF15172B);
  static const violet = Color(0xFF9B7BFF);
  static const pink = Color(0xFFFF73C8);
  static const gold = Color(0xFFE8C77A);
  static const cyan = Color(0xFF65D9F2);
  static const text = Color(0xFFF6F3FF);
  static const muted = Color(0xFFA8A6BC);
}

abstract final class CubeTheme {
  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: CubeColors.violet,
      brightness: Brightness.dark,
      surface: CubeColors.surface,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: CubeColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: CubeColors.text,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: CubeColors.surface.withOpacity(0.82),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
      ),
    );
  }
}
