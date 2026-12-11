import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';

/// Centralized, pure-Dart entitlement evaluation rules for StitchFlow.
///
/// Keeps all trial countdown, clock-tamper detection, subscription expiry,
/// feature gating, and plan quota rules in one deterministic place.
final class EntitlementPolicy {
  const EntitlementPolicy();

  /// Exact 30-day free trial duration.
  static const int trialDurationDays = 30;
  static const int trialDurationMillis =
      trialDurationDays * Duration.millisecondsPerDay;

  /// Tolerates minor NTP/timezone jitter (15 minutes) before flagging backward
  /// device clock manipulation.
  static const int clockRollbackToleranceMillis = 15 * 60 * 1000;

  /// Minimum and maximum days allowed per single secret-key trial extension.
  static const int minExtensionDays = 1;
  static const int maxExtensionDays = 365;

  /// All features unlocked during the 30-day Free Trial (strictly local-only;
  /// cloud sync & team management require an eligible paid subscription).
  static const Set<AppFeature> trialFeatures = {
    AppFeature.viewAndExportData,
    AppFeature.createOrEditData,
    AppFeature.partiesAndPnl,
    AppFeature.cashbookAndExpenses,
    AppFeature.advancedReports,
    AppFeature.aiAssistant,
  };

  static const Set<AppFeature> starterFeatures = {
    AppFeature.viewAndExportData,
    AppFeature.createOrEditData,
  };

  static const Set<AppFeature> professionalFeatures = {
    AppFeature.viewAndExportData,
    AppFeature.createOrEditData,
    AppFeature.partiesAndPnl,
    AppFeature.cashbookAndExpenses,
    AppFeature.advancedReports,
    AppFeature.aiAssistant,
  };

  static const Set<AppFeature> businessFeatures = {
    AppFeature.viewAndExportData,
    AppFeature.createOrEditData,
    AppFeature.partiesAndPnl,
    AppFeature.cashbookAndExpenses,
    AppFeature.advancedReports,
    AppFeature.aiAssistant,
    AppFeature.cloudSync,
    AppFeature.teamManagement,
  };

  static Set<AppFeature> featuresForTier(PlanTier tier) => switch (tier) {
    PlanTier.trial => trialFeatures,
    PlanTier.starter => starterFeatures,
    PlanTier.professional => professionalFeatures,
    PlanTier.business => businessFeatures,
  };

  /// Default fallback plan catalog (overridden dynamically when remote or
  /// cached plan config is present).
  static List<SubscriptionPlan> defaultPlans() => const [
    SubscriptionPlan(
      id: 'plan_starter',
      tier: PlanTier.starter,
      nameEn: 'Starter',
      nameGu: 'સ્ટાર્ટર',
      subtitleEn: 'For small tailoring workshops starting digital tracking',
      subtitleGu: 'નાના ટેલરિંગ વર્કશોપ માટે કોર ડિજિટલ ટ્રેકિંગ',
      monthlyPricePaise: 29900, // ₹299/mo
      yearlyPricePaise: 299000, // ₹2,990/yr
      maxWorkers: 10,
      maxActiveLots: 25,
      features: starterFeatures,
      sortOrder: 1,
    ),
    SubscriptionPlan(
      id: 'plan_professional',
      tier: PlanTier.professional,
      nameEn: 'Professional',
      nameGu: 'પ્રોફેશનલ',
      subtitleEn: 'Full local workshop ERP, parties, cashbook & advanced reports',
      subtitleGu: 'સંપૂર્ણ લોકલ ERP, પાર્ટી ખાતા, કેશબુક અને એડવાન્સ રિપોર્ટ્સ',
      monthlyPricePaise: 59900, // ₹599/mo
      yearlyPricePaise: 599000, // ₹5,990/yr
      maxWorkers: null,
      maxActiveLots: null,
      features: professionalFeatures,
      sortOrder: 2,
      isRecommended: true,
    ),
    SubscriptionPlan(
      id: 'plan_business',
      tier: PlanTier.business,
      nameEn: 'Business',
      nameGu: 'બિઝનેસ',
      subtitleEn: 'Garment factories with Cloud Sync, multi-device & team roles',
      subtitleGu: 'ક્લાઉડ સિંક, મલ્ટી-ડિવાઇસ અને ટીમ રોલ સાથે ગારમેન્ટ ફેક્ટરી માટે',
      monthlyPricePaise: 99900, // ₹999/mo
      yearlyPricePaise: 999000, // ₹9,990/yr
      maxWorkers: null,
      maxActiveLots: null,
      features: businessFeatures,
      sortOrder: 3,
    ),
  ];

