import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/config/app_logger.dart';
import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/platform/platform_env.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/domain/repositories/entitlement_repository.dart';
import 'package:business_manager/features/subscriptions/domain/entities/subscription_entities.dart';
import 'package:business_manager/features/subscriptions/domain/repositories/plan_catalog_repository.dart';
import 'package:business_manager/features/subscriptions/domain/repositories/subscription_repository.dart';
import 'package:business_manager/features/subscriptions/domain/services/payment_gateway.dart';
import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

/// Server-verified subscription & payment workflow repository.
///
/// Strictly enforces:
/// 1. Order creation on backend (`create-subscription-order` Edge Function).
/// 2. Gateway checkout via [PaymentGateway].
/// 3. Server-side verification (`verify-razorpay-payment` Edge Function).
/// 4. Local `payment_transactions` persistence & entitlement activation ONLY
///    after server verification succeeds.
@LazySingleton(as: SubscriptionRepository)
final class SubscriptionRepositoryImpl implements SubscriptionRepository {
  SubscriptionRepositoryImpl(
    this._config,
    this._db,
    this._idGenerator,
    this._catalog,
    this._gateway,
    this._entitlementRepository,
    this._logger,
  );

  final AppConfig _config;
  final AppDatabase _db;
  final IdGenerator _idGenerator;
  final PlanCatalogRepository _catalog;
  final PaymentGateway _gateway;
  final EntitlementRepository _entitlementRepository;
  final AppLogger _logger;

  @override
  bool get isPaymentBackendAvailable =>
      _config.isCloudConfigured && _gateway.isConfigured;

  @override
  Future<List<SubscriptionPlan>> getPlans() => _catalog.loadPlans();

