import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_elevation.dart';
import 'package:material_ui/material_ui.dart';

/// Centralized Material 3 card & dialog surface style tokens.
abstract final class AppCardStyles {
  static CardThemeData cardTheme({
    required AppSurfaceTokens surfaceTokens,
    required AppDensityTokens density,
  }) => CardThemeData(
    elevation: AppElevation.none,
    margin: EdgeInsets.zero,
    color: surfaceTokens.glassFill,
    shape: RoundedRectangleBorder(
      borderRadius: density.radiusLgBorder,
      side: BorderSide(color: surfaceTokens.glassBorder),
    ),
  );

  static DialogThemeData dialogTheme({
    required AppSurfaceTokens surfaceTokens,
    required AppDensityTokens density,
  }) => DialogThemeData(
    backgroundColor: surfaceTokens.dialogGlassFill,
    surfaceTintColor: Colors.transparent,
    elevation: 10,
    shadowColor: surfaceTokens.cardShadow,
    shape: RoundedRectangleBorder(
      borderRadius: density.radiusXlBorder,
      side: BorderSide(color: surfaceTokens.glassBorder),
    ),
  );
}
