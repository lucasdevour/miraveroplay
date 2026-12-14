import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

enum AppThemePreset {
  miraveroplay,
  spotifyClassic,
  cyberNeon,
  synthwave,
  matrixEmerald,
  arcticGlass,
  crimsonPulse,
  ultraViolet,
}

enum PlayerVisualStyle { vinylDisc, neonCard, pulseOrb }

class AppThemePalette {
  const AppThemePalette({
    required this.name,
    required this.primary,
    required this.secondary,
    required this.offlineAccent,
    required this.bgDeep,
    required this.bgSurface,
    required this.bgCard,
    this.flexScheme,
  });

  final String name;
  final Color primary;
  final Color secondary;
  final Color offlineAccent;
  final Color bgDeep;
  final Color bgSurface;
  final Color bgCard;
  final FlexScheme? flexScheme;
}

class CyberColors {
  CyberColors._();

  static const Color bgDeep = Color(0xFF06070E);
  static const Color bgSurface = Color(0xFF0E1222);
  static const Color bgCard = Color(0xFF14192E);

  static const Color neonCyan = Color(0xFF00F0FF);
  static const Color neonMagenta = Color(0xFFFF007F);
  static const Color neonPurple = Color(0xFF9D4EDD);
  static const Color neonGreen = Color(0xFF00FF9D);
  static const Color spotifyGreen = Color(0xFF1DB954);
  static const Color youtubeRed = Color(0xFFFF2A54);

  static const Color textPrimary = Color(0xFFF4F7FF);
  static const Color textSecondary = Color(0xFF8B95B8);
  static const Color borderSubtle = Color(0x26FFFFFF);

  static AppThemePalette paletteFor(AppThemePreset preset) {
    return switch (preset) {
      AppThemePreset.miraveroplay => const AppThemePalette(
          name: 'Miraveroplay',
          primary: Color(0xFFFF3B7F),
          secondary: Color(0xFFFFA142),
          offlineAccent: Color(0xFFA82CA0),
          bgDeep: Color(0xFF10121C),
          bgSurface: Color(0xFF171A27),
          bgCard: Color(0xFF222638),
          flexScheme: FlexScheme.sakura,
        ),
      AppThemePreset.spotifyClassic => const AppThemePalette(
          name: 'Spotify Dark',
          primary: Color(0xFF1DB954),
          secondary: Color(0xFF1ED760),
          offlineAccent: Color(0xFF1DB954),
          bgDeep: Color(0xFF121212),
          bgSurface: Color(0xFF181818),
          bgCard: Color(0xFF282828),
          flexScheme: FlexScheme.jungle,
        ),
      AppThemePreset.cyberNeon => const AppThemePalette(
          name: 'Cyber Neon',
          primary: Color(0xFF00F0FF),
          secondary: Color(0xFFFF007F),
          offlineAccent: Color(0xFF9D4EDD),
          bgDeep: Color(0xFF06070E),
          bgSurface: Color(0xFF0E1222),
          bgCard: Color(0xFF14192E),
        ),
      AppThemePreset.synthwave => const AppThemePalette(
          name: 'Synthwave',
          primary: Color(0xFFFF6B00),
          secondary: Color(0xFFFF0080),
          offlineAccent: Color(0xFFD946EF),
          bgDeep: Color(0xFF0D0514),
          bgSurface: Color(0xFF1A0B28),
          bgCard: Color(0xFF26123B),
          flexScheme: FlexScheme.sakura,
        ),
      AppThemePreset.matrixEmerald => const AppThemePalette(
          name: 'Matrix',
          primary: Color(0xFF00FF9D),
          secondary: Color(0xFF00E5FF),
          offlineAccent: Color(0xFF22C55E),
          bgDeep: Color(0xFF040C08),
          bgSurface: Color(0xFF0B1C14),
          bgCard: Color(0xFF11291D),
          flexScheme: FlexScheme.jungle,
        ),
      AppThemePreset.arcticGlass => const AppThemePalette(
          name: 'Arctic Blue',
          primary: Color(0xFF38BDF8),
          secondary: Color(0xFF818CF8),
          offlineAccent: Color(0xFFA78BFA),
          bgDeep: Color(0xFF060C18),
          bgSurface: Color(0xFF0F1B30),
          bgCard: Color(0xFF162744),
          flexScheme: FlexScheme.aquaBlue,
        ),
      AppThemePreset.crimsonPulse => const AppThemePalette(
          name: 'Crimson',
          primary: Color(0xFFFF2A54),
          secondary: Color(0xFFFF8C42),
          offlineAccent: Color(0xFFF43F5E),
          bgDeep: Color(0xFF100509),
          bgSurface: Color(0xFF1E0B12),
          bgCard: Color(0xFF2C111B),
          flexScheme: FlexScheme.mandyRed,
        ),
      AppThemePreset.ultraViolet => const AppThemePalette(
          name: 'Ultra Violet',
          primary: Color(0xFFC084FC),
          secondary: Color(0xFFEC4899),
          offlineAccent: Color(0xFF8B5CF6),
          bgDeep: Color(0xFF090514),
          bgSurface: Color(0xFF150D2B),
          bgCard: Color(0xFF20143F),
          flexScheme: FlexScheme.deepPurple,
        ),
    };
  }
}

class CyberTheme {
  CyberTheme._();

  static ThemeData buildTheme(AppThemePreset preset) {
    final palette = CyberColors.paletteFor(preset);
    final bodyFont = GoogleFonts.spaceGrotesk().fontFamily;

    final flexBase = FlexThemeData.dark(
      scheme: palette.flexScheme,
      colors: palette.flexScheme == null
          ? FlexSchemeColor.from(
              primary: palette.primary,
              secondary: palette.secondary,
              tertiary: palette.offlineAccent,
              brightness: Brightness.dark,
            )
          : null,
      surfaceMode: FlexSurfaceMode.highBackgroundLowScaffold,
      blendLevel: 18,
      scaffoldBackground: palette.bgDeep,
      surface: palette.bgSurface,
      darkIsTrueBlack: false,
      fontFamily: bodyFont,
      useMaterial3: true,
    );

    final colorScheme = flexBase.colorScheme.copyWith(
      primary: palette.primary,
      secondary: palette.secondary,
      tertiary: palette.offlineAccent,
      surface: palette.bgSurface,
      surfaceContainerHigh: palette.bgCard,
      onSurface: CyberColors.textPrimary,
    );

    final baseTextTheme = flexBase.textTheme.apply(
      fontFamily: bodyFont,
      bodyColor: CyberColors.textPrimary,
      displayColor: CyberColors.textPrimary,
    );

    return flexBase.copyWith(
      scaffoldBackgroundColor: palette.bgDeep,
      colorScheme: colorScheme,
      textTheme: baseTextTheme.copyWith(
        displaySmall: GoogleFonts.orbitron(
          color: CyberColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
        headlineSmall: GoogleFonts.orbitron(
          color: CyberColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
        titleLarge: GoogleFonts.rajdhani(
          color: CyberColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 22,
          letterSpacing: 0.8,
        ),
        titleMedium: GoogleFonts.spaceGrotesk(
          color: CyberColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        bodyMedium: GoogleFonts.spaceGrotesk(
          color: CyberColors.textSecondary,
          fontSize: 14,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.primary,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.14),
        thumbColor: palette.secondary,
        overlayColor: palette.secondary.withValues(alpha: 0.2),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.bgCard,
        contentTextStyle: GoogleFonts.spaceGrotesk(
          color: CyberColors.textPrimary,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: palette.primary.withValues(alpha: 0.45),
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
