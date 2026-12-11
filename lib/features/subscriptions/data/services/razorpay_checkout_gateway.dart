import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/features/subscriptions/domain/entities/subscription_entities.dart';
import 'package:business_manager/features/subscriptions/domain/services/payment_gateway.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Razorpay-ready [PaymentGateway] adapter for Indian direct-APK distribution
/// (UPI Intent, Google Pay, PhonePe, Paytm, Cards, Netbanking).
///
/// Uses a native `MethodChannel('com.brijesh.stitchflow/razorpay')` when the
/// Android/iOS Razorpay SDK bridge is attached and `RAZORPAY_KEY_ID` is
/// supplied at build time. Never contains `key_secret` and never fabricates
/// payment success.
@LazySingleton(as: PaymentGateway)
final class RazorpayCheckoutGateway implements PaymentGateway {
  RazorpayCheckoutGateway(this._config);

  final AppConfig _config;

  static const MethodChannel _channel = MethodChannel(
    'com.brijesh.stitchflow/razorpay',
  );

  @override
  String get providerName => 'razorpay';

  @override
  bool get isConfigured => _config.isRazorpayConfigured;

  @override
  Future<PaymentCheckoutOutcome> openCheckout(
    PaymentOrderSession session,
  ) async {
    if (!isConfigured || session.publishableKeyId.trim().isEmpty) {
      return const PaymentCheckoutOutcome(
        status: PaymentCheckoutOutcomeStatus.notConfigured,
        failureCode: 'GATEWAY_NOT_CONFIGURED',
        failureMessage:
            'Razorpay public key is not configured for this build.',
      );
    }

    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'openCheckout',
        {
          'key': session.publishableKeyId,
          'order_id': session.orderId,
          'amount': session.amountPaise,
          'currency': session.currency,
          'name': 'StitchFlow',
          'description':
              '${session.planName} (${session.billingCycle.dbValue})',
          if (session.customerPhone != null) 'prefill_contact': session.customerPhone,
          if (session.customerEmail != null) 'prefill_email': session.customerEmail,
        },
      );
      if (result == null) {
        return const PaymentCheckoutOutcome(
          status: PaymentCheckoutOutcomeStatus.cancelled,
          failureCode: 'PAYMENT_CANCELLED',
        );
      }
      final status = (result['status'] as String?) ?? 'failed';
      if (status == 'success') {
        return PaymentCheckoutOutcome(
          status: PaymentCheckoutOutcomeStatus.completedPendingVerification,
          paymentId: result['razorpay_payment_id'] as String?,
          orderId: result['razorpay_order_id'] as String? ?? session.orderId,
          signature: result['razorpay_signature'] as String?,
        );
      }
      if (status == 'cancelled') {
        return const PaymentCheckoutOutcome(
          status: PaymentCheckoutOutcomeStatus.cancelled,
          failureCode: 'PAYMENT_CANCELLED',
        );
      }
      return PaymentCheckoutOutcome(
        status: PaymentCheckoutOutcomeStatus.failed,
        failureCode: result['code'] as String? ?? 'PAYMENT_FAILED',
        failureMessage: result['message'] as String?,
      );
    } on MissingPluginException {
      return const PaymentCheckoutOutcome(
        status: PaymentCheckoutOutcomeStatus.notConfigured,
        failureCode: 'NATIVE_GATEWAY_BRIDGE_MISSING',
        failureMessage:
            'Razorpay native checkout SDK is not yet linked in this APK.',
      );
    } on PlatformException catch (e) {
      return PaymentCheckoutOutcome(
        status: PaymentCheckoutOutcomeStatus.failed,
        failureCode: e.code,
        failureMessage: e.message,
      );
    }
  }
}
