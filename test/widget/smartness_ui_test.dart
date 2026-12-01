import 'dart:async';
import 'dart:io';

import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/platform/media_storage_service.dart';
import 'package:business_manager/core/platform/media_storage_service_native.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/ai_assistant/domain/entities/ai_assistant_entities.dart';
import 'package:business_manager/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:business_manager/features/ai_assistant/presentation/pages/ai_assistant_settings_page.dart';
import 'package:business_manager/features/ai_assistant/presentation/widgets/ai_copilot_sheet.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/dashboard/presentation/widgets/dashboard_sections.dart';
import 'package:business_manager/features/guidance/domain/entities/guide_entities.dart';
import 'package:business_manager/features/guidance/domain/services/guide_voice_service.dart';
import 'package:business_manager/features/lots/domain/repositories/lot_repository.dart';
import 'package:business_manager/features/processes/domain/repositories/process_repository.dart';
import 'package:business_manager/features/rates/domain/repositories/rate_repository.dart';
import 'package:business_manager/features/reports/domain/entities/dashboard_report_entities.dart';
import 'package:business_manager/features/search/presentation/global_search_dialog.dart';
import 'package:business_manager/features/stock_movements/presentation/pages/stock_issue_page.dart';
import 'package:business_manager/features/workers/domain/repositories/worker_repository.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:business_manager/l10n/generated/app_localizations_en.dart';
import 'package:business_manager/l10n/generated/app_localizations_gu.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/business_setup_fixture.dart';

final class _FakeAiAssistantRepository implements AiAssistantRepository {
  String? storedKey;
  bool autoSpeak = false;
  AiAssistantResponse nextResponse = const AiAssistantResponse(
    text: 'Today 50 pcs were issued; 12 pcs pending QC.',
    suggestedRoute: RoutePaths.inspectionQueue,
    usedGemini: true,
  );
  final List<String> askedQuestions = [];

  @override
  Future<bool> hasApiKey() async => storedKey != null && storedKey!.isNotEmpty;

  @override
  Future<String?> readMaskedApiKey() async {
    final k = storedKey;
    if (k == null || k.isEmpty) return null;
    if (k.length <= 4) return '••••';
    return '••••${k.substring(k.length - 4)}';
  }

  @override
  Future<void> saveApiKey(String apiKey) async {
    storedKey = apiKey.trim();
  }

  @override
  Future<void> clearApiKey() async {
    storedKey = null;
  }

  @override
  bool isAutoSpeakEnabled() => autoSpeak;

  @override
  Future<void> setAutoSpeakEnabled(bool enabled) async {
    autoSpeak = enabled;
  }

  @override
  Future<SanitizedWorkshopContext> loadSanitizedContext(
    BusinessRole role,
  ) async {
    return SanitizedWorkshopContext(
      roleName: role.name,
      activeLotsCount: 2,
      activeProcessesCount: 3,
      activeWorkersCount: 5,
      availableGoodStock: 120,
      pendingWithWorkersStock: 40,
      pendingQcStock: 12,
      damagedStock: 4,
      todayIssuedQty: 50,
      todayGoodReturnedQty: 30,
    );
  }

  @override
  Future<AiAssistantResponse> askQuestion({
    required String question,
    required BusinessRole role,
    required String localeCode,
  }) async {
    askedQuestions.add('$localeCode:${role.name}:$question');
    if (storedKey == null || storedKey!.isEmpty) {
      return const AiAssistantResponse(
        text: 'Gemini key missing',
        missingKey: true,
        isOffline: true,
      );
    }
    return nextResponse;
  }
}

final class _FakeGuideVoiceService implements GuideVoiceService {
  final _speakingCtrl = StreamController<bool>.broadcast();
  final _packMissingCtrl = StreamController<bool>.broadcast();
  final List<String> spokenTexts = [];

  @override
  Stream<bool> get isSpeakingStream => _speakingCtrl.stream;

  @override
  Stream<bool> get voicePackMissingStream => _packMissingCtrl.stream;

