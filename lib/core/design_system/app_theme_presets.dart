import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:material_ui/material_ui.dart';

/// Resolved WCAG 2.2 AA palette definition for an [AppThemePreset].
@immutable
final class AppPresetPalette {
  const AppPresetPalette({
    required this.preset,
    required this.primaryLight,
    required this.onPrimaryLight,
    required this.primaryContainerLight,
    required this.onPrimaryContainerLight,
    required this.secondaryLight,
    required this.onSecondaryLight,
    required this.secondaryContainerLight,
    required this.onSecondaryContainerLight,
    required this.tertiaryLight,
    required this.onTertiaryLight,
    required this.tertiaryContainerLight,
    required this.onTertiaryContainerLight,
    required this.primaryDark,
    required this.onPrimaryDark,
    required this.primaryContainerDark,
    required this.onPrimaryContainerDark,
    required this.secondaryDark,
    required this.onSecondaryDark,
    required this.secondaryContainerDark,
    required this.onSecondaryContainerDark,
    required this.tertiaryDark,
    required this.onTertiaryDark,
    required this.tertiaryContainerDark,
    required this.onTertiaryContainerDark,
    required this.canvasLight,
    required this.cardSurfaceLight,
    required this.surfaceContainerLight,
    required this.surfaceContainerHighestLight,
    required this.borderLight,
    required this.borderStrongLight,
    required this.canvasDark,
    required this.surfaceLowestDark,
    required this.surfaceLowDark,
    required this.surfaceContainerDark,
    required this.surfaceHighDark,
    required this.surfaceHighestDark,
    required this.borderDark,
    required this.borderStrongDark,
    required this.heroGradientLight,
    required this.heroGradientDark,
    required this.primaryButtonGradientLight,
    required this.primaryButtonGradientDark,
    required this.swatchColor,
    required this.accentOrbLight,
    required this.accentOrbDark,
    required this.secondaryOrbLight,
    required this.secondaryOrbDark,
    required this.meshColorsLight,
    required this.meshColorsDark,
  });

  final AppThemePreset preset;

  final Color primaryLight;
  final Color onPrimaryLight;
  final Color primaryContainerLight;
  final Color onPrimaryContainerLight;
  final Color secondaryLight;
  final Color onSecondaryLight;
  final Color secondaryContainerLight;
  final Color onSecondaryContainerLight;
  final Color tertiaryLight;
  final Color onTertiaryLight;
  final Color tertiaryContainerLight;
  final Color onTertiaryContainerLight;

  final Color primaryDark;
  final Color onPrimaryDark;
  final Color primaryContainerDark;
  final Color onPrimaryContainerDark;
  final Color secondaryDark;
  final Color onSecondaryDark;
  final Color secondaryContainerDark;
  final Color onSecondaryContainerDark;
  final Color tertiaryDark;
  final Color onTertiaryDark;
  final Color tertiaryContainerDark;
  final Color onTertiaryContainerDark;

  // Preset-harmonized neutral canvases, elevated cards & borders.
  final Color canvasLight;
  final Color cardSurfaceLight;
  final Color surfaceContainerLight;
  final Color surfaceContainerHighestLight;
  final Color borderLight;
  final Color borderStrongLight;

  final Color canvasDark;
  final Color surfaceLowestDark;
  final Color surfaceLowDark;
  final Color surfaceContainerDark;
  final Color surfaceHighDark;
  final Color surfaceHighestDark;
  final Color borderDark;
  final Color borderStrongDark;

  final LinearGradient heroGradientLight;
  final LinearGradient heroGradientDark;
  final LinearGradient primaryButtonGradientLight;
  final LinearGradient primaryButtonGradientDark;

  final Color swatchColor;
  final Color accentOrbLight;
  final Color accentOrbDark;
  final Color secondaryOrbLight;
  final Color secondaryOrbDark;
  final List<Color> meshColorsLight;
  final List<Color> meshColorsDark;

  Color primaryFor(Brightness brightness) =>
      brightness == Brightness.dark ? primaryDark : primaryLight;

  Color secondaryFor(Brightness brightness) =>
      brightness == Brightness.dark ? secondaryDark : secondaryLight;

  Color canvasFor(Brightness brightness) =>
      brightness == Brightness.dark ? canvasDark : canvasLight;

  Color borderFor(Brightness brightness) =>
      brightness == Brightness.dark ? borderDark : borderLight;

  Color borderStrongFor(Brightness brightness) =>
      brightness == Brightness.dark ? borderStrongDark : borderStrongLight;

  LinearGradient heroGradientFor(Brightness brightness) =>
      brightness == Brightness.dark ? heroGradientDark : heroGradientLight;

