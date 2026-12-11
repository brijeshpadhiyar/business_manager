import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:material_ui/material_ui.dart';

/// Centralized Material 3 form field decoration tokens.
abstract final class AppInputStyles {
  static InputDecorationTheme inputDecorationTheme({
    required ColorScheme colorScheme,
    required AppSurfaceTokens surfaceTokens,
    required AppDensityTokens density,
    required TextTheme textTheme,
  }) {
    final outlineBorder = OutlineInputBorder(
      borderRadius: density.radiusMdBorder,
      borderSide: BorderSide(color: surfaceTokens.glassBorder),
    );
    return InputDecorationTheme(
      filled: true,
      isDense: density.isCompact,
      fillColor: surfaceTokens.inputGlassFill,
      contentPadding: EdgeInsets.symmetric(
        horizontal: density.inputHorizontal,
        vertical: density.inputVertical,
      ),
      constraints: BoxConstraints(minHeight: density.inputHeight),
      labelStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      floatingLabelStyle: textTheme.bodySmall?.copyWith(
        color: colorScheme.primary,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
      ),
      helperMaxLines: 3,
      errorMaxLines: 3,
      errorStyle: textTheme.bodySmall?.copyWith(
        color: colorScheme.error,
        fontWeight: FontWeight.w500,
      ),
      border: outlineBorder,
      enabledBorder: outlineBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: density.radiusMdBorder,
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: density.radiusMdBorder,
        borderSide: BorderSide(color: colorScheme.error, width: 1.3),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: density.radiusMdBorder,
        borderSide: BorderSide(color: colorScheme.error, width: 1.8),
      ),
    );
  }
}
