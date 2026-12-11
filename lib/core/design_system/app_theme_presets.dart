import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:material_ui/material_ui.dart';

/// Resolved WCAG 2.2 AA palette definition for StitchFlow's unified Navy & Teal
/// identity.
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
    AppThemePreset.navyTeal => _navyTeal,
  };

  static const AppPresetPalette _navyTeal = AppPresetPalette(
    preset: AppThemePreset.navyTeal,
    primaryLight: AppColors.brandNavy,
    onPrimaryLight: Colors.white,
    primaryContainerLight: AppColors.navy100,
    onPrimaryContainerLight: AppColors.navy900,
    // Deep accessible Teal (#0B6B63) for small text/buttons on light surfaces;
    // exact brand Teal (#159B91) serves accents, containers & dark secondary.
    secondaryLight: AppColors.teal700,
    onSecondaryLight: Colors.white,
    secondaryContainerLight: AppColors.teal100,
    onSecondaryContainerLight: AppColors.teal900,
    tertiaryLight: AppColors.brandTeal,
    onTertiaryLight: AppColors.navy950,
    tertiaryContainerLight: AppColors.teal50,
    onTertiaryContainerLight: AppColors.teal900,
    primaryDark: AppColors.navy300,
    onPrimaryDark: AppColors.navy950,
    primaryContainerDark: AppColors.navy800,
    onPrimaryContainerDark: AppColors.navy100,
    secondaryDark: AppColors.teal400,
    onSecondaryDark: AppColors.teal950,
    secondaryContainerDark: AppColors.teal900,
    onSecondaryContainerDark: AppColors.teal100,
    tertiaryDark: AppColors.teal300,
    onTertiaryDark: AppColors.teal950,
    tertiaryContainerDark: AppColors.teal900,
    onTertiaryContainerDark: AppColors.teal100,
    canvasLight: AppColors.brandSurface,
    cardSurfaceLight: AppColors.lightCardSurface,
    surfaceContainerLight: AppColors.slate100,
    surfaceContainerHighestLight: AppColors.slate200,
    borderLight: AppColors.lightBorder,
    borderStrongLight: AppColors.lightBorderStrong,
    canvasDark: AppColors.darkBackground,
    surfaceLowestDark: AppColors.darkSurfaceLowest,
    surfaceLowDark: AppColors.darkSurfaceLow,
    surfaceContainerDark: AppColors.darkSurfaceContainer,
    surfaceHighDark: AppColors.darkSurfaceHigh,
    surfaceHighestDark: AppColors.darkSurfaceHighest,
    borderDark: AppColors.darkBorder,
    borderStrongDark: AppColors.darkBorderStrong,
    heroGradientLight: AppColors.heroGradientLight,
    heroGradientDark: AppColors.heroGradientDark,
    primaryButtonGradientLight: AppColors.primaryButtonGradientLight,
    primaryButtonGradientDark: AppColors.primaryButtonGradientDark,
    swatchColor: AppColors.brandNavy,
    accentOrbLight: AppColors.navy400,
    accentOrbDark: AppColors.navy300,
    secondaryOrbLight: AppColors.brandTeal,
    secondaryOrbDark: AppColors.teal400,
    meshColorsLight: [
      Color(0xFFE7EEF6),
      Color(0xFFDCE7F3),
      Color(0xFFE4F4F2),
      Color(0xFFF8FAFC),
    ],
    meshColorsDark: [
      Color(0xFF09111E),
      Color(0xFF142D4E),
      Color(0xFF0B2E36),
      Color(0xFF0A1424),
    ],
  );
}