  List<Color> meshColorsFor(Brightness brightness) =>
      brightness == Brightness.dark ? meshColorsDark : meshColorsLight;

  static AppPresetPalette of(AppThemePreset preset) => switch (preset) {
    AppThemePreset.indigoThread => _indigoThread,
    AppThemePreset.emeraldMint => _emeraldMint,
    AppThemePreset.midnightCyan => _midnightCyan,
    AppThemePreset.royalSaffron => _royalSaffron,
  };

  static const AppPresetPalette _indigoThread = AppPresetPalette(
    preset: AppThemePreset.indigoThread,
    primaryLight: AppColors.indigo600,
    onPrimaryLight: Colors.white,
    primaryContainerLight: AppColors.indigo100,
    onPrimaryContainerLight: AppColors.indigo900,
    secondaryLight: AppColors.emerald700,
    onSecondaryLight: Colors.white,
    secondaryContainerLight: AppColors.emerald100,
    onSecondaryContainerLight: AppColors.emerald900,
    tertiaryLight: AppColors.brandAccent,
    onTertiaryLight: AppColors.slate900,
    tertiaryContainerLight: AppColors.saffron100,
    onTertiaryContainerLight: AppColors.saffron800,
    primaryDark: AppColors.indigo400,
    onPrimaryDark: AppColors.indigo950,
    primaryContainerDark: AppColors.indigo900,
    onPrimaryContainerDark: AppColors.indigo100,
    secondaryDark: AppColors.emerald400,
    onSecondaryDark: AppColors.emerald950,
    secondaryContainerDark: AppColors.emerald900,
    onSecondaryContainerDark: AppColors.emerald100,
    tertiaryDark: AppColors.saffron400,
    onTertiaryDark: AppColors.saffron900,
    tertiaryContainerDark: AppColors.saffron900,
    onTertiaryContainerDark: AppColors.saffron100,
    canvasLight: AppColors.brandSurface,
    cardSurfaceLight: Color(0xFFFFFFFF),
    surfaceContainerLight: AppColors.slate100,
    surfaceContainerHighestLight: AppColors.slate200,
    borderLight: AppColors.lightBorder,
    borderStrongLight: AppColors.lightBorderStrong,
    canvasDark: Color(0xFF0B1020),
    surfaceLowestDark: Color(0xFF080C18),
    surfaceLowDark: Color(0xFF121833),
    surfaceContainerDark: Color(0xFF161D3B),
    surfaceHighDark: Color(0xFF1A2142),
    surfaceHighestDark: Color(0xFF222A50),
    borderDark: Color(0xFF262E52),
    borderStrongDark: Color(0xFF343D68),
    heroGradientLight: AppColors.heroGradientLight,
    heroGradientDark: AppColors.heroGradientDark,
    primaryButtonGradientLight: AppColors.primaryButtonGradientLight,
    primaryButtonGradientDark: AppColors.primaryButtonGradientDark,
    swatchColor: AppColors.indigo600,
    accentOrbLight: AppColors.indigo500,
    accentOrbDark: AppColors.indigo400,
    secondaryOrbLight: Color(0xFF14B8A6),
    secondaryOrbDark: Color(0xFF2DD4BF),
    meshColorsLight: [
      Color(0xFFF3F6FC),
      Color(0xFFEEF2FD),
      Color(0xFFF6F8FC),
      Color(0xFFF5F7FC),
    ],
    meshColorsDark: [
      Color(0xFF0B1020),
      Color(0xFF101632),
      Color(0xFF0D1328),
      Color(0xFF0B1020),
    ],
  );

