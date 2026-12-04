import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

const _destinations = [
  ResponsiveNavDestination(label: 'Home', icon: Icons.home_outlined),
  ResponsiveNavDestination(label: 'Lots', icon: Icons.inventory_2_outlined),
  ResponsiveNavDestination(label: 'Stock', icon: Icons.swap_horiz),
  ResponsiveNavDestination(label: 'Workers', icon: Icons.people_outline),
];

Widget _app(AppSurfaceStyle style, Widget home) => MaterialApp(
  theme: AppTheme.light(surfaceStyle: style),
  darkTheme: AppTheme.dark(surfaceStyle: style),
  home: home,
);

Widget _navShell({
  required AppSurfaceStyle style,
  required ValueChanged<int> onSelect,
  required VoidCallback onMore,
}) {
  return _app(
    style,
    AppGlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: const SizedBox.expand(),
        bottomNavigationBar: StitchFlowBottomNav(
          destinations: _destinations,
          selectedIndex: 1,
          onDestinationSelected: onSelect,
          showMoreButton: true,
          onMorePressed: onMore,
        ),
      ),
    ),
  );
}

void main() {
  tearDown(() => AppGlassQuality.debugLiquidShaderOverride = null);

  group('Liquid Glass quality policy', () {
    testWidgets('stays off under the test binding unless forced', (
      tester,
    ) async {
      AppGlassQuality? quality;
      await tester.pumpWidget(
        _app(
          AppSurfaceStyle.liquidAurora,
          Builder(
            builder: (context) {
              quality = AppGlassQuality.resolve(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(quality!.enableLiquidShader, isFalse);
      expect(quality!.enableBackdropBlur, isTrue);
    });

    testWidgets('is never on for Classic Solid or Modern Glass', (
      tester,
    ) async {
      AppGlassQuality.debugLiquidShaderOverride = true;
      for (final style in [
        AppSurfaceStyle.classicSolid,
        AppSurfaceStyle.modernGlass,
      ]) {
        AppGlassQuality? quality;
        await tester.pumpWidget(
          _app(
            style,
            Builder(
              builder: (context) {
                quality = AppGlassQuality.resolve(context);
                return const SizedBox();
              },
            ),
          ),
        );
        expect(quality!.enableLiquidShader, isFalse, reason: style.name);
      }
    });

    test('bars and sheets get more frost and blur than cards without dark shading', () {
      const quality = AppGlassQuality(
        style: AppSurfaceStyle.liquidAurora,
        enableBackdropBlur: true,
        enableLiquidShader: true,
        enableMeshCanvas: false,
        chromeBlurSigma: 14,
        cardBlurSigma: 14,
      );
      final card = quality.liquidSettings(AppLiquidGlassRole.card);
      final chrome = quality.liquidSettings(AppLiquidGlassRole.chrome);
      final overlay = quality.liquidSettings(AppLiquidGlassRole.overlay);
      expect(chrome.frostOpacity, greaterThan(card.frostOpacity));
      expect(overlay.frostOpacity, greaterThan(chrome.frostOpacity));
      expect(chrome.blur, greaterThan(card.blur));
      expect(overlay.blur, greaterThan(chrome.blur));
      expect(card.rimShade, 0);
      expect(card.bodyShade, 0);
      expect(card.shadow, isEmpty);
      expect(chrome.rimShade, 0);
      expect(overlay.rimShade, 0);
    });

    test('readability fill is thinner than the token so glass shows', () {
      const base = Color(0xF0FFFFFF);
      for (final role in AppLiquidGlassRole.values) {
        final fill = AppGlassQuality.liquidFill(base, role);
        expect(fill.a, lessThan(base.a), reason: role.name);
        expect(fill.a, greaterThan(0), reason: role.name);
      }
    });
  });

  group('Liquid Glass surfaces', () {
    testWidgets(
      'cards render through AdaptiveGlass at premium quality when Liquid Glass is on',
      (tester) async {
        AppGlassQuality.debugLiquidShaderOverride = true;
        await tester.pumpWidget(
          _app(
            AppSurfaceStyle.liquidAurora,
            AppGlassBackdrop(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: Column(
                  children: [
                    AppCard(onTap: () {}, child: const Text('Glass card')),
                    const AppCard(
                      glassStyle: AppGlassStyle.full,
                      child: Text('Hero card'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Glass card'), findsOneWidget);
        expect(find.text('Hero card'), findsOneWidget);
        final adaptiveWidgets = tester
            .widgetList<AdaptiveGlass>(find.byType(AdaptiveGlass))
            .toList();
        expect(adaptiveWidgets, hasLength(2));
        expect(
          adaptiveWidgets.every((w) => w.quality == GlassQuality.premium),
          isTrue,
        );
      },
    );

    testWidgets(
      'scrolling list rows use scroll-safe standard shader with zero card shadows',
      (tester) async {
        AppGlassQuality.debugLiquidShaderOverride = true;
        await tester.pumpWidget(
          _app(
            AppSurfaceStyle.liquidAurora,
            AppGlassBackdrop(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: ListView.builder(
                  itemCount: 40,
                  itemBuilder: (_, i) => i.isEven
                      ? AppCard.listItem(child: Text('Row $i'))
                      : AppCard(child: Text('Row $i')),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Row 0'), findsOneWidget);
        final adaptiveWidgets = tester
            .widgetList<AdaptiveGlass>(find.byType(AdaptiveGlass))
            .toList();
        expect(adaptiveWidgets, isNotEmpty);
        expect(
          adaptiveWidgets.every(
            (w) =>
                w.quality == GlassQuality.standard &&
                !w.useOwnLayer &&
                (w.settings.shadow == null || w.settings.shadow!.isEmpty),
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'standalone list item uses scroll-safe standard shader with zero card shadow',
      (tester) async {
        AppGlassQuality.debugLiquidShaderOverride = true;
        await tester.pumpWidget(
          _app(
            AppSurfaceStyle.liquidAurora,
            const AppGlassBackdrop(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: AppCard.listItem(child: Text('Row')),
              ),
            ),
          ),
        );
        await tester.pump();

        final widget = tester.widget<AdaptiveGlass>(find.byType(AdaptiveGlass));
        expect(widget.quality, GlassQuality.standard);
        expect(widget.useOwnLayer, isFalse);
      },
    );

    testWidgets('glass inside glass is drawn as a plain fill', (tester) async {
      AppGlassQuality.debugLiquidShaderOverride = true;
      await tester.pumpWidget(
        _app(
          AppSurfaceStyle.liquidAurora,
          const AppGlassBackdrop(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: AppCard(child: AppCard(child: Text('Nested'))),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Nested'), findsOneWidget);
      expect(find.byType(AdaptiveGlass), findsOneWidget);
    });

    testWidgets('controls render through liquid_glass_widgets when enabled', (
      tester,
    ) async {
      AppGlassQuality.debugLiquidShaderOverride = true;
      await tester.pumpWidget(
        _app(
          AppSurfaceStyle.liquidAurora,
          AppGlassBackdrop(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Column(
                children: [
                  AppButton(label: 'Save', onPressed: () {}),
                  AppSwitch(
                    label: 'Enable',
                    value: true,
                    onChanged: (_) {},
                  ),
                  AppChip(
                    label: 'Filter',
                    selected: true,
                    onSelected: (_) {},
                  ),
                  const AppTextField(label: 'Name'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(GlassSwitch), findsOneWidget);
      expect(find.byType(GlassToggle), findsOneWidget);
      expect(find.byType(AdaptiveGlass), findsWidgets);
    });

    testWidgets('Classic Solid draws no glass at all', (tester) async {
      await tester.pumpWidget(
        _app(
          AppSurfaceStyle.classicSolid,
          const AppGlassBackdrop(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: AppCard(child: Text('Solid')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AdaptiveGlass), findsNothing);
      expect(find.byType(AdaptiveLiquidGlassLayer), findsNothing);
      expect(
        tester
            .widgetList<BackdropFilter>(find.byType(BackdropFilter))
            .where((f) => f.enabled),
        isEmpty,
      );
    });
  });

  group('Floating Liquid Glass tab bar', () {
    for (final liquid in [true, false]) {
      testWidgets(
        'keeps every tab and More tappable (Liquid Glass ${liquid ? 'on' : 'off'})',
        (tester) async {
          AppGlassQuality.debugLiquidShaderOverride = liquid;
          final selected = <int>[];
          var moreTaps = 0;
          await tester.pumpWidget(
            _navShell(
              style: AppSurfaceStyle.liquidAurora,
              onSelect: selected.add,
              onMore: () => moreTaps++,
            ),
          );
          await tester.pump();

          for (final d in _destinations) {
            expect(find.text(d.label), findsOneWidget);
          }
          expect(find.text('More'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(StitchFlowBottomNav),
              matching: find.byType(AdaptiveGlass),
            ),
            liquid ? findsOneWidget : findsNothing,
          );

          await tester.tap(find.text('Workers'));
          await tester.tap(find.text('Home'));
          await tester.tap(find.text('More'));
          await tester.pump(const Duration(milliseconds: 400));

          expect(selected, [3, 0]);
          expect(moreTaps, 1);
        },
      );
    }
  });
}
