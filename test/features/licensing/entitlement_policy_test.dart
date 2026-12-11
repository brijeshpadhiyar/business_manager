import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/config/app_logger.dart';
import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/features/licensing/data/repositories/entitlement_repository_impl.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/domain/services/entitlement_policy.dart';
import 'package:business_manager/features/licensing/domain/services/secret_key_verifier.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const policy = EntitlementPolicy();
  const baseStart = 1767225600000; // 2026-01-01T00:00:00Z

  group('EntitlementPolicy pure-Dart rules', () {
    test('30-day trial evaluates remaining days, reminder buckets, and local-only features', () {
      const expiry = baseStart + EntitlementPolicy.trialDurationMillis;

      // Day 0 (30 days remaining)
      final day0 = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: expiry,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: baseStart,
        nowUtcMs: baseStart,
      );
      expect(day0.accessState, AppAccessState.trialActive);
      expect(day0.remainingDays, 30);
      expect(day0.isTrialApproachingExpiry, isFalse);
      expect(day0.hasFeature(AppFeature.createOrEditData), isTrue);
      expect(day0.hasFeature(AppFeature.partiesAndPnl), isTrue);
      expect(day0.hasFeature(AppFeature.cloudSync), isFalse);
      expect(policy.reminderBucketFor(day0), isNull);

      // Day 23 (7 days remaining) -> reminder bucket 7
      final day23 = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: expiry,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: baseStart + 23 * Duration.millisecondsPerDay,
        nowUtcMs: baseStart + 23 * Duration.millisecondsPerDay,
      );
      expect(day23.remainingDays, 7);
      expect(day23.isTrialApproachingExpiry, isTrue);
      expect(policy.reminderBucketFor(day23), 7);

      // Day 27 (3 days remaining) -> reminder bucket 3
      final day27 = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: expiry,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: baseStart + 27 * Duration.millisecondsPerDay,
        nowUtcMs: baseStart + 27 * Duration.millisecondsPerDay,
      );
      expect(day27.remainingDays, 3);
      expect(policy.reminderBucketFor(day27), 3);

      // Final 12 hours -> expiresToday == true, bucket 0
      final finalHours = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: expiry,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: expiry - 12 * Duration.millisecondsPerHour,
        nowUtcMs: expiry - 12 * Duration.millisecondsPerHour,
      );
      expect(finalHours.expiresToday, isTrue);
      expect(policy.reminderBucketFor(finalHours), 0);

      // After expiry -> expired read-only; view/export stays allowed
      final expired = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: expiry,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: expiry + 1000,
        nowUtcMs: expiry + 1000,
      );
      expect(expired.accessState, AppAccessState.expired);
      expect(expired.isReadOnly, isTrue);
      expect(expired.remainingDays, 0);
      expect(expired.hasFeature(AppFeature.viewAndExportData), isTrue);
      expect(expired.hasFeature(AppFeature.createOrEditData), isFalse);
      expect(expired.hasFeature(AppFeature.cloudSync), isFalse);
    });

    test('detects backward clock tampering beyond tolerance and enters read-only', () {
      const expiry = baseStart + EntitlementPolicy.trialDurationMillis;
      const maxSeen = baseStart + 20 * Duration.millisecondsPerDay;
      const rolledBackNow = baseStart + 2 * Duration.millisecondsPerDay;

      final tampered = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: expiry,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: maxSeen,
        nowUtcMs: rolledBackNow,
      );
      expect(tampered.isClockTampered, isTrue);
      expect(tampered.accessState, AppAccessState.expired);
      expect(tampered.hasFeature(AppFeature.createOrEditData), isFalse);
      expect(tampered.hasFeature(AppFeature.viewAndExportData), isTrue);
    });

    test('plan tiers enforce quotas and cloud sync gating properly', () {
      final plans = EntitlementPolicy.defaultPlans();
      final starter = plans.firstWhere((p) => p.tier == PlanTier.starter);
      final pro = plans.firstWhere((p) => p.tier == PlanTier.professional);
      final biz = plans.firstWhere((p) => p.tier == PlanTier.business);

      final starterSnap = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: baseStart,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: baseStart,
        nowUtcMs: baseStart,
        activePlan: starter,
        billingCycle: BillingCycle.monthly,
        subscriptionStartedAtUtc: baseStart,
        subscriptionExpiresAtUtc: baseStart + 30 * Duration.millisecondsPerDay,
      );
      expect(starterSnap.isSubscribed, isTrue);
      expect(starterSnap.hasFeature(AppFeature.createOrEditData), isTrue);
      expect(starterSnap.hasFeature(AppFeature.partiesAndPnl), isFalse);
      expect(starterSnap.hasFeature(AppFeature.cloudSync), isFalse);
      expect(policy.canAddWorker(starterSnap, 9), isTrue);
      expect(policy.canAddWorker(starterSnap, 10), isFalse);

      final proSnap = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: baseStart,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: baseStart,
        nowUtcMs: baseStart,
        activePlan: pro,
        billingCycle: BillingCycle.yearly,
        subscriptionStartedAtUtc: baseStart,
        subscriptionExpiresAtUtc: baseStart + 365 * Duration.millisecondsPerDay,
      );
      expect(proSnap.hasFeature(AppFeature.partiesAndPnl), isTrue);
      expect(proSnap.hasFeature(AppFeature.cashbookAndExpenses), isTrue);
      expect(proSnap.hasFeature(AppFeature.cloudSync), isFalse);

      final bizSnap = policy.evaluate(
        installationId: 'inst-1',
        trialStartedAtUtc: baseStart,
        trialExpiresAtUtc: baseStart,
        trialExtendedDaysTotal: 0,
        trialExtensionsCount: 0,
        maxSeenUtcMs: baseStart,
        nowUtcMs: baseStart,
        activePlan: biz,
        billingCycle: BillingCycle.monthly,
        subscriptionStartedAtUtc: baseStart,
        subscriptionExpiresAtUtc: baseStart + 30 * Duration.millisecondsPerDay,
      );
      expect(bizSnap.hasFeature(AppFeature.cloudSync), isTrue);
      expect(bizSnap.hasFeature(AppFeature.teamManagement), isTrue);
    });
  });

  group('SecretKeyVerifier & EntitlementRepositoryImpl', () {
    test('SecretKeyVerifier validates salted SHA-256 digest in constant time', () {
      const salt = 'test-salt-1';
      final hash = SecretKeyVerifier.computeSaltedHashHex(
        salt: salt,
        rawKey: 'MY-SECRET-ADMIN-KEY',
      );
      final verifier = SecretKeyVerifier(salt: salt, expectedHashHex: hash);

      expect(verifier.isConfigured, isTrue);
      expect(verifier.verify('MY-SECRET-ADMIN-KEY'), isTrue);
      expect(verifier.verify('  MY-SECRET-ADMIN-KEY  '), isTrue);
      expect(verifier.verify('wrong-key'), isFalse);
      expect(verifier.verify(''), isFalse);
    });

    test('first launch activates 30-day trial, reopening preserves it, and secret key extends expired trial while preserving DB data', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final config = AppConfig.dev();
      final repo = EntitlementRepositoryImpl(
        config,
        db,
        IdGenerator(),
        AppLogger(config),
      );

      // 1. First install activates 30-day trial
      final first = await repo.initializeOrLoadEntitlement(nowUtcMillis: baseStart);
      expect(first.accessState, AppAccessState.trialActive);
      expect(first.remainingDays, 30);
      expect(first.hasSeenTrialWelcome, isFalse);

      // Seed a lot in DB to prove data is preserved across expiry & extension
      await db.customInsert(
        'INSERT INTO lots (id, lot_number, title, status, recorded_at, transaction_at, created_at, updated_at) '
        "VALUES ('lot-1', 'LOT-001', 'Test Kurta', 'ACTIVE', ?, ?, ?, ?)",
        variables: [
          for (var i = 0; i < 4; i++) const Variable<int>(baseStart),
        ],
      );

      // 2. Reopening 5 days later does NOT restart the 30-day trial
      final reopened = await repo.initializeOrLoadEntitlement(
        nowUtcMillis: baseStart + 5 * Duration.millisecondsPerDay,
      );
      expect(reopened.installationId, first.installationId);
      expect(reopened.trialStartedAtUtc, first.trialStartedAtUtc);
      expect(reopened.trialExpiresAtUtc, first.trialExpiresAtUtc);
      expect(reopened.remainingDays, 25);

      // 3. Simulate expiry at day 31 -> Read-Only, data preserved
      const day31 = baseStart + 31 * Duration.millisecondsPerDay;
      final expired = await repo.refreshEntitlement(nowUtcMillis: day31);
      expect(expired.isExpired, isTrue);
      expect(expired.isReadOnly, isTrue);

      final lotsStillPresent = await db.customSelect('SELECT COUNT(*) AS c FROM lots').getSingle();
      expect(lotsStillPresent.read<int>('c'), 1);

      // 4. Wrong secret key throws DomainValidationException
      await expectLater(
        () => repo.extendTrialWithSecretKey(
          secretKey: 'INVALID-KEY',
          days: 15,
          nowUtcMillis: day31,
        ),
        throwsA(
          isA<DomainValidationException>().having(
            (e) => e.code,
            'code',
            'INVALID_TRIAL_EXTEND_KEY',
          ),
        ),
      );

      // 5. Valid dev secret key extends trial by 15 days from day31
      final ext = await repo.extendTrialWithSecretKey(
        secretKey: 'STITCHFLOW-DEV-EXTEND',
        days: 15,
        nowUtcMillis: day31,
      );
      expect(ext.addedDays, 15);
      expect(ext.snapshot.isTrial, isTrue);
      expect(ext.snapshot.remainingDays, 15);
      expect(ext.snapshot.trialExtendedDaysTotal, 15);
      expect(ext.snapshot.trialExtensionsCount, 1);

      // Audit log recorded & lot still intact
      final logs = await db.attachmentAuditDao.getAuditLogsForEntity(
        'entitlement',
        first.installationId,
      );
      expect(logs.any((l) => l.reason == 'TRIAL_EXTENDED_BY_15_DAYS'), isTrue);
      final lotsAfterExtend = await db.customSelect('SELECT COUNT(*) AS c FROM lots').getSingle();
      expect(lotsAfterExtend.read<int>('c'), 1);
    });
  });
}