  /// Evaluates current [EntitlementSnapshot] deterministically from persisted
  /// entitlement timestamps and [nowUtcMs].
  EntitlementSnapshot evaluate({
    required String installationId,
    required int trialStartedAtUtc,
    required int trialExpiresAtUtc,
    required int trialExtendedDaysTotal,
    required int trialExtensionsCount,
    required int maxSeenUtcMs,
    required int nowUtcMs,
    SubscriptionPlan? activePlan,
    BillingCycle? billingCycle,
    int? subscriptionStartedAtUtc,
    int? subscriptionExpiresAtUtc,
    bool cloudSyncConsented = false,
    bool hasSeenTrialWelcome = false,
    int? lastReminderDayBucket,
    int? lastVerifiedAtUtc,
  }) {
    final isClockTampered =
        nowUtcMs < (maxSeenUtcMs - clockRollbackToleranceMillis);
    final effectiveMaxSeen = nowUtcMs > maxSeenUtcMs ? nowUtcMs : maxSeenUtcMs;

    final hasValidSub =
        !isClockTampered &&
        activePlan != null &&
        subscriptionExpiresAtUtc != null &&
        subscriptionExpiresAtUtc > nowUtcMs;

    final hasValidTrial = !isClockTampered && trialExpiresAtUtc > nowUtcMs;

    final AppAccessState state;
    final PlanTier tier;
    final Set<AppFeature> features;

    if (hasValidSub) {
      state = AppAccessState.subscriptionActive;
      tier = activePlan.tier;
      features = activePlan.features;
    } else if (hasValidTrial) {
      state = AppAccessState.trialActive;
      tier = PlanTier.trial;
      features = trialFeatures;
    } else {
      state = AppAccessState.expired;
      tier = activePlan?.tier ?? PlanTier.trial;
      features = const {AppFeature.viewAndExportData};
    }

    return EntitlementSnapshot(
      installationId: installationId,
      accessState: state,
      activeTier: tier,
      trialStartedAtUtc: trialStartedAtUtc,
      trialExpiresAtUtc: trialExpiresAtUtc,
      trialExtendedDaysTotal: trialExtendedDaysTotal,
      trialExtensionsCount: trialExtensionsCount,
      maxSeenUtcMs: effectiveMaxSeen,
      evaluatedAtUtc: nowUtcMs,
      activePlanId: activePlan?.id,
      activePlanNameEn: activePlan?.nameEn,
      activePlanNameGu: activePlan?.nameGu,
      billingCycle: billingCycle,
      subscriptionStartedAtUtc: subscriptionStartedAtUtc,
      subscriptionExpiresAtUtc: subscriptionExpiresAtUtc,
      maxWorkers: hasValidSub ? activePlan.maxWorkers : null,
      maxActiveLots: hasValidSub ? activePlan.maxActiveLots : null,
      allowedFeatures: features,
      cloudSyncConsented: cloudSyncConsented,
      hasSeenTrialWelcome: hasSeenTrialWelcome,
      isClockTampered: isClockTampered,
      lastReminderDayBucket: lastReminderDayBucket,
      lastVerifiedAtUtc: lastVerifiedAtUtc,
    );
  }

  /// Checks whether adding another worker is within the active plan quota.
  bool canAddWorker(EntitlementSnapshot snapshot, int currentActiveWorkers) {
    if (!snapshot.hasFeature(AppFeature.createOrEditData)) return false;
    final limit = snapshot.maxWorkers;
    return limit == null || currentActiveWorkers < limit;
  }

  /// Checks whether creating another active lot is within the active plan quota.
  bool canAddLot(EntitlementSnapshot snapshot, int currentActiveLots) {
    if (!snapshot.hasFeature(AppFeature.createOrEditData)) return false;
    final limit = snapshot.maxActiveLots;
    return limit == null || currentActiveLots < limit;
  }

  /// Reminder bucket (`7`, `3`, `1`, `0`) used to show a single non-intrusive
  /// reminder per threshold day without nagging popups.
  int? reminderBucketFor(EntitlementSnapshot snapshot) {
    if (!snapshot.isTrial || !snapshot.isTrialApproachingExpiry) return null;
    final days = snapshot.remainingDays;
    if (snapshot.expiresToday || days <= 1) return 0;
    if (days <= 3) return 3;
    if (days <= 7) return 7;
    return null;
  }
}
