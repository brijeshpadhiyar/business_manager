import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/domain/repositories/entitlement_repository.dart';
import 'package:business_manager/features/licensing/domain/services/entitlement_policy.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:business_manager/features/subscriptions/domain/entities/subscription_entities.dart';
import 'package:business_manager/features/subscriptions/domain/repositories/subscription_repository.dart';
import 'package:business_manager/features/subscriptions/presentation/bloc/subscription_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSubscriptionRepo extends Mock implements SubscriptionRepository {}

class _MockEntitlementRepo extends Mock implements EntitlementRepository {}

void main() {
  late _MockSubscriptionRepo subRepo;
  late _MockEntitlementRepo entRepo;
  late EntitlementCubit entCubit;
  late SubscriptionCubit subCubit;

  const baseNow = 1767225600000;
  final plans = EntitlementPolicy.defaultPlans();

  const trialSnapshot = EntitlementSnapshot(
    installationId: 'inst-test',
    accessState: AppAccessState.trialActive,
    activeTier: PlanTier.trial,
    trialStartedAtUtc: baseNow,
    trialExpiresAtUtc: baseNow + 30 * Duration.millisecondsPerDay,
    trialExtendedDaysTotal: 0,
    trialExtensionsCount: 0,
    maxSeenUtcMs: baseNow,
    evaluatedAtUtc: baseNow,
    allowedFeatures: EntitlementPolicy.trialFeatures,
  );

  setUpAll(() {
    registerFallbackValue(plans.first);
    registerFallbackValue(BillingCycle.monthly);
  });

  setUp(() async {
    subRepo = _MockSubscriptionRepo();
    entRepo = _MockEntitlementRepo();

    when(() => subRepo.isPaymentBackendAvailable).thenReturn(true);
    when(() => subRepo.getPlans()).thenAnswer((_) async => plans);
    when(() => subRepo.getTransactionHistory()).thenAnswer((_) async => const []);
    when(() => entRepo.initializeOrLoadEntitlement(nowUtcMillis: any(named: 'nowUtcMillis')))
        .thenAnswer((_) async => trialSnapshot);
    when(() => entRepo.refreshEntitlement(nowUtcMillis: any(named: 'nowUtcMillis')))
        .thenAnswer((_) async => trialSnapshot);

    entCubit = EntitlementCubit(entRepo);
    await entCubit.initialize();
    subCubit = SubscriptionCubit(subRepo, entCubit);
  });

  tearDown(() async {
    await subCubit.close();
    await entCubit.close();
  });

  test('loads configurable plans and toggles monthly/yearly billing cycle', () async {
    await subCubit.load();
    expect(subCubit.state.plans.length, 3);
    expect(subCubit.state.billingCycle, BillingCycle.monthly);

    subCubit.setBillingCycle(BillingCycle.yearly);
    expect(subCubit.state.billingCycle, BillingCycle.yearly);
  });

  test('verified Business plan purchase activates subscription and offers cloud sync consent', () async {
    final biz = plans.firstWhere((p) => p.tier == PlanTier.business);
    final tx = PaymentTransactionEntity(
      id: 'tx-1',
      planId: biz.id,
      planName: biz.nameEn,
      billingCycle: BillingCycle.yearly,
      amountPaise: biz.yearlyPricePaise,
      currency: 'INR',
      provider: 'razorpay',
      orderId: 'order_1',
      paymentId: 'pay_1',
      status: PaymentTransactionStatus.verified,
      createdAtUtc: baseNow,
      verifiedAtUtc: baseNow,
    );

    when(
      () => subRepo.purchaseOrRenewPlan(
        plan: biz,
        billingCycle: BillingCycle.yearly,
        installationId: 'inst-test',
      ),
    ).thenAnswer(
      (_) async => PaymentVerificationResult(
        verified: true,
        transaction: tx,
        startedAtUtc: baseNow,
        expiresAtUtc: baseNow + 365 * Duration.millisecondsPerDay,
      ),
    );
    when(() => subRepo.getTransactionHistory()).thenAnswer((_) async => [tx]);

    await subCubit.load();
    subCubit.setBillingCycle(BillingCycle.yearly);
    await subCubit.startPurchase(biz);

    expect(subCubit.state.phase, SubscriptionCheckoutPhase.activated);
    expect(subCubit.state.offerCloudSyncConsent, isTrue);
    expect(subCubit.state.transactions.single.status, PaymentTransactionStatus.verified);
  });

  test('payment cancellation and verification failure preserve safe state', () async {
    final starter = plans.firstWhere((p) => p.tier == PlanTier.starter);
    final cancelledTx = PaymentTransactionEntity(
      id: 'tx-cancel',
      planId: starter.id,
      planName: starter.nameEn,
      billingCycle: BillingCycle.monthly,
      amountPaise: starter.monthlyPricePaise,
      currency: 'INR',
      provider: 'razorpay',
      status: PaymentTransactionStatus.cancelled,
      failureReason: 'PAYMENT_CANCELLED',
      createdAtUtc: baseNow,
    );

    when(
      () => subRepo.purchaseOrRenewPlan(
        plan: starter,
        billingCycle: BillingCycle.monthly,
        installationId: 'inst-test',
      ),
    ).thenAnswer(
      (_) async => PaymentVerificationResult(
        verified: false,
        transaction: cancelledTx,
        failureCode: 'PAYMENT_CANCELLED',
      ),
    );
    when(() => subRepo.getTransactionHistory()).thenAnswer((_) async => [cancelledTx]);

    await subCubit.load();
    await subCubit.startPurchase(starter);
    expect(subCubit.state.phase, SubscriptionCheckoutPhase.cancelled);
    expect(subCubit.state.offerCloudSyncConsent, isFalse);

    final failedTx = PaymentTransactionEntity(
      id: 'tx-fail',
      planId: starter.id,
      planName: starter.nameEn,
      billingCycle: BillingCycle.monthly,
      amountPaise: starter.monthlyPricePaise,
      currency: 'INR',
      provider: 'razorpay',
      status: PaymentTransactionStatus.failed,
      failureReason: 'SERVER_VERIFICATION_FAILED',
      createdAtUtc: baseNow,
    );
    when(
      () => subRepo.purchaseOrRenewPlan(
        plan: starter,
        billingCycle: BillingCycle.monthly,
        installationId: 'inst-test',
      ),
    ).thenAnswer(
      (_) async => PaymentVerificationResult(
        verified: false,
        transaction: failedTx,
        failureCode: 'SERVER_VERIFICATION_FAILED',
      ),
    );
    when(() => subRepo.getTransactionHistory()).thenAnswer((_) async => [failedTx, cancelledTx]);

    await subCubit.startPurchase(starter);
    expect(subCubit.state.phase, SubscriptionCheckoutPhase.failed);
    expect(subCubit.state.errorCode, 'SERVER_VERIFICATION_FAILED');
  });
}
