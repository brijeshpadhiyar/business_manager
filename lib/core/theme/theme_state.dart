import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:material_ui/material_ui.dart';

part 'theme_state.freezed.dart';

/// Persisted user theme mode preference options.
enum AppThemePreference {
  system('system'),
  light('light'),
  dark('dark');

  const AppThemePreference(this.storageKey);

  final String storageKey;

  ThemeMode get themeMode => switch (this) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  static AppThemePreference fromStorageKey(String? raw) {
    return AppThemePreference.values.firstWhere(
      (value) => value.storageKey == raw,
      orElse: () => AppThemePreference.system,
    );
  }
}

/// Persisted surface rendering style for StitchFlow's surface system.
enum AppSurfaceStyle {
  /// Frosted translucent chrome & panels with crisp 1px borders and
  /// layered optical shadows.
  modernGlass('modern_glass'),

  /// Refractive Liquid Glass powered by `g1455` (`GlassHost` + `GlassSurface`).
  liquidAurora('liquid_aurora');

  const AppSurfaceStyle(this.storageKey);

  final String storageKey;

  bool get isLiquid => this == AppSurfaceStyle.liquidAurora;

  static AppSurfaceStyle fromStorageKey(String? raw) {
    return AppSurfaceStyle.values.firstWhere(
      (value) => value.storageKey == raw,
      orElse: () => AppSurfaceStyle.modernGlass,
    );
  }
}

/// Unified StitchFlow Navy (`#142D4E`) & Teal (`#159B91`) brand palette.
///
/// Legacy preset storage keys map cleanly to [navyTeal] so existing installs
/// upgrade without errors.
enum AppThemePreset {
  navyTeal('navy_teal');

  const AppThemePreset(this.storageKey);

  final String storageKey;

  static AppThemePreset fromStorageKey(String? raw) {
    return AppThemePreset.values.firstWhere(
      (value) => value.storageKey == raw,
      orElse: () => AppThemePreset.navyTeal,
    );
  }
}

@freezed
sealed class ThemeState with _$ThemeState {
  const factory ThemeState({
    @Default(AppThemePreference.system) AppThemePreference preference,
    @Default(AppSurfaceStyle.modernGlass) AppSurfaceStyle surfaceStyle,
    @Default(AppThemePreset.navyTeal) AppThemePreset preset,
  }) = _ThemeState;
}
