import 'package:business_manager/core/design_system/app_button_styles.dart';
import 'package:business_manager/core/design_system/app_card_styles.dart';
import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_input_styles.dart';
import 'package:business_manager/core/design_system/app_navigation_styles.dart';
import 'package:business_manager/core/design_system/app_page_transitions.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:business_manager/core/design_system/app_theme_presets.dart';
import 'package:business_manager/core/design_system/app_typography.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// Centralized Material 3 light and dark themes for StitchFlow's unified
/// Navy (`#142D4E`) & Teal (`#159B91`) brand system with WCAG 2.2 AA contrast
/// for bilingual (Gujarati/English) readability.
abstract final class AppTheme {
  static final Map<
    (Brightness, VisualDensity, AppSurfaceStyle, AppThemePreset, String?),
    ThemeData
  >
  _cache = {};

  static ThemeData light({
    VisualDensity? visualDensity,
    AppSurfaceStyle surfaceStyle = AppSurfaceStyle.modernGlass,
    AppThemePreset preset = AppThemePreset.navyTeal,
    Locale? locale,
  }) {
    final vd = visualDensity ?? VisualDensity.standard;
    final lang = locale?.languageCode;
    return _cache.putIfAbsent(
      (Brightness.light, vd, surfaceStyle, preset, lang),
      () => _build(
        Brightness.light,
        visualDensity: vd,
        surfaceStyle: surfaceStyle,
        preset: preset,
        languageCode: lang,
      ),
    );
  }

  static ThemeData dark({
    VisualDensity? visualDensity,
    AppSurfaceStyle surfaceStyle = AppSurfaceStyle.modernGlass,
    AppThemePreset preset = AppThemePreset.navyTeal,
    Locale? locale,
  }) {
    final vd = visualDensity ?? VisualDensity.standard;
    final lang = locale?.languageCode;
    return _cache.putIfAbsent(
      (Brightness.dark, vd, surfaceStyle, preset, lang),
      () => _build(
        Brightness.dark,
        visualDensity: vd,
        surfaceStyle: surfaceStyle,
        preset: preset,
        languageCode: lang,
      ),
    );
  }

