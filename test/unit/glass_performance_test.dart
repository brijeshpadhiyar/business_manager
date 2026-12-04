import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/services/glass_frame_monitor.dart';
import 'package:business_manager/core/theme/glass_performance_cubit.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GlassPerformanceCubit', () {
    test('defaults to Auto with the device tier', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = GlassPerformanceCubit(prefs, deviceTier: AppGlassTier.high);
      expect(cubit.state.preference, AppGlassPerformance.auto);
      expect(cubit.state.effectiveTier, AppGlassTier.high);
    });

    test('Auto only steps down and remembers the lowered tier', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = GlassPerformanceCubit(prefs, deviceTier: AppGlassTier.high);

      expect(await cubit.lowerAutoTier(), isTrue);
      expect(cubit.state.effectiveTier, AppGlassTier.balanced);
      expect(await cubit.lowerAutoTier(), isTrue);
      expect(await cubit.lowerAutoTier(), isFalse);
      expect(cubit.state.effectiveTier, AppGlassTier.performance);

      final restored = GlassPerformanceCubit(
        prefs,
        deviceTier: AppGlassTier.high,
      );
      expect(restored.state.autoTier, AppGlassTier.performance);
    });

    test('a manual choice wins and is never lowered automatically', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = GlassPerformanceCubit(prefs, deviceTier: AppGlassTier.high);
      await cubit.setPreference(AppGlassPerformance.high);
      expect(await cubit.lowerAutoTier(), isFalse);
      expect(cubit.state.effectiveTier, AppGlassTier.high);
      expect(
        GlassPerformanceCubit(prefs).state.preference,
        AppGlassPerformance.high,
      );
    });
  });

  group('SlowFrameDetector', () {
    const budget = Duration(microseconds: 8333); // 120Hz
    const fast = Duration(milliseconds: 4);
    const slow = Duration(milliseconds: 14);

    test('reports a batch with too many slow frames', () {
      final detector = SlowFrameDetector(budget: budget, batchSize: 100);
      final builds = List.filled(100, fast);
      final rasters = [...List.filled(80, fast), ...List.filled(20, slow)];
      expect(detector.add(builds, rasters), isTrue);
    });

    test('ignores a few slow frames and incomplete batches', () {
      final detector = SlowFrameDetector(budget: budget, batchSize: 100);
      final rasters = [...List.filled(95, fast), ...List.filled(5, slow)];
      expect(detector.add(List.filled(100, fast), rasters), isFalse);
      expect(
        detector.add(List.filled(50, slow), List.filled(50, slow)),
        isFalse,
      );
    });
  });

  group('Glass tiers', () {
    Future<AppGlassQuality> resolveAt(
      WidgetTester tester,
      AppSurfaceStyle style,
      AppGlassTier tier,
    ) async {
      late AppGlassQuality quality;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(surfaceStyle: style),
          home: AppGlassTierScope(
            tier: tier,
            child: Builder(
              builder: (context) {
                quality = AppGlassQuality.resolve(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      return quality;
    }

    tearDown(() => AppGlassQuality.debugLiquidShaderOverride = null);

    testWidgets('Balanced keeps a light chrome blur and drops card blur', (
      tester,
    ) async {
      final q = await resolveAt(
        tester,
        AppSurfaceStyle.modernGlass,
        AppGlassTier.balanced,
      );
      expect(q.enableBackdropBlur, isTrue);
      expect(q.chromeBlurSigma, 8);
      expect(q.cardBlurSigma, 0);
    });

    testWidgets(
      'Balanced Liquid keeps liquid shader content at standard quality',
      (tester) async {
        AppGlassQuality.debugLiquidShaderOverride = true;
        final q = await resolveAt(
          tester,
          AppSurfaceStyle.liquidAurora,
          AppGlassTier.balanced,
        );
        expect(q.enableLiquidShader, isTrue);
        expect(q.enableLiquidContent, isTrue);
        expect(q.glassQuality, GlassQuality.standard);
        expect(
          q.glassQualityFor(role: AppLiquidGlassRole.card, isScrollable: true),
          GlassQuality.standard,
        );
      },
    );

    testWidgets(
      'High Liquid uses premium on chrome/static cards and standard on scrollable cards',
      (tester) async {
        AppGlassQuality.debugLiquidShaderOverride = true;
        final q = await resolveAt(
          tester,
          AppSurfaceStyle.liquidAurora,
          AppGlassTier.high,
        );
        expect(
          q.glassQualityFor(role: AppLiquidGlassRole.chrome),
          GlassQuality.premium,
        );
        expect(
          q.glassQualityFor(role: AppLiquidGlassRole.overlay),
          GlassQuality.premium,
        );
        expect(
          q.glassQualityFor(role: AppLiquidGlassRole.card, isScrollable: false),
          GlassQuality.premium,
        );
        expect(
          q.glassQualityFor(role: AppLiquidGlassRole.card, isScrollable: true),
          GlassQuality.standard,
        );
      },
    );

    testWidgets(
      'Auto in Liquid Glass stays at high tier without silent downgrade',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final cubit = GlassPerformanceCubit(
          prefs,
          deviceTier: AppGlassTier.balanced,
        );
        expect(
          cubit.state.effectiveTierFor(AppSurfaceStyle.liquidAurora),
          AppGlassTier.high,
        );
        expect(
          cubit.state.effectiveTierFor(AppSurfaceStyle.modernGlass),
          AppGlassTier.balanced,
        );
        await cubit.setPreference(AppGlassPerformance.balanced);
        expect(
          cubit.state.effectiveTierFor(AppSurfaceStyle.liquidAurora),
          AppGlassTier.balanced,
        );
      },
    );

    testWidgets('Performance turns off every blur and shader', (tester) async {
      AppGlassQuality.debugLiquidShaderOverride = true;
      final q = await resolveAt(
        tester,
        AppSurfaceStyle.liquidAurora,
        AppGlassTier.performance,
      );
      expect(q.enableBackdropBlur, isFalse);
      expect(q.enableLiquidShader, isFalse);
      expect(q.chromeBlurSigma, 0);
    });

    testWidgets(
      'Performance tier renders a hero card and app bar with no blur',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(surfaceStyle: AppSurfaceStyle.modernGlass),
            builder: (context, child) => AppGlassTierScope(
              tier: AppGlassTier.performance,
              child: child!,
            ),
            home: const AppScaffold(
              title: 'Dashboard',
              body: AppCard(
                glassStyle: AppGlassStyle.full,
                blurSigma: 12,
                child: Text('Hero'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hero'), findsOneWidget);
        final active = tester
            .widgetList<BackdropFilter>(find.byType(BackdropFilter))
            .where((f) => f.enabled);
        expect(active, isEmpty);
      },
    );
  });
}
