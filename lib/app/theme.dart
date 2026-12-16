import 'package:material_ui/material_ui.dart';

/// Paleta y tema visual Crimson Shrine Danmaku (MNT-06, RNF-04).
class HypergridTheme {
  const HypergridTheme._();

  static const Color bg = Color(0xFF0A050C);
  static const Color surface = Color(0xFF180B16);
  static const Color surfaceAlt = Color(0xFF261222);

  static const Color gold = Color(0xFFE6B86A);
  static const Color goldBright = Color(0xFFFFE09E);
  static const Color crimson = Color(0xFFD9264B);
  static const Color crimsonGlow = Color(0xFFFF3B5C);
  static const Color lacquerBorder = Color(0xFF6B4236);
  static const Color parchment = Color(0xFFFDF3E0);

  // Alias cromáticos conservados para compatibilidad y contrastes en HUD/arena
  static const Color cyan = Color(0xFF67E8F9);
  static const Color magenta = Color(0xFFEC4899);
  static const Color amber = Color(0xFFF5B841);
  static const Color emerald = Color(0xFF2EE59D);
  static const Color lunarViolet = Color(0xFFC084FC);
  static const Color danger = Color(0xFFFF3355);
  static const Color textPrimary = Color(0xFFFDF3E0);
  static const Color textMuted = Color(0xFFC9A99B);

  static const TextStyle displaySerif = TextStyle(
    fontFamily: 'serif',
    color: textPrimary,
  );

  static ThemeData build() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        secondary: crimson,
        surface: surface,
        error: danger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF130714),
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'serif',
          color: textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: gold,
        inactiveTrackColor: Colors.white12,
        thumbColor: goldBright,
        overlayColor: crimson.withValues(alpha: 0.22),
      ),
      useMaterial3: true,
    );
  }
}
