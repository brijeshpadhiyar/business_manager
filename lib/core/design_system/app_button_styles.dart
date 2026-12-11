import 'package:business_manager/core/design_system/app_density.dart';
import 'package:material_ui/material_ui.dart';

/// Centralized Material 3 button style builders driven by [AppDensityTokens].
abstract final class AppButtonStyles {
  static ButtonStyle filled({
    required AppDensityTokens density,
    required TextTheme textTheme,
    required MaterialTapTargetSize tapTargetSize,
  }) => FilledButton.styleFrom(
    minimumSize: Size(0, density.buttonHeight),
    tapTargetSize: tapTargetSize,
    padding: EdgeInsets.symmetric(
      horizontal: density.lg,
      vertical: density.buttonVertical,
    ),
    shape: RoundedRectangleBorder(borderRadius: density.radiusMdBorder),
    textStyle: textTheme.labelLarge,
  );

  static ButtonStyle outlined({
    required AppDensityTokens density,
    required TextTheme textTheme,
    required ColorScheme colorScheme,
    required Color backgroundColor,
    required MaterialTapTargetSize tapTargetSize,
  }) => OutlinedButton.styleFrom(
    minimumSize: Size(0, density.buttonHeight),
    tapTargetSize: tapTargetSize,
    backgroundColor: backgroundColor,
    padding: EdgeInsets.symmetric(
      horizontal: density.lg,
      vertical: density.buttonVertical,
    ),
    shape: RoundedRectangleBorder(borderRadius: density.radiusMdBorder),
    side: BorderSide(color: colorScheme.outline),
    textStyle: textTheme.labelLarge,
  );

  static ButtonStyle text({
    required AppDensityTokens density,
    required TextTheme textTheme,
    required MaterialTapTargetSize tapTargetSize,
  }) => TextButton.styleFrom(
    minimumSize: Size(0, density.buttonHeight),
    tapTargetSize: tapTargetSize,
    padding: EdgeInsets.symmetric(
      horizontal: density.md,
      vertical: density.buttonVertical,
    ),
    shape: RoundedRectangleBorder(borderRadius: density.radiusMdBorder),
    textStyle: textTheme.labelLarge,
  );
}
