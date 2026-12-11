/// High-level access state governing the entire StitchFlow application.
enum AppAccessState {
  trialActive('TRIAL_ACTIVE'),
  subscriptionActive('SUBSCRIPTION_ACTIVE'),
  expired('EXPIRED');

  const AppAccessState(this.dbValue);

  final String dbValue;

  static AppAccessState fromDb(String? raw) {
    return AppAccessState.values.firstWhere(
      (v) => v.dbValue == raw,
      orElse: () => AppAccessState.expired,
    );
  }
}

/// Configurable plan tiers.
enum PlanTier {
  trial('trial'),
  starter('starter'),
  professional('professional'),
  business('business');

  const PlanTier(this.code);

  final String code;

  static PlanTier fromCode(String? raw) {
    return PlanTier.values.firstWhere(
      (v) => v.code == raw,
      orElse: () => PlanTier.starter,
    );
  }
}

/// Supported subscription billing cycles.
enum BillingCycle {
  monthly('MONTHLY'),
  yearly('YEARLY');

  const BillingCycle(this.dbValue);

  final String dbValue;

  int get durationDays => this == BillingCycle.yearly ? 365 : 30;

  static BillingCycle fromDb(String? raw) {
    return BillingCycle.values.firstWhere(
      (v) => v.dbValue == raw,
      orElse: () => BillingCycle.monthly,
    );
  }
}

/// Centralized feature capabilities evaluated by [EntitlementPolicy].
enum AppFeature {
  /// Viewing existing lots, workers, production, ledgers, and exporting backups/reports.
  viewAndExportData,

  /// Creating, editing, issuing, settling, paying, or reversing business records.
  createOrEditData,

  /// Parties/buyers, dispatch challans, buyer returns, and lot P&L.
  partiesAndPnl,

  /// Workshop expenses & cash/bank book.
  cashbookAndExpenses,

  /// Advanced multi-category business reports & Excel/PDF exports.
  advancedReports,

  /// AI Copilot assistant.
  aiAssistant,

  /// Cloud synchronization (Supabase push/pull/media sync).
  cloudSync,

  /// Multi-user team RBAC & invites.
  teamManagement,
}

/// Configurable subscription plan definition (never hardcoded in UI widgets).
final class SubscriptionPlan {
  const SubscriptionPlan({
    required this.id,
    required this.tier,
    required this.nameEn,
    required this.nameGu,
    required this.subtitleEn,
    required this.subtitleGu,
    required this.monthlyPricePaise,
    required this.yearlyPricePaise,
    required this.features,
    this.maxWorkers,
    this.maxActiveLots,
    this.sortOrder = 0,
    this.isRecommended = false,
  });

  final String id;
  final PlanTier tier;
  final String nameEn;
  final String nameGu;
  final String subtitleEn;
  final String subtitleGu;
  final int monthlyPricePaise;
  final int yearlyPricePaise;
  final Set<AppFeature> features;
  final int? maxWorkers;
  final int? maxActiveLots;
  final int sortOrder;
  final bool isRecommended;

  int pricePaiseFor(BillingCycle cycle) =>
      cycle == BillingCycle.yearly ? yearlyPricePaise : monthlyPricePaise;

  String localizedName(String localeCode) =>
      localeCode == 'gu' ? nameGu : nameEn;

  String localizedSubtitle(String localeCode) =>
      localeCode == 'gu' ? subtitleGu : subtitleEn;
}

/// Immutable snapshot of the workshop's current license / trial / subscription state.
final class EntitlementSnapshot {
  const EntitlementSnapshot({
    required this.installationId,
    required this.accessState,
    required this.activeTier,
    required this.trialStartedAtUtc,
    required this.trialExpiresAtUtc,
    required this.trialExtendedDaysTotal,
    required this.trialExtensionsCount,
    required this.maxSeenUtcMs,
    required this.evaluatedAtUtc,
    this.activePlanId,
    this.activePlanNameEn,
    this.activePlanNameGu,
    this.billingCycle,
    this.subscriptionStartedAtUtc,
    this.subscriptionExpiresAtUtc,
    this.maxWorkers,
    this.maxActiveLots,
    this.allowedFeatures = const {AppFeature.viewAndExportData},
    this.cloudSyncConsented = false,
    this.hasSeenTrialWelcome = false,
    this.isClockTampered = false,
    this.lastReminderDayBucket,
    this.lastVerifiedAtUtc,
  });

