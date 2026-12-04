import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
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
    tier: AppGlassQuality.hostTierFor(style),
    resolution: AppGlassQuality.hostResolutionFor(style),
    shadowFilter: style == AppSurfaceStyle.liquidAurora ? ShadowFilter() : null,
    adaptive: style == AppSurfaceStyle.liquidAurora ? const GlassAdaptive() : null,
    dropMotion: const GlassDropMotion(),
    press: const GlassPress(),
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
  group('Liquid Glass optical surfaces (g1455)', () {
    testWidgets(
      'is always High quality in Liquid Glass and never on for Modern Glass',
      (tester) async {
        for (final style in [
          AppSurfaceStyle.modernGlass,
          AppSurfaceStyle.liquidAurora,
        ]) {
          AppGlassQuality? quality;
          await tester.pumpWidget(
            _app(
              style,
              Builder(
                key: ValueKey(style),
                builder: (context) {
                  quality = AppGlassQuality.resolve(context);
                  return const SizedBox();
                },
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            quality!.enableLiquidShader,
            style == AppSurfaceStyle.liquidAurora,
            reason: style.name,
          );
        }
      },
    );

    testWidgets(
      'cards render uniformly through GlassSurface with zero scroll fallbacks',
      (tester) async {
        await tester.pumpWidget(
          _app(
            AppSurfaceStyle.liquidAurora,
            themeMode: ThemeMode.dark,
            AppGlassBackdrop(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: ListView.builder(
                  itemCount: 12,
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
        expect(find.byType(GlassSurface), findsWidgets);
      },
    );

    testWidgets('glass inside glass avoids stacking GlassSurface', (
      tester,
    ) async {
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

    testWidgets(
      'pill AppChip inside AppCard never renders a circular shape behind text',
      (tester) async {
        await tester.pumpWidget(
          _app(
            AppSurfaceStyle.liquidAurora,
            themeMode: ThemeMode.dark,
            AppGlassBackdrop(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: AppCard(
                  child: Row(
                    children: [
                      AppChip(
                        label: 'With Design(s)',
                        selected: true,
                        onSelected: (_) {},
                      ),
                      const SizedBox(width: 8),
                      AppChip(
                        label: 'Colour-Only (No Design)',
                        selected: false,
                        onSelected: (_) {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final chipGlass = tester
            .widgetList<AppLiquidGlass>(
              find.descendant(
                of: find.byType(AppChip),
                matching: find.byType(AppLiquidGlass),
              ),
            )
            .toList();
        expect(chipGlass, hasLength(2));
        expect(chipGlass.every((w) => w.isCapsule && !w.oval), isTrue);

        final decoratedBoxes = tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(AppChip),
            matching: find.byType(DecoratedBox),
          ),
        );
        for (final box in decoratedBoxes) {
          final dec = box.decoration;
          if (dec is BoxDecoration) {
            expect(dec.shape, isNot(BoxShape.circle));
          }
        }
      },
    );

    testWidgets('controls render through g1455 when enabled', (tester) async {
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

    testWidgets('collapsible Liquid Glass scaffold renders soft GlassScrollEdge', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          AppSurfaceStyle.liquidAurora,
          const AppScaffold(
            title: 'Lots',
            scrollMode: AppScrollMode.collapsible,
            slivers: [
              SliverToBoxAdapter(child: AppCard(child: Text('Lot 1'))),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(GlassScrollEdge), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Floating tab bar & responsive viewports', () {
    for (final style in [
      AppSurfaceStyle.liquidAurora,
      AppSurfaceStyle.modernGlass,
    ]) {
      testWidgets(
        'keeps every tab and More tappable (${style.name})',
        (tester) async {
          final selected = <int>[];
          var moreTaps = 0;
          await tester.pumpWidget(
            _navShell(
              style: style,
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
            style == AppSurfaceStyle.liquidAurora
                ? findsOneWidget
                : findsNothing,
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
