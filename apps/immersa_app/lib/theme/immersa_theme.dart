import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ImmersaColors {
  // Deep space obsidian backgrounds
  static const Color background = Color(0xFF0A0D14);
  static const Color surface = Color(0xFF121622);
  static const Color surfaceElevated = Color(0xFF1B2132);
  static const Color surfaceHighlight = Color(0xFF242C42);
  static const Color glassBorder = Color(0x334E5D78);

  // Futuristic neon accents
  static const Color neonCyan = Color(0xFF00F2FE);
  static const Color neonCyanGlow = Color(0x6600F2FE);
  static const Color neonPurple = Color(0xFF8A2BE2);
  static const Color neonPurpleGlow = Color(0x668A2BE2);
  static const Color neonEmerald = Color(0xFF00F5A0);
  static const Color neonEmeraldGlow = Color(0x6600F5A0);
  static const Color sunsetGold = Color(0xFFFFB703);
  static const Color roseMagenta = Color(0xFFFF2A85);
  static const Color deepRed = Color(0xFFEF233C);

  // Neutral typography
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);
  static const Color divider = Color(0xFF1E293B);
}

class ImmersaTheme {
  static ThemeData get darkTheme {
    final baseTextTheme = GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ImmersaColors.background,
      primaryColor: ImmersaColors.neonCyan,
      canvasColor: ImmersaColors.surface,
      cardColor: ImmersaColors.surface,
      dividerColor: ImmersaColors.divider,
      colorScheme: const ColorScheme.dark(
        primary: ImmersaColors.neonCyan,
        secondary: ImmersaColors.neonPurple,
        tertiary: ImmersaColors.neonEmerald,
        surface: ImmersaColors.surface,
        surfaceContainerHighest: ImmersaColors.surfaceElevated,
        onPrimary: Colors.black,
        onSurface: ImmersaColors.textPrimary,
      ),
      textTheme: baseTextTheme.copyWith(
        displayLarge: baseTextTheme.displayLarge?.copyWith(
          color: ImmersaColors.textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.0,
        ),
        displayMedium: baseTextTheme.displayMedium?.copyWith(
          color: ImmersaColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          color: ImmersaColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          color: ImmersaColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          color: ImmersaColors.textPrimary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          color: ImmersaColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          color: ImmersaColors.textPrimary,
          fontSize: 16,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: ImmersaColors.textSecondary,
          fontSize: 14,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: ImmersaColors.textMuted,
          fontSize: 12,
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: ImmersaColors.neonCyan,
        inactiveTrackColor: ImmersaColors.surfaceElevated,
        thumbColor: ImmersaColors.neonCyan,
        overlayColor: ImmersaColors.neonCyanGlow,
        trackHeight: 4.0,
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6.0),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ImmersaColors.background,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ImmersaColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: ImmersaColors.textPrimary),
      ),
    );
  }
}
