import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_shadows.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g1455/g1455.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Always-High g1455 Glass Policy & Shadows', () {
    Future<AppGlassQuality> resolveStyle(
      WidgetTester tester,
      AppSurfaceStyle style, {
      ThemeMode mode = ThemeMode.light,
    }) async {
      late AppGlassQuality quality;
      await tester.pumpWidget(
        MaterialApp(
          themeMode: mode,
          theme: AppTheme.light(surfaceStyle: style),
          darkTheme: AppTheme.dark(surfaceStyle: style),
          home: Builder(
            builder: (context) {
              quality = AppGlassQuality.resolve(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return quality;
    }

    testWidgets(
      'Liquid Glass runs at locked High resolution across light and dark modes with zero fallbacks',
      (tester) async {
        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          final q = await resolveStyle(
            tester,
            AppSurfaceStyle.liquidAurora,
            mode: mode,
          );
          expect(q.enableLiquidShader, isTrue);
          expect(q.enableLiquidContent, isTrue);
          expect(q.enableMeshCanvas, isTrue);
          expect(q.g1455Tier, GlassTier.full);
        }
        expect(
          AppGlassQuality.hostTierFor(AppSurfaceStyle.liquidAurora).tier,
          GlassTier.full,
        );
        expect(
          AppGlassQuality.hostResolutionFor(AppSurfaceStyle.liquidAurora)
              ?.divisor,
          1,
        );
      },
    );

    testWidgets(
      'Modern Frosted Glass keeps BackdropFilter enabled without g1455 capture overhead',
      (tester) async {
        final q = await resolveStyle(tester, AppSurfaceStyle.modernGlass);
        expect(q.enableBackdropBlur, isTrue);
        expect(q.enableLiquidShader, isFalse);
        expect(q.enableMeshCanvas, isFalse);
        expect(q.g1455Tier, GlassTier.cheap);
        expect(
          AppGlassQuality.hostTierFor(AppSurfaceStyle.modernGlass).tier,
          GlassTier.cheap,
        );
        expect(
          AppGlassQuality.hostResolutionFor(AppSurfaceStyle.modernGlass),
          isNull,
        );
      },
    );

    test('iOS high-transparency finishes keep clean optical clarity and rim', () {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        final q = AppGlassQuality(
          style: AppSurfaceStyle.liquidAurora,
          enableBackdropBlur: true,
          enableLiquidShader: true,
          enableMeshCanvas: true,
          chromeBlurSigma: 14,
          cardBlurSigma: 12,
          brightness: brightness,
        );
        final control = q.finishFor(AppLiquidGlassRole.control);
        final card = q.finishFor(AppLiquidGlassRole.card);
        final chrome = q.finishFor(AppLiquidGlassRole.chrome);
        final overlay = q.finishFor(AppLiquidGlassRole.overlay);

        expect(control.tint.a, lessThanOrEqualTo(0.25));
        expect(card.tint.a, lessThanOrEqualTo(0.30));
        expect(chrome.tint.a, lessThanOrEqualTo(0.35));
        expect(overlay.tint.a, lessThanOrEqualTo(0.55));
        expect(card.optics.strength, isNegative);
        expect(overlay.name, GlassFinish.frosted.name);
      }
    });

    test(
      'Proper optical shadows are calibrated for Light & Dark across both Liquid Glass and Modern Glass',
      () {
        for (final shadows in [AppShadows.light, AppShadows.dark]) {
          expect(shadows.xs, isNotEmpty);
          expect(shadows.sm, isNotEmpty);
          expect(shadows.md, isNotEmpty);
          expect(shadows.lg, isNotEmpty);
          expect(shadows.xl, isNotEmpty);

          for (final style in AppSurfaceStyle.values) {
            expect(shadows.surfaceControl(style), isNotEmpty);
            expect(shadows.surfaceCard(style), isNotEmpty);
            expect(
              shadows.surfaceCard(style, elevated: true),
              hasLength(greaterThanOrEqualTo(shadows.surfaceCard(style).length)),
            );
            expect(shadows.surfaceChrome(style), isNotEmpty);
            expect(shadows.surfaceOverlay(style), isNotEmpty);
          }
        }
      },
    );
  });
}
