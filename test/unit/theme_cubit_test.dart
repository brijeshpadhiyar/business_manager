import 'package:bloc_test/bloc_test.dart';
import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/theme/theme_cubit.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppTheme', () {
    test(
      'light and dark themes expose correct brightness, semantic, and surface tokens',
      () {
        final light = AppTheme.light();
        final dark = AppTheme.dark();

        expect(light.brightness, Brightness.light);
        expect(dark.brightness, Brightness.dark);
        expect(
          light.extension<AppSemanticColors>()?.goodStock,
          AppColors.lightGoodStock,
        );
        expect(
          dark.extension<AppSemanticColors>()?.goodStock,
          AppColors.darkGoodStock,
        );
        expect(
          light.extension<AppSurfaceTokens>()?.surfaceStyle,
          AppSurfaceStyle.modernGlass,
        );
        expect(
          AppSurfaceStyle.values,
          equals([AppSurfaceStyle.modernGlass, AppSurfaceStyle.liquidAurora]),
        );
        expect(
          AppTheme.light(
            surfaceStyle: AppSurfaceStyle.liquidAurora,
            preset: AppThemePreset.navyTeal,
          ).extension<AppSurfaceTokens>()?.preset,
          AppThemePreset.navyTeal,
        );
      },
    );

    test(
      'Modern Frosted Glass and Liquid Aurora Glass expose calibrated surface tokens',
      () {
        for (final brightness in [Brightness.light, Brightness.dark]) {
          for (final preset in AppThemePreset.values) {
            final modern = AppSurfaceTokens.resolve(
              brightness: brightness,
              style: AppSurfaceStyle.modernGlass,
              preset: preset,
            );
            expect(modern.glassHighlightTop, isNot(modern.glassFill));
            expect(modern.orbPrimary.a, greaterThan(0));
            expect(modern.orbSecondary.a, greaterThan(0));
            expect(modern.backdropTop, isNot(modern.backdropBottom));
            expect(modern.glassFillStrong.a, greaterThanOrEqualTo(0.90));
            expect(modern.dialogGlassFill.a, greaterThanOrEqualTo(0.90));

            final aurora = AppSurfaceTokens.resolve(
              brightness: brightness,
              style: AppSurfaceStyle.liquidAurora,
              preset: preset,
            );
            expect(aurora.glassHighlightTop, isNot(aurora.glassFill));
            expect(aurora.orbPrimary.a, greaterThan(0));
            expect(aurora.orbSecondary.a, greaterThan(0));
            expect(aurora.orbAccent.a, greaterThan(0));
            expect(aurora.glassFill.a, lessThanOrEqualTo(0.45));
            expect(aurora.glassFillStrong.a, greaterThanOrEqualTo(0.85));
            expect(aurora.dialogGlassFill.a, greaterThanOrEqualTo(0.80));
          }
        }
      },
    );
  });

  group('ThemeCubit persistence', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('defaults to System theme, Modern Glass, and Navy & Teal', () {
      final cubit = ThemeCubit(prefs);
      expect(cubit.state.preference, AppThemePreference.system);
      expect(cubit.state.preference.themeMode, ThemeMode.system);
      expect(cubit.state.surfaceStyle, AppSurfaceStyle.modernGlass);
      expect(cubit.state.preset, AppThemePreset.navyTeal);
    });

    test('migrates legacy preferences safely to modernGlass & navyTeal', () async {
      SharedPreferences.setMockInitialValues({
        'app_surface_style': 'classic_solid',
        'app_theme_preset': 'emerald_mint',
      });
      final legacyPrefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(legacyPrefs);
      expect(cubit.state.surfaceStyle, AppSurfaceStyle.modernGlass);
      expect(cubit.state.preset, AppThemePreset.navyTeal);
    });

    blocTest<ThemeCubit, ThemeState>(
      'persists dark, light, and system preferences cleanly',
      build: () => ThemeCubit(prefs),
      act: (cubit) async {
        await cubit.setPreference(AppThemePreference.dark);
        await cubit.setPreference(AppThemePreference.light);
        await cubit.setPreference(AppThemePreference.system);
      },
      expect: () => const [
        ThemeState(preference: AppThemePreference.dark),
        ThemeState(preference: AppThemePreference.light),
        ThemeState(preference: AppThemePreference.system),
      ],
      verify: (_) {
        expect(prefs.getString('app_theme_preference'), 'system');
      },
    );

    blocTest<ThemeCubit, ThemeState>(
      'persists surfaceStyle cleanly',
      build: () => ThemeCubit(prefs),
      act: (cubit) async {
        await cubit.setSurfaceStyle(AppSurfaceStyle.liquidAurora);
        await cubit.setSurfaceStyle(AppSurfaceStyle.modernGlass);
      },
      expect: () => const [
        ThemeState(surfaceStyle: AppSurfaceStyle.liquidAurora),
        ThemeState(surfaceStyle: AppSurfaceStyle.modernGlass),
      ],
      verify: (_) {
        expect(prefs.getString('app_surface_style'), 'modern_glass');
      },
    );

    test('restores saved theme and surface style across restarts', () async {
      SharedPreferences.setMockInitialValues({
        'app_theme_preference': 'dark',
        'app_surface_style': 'liquid_aurora',
        'app_theme_preset': 'navy_teal',
      });
      final restoredPrefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(restoredPrefs);
      expect(cubit.state.preference, AppThemePreference.dark);
      expect(cubit.state.surfaceStyle, AppSurfaceStyle.liquidAurora);
      expect(cubit.state.preset, AppThemePreset.navyTeal);
    });
  });
}
