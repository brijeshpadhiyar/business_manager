import 'dart:io';

import 'package:business_manager/app.dart';
import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/locale_cubit.dart';
import 'package:business_manager/core/localization/locale_state.dart';
import 'package:business_manager/core/platform/media_storage_service.dart';
import 'package:business_manager/core/platform/media_storage_service_native.dart';
import 'package:business_manager/core/theme/theme_cubit.dart';
import 'package:business_manager/core/theme/theme_state.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/business_setup_fixture.dart';

void main() {
  late Directory tempDir;
  late AppDatabase testDb;

  setUpAll(() {
    IstDateTimeHelper.initialize();
  });

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('sf_m5_ui_');
    testDb = AppDatabase.forTesting(NativeDatabase.memory());

    final config = AppConfig.dev();
    await configureDependencies(config);

    await getIt.unregister<AppDatabase>();
    getIt.registerSingleton<AppDatabase>(testDb);
    await markBusinessConfigured(testDb);
    await getIt.unregister<MediaStorageService>();
    getIt.registerSingleton<MediaStorageService>(
      NativeMediaStorageService(
        config: config,
        idGenerator: getIt<IdGenerator>(),
        baseDirectoryOverride: tempDir,
      ),
    );
  });

  tearDown(() async {
    await testDb.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
    'creates process & worker, validates forms, assigns process, adds rate, and renders EN/GU + Light/Dark',
    (tester) async {
      final config = AppConfig.dev();
      await tester.pumpWidget(BusinessManagerApp(config: config));
      await tester.pumpAndSettle();

      // 1. Open the Work Stages tab -> verify empty state
      await tester.tap(find.byIcon(AppIcons.process).first);
      await tester.pumpAndSettle();
      expect(find.text('No Work Stages Yet'), findsOneWidget);

      // Open New Work Stage form -> test validation -> create 'Cutting'
      await tester.tap(find.text('New Work Stage').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('This field is required.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Cutting');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AppConfirmChanges.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('Cutting'), findsOneWidget);

      // Work Stages is a primary section, so go straight to the Workers tab
      final workersBtn = find.byIcon(AppIcons.workers).first;
      await tester.ensureVisible(workersBtn);
      await tester.pumpAndSettle();
      await tester.tap(workersBtn);
      await tester.pumpAndSettle();
      expect(find.text('No Workers Yet'), findsOneWidget);

      await tester.tap(find.text('New Worker').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('This field is required.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Hasmukh Bhai');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AppConfirmChanges.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('Hasmukh Bhai'), findsOneWidget);

      // 3. Open Worker Profile Summary -> Manage Assignments -> Assign 'Cutting'
      await tester.tap(find.text('Hasmukh Bhai'));
      await tester.pumpAndSettle();
      expect(find.text('Assigned Work Stages & Current Rates'), findsOneWidget);

      await tester.tap(find.text('Manage Assignments').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Assign Work Stage'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AppConfirmChanges.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('Cutting'), findsOneWidget);

      // 4. Open Rate History -> Add Rate ₹20
      await tester.tap(find.byIcon(AppIcons.pieceRate));
      await tester.pumpAndSettle();
      expect(find.text('No Rates Configured'), findsOneWidget);

      await tester.tap(find.text('Add Rate').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '20');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AppConfirmChanges.confirmKey));
      await tester.pumpAndSettle();
      expect(find.textContaining('₹20.00'), findsWidgets);

      // 5. Switch to Gujarati + Dark Theme and verify localized UI
      await getIt<ThemeCubit>().setPreference(AppThemePreference.dark);
      await getIt<LocaleCubit>().setPreference(AppLocalePreference.gu);
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
      expect(find.textContaining('વર્તમાન ભાવ'), findsWidgets);
    },
  );

  testWidgets('renders cleanly across Mobile (360dp) and Desktop (1280dp)', (
    tester,
  ) async {
    final config = AppConfig.dev();

    // Mobile compact width
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(BusinessManagerApp(config: config));
    await tester.pumpAndSettle();
    expect(find.byType(StitchFlowBottomNav), findsOneWidget);

    // Desktop expanded width
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(StitchFlowSideNav), findsOneWidget);
  });
}
