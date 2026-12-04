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

    test('iOS frosted glass finishes keep readable overlays and crisp optics', () {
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
        final sharpChrome = q.finishFor(
          AppLiquidGlassRole.chrome,
          sharpEdges: true,
        );
        final overlay = q.finishFor(AppLiquidGlassRole.overlay);

        expect(control.tint.a, lessThanOrEqualTo(0.40));
        expect(card.tint.a, lessThanOrEqualTo(0.45));
        expect(chrome.tint.a, greaterThanOrEqualTo(0.60));
        expect(overlay.tint.a, greaterThanOrEqualTo(0.75));
        expect(card.blurSigmaLogical, greaterThanOrEqualTo(6.0));
        expect(chrome.blurSigmaLogical, greaterThanOrEqualTo(10.0));
        expect(overlay.blurSigmaLogical, greaterThanOrEqualTo(12.0));
        expect(card.optics.strength, isNegative);
        expect(sharpChrome.optics, GlassOptics.none);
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
