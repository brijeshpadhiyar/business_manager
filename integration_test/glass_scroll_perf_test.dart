// Glass scroll benchmark. Measures real frame build/raster times while a
// collapsible glass list scrolls in Modern Frosted Glass and Liquid Glass.
//
// Run on a real device in profile mode (debug numbers are meaningless):
//   flutter drive --profile --flavor dev \
//     --driver=test_driver/perf_driver.dart \
//     --target=integration_test/glass_scroll_perf_test.dart
//
// Results land in build/glass_scroll_*.json. At 120Hz the
// frame budget is 8.3 ms: compare `90th_percentile_frame_rasterizer_time_millis`
// and `missed_frame_rasterizer_budget_count` between runs.
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g1455/g1455.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _benchmarkApp(AppSurfaceStyle style) {
  return MaterialApp(
    theme: AppTheme.light(surfaceStyle: style),
    builder: (context, child) => GlassHost(
      tier: AppGlassQuality.hostTierFor(style),
      resolution: AppGlassQuality.hostResolutionFor(style),
      shadowFilter: style == AppSurfaceStyle.liquidAurora
          ? ShadowFilter()
          : null,
      child: child!,
    ),
    home: AppScaffold(
      scrollMode: AppScrollMode.collapsible,
      header: const AppCollapsibleHeader(
        title: 'Lots',
        subtitle: 'Glass scroll benchmark',
      ),
      slivers: [
        SliverList.builder(
          itemCount: 300,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: AppCard.listItem(
              onTap: () {},
              child: Row(
                children: [
                  const Icon(Icons.inventory_2_outlined),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Lot #$i · Shirt · 120 pcs')),
                  Text('₹${(i * 137) % 9000}'),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final cases = <(String, AppSurfaceStyle)>[
    ('modern_glass', AppSurfaceStyle.modernGlass),
    ('liquid_glass', AppSurfaceStyle.liquidAurora),
  ];

  for (final (name, style) in cases) {
    testWidgets('glass scroll: $name', (tester) async {
      await tester.pumpWidget(_benchmarkApp(style));
      await tester.pumpAndSettle();
      final list = find.byType(CustomScrollView);

      await binding.watchPerformance(() async {
        for (var i = 0; i < 4; i++) {
          await tester.fling(list, const Offset(0, -900), 2400);
          await tester.pumpAndSettle();
        }
        for (var i = 0; i < 4; i++) {
          await tester.fling(list, const Offset(0, 900), 2400);
          await tester.pumpAndSettle();
        }
      }, reportKey: 'glass_scroll_$name');
    });
  }
}
