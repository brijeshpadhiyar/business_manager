import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:business_manager/features/subscriptions/domain/entities/subscription_entities.dart';
import 'package:business_manager/features/subscriptions/domain/repositories/subscription_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

enum SubscriptionCheckoutPhase {
  idle,
  loading,
  processingPayment,
  activated,
  cancelled,
  failed,
}

final class SubscriptionState {
  const SubscriptionState({
    this.plans = const [],
    this.transactions = const [],
    this.billingCycle = BillingCycle.monthly,
    this.phase = SubscriptionCheckoutPhase.idle,
    this.isBackendAvailable = false,
    this.selectedPlanId,
    this.lastVerificationResult,
    this.errorCode,
    this.offerCloudSyncConsent = false,
  });

  final List<SubscriptionPlan> plans;
  final List<PaymentTransactionEntity> transactions;
  final BillingCycle billingCycle;
  final SubscriptionCheckoutPhase phase;
  final bool isBackendAvailable;
  final String? selectedPlanId;
  final PaymentVerificationResult? lastVerificationResult;
  final String? errorCode;
  final bool offerCloudSyncConsent;

  SubscriptionState copyWith({
    List<SubscriptionPlan>? plans,
    List<PaymentTransactionEntity>? transactions,
    BillingCycle? billingCycle,
    SubscriptionCheckoutPhase? phase,
    bool? isBackendAvailable,
    String? selectedPlanId,
    PaymentVerificationResult? lastVerificationResult,
    String? errorCode,
    bool clearError = false,
    bool? offerCloudSyncConsent,
  }) {
    return SubscriptionState(
      plans: plans ?? this.plans,
      transactions: transactions ?? this.transactions,
      billingCycle: billingCycle ?? this.billingCycle,
      phase: phase ?? this.phase,
      isBackendAvailable: isBackendAvailable ?? this.isBackendAvailable,
      selectedPlanId: selectedPlanId ?? this.selectedPlanId,
      lastVerificationResult:
          lastVerificationResult ?? this.lastVerificationResult,
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      offerCloudSyncConsent:
          offerCloudSyncConsent ?? this.offerCloudSyncConsent,
    );
  }
}

@injectable
final class SubscriptionCubit extends Cubit<SubscriptionState> {
  SubscriptionCubit(this._repository, this._entitlementCubit)
    : super(
        SubscriptionState(
          isBackendAvailable: _repository.isPaymentBackendAvailable,
        ),
      );

  final SubscriptionRepository _repository;
  final EntitlementCubit _entitlementCubit;

  Future<void> load() async {
    emit(
      state.copyWith(
        phase: SubscriptionCheckoutPhase.loading,
        isBackendAvailable: _repository.isPaymentBackendAvailable,
        clearError: true,
      ),
    );
    try {
      final results = await Future.wait([
        _repository.getPlans(),
        _repository.getTransactionHistory(),
      ]);
      emit(
        state.copyWith(
          plans: results[0] as List<SubscriptionPlan>,
          transactions: results[1] as List<PaymentTransactionEntity>,
          phase: SubscriptionCheckoutPhase.idle,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          phase: SubscriptionCheckoutPhase.failed,
          errorCode: 'SUBSCRIPTION_LOAD_FAILED',
        ),
      );
    }
  }

  void setBillingCycle(BillingCycle cycle) {
    emit(state.copyWith(billingCycle: cycle));
  }

  Future<void> startPurchase(SubscriptionPlan plan) async {
    final installId =
        _entitlementCubit.state.snapshot?.installationId ?? 'unknown';
    emit(
      state.copyWith(
        phase: SubscriptionCheckoutPhase.processingPayment,
        selectedPlanId: plan.id,
        offerCloudSyncConsent: false,
        clearError: true,
      ),
    );

    final result = await _repository.purchaseOrRenewPlan(
      plan: plan,
      billingCycle: state.billingCycle,
      installationId: installId,
    );
    await _entitlementCubit.refresh();
    final history = await _repository.getTransactionHistory();

    if (result.verified) {
      final canOfferSync = plan.features.contains(AppFeature.cloudSync) &&
          !(_entitlementCubit.state.snapshot?.cloudSyncConsented ?? false);
      emit(
        state.copyWith(
          phase: SubscriptionCheckoutPhase.activated,
          transactions: history,
          lastVerificationResult: result,
          offerCloudSyncConsent: canOfferSync,
          clearError: true,
        ),
      );
      return;
    }

    if (result.failureCode == 'PAYMENT_CANCELLED') {
      emit(
        state.copyWith(
          phase: SubscriptionCheckoutPhase.cancelled,
          transactions: history,
          lastVerificationResult: result,
          errorCode: 'PAYMENT_CANCELLED',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        phase: SubscriptionCheckoutPhase.failed,
        transactions: history,
        lastVerificationResult: result,
        errorCode: result.failureCode ?? 'PAYMENT_FAILED',
      ),
    );
  }

  void clearCloudSyncOffer() {
    emit(state.copyWith(offerCloudSyncConsent: false));
  }
}
