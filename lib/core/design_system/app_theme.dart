import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_page_transitions.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_elevation.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:business_manager/core/design_system/app_theme_presets.dart';
import 'package:business_manager/core/design_system/app_typography.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// Centralized Material 3 light and dark themes for StitchFlow's Next-Gen
/// adaptive glass & preset system with WCAG 2.2 AA contrast for bilingual
/// (Gujarati/English) readability.
abstract final class AppTheme {
  static final Map<
    (Brightness, VisualDensity, AppSurfaceStyle, AppThemePreset, String?),
    ThemeData
  >
  _cache = {};

  static ThemeData light({
    VisualDensity? visualDensity,
    AppSurfaceStyle surfaceStyle = AppSurfaceStyle.modernGlass,
    AppThemePreset preset = AppThemePreset.indigoThread,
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
    AppThemePreset preset = AppThemePreset.indigoThread,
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
    AppThemePreset preset = AppThemePreset.indigoThread,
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

    final glassInputBorderColor = palette.borderStrongFor(brightness);

    final outlineBorder = OutlineInputBorder(
      borderRadius: density.radiusMdBorder,
      borderSide: BorderSide(color: glassInputBorderColor),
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
      appBarTheme: AppBarTheme(
        toolbarHeight: density.appBarHeight,
        elevation: AppElevation.none,
        scrolledUnderElevation: AppElevation.none,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: AppElevation.none,
        margin: EdgeInsets.zero,
        color: surfaceTokens.glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: density.radiusLgBorder,
          side: BorderSide(color: surfaceTokens.glassBorder),
        ),
      ),
      listTileTheme: ListTileThemeData(
        dense: isCompact,
        visualDensity: visualDensity,
        minVerticalPadding: isCompact ? 2 : null,
        minLeadingWidth: isCompact ? 24 : null,
        horizontalTitleGap: isCompact ? 8 : null,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: density.navBarHeight,
        backgroundColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: AppRadius.fullBorder,
        ),
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.none,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        minWidth: density.navigationRailWidth,
        backgroundColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(
          color: colorScheme.onPrimaryContainer,
          size: density.iconMd,
        ),
        unselectedIconTheme: IconThemeData(
          color: colorScheme.onSurfaceVariant,
          size: density.iconMd,
        ),
        selectedLabelTextStyle: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: colorScheme.primary,
        ),
        unselectedLabelTextStyle: textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        tileHeight: isCompact ? 38 : null,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: density.radiusMdBorder,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceTokens.glassFill,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.fullBorder),
        side: BorderSide(color: colorScheme.outlineVariant),
        padding: density.chipPadding,
        selectedColor: colorScheme.primaryContainer,
        checkmarkColor: colorScheme.onPrimaryContainer,
        labelStyle: textTheme.labelMedium,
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
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        isDense: isCompact,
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
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: Size(0, density.buttonHeight),
          tapTargetSize: tapTarget,
          padding: EdgeInsets.symmetric(
            horizontal: density.lg,
            vertical: density.buttonVertical,
          ),
          shape: RoundedRectangleBorder(borderRadius: density.radiusMdBorder),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: Size(0, density.buttonHeight),
          tapTargetSize: tapTarget,
          backgroundColor: surfaceTokens.glassFill,
          padding: EdgeInsets.symmetric(
            horizontal: density.lg,
            vertical: density.buttonVertical,
          ),
          shape: RoundedRectangleBorder(borderRadius: density.radiusMdBorder),
          side: BorderSide(color: colorScheme.outline),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: Size(0, density.buttonHeight),
          tapTargetSize: tapTarget,
          padding: EdgeInsets.symmetric(
            horizontal: density.md,
            vertical: density.buttonVertical,
          ),
          shape: RoundedRectangleBorder(borderRadius: density.radiusMdBorder),
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconTheme: IconThemeData(
        size: density.iconMd,
        color: colorScheme.onSurfaceVariant,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceTokens.dialogGlassFill,
        surfaceTintColor: Colors.transparent,
        elevation: isDark || surfaceStyle == AppSurfaceStyle.liquidAurora
            ? 2
            : 8,
        shadowColor: surfaceTokens.cardShadow,
        shape: RoundedRectangleBorder(
          borderRadius: density.radiusXlBorder,
          side: BorderSide(color: surfaceTokens.glassBorder),
        ),
      ),
      // Menus, dropdowns and pickers follow the glass tokens so they match
      // AppDialog / AppBottomSheet in every surface style.
      popupMenuTheme: PopupMenuThemeData(
        color: surfaceTokens.glassFillStrong,
        surfaceTintColor: Colors.transparent,
        elevation: isDark || surfaceStyle == AppSurfaceStyle.liquidAurora
            ? 2
            : 6,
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
          elevation: WidgetStatePropertyAll(
            isDark || surfaceStyle == AppSurfaceStyle.liquidAurora ? 2 : 6,
          ),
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
          elevation: WidgetStatePropertyAll(
            isDark || surfaceStyle == AppSurfaceStyle.liquidAurora ? 2 : 6,
          ),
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
        elevation: isDark || surfaceStyle == AppSurfaceStyle.liquidAurora
            ? 2
            : 8,
        shadowColor: surfaceTokens.cardShadow,
        shape: RoundedRectangleBorder(
          borderRadius: density.radiusXlBorder,
          side: BorderSide(color: surfaceTokens.glassBorder),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: surfaceTokens.dialogGlassFill,
        elevation: isDark || surfaceStyle == AppSurfaceStyle.liquidAurora
            ? 2
            : 8,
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
