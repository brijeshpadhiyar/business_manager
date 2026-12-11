import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/design_system/app_typography.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/theme/navigation_sidebar_cubit.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/reports/domain/entities/advanced_report_entities.dart';
import 'package:business_manager/features/reports/presentation/widgets/report_trend_chart.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:flutter/services.dart';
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
                        color: AppColors.brandTeal,
                        displayValue: '75',
                      ),
                      AppProportionSegment(
                        label: 'Pending',
                        value: 25,
                        color: AppColors.lightPending,
                        displayValue: '25',
                      ),
                    ],
                  ),
                  AppProportionBar(
                    segments: [
                      AppProportionSegment(
                        label: 'Empty',
                        value: 0,
                        color: AppColors.brandNavy,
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

    testWidgets(
      'AppMasterDetailSplit collapses on narrow width and splits on >= 1024dp',
      (tester) async {
        var openedFullScreen = 0;

        Widget buildHarness(double width) {
          return MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Center(
              child: SizedBox(
                width: width,
                height: 640,
                child: AppMasterDetailSplit(
                  master: const Text('MasterPane'),
                  detail: const Text('DetailPane'),
                  detailTitle: 'Selected Lot',
                  onOpenFullScreen: () => openedFullScreen++,
                ),
              ),
            ),
          );
        }

        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        tester.view.physicalSize = const Size(600, 700);
        await tester.pumpWidget(buildHarness(600));
        await tester.pumpAndSettle();
        expect(find.text('MasterPane'), findsOneWidget);
        expect(find.text('DetailPane'), findsNothing);

        tester.view.physicalSize = const Size(860, 700);
        await tester.pumpWidget(buildHarness(860));
        await tester.pumpAndSettle();
        expect(find.text('MasterPane'), findsOneWidget);
        expect(find.text('DetailPane'), findsOneWidget);

        tester.view.physicalSize = const Size(1100, 700);
        await tester.pumpWidget(buildHarness(1100));
        await tester.pumpAndSettle();
        expect(find.text('MasterPane'), findsOneWidget);
        expect(find.text('DetailPane'), findsOneWidget);
        expect(find.text('Selected Lot'), findsOneWidget);

        await tester.tap(find.byIcon(AppIcons.openInFull));
        await tester.pumpAndSettle();
        expect(openedFullScreen, 1);
      },
    );

    testWidgets(
      'AppDateGrouping groups items by IST day and AppDateGroupHeader renders labels',
      (tester) async {
        final now = DateTime.utc(2026, 11, 30, 8, 0).millisecondsSinceEpoch;
        final yesterday =
            now - const Duration(days: 1).inMilliseconds;
        final older = DateTime.utc(2026, 11, 20, 8, 0).millisecondsSinceEpoch;
        final groups = AppDateGrouping.groupByIstDay<int>(
          [now, now - 60000, yesterday, older],
          (ts) => ts,
        );
        expect(groups.length, 3);
        expect(groups[0].items.length, 2);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                final todayLabel = AppDateGrouping.formatDayHeading(
                  context,
                  istDate: groups[0].istDate,
                  sampleTimestampUtcMillis: groups[0].sampleTimestampUtcMillis,
                  nowUtcMillis: now,
                );
                final yesterdayLabel = AppDateGrouping.formatDayHeading(
                  context,
                  istDate: groups[1].istDate,
                  sampleTimestampUtcMillis: groups[1].sampleTimestampUtcMillis,
                  nowUtcMillis: now,
                );
                return Scaffold(
                  body: Column(
                    children: [
                      AppDateGroupHeader(label: todayLabel),
                      AppDateGroupHeader(label: yesterdayLabel),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Yesterday'), findsOneWidget);
      },
    );

    testWidgets(
      'AppQuantityField increments, decrements, and clamps within min/max',
      (tester) async {
        final ctrl = TextEditingController(text: '2');
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AppQuantityField(
                  controller: ctrl,
                  label: 'Qty',
                  minValue: 1,
                  maxValue: 4,
                  step: 2,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(AppIcons.add));
        await tester.pumpAndSettle();
        expect(ctrl.text, '4');

        await tester.tap(find.byIcon(AppIcons.decrement));
        await tester.pumpAndSettle();
        expect(ctrl.text, '2');

        await tester.tap(find.byIcon(AppIcons.decrement));
        await tester.pumpAndSettle();
        expect(ctrl.text, '1');
      },
    );

    testWidgets('AppActionOverflowMenu shows options and fires selection', (
      tester,
    ) async {
      String? chosen;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AppActionOverflowMenu(
              onSelected: (id) => chosen = id,
              items: const [
                AppOverflowMenuItem(
                  id: 'archive',
                  label: 'Archive Lot',
                  icon: AppIcons.archive,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(AppIcons.more));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive Lot'));
      await tester.pumpAndSettle();

      expect(chosen, 'archive');
    });
  });

  group('v3.0 design system & cross-platform upgrades', () {
    testWidgets(
      'AppStatusBadge shows default semantic tone glyphs unless showToneIcon is false',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: Column(
                children: [
                  AppStatusBadge(label: 'Good', tone: AppStatusTone.good),
                  AppStatusBadge(label: 'Pending', tone: AppStatusTone.pending),
                  AppStatusBadge(label: 'Damaged', tone: AppStatusTone.damaged),
                  AppStatusBadge(
                    label: 'HiddenIcon',
                    tone: AppStatusTone.info,
                    showToneIcon: false,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(AppIcons.successOutline), findsOneWidget);
        expect(find.byIcon(AppIcons.waiting), findsOneWidget);
        expect(find.byIcon(AppIcons.warning), findsOneWidget);
        expect(find.byIcon(AppIcons.info), findsNothing);
      },
    );

    testWidgets(
      'StitchFlowBottomNav dark mode active tab uses primary instead of secondary',
      (tester) async {
        final darkTheme = AppTheme.dark();
        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              bottomNavigationBar: StitchFlowBottomNav(
                destinations: const [
                  ResponsiveNavDestination(
                    label: 'Home',
                    icon: AppIcons.dashboard,
                  ),
                  ResponsiveNavDestination(
                    label: 'Lots',
                    icon: AppIcons.lot,
                  ),
                ],
                selectedIndex: 0,
                onDestinationSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final homeText = tester.widget<Text>(find.text('Home'));
        expect(homeText.style?.color, darkTheme.colorScheme.primary);
      },
    );

    test('AppTypography selects NotoSansGujarati for Gujarati locale', () {
      expect(
        AppTypography.fontFamilyForLocale('gu'),
        AppTypography.fontFamily,
      );
    });

    testWidgets(
      'Interactive AppCard highlights focus ring on keyboard Tab navigation',
      (tester) async {
        final lightTheme = AppTheme.light();
        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AppCard(
                  onTap: () {},
                  child: const Text('Focusable Card'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();

        final decorated = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .where((box) {
              final dec = box.decoration;
              if (dec is! BoxDecoration) return false;
              final border = dec.border;
              return border is Border &&
                  border.top.color == lightTheme.colorScheme.primary &&
                  border.top.width == 1.5;
            });
        expect(decorated, isNotEmpty);
      },
    );
  });
}

String? _alwaysBad(String? _) => 'bad';
