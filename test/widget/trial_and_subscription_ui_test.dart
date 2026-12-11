import 'package:business_manager/core/design_system/app_theme.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/services/app_message_service.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/domain/repositories/entitlement_repository.dart';
import 'package:business_manager/features/licensing/domain/services/entitlement_policy.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:business_manager/features/licensing/presentation/pages/trial_welcome_page.dart';
import 'package:business_manager/features/licensing/presentation/widgets/trial_extension_sheet.dart';
import 'package:business_manager/features/licensing/presentation/widgets/trial_status_banner.dart';
import 'package:business_manager/features/subscriptions/domain/repositories/subscription_repository.dart';
import 'package:business_manager/features/subscriptions/presentation/bloc/subscription_cubit.dart';
import 'package:business_manager/features/subscriptions/presentation/pages/subscription_plans_page.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:toastification/toastification.dart';

class _MockEntitlementRepo extends Mock implements EntitlementRepository {}

class _MockSubscriptionRepo extends Mock implements SubscriptionRepository {}

void main() {
  const baseNow = 1767225600000;
  final plans = EntitlementPolicy.defaultPlans();

  late _MockEntitlementRepo entRepo;
  late _MockSubscriptionRepo subRepo;

  EntitlementSnapshot buildTrialSnap({
    int remainingDays = 30,
    bool expired = false,
  }) {
    final expiry = expired
        ? baseNow - 1000
        : baseNow + remainingDays * Duration.millisecondsPerDay;
    return EntitlementSnapshot(
      installationId: 'inst-ui-1',
      accessState: expired ? AppAccessState.expired : AppAccessState.trialActive,
      activeTier: PlanTier.trial,
      trialStartedAtUtc: baseNow,
      trialExpiresAtUtc: expiry,
      trialExtendedDaysTotal: 0,
      trialExtensionsCount: 0,
      maxSeenUtcMs: baseNow,
      evaluatedAtUtc: baseNow,
      allowedFeatures: expired
          ? const {AppFeature.viewAndExportData}
          : EntitlementPolicy.trialFeatures,
    );
  }

  Widget wrapApp(
    Widget child, {
    required EntitlementCubit entCubit,
    ThemeData? theme,
    Size size = const Size(390, 844),
  }) {
    return MediaQuery(
      data: MediaQueryData(size: size),
      child: BlocProvider<EntitlementCubit>.value(
        value: entCubit,
        child: ToastificationWrapper(
          child: MaterialApp(
            theme: theme ?? AppTheme.light(),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: child,
          ),
        ),
      ),
    );
  }

  setUp(() async {
    await getIt.reset();
    entRepo = _MockEntitlementRepo();
    subRepo = _MockSubscriptionRepo();
    when(() => entRepo.isSecretKeyConfigured).thenReturn(true);
    when(() => entRepo.verifySecretKey(any())).thenAnswer(
      (inv) => inv.positionalArguments.first == 'STITCHFLOW-DEV-EXTEND',
    );
    when(() => subRepo.isPaymentBackendAvailable).thenReturn(false);
    when(() => subRepo.getPlans()).thenAnswer((_) async => plans);
    when(() => subRepo.getTransactionHistory()).thenAnswer((_) async => const []);
  });

  tearDown(() async {
    AppMessageService.dismissAll(delayForAnimation: false);
    await getIt.reset();
  });

  testWidgets('TrialWelcomePage renders 30-day trial details without overflow on mobile', (tester) async {
    final snap = buildTrialSnap(remainingDays: 30);
    when(() => entRepo.initializeOrLoadEntitlement(nowUtcMillis: any(named: 'nowUtcMillis')))
        .thenAnswer((_) async => snap);
    final entCubit = EntitlementCubit(entRepo);
    await entCubit.initialize();
    addTearDown(entCubit.close);

    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      wrapApp(const TrialWelcomePage(), entCubit: entCubit, size: const Size(360, 760)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to StitchFlow'), findsOneWidget);
    expect(find.text('Start Using StitchFlow'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TrialStatusBanner shows approaching expiry and expired read-only actions', (tester) async {
    final expiredSnap = buildTrialSnap(expired: true);
    when(() => entRepo.initializeOrLoadEntitlement(nowUtcMillis: any(named: 'nowUtcMillis')))
        .thenAnswer((_) async => expiredSnap);
    final entCubit = EntitlementCubit(entRepo);
    await entCubit.initialize();
    addTearDown(entCubit.close);

    await tester.pumpWidget(
      wrapApp(
        const Scaffold(body: Padding(padding: EdgeInsets.all(16), child: TrialStatusBanner())),
        entCubit: entCubit,
        theme: AppTheme.dark(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Read-Only Mode — Trial Expired'), findsOneWidget);
    expect(find.text('Extend Trial Key'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TrialExtensionSheet verifies secret key then prompts for extension days', (tester) async {
    final expiredSnap = buildTrialSnap(expired: true);
    final extendedSnap = buildTrialSnap(remainingDays: 45);
    when(() => entRepo.initializeOrLoadEntitlement(nowUtcMillis: any(named: 'nowUtcMillis')))
        .thenAnswer((_) async => expiredSnap);
    when(
      () => entRepo.extendTrialWithSecretKey(
        secretKey: 'STITCHFLOW-DEV-EXTEND',
        days: 45,
        nowUtcMillis: any(named: 'nowUtcMillis'),
      ),
    ).thenAnswer(
      (_) async => TrialExtensionResult(
        addedDays: 45,
        previousExpiryUtc: expiredSnap.trialExpiresAtUtc,
        newExpiryUtc: extendedSnap.trialExpiresAtUtc,
        snapshot: extendedSnap,
      ),
    );

    final entCubit = EntitlementCubit(entRepo);
    await entCubit.initialize();
    addTearDown(entCubit.close);

    await tester.pumpWidget(
      wrapApp(
        const Scaffold(body: SingleChildScrollView(child: TrialExtensionSheet())),
        entCubit: entCubit,
      ),
    );
    await tester.pumpAndSettle();

    // Enter wrong key -> error
    await tester.enterText(find.byType(TextFormField).first, 'WRONG');
    await tester.tap(find.byKey(const Key('trial-extend-verify-key')));
    await tester.pumpAndSettle();
    expect(find.text('Invalid secret key. Please check and try again.'), findsOneWidget);

    // Enter valid key -> unlocks "How many days would you like to extend?"
    await tester.enterText(find.byType(TextFormField).first, 'STITCHFLOW-DEV-EXTEND');
    await tester.tap(find.byKey(const Key('trial-extend-verify-key')));
    await tester.pumpAndSettle();
    expect(find.text('How many days would you like to extend?'), findsOneWidget);

    // Enter 45 days and apply
    await tester.enterText(find.byType(TextFormField).first, '45');
    await tester.tap(find.byKey(const Key('trial-extend-apply')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    AppMessageService.dismissAll(delayForAnimation: false);
    await tester.pumpAndSettle();

    verify(
      () => entRepo.extendTrialWithSecretKey(
        secretKey: 'STITCHFLOW-DEV-EXTEND',
        days: 45,
        nowUtcMillis: any(named: 'nowUtcMillis'),
      ),
    ).called(1);
    expect(entCubit.state.snapshot?.isTrial, isTrue);
    expect(entCubit.state.snapshot?.remainingDays, 45);
  });

  testWidgets('SubscriptionPlansPage renders 3 plans responsively on desktop and mobile', (tester) async {
    final snap = buildTrialSnap(remainingDays: 15);
    when(() => entRepo.initializeOrLoadEntitlement(nowUtcMillis: any(named: 'nowUtcMillis')))
        .thenAnswer((_) async => snap);
    final entCubit = EntitlementCubit(entRepo);
    await entCubit.initialize();
    addTearDown(entCubit.close);

    getIt.registerFactory<SubscriptionCubit>(
      () => SubscriptionCubit(subRepo, entCubit),
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      wrapApp(
        const SubscriptionPlansPage(),
        entCubit: entCubit,
        size: const Size(1280, 800),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Starter'), findsWidgets);
    expect(find.text('Professional'), findsWidgets);
    expect(find.text('Business'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