  @override
  Future<void> speak(
    String text, {
    required String localeCode,
    GuideSpeechRate rate = GuideSpeechRate.normal,
  }) async {
    spokenTexts.add('$localeCode:$text');
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> setRate(GuideSpeechRate rate) async {}

  @override
  Future<bool> isLocaleAvailable(String localeCode) async => true;

  @override
  Future<void> dispose() async {
    await _speakingCtrl.close();
    await _packMissingCtrl.close();
  }
}

void main() {
  late Directory tempDir;
  late AppDatabase testDb;
  late _FakeAiAssistantRepository fakeAiRepo;
  late _FakeGuideVoiceService fakeVoice;

  setUpAll(() {
    IstDateTimeHelper.initialize();
  });

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('sf_smart_ui_');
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

    fakeAiRepo = _FakeAiAssistantRepository();
    if (getIt.isRegistered<AiAssistantRepository>()) {
      await getIt.unregister<AiAssistantRepository>();
    }
    getIt.registerSingleton<AiAssistantRepository>(fakeAiRepo);

    fakeVoice = _FakeGuideVoiceService();
    if (getIt.isRegistered<GuideVoiceService>()) {
      await getIt.unregister<GuideVoiceService>();
    }
    getIt.registerSingleton<GuideVoiceService>(fakeVoice);
  });

  tearDown(() async {
    await fakeVoice.dispose();
    await testDb.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Widget wrapPage(
    Widget child, {
    Locale locale = const Locale('en'),
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return MaterialApp(
      locale: locale,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );
  }

  testWidgets(
    'AiCopilotSheet shows missing-key setup notice and navigates to AI settings',
    (tester) async {
      final en = AppLocalizationsEn();
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showAiCopilotSheet(context),
                  child: const Text('Open Copilot'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: RoutePaths.settingsAiAssistant,
            builder: (_, _) => const AiAssistantSettingsPage(),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Copilot'));
      await tester.pumpAndSettle();

      expect(find.text(en.aiCopilotTitle), findsOneWidget);
      expect(find.text(en.aiCopilotMissingKeyNotice), findsOneWidget);
      expect(find.text(en.aiCopilotOpenSettingsAction), findsOneWidget);

      await tester.tap(find.text(en.aiCopilotOpenSettingsAction));
      await tester.pumpAndSettle();

      expect(find.text(en.aiSettingsTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AiCopilotSheet asks question, renders response, speaks reply via TTS, and offers suggested route',
    (tester) async {
      final en = AppLocalizationsEn();
      fakeAiRepo.storedKey = 'AIzaSyTest1234';

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showAiCopilotSheet(context),
                  child: const Text('Open Copilot'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: RoutePaths.inspectionQueue,
            builder: (_, _) => const Scaffold(body: Text('QC Queue Route')),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Copilot'));
      await tester.pumpAndSettle();

      // Tap starter prompt chip
      await tester.tap(find.text(en.aiCopilotPromptTodaySummary));
      await tester.pumpAndSettle();

      expect(fakeAiRepo.askedQuestions, hasLength(1));
      expect(find.text(fakeAiRepo.nextResponse.text), findsOneWidget);
      expect(find.text(en.aiCopilotOpenActionLabel), findsOneWidget);

      // Tap Speak Reply button
      await tester.tap(find.byTooltip(en.aiCopilotSpeakReplyTooltip));
      await tester.pumpAndSettle();

      expect(fakeVoice.spokenTexts, hasLength(1));
      expect(
        fakeVoice.spokenTexts.first,
        contains(fakeAiRepo.nextResponse.text),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AiAssistantSettingsPage saves key, toggles auto-speak, clears key, and renders in EN & GU Dark',
    (tester) async {
      final en = AppLocalizationsEn();
      final gu = AppLocalizationsGu();

      await tester.pumpWidget(wrapPage(const AiAssistantSettingsPage()));
      await tester.pumpAndSettle();

      expect(find.text(en.aiSettingsKeyNotSetBadge), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'AIzaDemoKey5678',
      );
      await tester.tap(find.text(en.aiSettingsSaveKeyAction));
      await tester.pumpAndSettle();

      expect(fakeAiRepo.storedKey, 'AIzaDemoKey5678');
      expect(
        find.text('${en.aiSettingsKeySavedBadge} (••••5678)'),
        findsOneWidget,
      );

      // Toggle auto-speak
      await tester.tap(find.text(en.aiSettingsAutoSpeakLabel));
      await tester.pumpAndSettle();
      expect(fakeAiRepo.autoSpeak, isTrue);

      // Clear key
      await tester.tap(find.text(en.aiSettingsClearKeyAction));
      await tester.pumpAndSettle();
      expect(fakeAiRepo.storedKey, isNull);
      expect(
        find.descendant(
          of: find.byType(AppStatusBadge),
          matching: find.text(en.aiSettingsKeyNotSetBadge),
        ),
        findsOneWidget,
      );

      // Gujarati + Dark theme smoke check
      await tester.pumpWidget(
        wrapPage(
          const AiAssistantSettingsPage(),
          locale: const Locale('gu'),
          themeMode: ThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(gu.aiSettingsTitle), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DashboardSmartBriefingSection renders prioritized insights cleanly in EN & GU Dark',
    (tester) async {
      final en = AppLocalizationsEn();
      final gu = AppLocalizationsGu();

      const snapshot = DashboardSnapshot(
        businessNameEn: 'Business Manager',
        businessNameGu: 'Business Manager',
        totalLots: 3,
        totalDesigns: 4,
        totalColours: 6,
        activeProcessesCount: 3,
        activeWorkersCount: 5,
        totalInitialStock: 500,
        availableGoodStock: 300,
        damagedStock: 25,
        pendingWorkerStock: 80,
        lostStock: 0,
        shortageStock: 0,
        processPendingList: [],
        totalEarnedLabourPaise: 500000,
        totalAdjustmentNetPaise: 0,
        totalRegularPaymentsPaise: 100000,
        totalAdvancePaymentsPaise: 0,
        totalAdvanceRefundsPaise: 0,
        totalOutstandingPayablePaise: 400000,
        totalAdvanceCreditPaise: 0,
        recentActivity: [],
        pendingInspectionStock: 45,
        cashBalancePaise: 50000,
        bankBalancePaise: 50000,
      );

      await tester.pumpWidget(
        wrapPage(
          Scaffold(
            body: SingleChildScrollView(
              child: DashboardSmartBriefingSection(
                snapshot: snapshot,
                weekTrend: const [],
                onPushAndRefresh: (_) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(en.smartBriefingHeading), findsOneWidget);
      expect(find.text(en.smartBriefPendingQc(45)), findsOneWidget);

      await tester.pumpWidget(
        wrapPage(
          Scaffold(
            body: SingleChildScrollView(
              child: DashboardSmartBriefingSection(
                snapshot: snapshot,
                weekTrend: const [],
                onPushAndRefresh: (_) async {},
              ),
            ),
          ),
          locale: const Locale('gu'),
          themeMode: ThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(gu.smartBriefingHeading), findsOneWidget);
      expect(find.text(gu.smartBriefPendingQc(45)), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'StockIssuePage highlights smart-recommended worker after selecting stock and process',
    (tester) async {
      final en = AppLocalizationsEn();
      final now = IstDateTimeHelper.nowUtcMillis();

      final lotRepo = getIt<LotRepository>();
      final procRepo = getIt<ProcessRepository>();
      final workerRepo = getIt<WorkerRepository>();
      final rateRepo = getIt<RateRepository>();

      final lot = await lotRepo.createLot(
        lotNumber: 'LOT-SM-1',
        title: 'Smart Cotton',
        transactionAtUtcMillis: now,
      );
      final design = await lotRepo.createDesign(
        lotId: lot.id,
        designName: 'D-SM',
      );
      await lotRepo.createDesignColour(
        lotDesignId: design.id,
        colourName: 'Crimson',
        initialQuantity: 100,
        unitPricePaise: 25000,
      );
      final proc = await procRepo.createProcess(name: 'Stitching');
      final worker = await workerRepo.createWorker(name: 'Ramesh Bhai');
      await workerRepo.assignProcessToWorker(
        workerId: worker.id,
        processId: proc.id,
      );
      await rateRepo.addRate(
        workerId: worker.id,
        processId: proc.id,
        ratePaise: 1500,
        effectiveFrom: '2025-01-01',
      );

      await tester.pumpWidget(wrapPage(const StockIssuePage()));
      await tester.pumpAndSettle();

      // Step 1: Select Crimson stock
      await tester.tap(find.textContaining('Crimson').first);
      await tester.pumpAndSettle();

      // Step 2: Select Stitching process (auto-ranks and recommends Ramesh Bhai)
      await tester.tap(find.text('Stitching').first);
      await tester.pumpAndSettle();

      expect(find.text(en.smartWorkerRecommendedBadge), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GlobalSearchDialog surfaces Smart Shortcuts for natural-language queries',
    (tester) async {
      final en = AppLocalizationsEn();

      await tester.pumpWidget(
        wrapPage(const Scaffold(body: Center(child: GlobalSearchDialog()))),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'issue stock');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.text(en.uxSearchShortcuts), findsOneWidget);
      expect(find.text(en.smartIntentIssue), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
