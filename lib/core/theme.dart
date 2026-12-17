import 'package:flutter/material.dart';

/// لوحة ألوان فاخرة مستوحاة من عالم العطور:
/// زمردي غامق + ذهبي، على خلفية عاجية (فاتح) أو زمردية داكنة (داكن).
class AppColors {
  static const emerald = Color(0xFF0B6B57);
  static const emeraldDeep = Color(0xFF07392F);
  static const emeraldBright = Color(0xFF12947A);
  static const gold = Color(0xFFC99A3C);
  static const goldLight = Color(0xFFE8C877);
  static const cream = Color(0xFFFBF6EC);
  static const sand = Color(0xFFF3EAD9);
  static const ink = Color(0xFF12271F);
  static const night = Color(0xFF0A1F1A);
  static const nightCard = Color(0xFF122E27);
  static const rose = Color(0xFFC2516B);
  static const violet = Color(0xFF6C5CE7);
  static const sky = Color(0xFF2E86AB);

  static const heroGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF0B6B57), Color(0xFF07392F)],
  );
  static const goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFE8C877), Color(0xFFC99A3C)],
  );
  static const tealGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF12947A), Color(0xFF0B6B57)],
  );
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.emerald,
    brightness: brightness,
    primary: dark ? AppColors.goldLight : AppColors.emerald,
    secondary: AppColors.gold,
    tertiary: AppColors.emeraldBright,
    surface: dark ? AppColors.nightCard : Colors.white,
    error: const Color(0xFFC0392B),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? AppColors.night : AppColors.cream,
    fontFamily: 'Tajawal',
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: dark ? Colors.white : AppColors.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: dark ? Colors.white : AppColors.ink,
      ),
      iconTheme: IconThemeData(color: dark ? Colors.white : AppColors.ink),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? AppColors.nightCard : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: dark
              ? Colors.white.withValues(alpha: 0.07)
              : AppColors.sand.withValues(alpha: 0.9),
        ),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8F2E6),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: TextStyle(color: dark ? Colors.white70 : Colors.black54),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: dark ? AppColors.gold : AppColors.emerald,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      selectedColor: AppColors.emerald.withValues(alpha: 0.18),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? AppColors.nightCard : Colors.white,
      indicatorColor: AppColors.gold.withValues(alpha: 0.22),
      elevation: 0,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w600, fontSize: 12),
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: dark ? AppColors.nightCard : Colors.white,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.emeraldBright,
      thumbColor: AppColors.gold,
      overlayColor: AppColors.gold.withValues(alpha: 0.18),
    ),
  );
}
