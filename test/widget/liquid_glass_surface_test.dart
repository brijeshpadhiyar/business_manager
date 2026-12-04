import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/theme/glass_performance_cubit.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g1455/g1455.dart';
import 'package:material_ui/material_ui.dart';

const _destinations = [
  ResponsiveNavDestination(label: 'Home', icon: Icons.home_outlined),
  ResponsiveNavDestination(label: 'Lots', icon: Icons.inventory_2_outlined),
  ResponsiveNavDestination(label: 'Stock', icon: Icons.swap_horiz),
  ResponsiveNavDestination(label: 'Workers', icon: Icons.people_outline),
];

Widget _app(
  AppSurfaceStyle style,
  Widget home, {
  ThemeMode themeMode = ThemeMode.light,
}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  themeMode: themeMode,
  theme: AppTheme.light(surfaceStyle: style),
  darkTheme: AppTheme.dark(surfaceStyle: style),
  builder: (context, child) => GlassHost(
    tier: AppGlassQuality.hostTierFor(
      surfaceStyle: style,
      tier: AppGlassTierScope.of(context),
    ),
    shadowFilter: style == AppSurfaceStyle.liquidAurora ? ShadowFilter() : null,
    child: child!,
  ),
  home: home,
);

Widget _navShell({
  required AppSurfaceStyle style,
  required ValueChanged<int> onSelect,
  required VoidCallback onMore,
  ThemeMode themeMode = ThemeMode.light,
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
    themeMode: themeMode,
  );
}

void main() {
  tearDown(() => AppGlassQuality.debugLiquidShaderOverride = null);

  group('Liquid Glass quality policy (g1455)', () {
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

    test(
      'g1455 finishes scale blur cleanly across roles and brightnesses',
      () {
        for (final brightness in [Brightness.light, Brightness.dark]) {
          final quality = AppGlassQuality(
            style: AppSurfaceStyle.liquidAurora,
            enableBackdropBlur: true,
            enableLiquidShader: true,
            enableMeshCanvas: false,
            chromeBlurSigma: 12,
            cardBlurSigma: 12,
            brightness: brightness,
          );
          final card = quality.finishFor(AppLiquidGlassRole.card);
          final chrome = quality.finishFor(AppLiquidGlassRole.chrome);
          final overlay = quality.finishFor(AppLiquidGlassRole.overlay);
          expect(chrome.blurSigmaLogical, greaterThan(card.blurSigmaLogical));
          expect(
            overlay.blurSigmaLogical,
            greaterThan(chrome.blurSigmaLogical),
          );
          expect(overlay.name, GlassFinish.frosted.name);
          expect(
            card.name,
            brightness == Brightness.dark
                ? GlassFinish.regularDark.name
                : GlassFinish.regularLight.name,
          );
        }
      },
    );

    test('readability fill is thinner than the token so glass shows', () {
      const base = Color(0xF0FFFFFF);
      for (final role in AppLiquidGlassRole.values) {
        final fill = AppGlassQuality.liquidFill(base, role);
        expect(fill.a, lessThan(base.a), reason: role.name);
        expect(fill.a, greaterThan(0), reason: role.name);
      }
    });
  });

  group('Liquid Glass surfaces (g1455)', () {
    testWidgets(
      'focal cards render through GlassSurface when Liquid Glass is on',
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
        expect(find.byType(GlassSurface), findsNWidgets(2));
      },
    );

    testWidgets(
      'scrolling list rows use capture-free translucent panels with zero dark drop shadows',
      (tester) async {
        AppGlassQuality.debugLiquidShaderOverride = true;
        await tester.pumpWidget(
          _app(
            AppSurfaceStyle.liquidAurora,
            themeMode: ThemeMode.dark,
            AppGlassBackdrop(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: ListView.builder(
                  itemCount: 30,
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
        expect(find.byType(GlassSurface), findsNothing);
      },
    );

    testWidgets(
      'standalone list item uses scroll-safe panel with zero GlassSurface readback',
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

        expect(find.text('Row'), findsOneWidget);
        expect(find.byType(GlassSurface), findsNothing);
      },
    );

    testWidgets('glass inside glass avoids stacking GlassSurface', (
      tester,
    ) async {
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
      expect(find.byType(GlassSurface), findsOneWidget);
    });

    testWidgets('controls render through g1455 when enabled', (tester) async {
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
      expect(find.byType(GlassSurface), findsWidgets);
    });

    testWidgets('overlays lift via GlassAbove without overflow', (
      tester,
    ) async {
      AppGlassQuality.debugLiquidShaderOverride = true;
      await tester.pumpWidget(
        _app(
          AppSurfaceStyle.liquidAurora,
          const AppGlassBackdrop(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Column(
                children: [
                  AppLoader(message: 'Loading...'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(GlassAbove), findsWidgets);
      expect(find.byType(GlassSurface), findsWidgets);
      expect(tester.takeException(), isNull);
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

      expect(find.byType(GlassSurface), findsNothing);
      expect(find.byType(GlassAbove), findsNothing);
      expect(
        tester
            .widgetList<BackdropFilter>(find.byType(BackdropFilter))
            .where((f) => f.enabled),
        isEmpty,
      );
    });
  });

  group('Floating Liquid Glass tab bar & responsive viewports', () {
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
              matching: find.byType(GlassSurface),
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

    for (final size in [
      const Size(360, 800),
      const Size(768, 1024),
      const Size(1440, 900),
    ]) {
      testWidgets(
        'renders AppDataTable + AppCollapsibleFilters without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          AppGlassQuality.debugLiquidShaderOverride = true;
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            _app(
              AppSurfaceStyle.liquidAurora,
              themeMode: ThemeMode.dark,
              AppGlassBackdrop(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  body: ListView(
                    children: [
                      const AppCollapsibleFilters(
                        activeCount: 1,
                        child: Text('Filters row'),
                      ),
                      AppDataTable<String>(
                        columns: const [
                          AppDataColumn(label: 'Lot'),
                          AppDataColumn(label: 'Qty', numeric: true),
                        ],
                        items: const ['Lot 1', 'Lot 2'],
                        cellsBuilder: (item) => [
                          Text(item),
                          const Text('100 pcs'),
                        ],
                        mobileCardBuilder: (_, item) => Text(item),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
