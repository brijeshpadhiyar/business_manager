import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/subscriptions/domain/entities/subscription_entities.dart';

/// Orchestrates plan retrieval, server-backed order creation, payment checkout,
/// server-side verification, renewal, and transaction history.
abstract interface class SubscriptionRepository {
  bool get isPaymentBackendAvailable;

  Future<List<SubscriptionPlan>> getPlans();

  Future<List<PaymentTransactionEntity>> getTransactionHistory();

  Future<PaymentVerificationResult> purchaseOrRenewPlan({
    required SubscriptionPlan plan,
    required BillingCycle billingCycle,
    required String installationId,
  });
}
