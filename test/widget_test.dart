import 'dart:io';

import 'package:business_manager/app.dart';
import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/locale_cubit.dart';
import 'package:business_manager/core/localization/locale_state.dart';
import 'package:business_manager/core/platform/media_storage_service.dart';
import 'package:business_manager/core/platform/media_storage_service_native.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/l10n/generated/app_localizations_gu.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/business_setup_fixture.dart';

void main() {
  late Directory tempDir;
  late AppDatabase testDb;

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('sf_widget_test_');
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

  testWidgets('Renders StitchFlow EN Dashboard and switches live to Gujarati', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final config = AppConfig.dev();

    await tester.pumpWidget(BusinessManagerApp(config: config));
    await tester.pumpAndSettle();

    expect(find.text('StitchFlow Dev'), findsWidgets);
    expect(find.text('Business Manager'), findsWidgets);

    // Switch to Gujarati via LocaleCubit and verify immediate localized render.
    await getIt<LocaleCubit>().setPreference(AppLocalePreference.gu);
    await tester.pumpAndSettle();

    final gu = AppLocalizationsGu();
    expect(find.text(gu.appTitleDev), findsWidgets);
    expect(find.text(gu.navDashboard), findsWidgets);
  });
}
