import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/router/route_settle.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Records when its "load" ran, relative to the route animation.
final class _LoadProbe extends StatefulWidget {
  const _LoadProbe({required this.onLoad});

  final void Function(AnimationStatus? routeStatus) onLoad;

  @override
  State<_LoadProbe> createState() => _LoadProbeState();
}

final class _LoadProbeState extends State<_LoadProbe> {
  @override
  void initState() {
    super.initState();
    waitForRouteSettled(context).then((_) {
      if (mounted) widget.onLoad(ModalRoute.of(context)?.animation?.status);
    });
  }

  @override
  Widget build(BuildContext context) => const Text('Detail');
}

void main() {
  group('Fast page transition', () {
    testWidgets('pushed page is fully shown after 260 ms on Android', (
      tester,
    ) async {
      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          theme: AppTheme.light(),
          home: const Text('Home'),
        ),
      );
      navKey.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Text('Detail')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 131));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('Detail'), findsOneWidget);

      // The page underneath never moves: no transform above "Home".
      final homeTransforms = find.ancestor(
        of: find.text('Home', skipOffstage: false),
        matching: find.byType(SlideTransition),
      );
      expect(homeTransforms, findsNothing);
    });
  });

  group('Loading after the page arrives', () {
    testWidgets('waitForRouteSettled waits for the push animation', (
      tester,
    ) async {
      final loads = <AnimationStatus?>[];
      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          theme: AppTheme.light(),
          home: const Text('Home'),
        ),
      );
      navKey.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => _LoadProbe(onLoad: loads.add)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(loads, isEmpty, reason: 'must not load mid-transition');

      await tester.pumpAndSettle();
      expect(loads, [AnimationStatus.completed]);
    });

    testWidgets('pushThenSettle returns only after the pop animation', (
      tester,
    ) async {
      var reloaded = false;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => TextButton(
              onPressed: () async {
                await pushThenSettle<void>(context, '/detail');
                reloaded = true;
              },
              child: const Text('Open'),
            ),
          ),
          GoRoute(path: '/detail', builder: (_, _) => const Text('Detail')),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Detail'), findsOneWidget);

      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(reloaded, isFalse, reason: 'reload must wait for the pop');

      await tester.pumpAndSettle();
      expect(reloaded, isTrue);
    });
  });

  group('Modal sheets keep full glass clarity without delayed blur fallbacks', () {
    testWidgets('bottom sheet blurs cleanly on Modern Frosted Glass without delayed pop-in', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(surfaceStyle: AppSurfaceStyle.modernGlass),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => AppBottomSheet.show<void>(
                  context,
                  title: 'Sheet',
                  builder: (_) => const Text('Sheet body'),
                ),
                child: const Text('Open sheet'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      bool sheetBlurs() => tester
          .widgetList<BackdropFilter>(
            find.ancestor(
              of: find.text('Sheet body'),
              matching: find.byType(BackdropFilter),
            ),
          )
          .any((f) => f.enabled);

      expect(sheetBlurs(), isTrue);
      await tester.pumpAndSettle();
      expect(sheetBlurs(), isTrue);
    });
  });
}
