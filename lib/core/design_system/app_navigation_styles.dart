import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_elevation.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:material_ui/material_ui.dart';

/// Centralized Material 3 AppBar, NavigationBar, NavigationRail, and
/// NavigationDrawer styles.
abstract final class AppNavigationStyles {
  static AppBarTheme appBarTheme({
    required ColorScheme colorScheme,
    required AppDensityTokens density,
    required TextTheme textTheme,
  }) => AppBarTheme(
    toolbarHeight: density.appBarHeight,
    elevation: AppElevation.none,
    scrolledUnderElevation: AppElevation.none,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
    backgroundColor: Colors.transparent,
    foregroundColor: colorScheme.onSurface,
    titleTextStyle: textTheme.titleLarge,
  );

  static NavigationBarThemeData navigationBarTheme({
    required ColorScheme colorScheme,
    required AppDensityTokens density,
    required TextTheme textTheme,
  }) => NavigationBarThemeData(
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
        color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
      );
    }),
  );

  static NavigationRailThemeData navigationRailTheme({
    required ColorScheme colorScheme,
    required AppDensityTokens density,
    required TextTheme textTheme,
  }) => NavigationRailThemeData(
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
  );

  static NavigationDrawerThemeData navigationDrawerTheme({
    required ColorScheme colorScheme,
    required AppDensityTokens density,
  }) => NavigationDrawerThemeData(
    tileHeight: density.isCompact ? 38 : null,
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    indicatorColor: colorScheme.primaryContainer,
    indicatorShape: RoundedRectangleBorder(
      borderRadius: density.radiusMdBorder,
    ),
  );
}
