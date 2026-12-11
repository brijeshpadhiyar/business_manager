import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';

/// Server-created payment order session passed to a [PaymentGateway].
final class PaymentOrderSession {
  const PaymentOrderSession({
    required this.transactionId,
    required this.orderId,
    required this.amountPaise,
    required this.currency,
    required this.provider,
    required this.publishableKeyId,
    required this.planId,
    required this.planName,
    required this.billingCycle,
    this.customerPhone,
    this.customerEmail,
    this.businessName,
  });

  final String transactionId;
  final String orderId;
  final int amountPaise;
  final String currency;
  final String provider;
  final String publishableKeyId;
  final String planId;
  final String planName;
  final BillingCycle billingCycle;
  final String? customerPhone;
  final String? customerEmail;
  final String? businessName;
}

enum PaymentCheckoutOutcomeStatus {
  /// Gateway returned a payment token/signature that MUST still be verified server-side.
  completedPendingVerification,
  cancelled,
  failed,
  notConfigured,
}

/// Raw client-side gateway response (never trusted alone for entitlement).
final class PaymentCheckoutOutcome {
  const PaymentCheckoutOutcome({
    required this.status,
    this.paymentId,
    this.orderId,
    this.signature,
    this.failureCode,
    this.failureMessage,
  });

  final PaymentCheckoutOutcomeStatus status;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? failureCode;
  final String? failureMessage;
}

/// Authoritative server verification result returned by [SubscriptionRepository].
final class PaymentVerificationResult {
  const PaymentVerificationResult({
    required this.verified,
    required this.transaction,
    this.startedAtUtc,
    this.expiresAtUtc,
    this.failureCode,
    this.failureMessage,
  });

  final bool verified;
  final PaymentTransactionEntity transaction;
  final int? startedAtUtc;
  final int? expiresAtUtc;
  final String? failureCode;
  final String? failureMessage;
}
