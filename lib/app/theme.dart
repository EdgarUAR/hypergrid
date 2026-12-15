import 'package:material_ui/material_ui.dart';

/// Paleta y tema visual neón geométrico Cyber-Danmaku (R11, RNF-04).
class HypergridTheme {
  const HypergridTheme._();

  static const Color bg = Color(0xFF060913);
  static const Color surface = Color(0xFF0E162B);
  static const Color surfaceAlt = Color(0xFF141F3A);
  static const Color cyan = Color(0xFF00F0FF);
  static const Color magenta = Color(0xFFFF2A85);
  static const Color amber = Color(0xFFFFB000);
  static const Color emerald = Color(0xFF00FF88);
  static const Color danger = Color(0xFFFF3355);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);

  static ThemeData build() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: cyan,
        secondary: magenta,
        surface: surface,
        error: danger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF090F1F),
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: cyan,
        inactiveTrackColor: Colors.white12,
        thumbColor: Colors.white,
        overlayColor: cyan.withValues(alpha: 0.2),
      ),
      useMaterial3: true,
    );
  }
}