  static const AppPresetPalette _emeraldMint = AppPresetPalette(
    preset: AppThemePreset.emeraldMint,
    // Deep pine-teal (distinct from invariant goodStock forest emerald).
    primaryLight: Color(0xFF0F766E),
    onPrimaryLight: Colors.white,
    primaryContainerLight: Color(0xFFCCFBF1),
    onPrimaryContainerLight: Color(0xFF134E4A),
    secondaryLight: AppColors.indigo600,
    onSecondaryLight: Colors.white,
    secondaryContainerLight: AppColors.indigo100,
    onSecondaryContainerLight: AppColors.indigo900,
    tertiaryLight: AppColors.saffron700,
    onTertiaryLight: Colors.white,
    tertiaryContainerLight: AppColors.saffron100,
    onTertiaryContainerLight: AppColors.saffron900,
    primaryDark: Color(0xFF2DD4BF),
    onPrimaryDark: Color(0xFF042F2E),
    primaryContainerDark: Color(0xFF115E59),
    onPrimaryContainerDark: Color(0xFFCCFBF1),
    secondaryDark: AppColors.indigo400,
    onSecondaryDark: AppColors.indigo950,
    secondaryContainerDark: AppColors.indigo900,
    onSecondaryContainerDark: AppColors.indigo100,
    tertiaryDark: AppColors.saffron400,
    onTertiaryDark: Color(0xFF451A03),
    tertiaryContainerDark: AppColors.saffron900,
    onTertiaryContainerDark: AppColors.saffron100,
    canvasLight: Color(0xFFF4F9F7),
    cardSurfaceLight: Color(0xFFFFFFFF),
    surfaceContainerLight: Color(0xFFE9F3EF),
    surfaceContainerHighestLight: Color(0xFFDCEAE4),
    borderLight: Color(0xFFD3E4DD),
    borderStrongLight: Color(0xFFB7CFC6),
    canvasDark: Color(0xFF081312),
    surfaceLowestDark: Color(0xFF060E0D),
    surfaceLowDark: Color(0xFF0E1D1B),
    surfaceContainerDark: Color(0xFF122523),
    surfaceHighDark: Color(0xFF162C29),
    surfaceHighestDark: Color(0xFF1D3633),
    borderDark: Color(0xFF213C38),
    borderStrongDark: Color(0xFF2E524C),
    heroGradientLight: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF115E59), Color(0xFF0F766E), Color(0xFF0E7490)],
      stops: [0.0, 0.55, 1.0],
    ),
    heroGradientDark: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF042F2E), Color(0xFF115E59), Color(0xFF164E63)],
      stops: [0.0, 0.55, 1.0],
    ),
    primaryButtonGradientLight: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF0F766E), Color(0xFF115E59)],
    ),
    primaryButtonGradientDark: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2DD4BF), Color(0xFF14B8A6)],
    ),
    swatchColor: Color(0xFF0D9488),
    accentOrbLight: Color(0xFF14B8A6),
    accentOrbDark: Color(0xFF2DD4BF),
    secondaryOrbLight: Color(0xFF0EA5E9),
    secondaryOrbDark: Color(0xFF38BDF8),
    meshColorsLight: [
      Color(0xFFF2FAF7),
      Color(0xFFEDF7F3),
      Color(0xFFF4F9F7),
      Color(0xFFF4FBF8),
    ],
    meshColorsDark: [
      Color(0xFF081312),
      Color(0xFF0B1E1C),
      Color(0xFF0C181C),
      Color(0xFF081312),
    ],
  );

  static const AppPresetPalette _midnightCyan = AppPresetPalette(
    preset: AppThemePreset.midnightCyan,
    // Deep ocean cyan (distinct from invariant advanceCredit #0369A1 cerulean).
    primaryLight: Color(0xFF0E7490),
    onPrimaryLight: Colors.white,
    primaryContainerLight: Color(0xFFCFFAFE),
    onPrimaryContainerLight: Color(0xFF164E63),
    secondaryLight: AppColors.indigo600,
    onSecondaryLight: Colors.white,
    secondaryContainerLight: AppColors.indigo100,
    onSecondaryContainerLight: AppColors.indigo900,
    tertiaryLight: Color(0xFF0F766E),
    onTertiaryLight: Colors.white,
    tertiaryContainerLight: Color(0xFFCCFBF1),
    onTertiaryContainerLight: Color(0xFF134E4A),
    primaryDark: Color(0xFF22D3EE),
    onPrimaryDark: Color(0xFF083344),
    primaryContainerDark: Color(0xFF155E75),
    onPrimaryContainerDark: Color(0xFFCFFAFE),
    secondaryDark: AppColors.indigo400,
    onSecondaryDark: AppColors.indigo950,
    secondaryContainerDark: AppColors.indigo900,
    onSecondaryContainerDark: AppColors.indigo100,
    tertiaryDark: Color(0xFF2DD4BF),
    onTertiaryDark: Color(0xFF042F2E),
    tertiaryContainerDark: Color(0xFF115E59),
    onTertiaryContainerDark: Color(0xFFCCFBF1),
    canvasLight: Color(0xFFF3F8FC),
    cardSurfaceLight: Color(0xFFFFFFFF),
    surfaceContainerLight: Color(0xFFE8F1F8),
    surfaceContainerHighestLight: Color(0xFFD9E8F4),
    borderLight: Color(0xFFD2E2EE),
    borderStrongLight: Color(0xFFB5CDE0),
    canvasDark: Color(0xFF08111E),
    surfaceLowestDark: Color(0xFF050B15),
    surfaceLowDark: Color(0xFF0E1A2D),
    surfaceContainerDark: Color(0xFF122138),
    surfaceHighDark: Color(0xFF162742),
    surfaceHighestDark: Color(0xFF1C3050),
    borderDark: Color(0xFF203555),
    borderStrongDark: Color(0xFF2D4870),
    heroGradientLight: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF164E63), Color(0xFF0E7490), AppColors.indigo700],
      stops: [0.0, 0.55, 1.0],
    ),
    heroGradientDark: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF083344), Color(0xFF0B1528), AppColors.indigo900],
      stops: [0.0, 0.55, 1.0],
    ),
    primaryButtonGradientLight: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF0E7490), Color(0xFF155E75)],
    ),
    primaryButtonGradientDark: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF22D3EE), Color(0xFF06B6D4)],
    ),
    swatchColor: Color(0xFF0891B2),
    accentOrbLight: Color(0xFF06B6D4),
    accentOrbDark: Color(0xFF22D3EE),
    secondaryOrbLight: AppColors.indigo500,
    secondaryOrbDark: AppColors.indigo400,
    meshColorsLight: [
      Color(0xFFF1F8FD),
      Color(0xFFECF5FC),
      Color(0xFFF3F8FC),
      Color(0xFFF4F9FD),
    ],
    meshColorsDark: [
      Color(0xFF08111E),
      Color(0xFF0C1A2E),
      Color(0xFF0B1426),
      Color(0xFF08111E),
    ],
  );

  static const AppPresetPalette _royalSaffron = AppPresetPalette(
    preset: AppThemePreset.royalSaffron,
    // Royal burnt terracotta-marigold (distinct from invariant pending #B45309 amber).
    primaryLight: Color(0xFFB8430D),
    onPrimaryLight: Colors.white,
    primaryContainerLight: Color(0xFFFFEDD5),
    onPrimaryContainerLight: Color(0xFF7C2D12),
    secondaryLight: AppColors.indigo600,
    onSecondaryLight: Colors.white,
    secondaryContainerLight: AppColors.indigo100,
    onSecondaryContainerLight: AppColors.indigo900,
    tertiaryLight: Color(0xFF0F766E),
    onTertiaryLight: Colors.white,
    tertiaryContainerLight: Color(0xFFCCFBF1),
    onTertiaryContainerLight: Color(0xFF134E4A),
    primaryDark: Color(0xFFFB923C),
    onPrimaryDark: Color(0xFF431407),
    primaryContainerDark: Color(0xFF7C2D12),
    onPrimaryContainerDark: Color(0xFFFFEDD5),
    secondaryDark: AppColors.indigo400,
    onSecondaryDark: AppColors.indigo950,
    secondaryContainerDark: AppColors.indigo900,
    onSecondaryContainerDark: AppColors.indigo100,
    tertiaryDark: Color(0xFF2DD4BF),
    onTertiaryDark: Color(0xFF042F2E),
    tertiaryContainerDark: Color(0xFF115E59),
    onTertiaryContainerDark: Color(0xFFCCFBF1),
    canvasLight: Color(0xFFFAF7F2),
    cardSurfaceLight: Color(0xFFFFFFFF),
    surfaceContainerLight: Color(0xFFF3ECE2),
    surfaceContainerHighestLight: Color(0xFFE7DDD0),
    borderLight: Color(0xFFE5DACB),
    borderStrongLight: Color(0xFFD0C0AC),
    canvasDark: Color(0xFF141016),
    surfaceLowestDark: Color(0xFF0E0B10),
    surfaceLowDark: Color(0xFF1D1720),
    surfaceContainerDark: Color(0xFF231C27),
    surfaceHighDark: Color(0xFF29212E),
    surfaceHighestDark: Color(0xFF322938),
    borderDark: Color(0xFF392F40),
    borderStrongDark: Color(0xFF4B3E54),
    heroGradientLight: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF7C2D12), Color(0xFFB8430D), AppColors.indigo700],
      stops: [0.0, 0.55, 1.0],
    ),
    heroGradientDark: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF431407), Color(0xFF7C2D12), AppColors.indigo900],
      stops: [0.0, 0.55, 1.0],
    ),
    primaryButtonGradientLight: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFB8430D), Color(0xFF9A3412)],
    ),
    primaryButtonGradientDark: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFB923C), Color(0xFFF97316)],
    ),
    swatchColor: Color(0xFFEA580C),
    accentOrbLight: Color(0xFFF97316),
    accentOrbDark: Color(0xFFFB923C),
    secondaryOrbLight: AppColors.indigo500,
    secondaryOrbDark: AppColors.indigo400,
    meshColorsLight: [
      Color(0xFFFCF8EE),
      Color(0xFFFAF5E6),
      Color(0xFFFAF7F2),
      Color(0xFFFCF9F2),
    ],
    meshColorsDark: [
      Color(0xFF141016),
      Color(0xFF1D151B),
      Color(0xFF16121E),
      Color(0xFF141016),
    ],
  );
}

