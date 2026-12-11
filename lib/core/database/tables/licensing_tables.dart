import 'package:drift/drift.dart';

/// 2.29 `local_entitlement` — Singleton local-only trial & subscription state.
///
/// Mirrors the Android Keystore-sealed entitlement metadata so offline startup
/// is instant and data-preserving. Trial expiry NEVER deletes domain tables.
@DataClassName('LocalEntitlementRow')
class LocalEntitlements extends Table {
  @override
  String get tableName => 'local_entitlement';

  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get installationId => text()();
  TextColumn get accessState => text()();
  IntColumn get trialStartedAtUtc => integer()();
  IntColumn get trialExpiresAtUtc => integer()();
  IntColumn get trialExtendedDaysTotal =>
      integer().withDefault(const Constant(0))();
  IntColumn get trialExtensionsCount =>
      integer().withDefault(const Constant(0))();
  TextColumn get activePlanId => text().nullable()();
  TextColumn get billingCycle => text().nullable()();
  IntColumn get subscriptionStartedAtUtc => integer().nullable()();
  IntColumn get subscriptionExpiresAtUtc => integer().nullable()();
  IntColumn get maxSeenUtcMs => integer()();
  IntColumn get cloudSyncConsented =>
      integer().withDefault(const Constant(0))();
  IntColumn get hasSeenTrialWelcome =>
      integer().withDefault(const Constant(0))();
  IntColumn get lastReminderDayBucket => integer().nullable()();
  IntColumn get lastVerifiedAtUtc => integer().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK(id = 1)',
    "CHECK(access_state IN ('TRIAL_ACTIVE', 'SUBSCRIPTION_ACTIVE', 'EXPIRED'))",
    'CHECK(cloud_sync_consented IN (0, 1))',
    'CHECK(has_seen_trial_welcome IN (0, 1))',
  ];
}

/// 2.30 `subscription_plans_cache` — Configurable subscription plan catalog.
@DataClassName('SubscriptionPlanCacheRow')
class SubscriptionPlansCache extends Table {
  @override
  String get tableName => 'subscription_plans_cache';

  TextColumn get id => text()();
  TextColumn get tierCode => text()();
  TextColumn get nameEn => text()();
  TextColumn get nameGu => text()();
  TextColumn get subtitleEn => text()();
  TextColumn get subtitleGu => text()();
  IntColumn get monthlyPricePaise => integer()();
  IntColumn get yearlyPricePaise => integer()();
  IntColumn get maxWorkers => integer().nullable()();
  IntColumn get maxActiveLots => integer().nullable()();
  TextColumn get featuresJson => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK(monthly_price_paise >= 0)',
    'CHECK(yearly_price_paise >= 0)',
    'CHECK(is_active IN (0, 1))',
  ];
}

/// 2.31 `payment_transactions` — Local record of subscription payment attempts
/// and server-verified activations (never fakes success client-side).
@DataClassName('PaymentTransactionRow')
class PaymentTransactions extends Table {
  @override
  String get tableName => 'payment_transactions';

  TextColumn get id => text()();
  TextColumn get planId => text()();
  TextColumn get planName => text()();
  TextColumn get billingCycle => text()();
  IntColumn get amountPaise => integer()();
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  TextColumn get provider => text()();
  TextColumn get orderId => text().nullable()();
  TextColumn get paymentId => text().nullable()();
  TextColumn get status => text()();
  TextColumn get failureReason => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get verifiedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK(amount_paise >= 0)',
    "CHECK(status IN ('CREATED', 'PENDING', 'VERIFIED', 'FAILED', 'CANCELLED'))",
  ];
}
