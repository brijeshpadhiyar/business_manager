import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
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

    test('bars and sheets get more frost than cards', () {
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
      expect(chrome.tintAmount, greaterThan(card.tintAmount));
      expect(overlay.tintAmount, greaterThan(chrome.tintAmount));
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
    testWidgets('cards render through LiquidGlass when Liquid Glass is on', (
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
      expect(find.byType(LiquidGlassLayer), findsWidgets);
      expect(find.byType(LiquidGlass), findsNWidgets(2));
    });

    testWidgets(
      'scrolling list rows use painted glass so a layer never exceeds 16 shapes',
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
        expect(find.byType(LiquidGlass), findsNothing);
      },
    );

    testWidgets('a list item stays painted glass even outside a scroll view', (
      tester,
    ) async {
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

      expect(find.byType(LiquidGlass), findsNothing);
    });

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
      expect(find.byType(LiquidGlass), findsOneWidget);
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

      expect(find.byType(LiquidGlass), findsNothing);
      expect(find.byType(LiquidGlassLayer), findsNothing);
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
              matching: find.byType(LiquidGlass),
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
