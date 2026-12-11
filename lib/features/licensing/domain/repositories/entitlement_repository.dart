import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';

/// Centralized entitlement & trial lifecycle repository.
abstract interface class EntitlementRepository {
  /// Initializes or loads the existing entitlement without restarting the trial.
  Future<EntitlementSnapshot> initializeOrLoadEntitlement({int? nowUtcMillis});

  /// Re-evaluates the current entitlement (e.g., on app resume or clock change).
  Future<EntitlementSnapshot> refreshEntitlement({int? nowUtcMillis});

  /// Marks that the user saw and dismissed the first-launch Trial Welcome screen.
  Future<EntitlementSnapshot> markTrialWelcomeSeen();

  /// Records that the non-intrusive reminder for [bucket] was acknowledged.
  Future<EntitlementSnapshot> acknowledgeReminderBucket(int bucket);

  /// Verifies [secretKey] against the build-time salted digest without mutating state.
  bool verifySecretKey(String secretKey);

  /// Returns true when secret-key extension is configured for this build.
  bool get isSecretKeyConfigured;

  /// Verifies [secretKey] and extends the trial by [days] (1..365), preserving
  /// all local workshop data and writing an audit log entry.
  Future<TrialExtensionResult> extendTrialWithSecretKey({
    required String secretKey,
    required int days,
    int? nowUtcMillis,
  });

  /// Activates a server-verified paid subscription entitlement.
  Future<EntitlementSnapshot> activateVerifiedSubscription({
    required SubscriptionPlan plan,
    required BillingCycle billingCycle,
    required int startedAtUtc,
    required int expiresAtUtc,
    int? verifiedAtUtc,
  });

  /// Stores the customer's explicit consent decision for cloud synchronization.
  Future<EntitlementSnapshot> setCloudSyncConsent(bool consented);
}