  final String installationId;
  final AppAccessState accessState;
  final PlanTier activeTier;
  final int trialStartedAtUtc;
  final int trialExpiresAtUtc;
  final int trialExtendedDaysTotal;
  final int trialExtensionsCount;
  final int maxSeenUtcMs;
  final int evaluatedAtUtc;

  final String? activePlanId;
  final String? activePlanNameEn;
  final String? activePlanNameGu;
  final BillingCycle? billingCycle;
  final int? subscriptionStartedAtUtc;
  final int? subscriptionExpiresAtUtc;
  final int? maxWorkers;
  final int? maxActiveLots;
  final Set<AppFeature> allowedFeatures;
  final bool cloudSyncConsented;
  final bool hasSeenTrialWelcome;
  final bool isClockTampered;
  final int? lastReminderDayBucket;
  final int? lastVerifiedAtUtc;

  bool get isTrial => accessState == AppAccessState.trialActive;
  bool get isSubscribed => accessState == AppAccessState.subscriptionActive;
  bool get isExpired => accessState == AppAccessState.expired;
  bool get isReadOnly => isExpired;

  int get effectiveExpiresAtUtc =>
      isSubscribed && subscriptionExpiresAtUtc != null
          ? subscriptionExpiresAtUtc!
          : trialExpiresAtUtc;

  int get remainingMillis {
    final diff = effectiveExpiresAtUtc - evaluatedAtUtc;
    return diff > 0 ? diff : 0;
  }

  /// Whole days remaining (rounded up while > 0, 0 when expired or expires today < 24h?
  /// Wait: when 0..24h remain, `inDays` is 0 while `remainingMillis > 0` -> "expires today").
  int get remainingDays {
    if (isExpired || remainingMillis <= 0) return 0;
    return (remainingMillis / Duration.millisecondsPerDay).ceil();
  }

  /// True when less than 24 hours remain on an active trial/subscription.
  bool get expiresToday =>
      !isExpired &&
      remainingMillis > 0 &&
      remainingMillis <= Duration.millisecondsPerDay;

  bool get isTrialApproachingExpiry => isTrial && remainingDays <= 7;

  bool get canUseCloudSync =>
      !isExpired && allowedFeatures.contains(AppFeature.cloudSync);

  bool hasFeature(AppFeature feature) {
    if (feature == AppFeature.viewAndExportData) return true;
    if (isExpired) return false;
    return allowedFeatures.contains(feature);
  }
}

/// Result of verifying & applying a secret-key trial extension.
final class TrialExtensionResult {
  const TrialExtensionResult({
    required this.addedDays,
    required this.previousExpiryUtc,
    required this.newExpiryUtc,
    required this.snapshot,
  });

  final int addedDays;
  final int previousExpiryUtc;
  final int newExpiryUtc;
  final EntitlementSnapshot snapshot;
}

/// Local transaction record entity for subscription payments.
enum PaymentTransactionStatus {
  created('CREATED'),
  pending('PENDING'),
  verified('VERIFIED'),
  failed('FAILED'),
  cancelled('CANCELLED');

  const PaymentTransactionStatus(this.dbValue);

  final String dbValue;

  static PaymentTransactionStatus fromDb(String? raw) {
    return PaymentTransactionStatus.values.firstWhere(
      (v) => v.dbValue == raw,
      orElse: () => PaymentTransactionStatus.failed,
    );
  }
}

final class PaymentTransactionEntity {
  const PaymentTransactionEntity({
    required this.id,
    required this.planId,
    required this.planName,
    required this.billingCycle,
    required this.amountPaise,
    required this.currency,
    required this.provider,
    required this.status,
    required this.createdAtUtc,
    this.orderId,
    this.paymentId,
    this.failureReason,
    this.verifiedAtUtc,
  });

  final String id;
  final String planId;
  final String planName;
  final BillingCycle billingCycle;
  final int amountPaise;
  final String currency;
  final String provider;
  final String? orderId;
  final String? paymentId;
  final PaymentTransactionStatus status;
  final String? failureReason;
  final int createdAtUtc;
  final int? verifiedAtUtc;
}
