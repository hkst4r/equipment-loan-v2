import 'package:material_ui/material_ui.dart';

class AppTheme {
  static ThemeData light = createTheme(Brightness.light);
  static ThemeData dark = createTheme(Brightness.dark);

  static ThemeData createTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final primary = isDark ? const Color(0xFFCFBCFF) : const Color(0xFF6750A3);

    final background = isDark
        ? const Color(0xFF131118)
        : const Color(0xFFFDF6FF);

    final surface = isDark ? const Color(0xFF24232A) : Colors.white;

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(primary: primary, surface: surface);

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarThemeData(backgroundColor: surface, elevation: 0),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