  static ThemeData _build(
    Brightness brightness, {
    VisualDensity visualDensity = VisualDensity.standard,
    AppSurfaceStyle surfaceStyle = AppSurfaceStyle.modernGlass,
    AppThemePreset preset = AppThemePreset.navyTeal,
    String? languageCode,
  }) {
    final isDark = brightness == Brightness.dark;
    final palette = AppPresetPalette.of(preset);
    final baseScheme = ColorScheme.fromSeed(
      seedColor: palette.primaryFor(brightness),
      secondary: palette.secondaryFor(brightness),
      tertiary: isDark ? palette.tertiaryDark : palette.tertiaryLight,
      brightness: brightness,
    );
    final colorScheme = isDark
        ? baseScheme.copyWith(
            primary: palette.primaryDark,
            onPrimary: palette.onPrimaryDark,
            primaryContainer: palette.primaryContainerDark,
            onPrimaryContainer: palette.onPrimaryContainerDark,
            secondary: palette.secondaryDark,
            onSecondary: palette.onSecondaryDark,
            secondaryContainer: palette.secondaryContainerDark,
            onSecondaryContainer: palette.onSecondaryContainerDark,
            tertiary: palette.tertiaryDark,
            onTertiary: palette.onTertiaryDark,
            tertiaryContainer: palette.tertiaryContainerDark,
            onTertiaryContainer: palette.onTertiaryContainerDark,
            error: AppColors.darkDamaged,
            onError: AppColors.darkOnError,
            errorContainer: AppColors.darkDamagedContainer,
            onErrorContainer: AppColors.lightDamagedContainer,
            surface: palette.canvasDark,
            onSurface: AppColors.slate100,
            onSurfaceVariant: AppColors.slate400,
            surfaceContainerLowest: palette.surfaceLowestDark,
            surfaceContainerLow: palette.surfaceLowDark,
            surfaceContainer: palette.surfaceContainerDark,
            surfaceContainerHigh: palette.surfaceHighDark,
            surfaceContainerHighest: palette.surfaceHighestDark,
            outline: palette.borderStrongDark,
            outlineVariant: palette.borderDark,
            inverseSurface: AppColors.slate100,
            onInverseSurface: AppColors.slate900,
            inversePrimary: palette.primaryLight,
          )
        : baseScheme.copyWith(
            primary: palette.primaryLight,
            onPrimary: palette.onPrimaryLight,
            primaryContainer: palette.primaryContainerLight,
            onPrimaryContainer: palette.onPrimaryContainerLight,
            secondary: palette.secondaryLight,
            onSecondary: palette.onSecondaryLight,
            secondaryContainer: palette.secondaryContainerLight,
            onSecondaryContainer: palette.onSecondaryContainerLight,
            tertiary: palette.tertiaryLight,
            onTertiary: palette.onTertiaryLight,
            tertiaryContainer: palette.tertiaryContainerLight,
            onTertiaryContainer: palette.onTertiaryContainerLight,
            error: AppColors.lightDamaged,
            onError: Colors.white,
            errorContainer: AppColors.lightDamagedContainer,
            onErrorContainer: AppColors.darkDamagedContainer,
            surface: palette.canvasLight,
            onSurface: AppColors.slate900,
            onSurfaceVariant: AppColors.slate600,
            surfaceContainerLowest: palette.cardSurfaceLight,
            surfaceContainerLow: palette.cardSurfaceLight,
            surfaceContainer: palette.surfaceContainerLight,
            surfaceContainerHigh: palette.surfaceContainerLight,
            surfaceContainerHighest: palette.surfaceContainerHighestLight,
            outline: palette.borderStrongLight,
            outlineVariant: palette.borderLight,
            inverseSurface: AppColors.slate800,
            onInverseSurface: AppColors.slate50,
            inversePrimary: palette.primaryDark,
          );
    final isCompact = visualDensity == VisualDensity.compact;
    final density = isCompact
        ? AppDensityTokens.compact
        : AppDensityTokens.comfortable;
    final textTheme = AppTypography.buildTextTheme(
      colorScheme,
      compact: isCompact,
      languageCode: languageCode,
    );
    final semanticColors = isDark
        ? AppSemanticColors.dark
        : AppSemanticColors.light;
    final surfaceTokens = AppSurfaceTokens.resolve(
      brightness: brightness,
      style: surfaceStyle,
      preset: preset,
    );

    final tapTarget = isCompact
        ? MaterialTapTargetSize.shrinkWrap
        : MaterialTapTargetSize.padded;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      visualDensity: visualDensity,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      fontFamily: AppTypography.fontFamilyForLocale(languageCode),
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      textTheme: textTheme,
      extensions: [semanticColors, surfaceTokens, density],
      // Android / desktop / web: fast 260 ms slide-fade where only the new
      // page moves (see AppPageTransitionsBuilder). iOS / macOS keep the
      // native Cupertino slide and swipe-back.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: AppPageTransitionsBuilder(),
          TargetPlatform.linux: AppPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
        },
      ),
      focusColor: colorScheme.primary.withValues(alpha: isDark ? 0.24 : 0.14),
      hoverColor: colorScheme.primary.withValues(alpha: isDark ? 0.10 : 0.05),
      appBarTheme: AppNavigationStyles.appBarTheme(
        colorScheme: colorScheme,
        density: density,
        textTheme: textTheme,
      ),
      cardTheme: AppCardStyles.cardTheme(
        surfaceTokens: surfaceTokens,
        density: density,
      ),
      listTileTheme: ListTileThemeData(
        dense: isCompact,
        visualDensity: visualDensity,
        minVerticalPadding: isCompact ? 2 : null,
        minLeadingWidth: isCompact ? 24 : null,
        horizontalTitleGap: isCompact ? 8 : null,
      ),
      navigationBarTheme: AppNavigationStyles.navigationBarTheme(
        colorScheme: colorScheme,
        density: density,
        textTheme: textTheme,
      ),
      navigationRailTheme: AppNavigationStyles.navigationRailTheme(
        colorScheme: colorScheme,
        density: density,
        textTheme: textTheme,
      ),
      navigationDrawerTheme: AppNavigationStyles.navigationDrawerTheme(
        colorScheme: colorScheme,
        density: density,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceTokens.glassFill,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.fullBorder),
        side: BorderSide(color: surfaceTokens.glassBorder),
        padding: density.chipPadding,
        selectedColor: colorScheme.primaryContainer,
        checkmarkColor: colorScheme.onPrimaryContainer,
        labelStyle: textTheme.labelMedium,
        elevation: 1.5,
        pressElevation: 3.0,
        shadowColor: surfaceTokens.cardShadow,
        surfaceTintColor: Colors.transparent,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          tapTargetSize: tapTarget,
          visualDensity: visualDensity,
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.primaryContainer;
            }
            return surfaceTokens.glassFill;
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: density.radiusMdBorder),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: surfaceTokens.glassBorder),
          ),
          padding: WidgetStatePropertyAll(density.segmentPadding),
          textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        ),
      ),
      inputDecorationTheme: AppInputStyles.inputDecorationTheme(
        colorScheme: colorScheme,
        surfaceTokens: surfaceTokens,
        density: density,
        textTheme: textTheme,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: AppButtonStyles.filled(
          density: density,
          textTheme: textTheme,
          tapTargetSize: tapTarget,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: AppButtonStyles.outlined(
          density: density,
          textTheme: textTheme,
          colorScheme: colorScheme,
          backgroundColor: surfaceTokens.glassFill,
          tapTargetSize: tapTarget,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: AppButtonStyles.text(
          density: density,
          textTheme: textTheme,
          tapTargetSize: tapTarget,
        ),
      ),
      iconTheme: IconThemeData(
        size: density.iconMd,
        color: colorScheme.onSurfaceVariant,
      ),
      dialogTheme: AppCardStyles.dialogTheme(
        surfaceTokens: surfaceTokens,
        density: density,
      ),
      // Menus, dropdowns and pickers follow the glass tokens so they match
      // AppDialog / AppBottomSheet across both Modern & Liquid Glass.
      popupMenuTheme: PopupMenuThemeData(
        color: surfaceTokens.glassFillStrong,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: surfaceTokens.cardShadow,
        shape: RoundedRectangleBorder(
          borderRadius: density.radiusLgBorder,
          side: BorderSide(color: surfaceTokens.glassBorder),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(
            surfaceTokens.glassFillStrong,
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(8),
          shadowColor: WidgetStatePropertyAll(surfaceTokens.cardShadow),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: density.radiusLgBorder,
              side: BorderSide(color: surfaceTokens.glassBorder),
            ),
          ),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(
            surfaceTokens.glassFillStrong,
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(8),
          shadowColor: WidgetStatePropertyAll(surfaceTokens.cardShadow),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: density.radiusLgBorder,
              side: BorderSide(color: surfaceTokens.glassBorder),
            ),
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surfaceTokens.dialogGlassFill,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: surfaceTokens.cardShadow,
        shape: RoundedRectangleBorder(
          borderRadius: density.radiusXlBorder,
          side: BorderSide(color: surfaceTokens.glassBorder),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: surfaceTokens.dialogGlassFill,
        elevation: 8,
        dialBackgroundColor: surfaceTokens.inputGlassFill,
        hourMinuteColor: surfaceTokens.glassFill,
        dayPeriodBorderSide: BorderSide(color: surfaceTokens.glassBorder),
        shape: RoundedRectangleBorder(
          borderRadius: density.radiusXlBorder,
          side: BorderSide(color: surfaceTokens.glassBorder),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        showDragHandle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(density.radiusXl),
          ),
        ),
      ),
      // Matches the glass toasts (fallback when no toast overlay exists).
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: density.radiusMdBorder,
          side: BorderSide(color: surfaceTokens.glassBorder),
        ),
        backgroundColor: surfaceTokens.glassFillStrong,
        actionTextColor: colorScheme.primary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.primary.withValues(alpha: 0.14),
        circularTrackColor: colorScheme.primary.withValues(alpha: 0.14),
        linearMinHeight: isCompact ? 3 : 4,
        borderRadius: AppRadius.fullBorder,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered) ? 8 : 5,
        ),
        radius: const Radius.circular(AppRadius.full),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => colorScheme.onSurfaceVariant.withValues(
            alpha: states.contains(WidgetState.hovered) ? 0.55 : 0.28,
          ),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 420),
        padding: EdgeInsets.symmetric(
          horizontal: density.sm,
          vertical: density.xs,
        ),
        decoration: BoxDecoration(
          color: colorScheme.inverseSurface,
          borderRadius: density.radiusSmBorder,
        ),
        textStyle: textTheme.labelSmall?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
      ),
    );
  }
}
