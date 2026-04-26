import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralized theme for Tadabbur — warm golden palette
/// evoking the Islamic Golden Age and illuminated manuscripts.
class TadabburTheme {
  TadabburTheme._();

  // ── Light Mode (Illuminated Manuscript) ──

  static const _lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF8B6914),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFF5E6B8),
    onPrimaryContainer: Color(0xFF5C4300),
    secondary: Color(0xFF6B5340),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF0DEC9),
    onSecondaryContainer: Color(0xFF4A3728),
    tertiary: Color(0xFF4A6B3A),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFCBEDB8),
    onTertiaryContainer: Color(0xFF2D4A1E),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFFFF8EF),
    onSurface: Color(0xFF1E1B16),
    onSurfaceVariant: Color(0xFF4D4639),
    outline: Color(0xFF7E7668),
    outlineVariant: Color(0xFFD0C5B4),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF34302A),
    onInverseSurface: Color(0xFFF8F0E7),
    inversePrimary: Color(0xFFE8C56D),
    surfaceContainerHighest: Color(0xFFF0E4D0),
    surfaceContainerHigh: Color(0xFFF5EAD9),
    surfaceContainer: Color(0xFFFAF0E2),
    surfaceContainerLow: Color(0xFFFDF5EA),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceTint: Color(0xFF8B6914),
  );

  // ── Dark Mode (Candlelit Study Room) ──

  static const _darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFE8C56D),
    onPrimary: Color(0xFF3F2E00),
    primaryContainer: Color(0xFF5C4300),
    onPrimaryContainer: Color(0xFFF5E6B8),
    secondary: Color(0xFFD4BFA8),
    onSecondary: Color(0xFF3A2A18),
    secondaryContainer: Color(0xFF534230),
    onSecondaryContainer: Color(0xFFF0DEC9),
    tertiary: Color(0xFFB0D19E),
    onTertiary: Color(0xFF1D3710),
    tertiaryContainer: Color(0xFF345226),
    onTertiaryContainer: Color(0xFFCBEDB8),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF1A1610),
    onSurface: Color(0xFFEAE1D4),
    onSurfaceVariant: Color(0xFFCFC5B4),
    outline: Color(0xFF989080),
    outlineVariant: Color(0xFF4D4639),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFEAE1D4),
    onInverseSurface: Color(0xFF34302A),
    inversePrimary: Color(0xFF8B6914),
    surfaceContainerHighest: Color(0xFF3A342A),
    surfaceContainerHigh: Color(0xFF302B22),
    surfaceContainer: Color(0xFF26221B),
    surfaceContainerLow: Color(0xFF201D17),
    surfaceContainerLowest: Color(0xFF14110C),
    surfaceTint: Color(0xFFE8C56D),
  );

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: _lightColorScheme,
      textTheme: GoogleFonts.notoSansArabicTextTheme(),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
      ),
    );
  }

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: _darkColorScheme,
      textTheme: GoogleFonts.notoSansArabicTextTheme(
        ThemeData.dark().textTheme,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
      ),
    );
  }
}
