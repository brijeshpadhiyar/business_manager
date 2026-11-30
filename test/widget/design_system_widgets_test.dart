import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/theme/navigation_sidebar_cubit.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/reports/domain/entities/advanced_report_entities.dart';
import 'package:business_manager/features/reports/presentation/widgets/report_trend_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
  });

  group('AppButton states', () {
    testWidgets('handles enabled tap, disabled state, and loading state', (
      tester,
    ) async {
      int taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                AppButton(label: 'Active', onPressed: () => taps++),
                const AppButton(label: 'Disabled', onPressed: null),
                AppButton(
                  label: 'Loading',
                  isLoading: true,
                  onPressed: () => taps++,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Active'));
      expect(taps, 1);

      await tester.tap(find.text('Disabled'));
      expect(taps, 1);

      await tester.tap(find.text('Loading'));
      expect(taps, 1);
      expect(find.byType(AppSpinner), findsOneWidget);
    });
  });

  group('AppTextField validation', () {
    testWidgets('displays validation error when submitted empty', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Form(
              key: formKey,
              child: Column(
                children: [
                  AppTextField(
                    label: 'Reference Name',
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Required field' : null,
                  ),
                  AppButton(
                    label: 'Submit',
                    onPressed: () => formKey.currentState!.validate(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Submit'));
      await tester.pump();

      expect(find.text('Required field'), findsOneWidget);
    });

    testWidgets('validates live while typing, before any Save', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Form(
              child: Column(
                children: [
                  AppTextField(
                    label: 'Qty',
                    validator: (v) =>
                        (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Enter qty',
                  ),
                  const AppTextField(label: 'Untouched', validator: _alwaysBad),
                ],
              ),
            ),
          ),
        ),
      );

      // Nothing shows before the user interacts.
      expect(find.text('Enter qty'), findsNothing);

      await tester.enterText(find.byType(TextFormField).first, '0');
      await tester.pump();
      expect(find.text('Enter qty'), findsOneWidget);
      // Fields the user has not touched stay quiet.
      expect(find.text('bad'), findsNothing);

      await tester.enterText(find.byType(TextFormField).first, '12');
      await tester.pump();
      expect(find.text('Enter qty'), findsNothing);
    });
  });

  group('ResponsiveNavigation breakpoints', () {
    Widget buildNav(Size size) {
      return MediaQuery(
        data: MediaQueryData(size: size),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: ResponsiveNavigation(
            title: 'Business Manager',
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            destinations: const [
              ResponsiveNavDestination(label: 'Tab 1', icon: Icons.home),
              ResponsiveNavDestination(label: 'Tab 2', icon: Icons.list),
            ],
            body: const Center(child: Text('Body')),
          ),
        ),
      );
    }

    testWidgets('uses StitchFlowBottomNav on mobile (< 600dp)', (tester) async {
      await tester.pumpWidget(buildNav(const Size(360, 800)));
      expect(find.byType(StitchFlowBottomNav), findsOneWidget);
      expect(find.byType(StitchFlowSideNav), findsNothing);
    });

    testWidgets('uses compact StitchFlowSideNav rail on tablet (600..1023dp)', (
      tester,
    ) async {
      await tester.pumpWidget(buildNav(const Size(768, 1024)));
      final sideNav = tester.widget<StitchFlowSideNav>(
        find.byType(StitchFlowSideNav),
      );
      expect(sideNav.mode, SidebarMode.compactRail);
      expect(find.byType(StitchFlowBottomNav), findsNothing);
    });

    testWidgets('uses expanded StitchFlowSideNav on desktop (>= 1024dp)', (
      tester,
    ) async {
      await tester.pumpWidget(buildNav(const Size(1280, 800)));
      final sideNav = tester.widget<StitchFlowSideNav>(
        find.byType(StitchFlowSideNav),
      );
      expect(sideNav.mode, SidebarMode.expanded);
      expect(find.byType(StitchFlowBottomNav), findsNothing);
    });
  });

  group('AppDataTable responsive rendering', () {
    testWidgets('renders mobile cards at 360dp and DataTable at 800dp', (
      tester,
    ) async {
      Widget buildTable(double width) {
        return MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: AppDataTable<String>(
                columns: const [AppDataColumn(label: 'Item')],
                items: const ['Alpha'],
                cellsBuilder: (item) => [AppText(item)],
                mobileCardBuilder: (_, item) => AppText(item),
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildTable(360));
      expect(find.byType(DataTable), findsNothing);
      expect(find.text('Alpha'), findsOneWidget);

      await tester.pumpWidget(buildTable(800));
      expect(find.byType(DataTable), findsOneWidget);
      expect(find.text('Alpha'), findsOneWidget);
    });
  });

  group('v2.1 UI/UX polish components', () {
    testWidgets('AppProportionBar renders segments, legend, and zero-total state', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  AppProportionBar(
                    segments: [
                      AppProportionSegment(
                        label: 'Good',
                        value: 75,
                        color: AppColors.emerald600,
                        displayValue: '75',
                      ),
                      AppProportionSegment(
                        label: 'Pending',
                        value: 25,
                        color: AppColors.saffron500,
                        displayValue: '25',
                      ),
                    ],
                  ),
                  AppProportionBar(
                    segments: [
                      AppProportionSegment(
                        label: 'Empty',
                        value: 0,
                        color: AppColors.indigo600,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Good: 75'), findsOneWidget);
      expect(find.text('Pending: 25'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ReportTrendChart shows interactive tooltip on bucket tap', (
      tester,
    ) async {
      const points = [
        ProductionTrendPoint(
          bucketKey: '2026-11-28',
          label: 'D1',
          issuedQty: 40,
          goodReturnedQty: 30,
          damagedLostQty: 2,
          labourCostPaise: 12000,
        ),
        ProductionTrendPoint(
          bucketKey: '2026-11-29',
          label: 'D2',
          issuedQty: 60,
          goodReturnedQty: 50,
          damagedLostQty: 1,
          labourCostPaise: 18000,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: ReportTrendChart(
                points: points,
                issuedLabel: 'Issued',
                goodReturnedLabel: 'Good',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chartBox = tester.getRect(find.byType(CustomPaint).last);
      // Tap left bucket (D1)
      await tester.tapAt(
        Offset(chartBox.left + 60, chartBox.top + chartBox.height / 2),
      );
      await tester.pumpAndSettle();
      expect(find.text('D1: 40 / 30'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'AppScaffold keeps sticky bottomAction above 300px keyboard without double-wrapping',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 740),
                viewInsets: EdgeInsets.only(bottom: 300),
              ),
              child: AppScaffold(
                title: 'Form',
                bottomAction: AppStickyActionBar(
                  child: AppButton(label: 'Save Entry', onPressed: () {}),
                ),
                body: const Text('Fields'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AppStickyActionBar), findsOneWidget);
        final btnRect = tester.getRect(find.text('Save Entry'));
        // Must sit cleanly above the 300px keyboard (740 - 300 = 440)
        expect(btnRect.bottom, lessThanOrEqualTo(440));
      },
    );
  });
}

String? _alwaysBad(String? _) => 'bad';
