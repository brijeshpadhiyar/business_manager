import 'package:business_manager/features/subscriptions/domain/entities/subscription_entities.dart';

/// Provider-agnostic checkout abstraction (e.g. Razorpay for Indian UPI/Cards/Netbanking).
///
/// Implementations must NEVER contain secret keys and must NEVER mark a
/// subscription active on client callback alone — all outcomes flow through
/// server-side verification in [SubscriptionRepository].
abstract interface class PaymentGateway {
  String get providerName;

  bool get isConfigured;

  Future<PaymentCheckoutOutcome> openCheckout(PaymentOrderSession session);
}