  @override
  Future<List<PaymentTransactionEntity>> getTransactionHistory() async {
    final rows = await _db.licensingDao.getPaymentTransactions();
    return rows
        .map(
          (r) => PaymentTransactionEntity(
            id: r.id,
            planId: r.planId,
            planName: r.planName,
            billingCycle: BillingCycle.fromDb(r.billingCycle),
            amountPaise: r.amountPaise,
            currency: r.currency,
            provider: r.provider,
            orderId: r.orderId,
            paymentId: r.paymentId,
            status: PaymentTransactionStatus.fromDb(r.status),
            failureReason: r.failureReason,
            createdAtUtc: r.createdAt,
            verifiedAtUtc: r.verifiedAt,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<PaymentVerificationResult> purchaseOrRenewPlan({
    required SubscriptionPlan plan,
    required BillingCycle billingCycle,
    required String installationId,
  }) async {
    final now = IstDateTimeHelper.nowUtcMillis();
    final txId = _idGenerator.nextEntityId();
    final amountPaise = plan.pricePaiseFor(billingCycle);

    // Record attempt immediately in local transaction history.
    var tx = PaymentTransactionEntity(
      id: txId,
      planId: plan.id,
      planName: plan.nameEn,
      billingCycle: billingCycle,
      amountPaise: amountPaise,
      currency: 'INR',
      provider: _gateway.providerName,
      status: PaymentTransactionStatus.created,
      createdAtUtc: now,
    );
    await _saveTx(tx);

    if (!_config.isCloudConfigured || isFlutterTestEnv) {
      tx = _copyTx(
        tx,
        status: PaymentTransactionStatus.failed,
        failureReason: 'PAYMENT_BACKEND_NOT_CONFIGURED',
      );
      await _saveTx(tx);
      return PaymentVerificationResult(
        verified: false,
        transaction: tx,
        failureCode: 'PAYMENT_BACKEND_NOT_CONFIGURED',
        failureMessage:
            'Cloud payment verification backend is not yet configured.',
      );
    }

    try {
      final client = supa.Supabase.instance.client;
      final orderResp = await client.functions.invoke(
        'create-subscription-order',
        body: {
          'transaction_id': txId,
          'installation_id': installationId,
          'plan_id': plan.id,
          'billing_cycle': billingCycle.dbValue,
        },
      );
      final orderData = orderResp.data;
      if (orderResp.status != 200 || orderData is! Map<String, dynamic>) {
        tx = _copyTx(
          tx,
          status: PaymentTransactionStatus.failed,
          failureReason: 'ORDER_CREATION_FAILED',
        );
        await _saveTx(tx);
        return PaymentVerificationResult(
          verified: false,
          transaction: tx,
          failureCode: 'ORDER_CREATION_FAILED',
          failureMessage: 'Could not create server payment order.',
        );
      }

      final orderId = orderData['order_id'] as String?;
      final keyId =
          (orderData['key_id'] as String?) ?? _config.razorpayKeyId;
      final serverAmountPaise =
          (orderData['amount_paise'] as num?)?.toInt() ?? amountPaise;

      if (orderId == null || orderId.isEmpty) {
        tx = _copyTx(
          tx,
          status: PaymentTransactionStatus.failed,
          failureReason: 'INVALID_SERVER_ORDER',
        );
        await _saveTx(tx);
        return PaymentVerificationResult(
          verified: false,
          transaction: tx,
          failureCode: 'INVALID_SERVER_ORDER',
        );
      }

      tx = _copyTx(
        tx,
        orderId: orderId,
        amountPaise: serverAmountPaise,
        status: PaymentTransactionStatus.pending,
      );
      await _saveTx(tx);

      final outcome = await _gateway.openCheckout(
        PaymentOrderSession(
          transactionId: txId,
          orderId: orderId,
          amountPaise: serverAmountPaise,
          currency: 'INR',
          provider: _gateway.providerName,
          publishableKeyId: keyId,
          planId: plan.id,
          planName: plan.nameEn,
          billingCycle: billingCycle,
        ),
      );

      switch (outcome.status) {
        case PaymentCheckoutOutcomeStatus.cancelled:
          tx = _copyTx(
            tx,
            status: PaymentTransactionStatus.cancelled,
            failureReason: outcome.failureCode ?? 'PAYMENT_CANCELLED',
          );
          await _saveTx(tx);
          return PaymentVerificationResult(
            verified: false,
            transaction: tx,
            failureCode: 'PAYMENT_CANCELLED',
          );
        case PaymentCheckoutOutcomeStatus.notConfigured:
        case PaymentCheckoutOutcomeStatus.failed:
          tx = _copyTx(
            tx,
            status: PaymentTransactionStatus.failed,
            failureReason: outcome.failureCode ?? 'PAYMENT_FAILED',
          );
          await _saveTx(tx);
          return PaymentVerificationResult(
            verified: false,
            transaction: tx,
            failureCode: outcome.failureCode ?? 'PAYMENT_FAILED',
            failureMessage: outcome.failureMessage,
          );
        case PaymentCheckoutOutcomeStatus.completedPendingVerification:
          break;
      }

      // Mandatory server-side verification before granting entitlement.
      final verifyResp = await client.functions.invoke(
        'verify-razorpay-payment',
        body: {
          'transaction_id': txId,
          'installation_id': installationId,
          'plan_id': plan.id,
          'billing_cycle': billingCycle.dbValue,
          'razorpay_order_id': outcome.orderId ?? orderId,
          'razorpay_payment_id': outcome.paymentId,
          'razorpay_signature': outcome.signature,
        },
      );
      final verifyData = verifyResp.data;
      final isVerified =
          verifyResp.status == 200 &&
          verifyData is Map<String, dynamic> &&
          verifyData['verified'] == true;

      if (!isVerified) {
        tx = _copyTx(
          tx,
          paymentId: outcome.paymentId,
          status: PaymentTransactionStatus.failed,
          failureReason: 'SERVER_VERIFICATION_FAILED',
        );
        await _saveTx(tx);
        return PaymentVerificationResult(
          verified: false,
          transaction: tx,
          failureCode: 'SERVER_VERIFICATION_FAILED',
        );
      }

      final verifiedAt = IstDateTimeHelper.nowUtcMillis();
      final startedAt =
          (verifyData['started_at_utc'] as num?)?.toInt() ?? verifiedAt;
      final expiresAt =
          (verifyData['expires_at_utc'] as num?)?.toInt() ??
          (startedAt +
              billingCycle.durationDays * Duration.millisecondsPerDay);

      tx = _copyTx(
        tx,
        paymentId: outcome.paymentId,
        status: PaymentTransactionStatus.verified,
        verifiedAtUtc: verifiedAt,
      );
      await _saveTx(tx);

      await _entitlementRepository.activateVerifiedSubscription(
        plan: plan,
        billingCycle: billingCycle,
        startedAtUtc: startedAt,
        expiresAtUtc: expiresAt,
        verifiedAtUtc: verifiedAt,
      );

      return PaymentVerificationResult(
        verified: true,
        transaction: tx,
        startedAtUtc: startedAt,
        expiresAtUtc: expiresAt,
      );
    } catch (e) {
      _logger.warning('Subscription purchase failed', error: e);
      tx = _copyTx(
        tx,
        status: PaymentTransactionStatus.failed,
        failureReason: 'PAYMENT_NETWORK_OR_SERVER_ERROR',
      );
      await _saveTx(tx);
      return PaymentVerificationResult(
        verified: false,
        transaction: tx,
        failureCode: 'PAYMENT_NETWORK_OR_SERVER_ERROR',
      );
    }
  }

  Future<void> _saveTx(PaymentTransactionEntity tx) {
    return _db.licensingDao.upsertPaymentTransaction(
      PaymentTransactionsCompanion(
        id: Value(tx.id),
        planId: Value(tx.planId),
        planName: Value(tx.planName),
        billingCycle: Value(tx.billingCycle.dbValue),
        amountPaise: Value(tx.amountPaise),
        currency: Value(tx.currency),
        provider: Value(tx.provider),
        orderId: Value(tx.orderId),
        paymentId: Value(tx.paymentId),
        status: Value(tx.status.dbValue),
        failureReason: Value(tx.failureReason),
        createdAt: Value(tx.createdAtUtc),
        verifiedAt: Value(tx.verifiedAtUtc),
      ),
    );
  }

  PaymentTransactionEntity _copyTx(
    PaymentTransactionEntity tx, {
    String? orderId,
    String? paymentId,
    int? amountPaise,
    PaymentTransactionStatus? status,
    String? failureReason,
    int? verifiedAtUtc,
  }) {
    return PaymentTransactionEntity(
      id: tx.id,
      planId: tx.planId,
      planName: tx.planName,
      billingCycle: tx.billingCycle,
      amountPaise: amountPaise ?? tx.amountPaise,
      currency: tx.currency,
      provider: tx.provider,
      orderId: orderId ?? tx.orderId,
      paymentId: paymentId ?? tx.paymentId,
      status: status ?? tx.status,
      failureReason: failureReason ?? tx.failureReason,
      createdAtUtc: tx.createdAtUtc,
      verifiedAtUtc: verifiedAtUtc ?? tx.verifiedAtUtc,
    );
  }
}
