import 'dart:convert';

import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/config/app_logger.dart';
import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/core/platform/platform_env.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/domain/repositories/entitlement_repository.dart';
import 'package:business_manager/features/licensing/domain/services/entitlement_policy.dart';
import 'package:business_manager/features/licensing/domain/services/secret_key_verifier.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

/// Hybrid Keystore + Drift SQLite implementation of [EntitlementRepository].
///
/// Security model:
/// - Stores an HMAC/SHA-256 sealed JSON payload + device installation UUID in
///   Android Keystore-backed `flutter_secure_storage` (flavor-isolated namespace,
///   `resetOnError: false`).
/// - Mirrors state in local Drift SQLite (`local_entitlement`) for instant offline
///   startup and SQLite-level visibility, while using the Keystore copy to resist
///   casual DB resets and backward clock tampering (`maxSeenUtcMs`).
/// - Never deletes or resets domain workshop tables upon expiry.
@LazySingleton(as: EntitlementRepository)
final class EntitlementRepositoryImpl implements EntitlementRepository {
  EntitlementRepositoryImpl(
    this._config,
    this._db,
    this._idGenerator,
    this._logger, {
    @ignoreParam FlutterSecureStorage? storageOverride,
    @ignoreParam SecretKeyVerifier? verifierOverride,
    @ignoreParam EntitlementPolicy? policyOverride,
  }) : _storage =
           storageOverride ??
           FlutterSecureStorage(
             aOptions: AndroidOptions(
               resetOnError: false,
               migrateOnAlgorithmChange: true,
               storageNamespace: 'sf_${_config.flavor.name}_licensing',
             ),
           ),
       _verifier =
           verifierOverride ??
           SecretKeyVerifier(
             salt: _config.trialExtendKeySalt,
             expectedHashHex: _config.trialExtendKeyHash,
           ),
       _policy = policyOverride ?? const EntitlementPolicy();

  final AppConfig _config;
  final AppDatabase _db;
  final IdGenerator _idGenerator;
  final AppLogger _logger;
  final FlutterSecureStorage _storage;
  final SecretKeyVerifier _verifier;
  final EntitlementPolicy _policy;
  final Map<String, String>? _testMemoryStore = isFlutterTestEnv
      ? <String, String>{}
      : null;

  String get _sealKey => 'sf_${_config.flavor.name}_entitlement_seal_v1';
  String get _installIdKey => 'sf_${_config.flavor.name}_installation_id_v1';

  Future<String?> _readSecure(String key) async {
    final mem = _testMemoryStore;
    if (mem != null) return mem[key];
    try {
      return await _storage.read(key: key);
    } catch (e) {
      _logger.warning('Secure storage read failed for $key', error: e);
      return null;
    }
  }

  Future<void> _writeSecure(String key, String value) async {
    final mem = _testMemoryStore;
    if (mem != null) {
      mem[key] = value;
      return;
    }
    try {
      await _storage.write(key: key, value: value);
    } catch (e) {
      _logger.warning('Secure storage write failed for $key', error: e);
    }
  }

  String _sealDigest(Map<String, Object?> payload) {
    final canonical = jsonEncode({
      'installationId': payload['installationId'],
      'trialStartedAtUtc': payload['trialStartedAtUtc'],
      'trialExpiresAtUtc': payload['trialExpiresAtUtc'],
      'trialExtendedDaysTotal': payload['trialExtendedDaysTotal'],
      'trialExtensionsCount': payload['trialExtensionsCount'],
      'activePlanId': payload['activePlanId'],
      'billingCycle': payload['billingCycle'],
      'subscriptionStartedAtUtc': payload['subscriptionStartedAtUtc'],
      'subscriptionExpiresAtUtc': payload['subscriptionExpiresAtUtc'],
      'maxSeenUtcMs': payload['maxSeenUtcMs'],
    });
    return sha256
        .convert(utf8.encode('${_config.flavor.name}:$canonical'))
        .toString();
  }

  Future<_StoredEntitlement?> _readSecureEntitlement() async {
    final raw = await _readSecure(_sealKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final sig = decoded['sig'] as String?;
      if (sig != _sealDigest(decoded)) {
        _logger.warning('Entitlement secure seal mismatch detected');
        return null;
      }
      return _StoredEntitlement.fromJson(decoded);
    } catch (e) {
      _logger.warning('Failed to parse sealed entitlement', error: e);
      return null;
    }
  }

  Future<void> _writeSecureEntitlement(_StoredEntitlement data) async {
    final map = data.toJson();
    map['sig'] = _sealDigest(map);
    await _writeSecure(_installIdKey, data.installationId);
    await _writeSecure(_sealKey, jsonEncode(map));
  }

  Future<String> _resolveInstallationId() async {
    final existing = await _readSecure(_installIdKey);
    if (existing != null && existing.trim().isNotEmpty) {
      return existing.trim();
    }
    final dbRow = await _db.licensingDao.getEntitlement();
    if (dbRow != null && dbRow.installationId.trim().isNotEmpty) {
      await _writeSecure(_installIdKey, dbRow.installationId.trim());
      return dbRow.installationId.trim();
    }
    final fresh = _idGenerator.nextEntityId();
    await _writeSecure(_installIdKey, fresh);
    return fresh;
  }

  Future<SubscriptionPlan?> _resolvePlanById(String? planId) async {
    if (planId == null || planId.isEmpty) return null;
    final cached = await _db.licensingDao.getCachedPlans();
    for (final row in cached) {
      if (row.id == planId) {
        final tier = PlanTier.fromCode(row.tierCode);
        return SubscriptionPlan(
          id: row.id,
          tier: tier,
          nameEn: row.nameEn,
          nameGu: row.nameGu,
          subtitleEn: row.subtitleEn,
          subtitleGu: row.subtitleGu,
          monthlyPricePaise: row.monthlyPricePaise,
          yearlyPricePaise: row.yearlyPricePaise,
          maxWorkers: row.maxWorkers,
          maxActiveLots: row.maxActiveLots,
          features: EntitlementPolicy.featuresForTier(tier),
          sortOrder: row.sortOrder,
          isRecommended: tier == PlanTier.professional,
        );
      }
    }
    for (final plan in EntitlementPolicy.defaultPlans()) {
      if (plan.id == planId) return plan;
    }
    return null;
  }

  Future<EntitlementSnapshot> _persistAndEvaluate(
    _StoredEntitlement stored,
    int nowUtcMs, {
    String? auditAction,
    String? auditReason,
    String? previousJson,
  }) async {
    final plan = await _resolvePlanById(stored.activePlanId);
    final snapshot = _policy.evaluate(
      installationId: stored.installationId,
      trialStartedAtUtc: stored.trialStartedAtUtc,
      trialExpiresAtUtc: stored.trialExpiresAtUtc,
      trialExtendedDaysTotal: stored.trialExtendedDaysTotal,
      trialExtensionsCount: stored.trialExtensionsCount,
      maxSeenUtcMs: stored.maxSeenUtcMs,
      nowUtcMs: nowUtcMs,
      activePlan: plan,
      billingCycle: stored.billingCycle == null
          ? null
          : BillingCycle.fromDb(stored.billingCycle),
      subscriptionStartedAtUtc: stored.subscriptionStartedAtUtc,
      subscriptionExpiresAtUtc: stored.subscriptionExpiresAtUtc,
      cloudSyncConsented: stored.cloudSyncConsented,
      hasSeenTrialWelcome: stored.hasSeenTrialWelcome,
      lastReminderDayBucket: stored.lastReminderDayBucket,
      lastVerifiedAtUtc: stored.lastVerifiedAtUtc,
    );

    final updated = stored.copyWith(maxSeenUtcMs: snapshot.maxSeenUtcMs);
    await _writeSecureEntitlement(updated);
    await _db.transaction(() async {
      await _db.licensingDao.upsertEntitlement(
        LocalEntitlementsCompanion(
          id: const Value(1),
          installationId: Value(updated.installationId),
          accessState: Value(snapshot.accessState.dbValue),
          trialStartedAtUtc: Value(updated.trialStartedAtUtc),
          trialExpiresAtUtc: Value(updated.trialExpiresAtUtc),
          trialExtendedDaysTotal: Value(updated.trialExtendedDaysTotal),
          trialExtensionsCount: Value(updated.trialExtensionsCount),
          activePlanId: Value(updated.activePlanId),
          billingCycle: Value(updated.billingCycle),
          subscriptionStartedAtUtc: Value(updated.subscriptionStartedAtUtc),
          subscriptionExpiresAtUtc: Value(updated.subscriptionExpiresAtUtc),
          maxSeenUtcMs: Value(snapshot.maxSeenUtcMs),
          cloudSyncConsented: Value(updated.cloudSyncConsented ? 1 : 0),
          hasSeenTrialWelcome: Value(updated.hasSeenTrialWelcome ? 1 : 0),
          lastReminderDayBucket: Value(updated.lastReminderDayBucket),
          lastVerifiedAtUtc: Value(updated.lastVerifiedAtUtc),
          updatedAt: Value(nowUtcMs),
        ),
      );
      if (auditAction != null) {
        await _db.attachmentAuditDao.insertAuditLog(
          AuditLogsCompanion(
            id: Value(_idGenerator.nextEntityId()),
            entityType: const Value('entitlement'),
            entityId: Value(updated.installationId),
            actionType: Value(auditAction),
            actor: const Value('system'),
            previousValueJson: Value(previousJson),
            newValueJson: Value(jsonEncode(updated.toJson())),
            reason: Value(auditReason),
            transactionAt: Value(nowUtcMs),
            recordedAt: Value(nowUtcMs),
          ),
        );
      }
    });
    return snapshot;
  }

  Future<_StoredEntitlement?> _loadMergedStoredEntitlement() async {
    final secure = await _readSecureEntitlement();
    final dbRow = await _db.licensingDao.getEntitlement();

    if (secure == null && dbRow == null) return null;
    if (secure != null && dbRow == null) return secure;
    if (secure == null && dbRow != null) {
      return _StoredEntitlement.fromDbRow(dbRow);
    }

    // Reconcile Keystore and SQLite conservatively:
    // - Preserve earliest trialStart and highest maxSeenUtcMs against rollback.
    // - Take the higher extension/subscription timestamps when legitimately upgraded.
    final fromDb = _StoredEntitlement.fromDbRow(dbRow!);
    return _StoredEntitlement(
      installationId: secure!.installationId,
      trialStartedAtUtc: secure.trialStartedAtUtc < fromDb.trialStartedAtUtc
          ? secure.trialStartedAtUtc
          : fromDb.trialStartedAtUtc,
      trialExpiresAtUtc: secure.trialExpiresAtUtc > fromDb.trialExpiresAtUtc
          ? secure.trialExpiresAtUtc
          : fromDb.trialExpiresAtUtc,
      trialExtendedDaysTotal:
          secure.trialExtendedDaysTotal > fromDb.trialExtendedDaysTotal
          ? secure.trialExtendedDaysTotal
          : fromDb.trialExtendedDaysTotal,
      trialExtensionsCount:
          secure.trialExtensionsCount > fromDb.trialExtensionsCount
          ? secure.trialExtensionsCount
          : fromDb.trialExtensionsCount,
      activePlanId: secure.activePlanId ?? fromDb.activePlanId,
      billingCycle: secure.billingCycle ?? fromDb.billingCycle,
      subscriptionStartedAtUtc:
          secure.subscriptionStartedAtUtc ?? fromDb.subscriptionStartedAtUtc,
      subscriptionExpiresAtUtc:
          (secure.subscriptionExpiresAtUtc ?? 0) >=
              (fromDb.subscriptionExpiresAtUtc ?? 0)
          ? (secure.subscriptionExpiresAtUtc ?? fromDb.subscriptionExpiresAtUtc)
          : fromDb.subscriptionExpiresAtUtc,
      maxSeenUtcMs: secure.maxSeenUtcMs > fromDb.maxSeenUtcMs
          ? secure.maxSeenUtcMs
          : fromDb.maxSeenUtcMs,
      cloudSyncConsented: secure.cloudSyncConsented || fromDb.cloudSyncConsented,
      hasSeenTrialWelcome:
          secure.hasSeenTrialWelcome || fromDb.hasSeenTrialWelcome,
      lastReminderDayBucket:
          secure.lastReminderDayBucket ?? fromDb.lastReminderDayBucket,
      lastVerifiedAtUtc: secure.lastVerifiedAtUtc ?? fromDb.lastVerifiedAtUtc,
    );
  }

  @override
  Future<EntitlementSnapshot> initializeOrLoadEntitlement({
    int? nowUtcMillis,
  }) async {
    final now = nowUtcMillis ?? IstDateTimeHelper.nowUtcMillis();
    final existing = await _loadMergedStoredEntitlement();
    if (existing != null) {
      return _persistAndEvaluate(existing, now);
    }

    final installId = await _resolveInstallationId();
    final fresh = _StoredEntitlement(
      installationId: installId,
      trialStartedAtUtc: now,
      trialExpiresAtUtc: now + EntitlementPolicy.trialDurationMillis,
      trialExtendedDaysTotal: 0,
      trialExtensionsCount: 0,
      maxSeenUtcMs: now,
      cloudSyncConsented: false,
      hasSeenTrialWelcome: false,
    );
    return _persistAndEvaluate(
      fresh,
      now,
      auditAction: 'CREATE',
      auditReason: 'TRIAL_ACTIVATED_30_DAYS',
    );
  }

  @override
  Future<EntitlementSnapshot> refreshEntitlement({int? nowUtcMillis}) {
    return initializeOrLoadEntitlement(nowUtcMillis: nowUtcMillis);
  }

  @override
  Future<EntitlementSnapshot> markTrialWelcomeSeen() async {
    final now = IstDateTimeHelper.nowUtcMillis();
    final current = await _loadMergedStoredEntitlement();
    if (current == null) {
      final created = await initializeOrLoadEntitlement(nowUtcMillis: now);
      return created;
    }
    if (current.hasSeenTrialWelcome) {
      return _persistAndEvaluate(current, now);
    }
    return _persistAndEvaluate(
      current.copyWith(hasSeenTrialWelcome: true),
      now,
    );
  }

  @override
  Future<EntitlementSnapshot> acknowledgeReminderBucket(int bucket) async {
    final now = IstDateTimeHelper.nowUtcMillis();
    final current = await _loadMergedStoredEntitlement();
    if (current == null) {
      return initializeOrLoadEntitlement(nowUtcMillis: now);
    }
    return _persistAndEvaluate(
      current.copyWith(lastReminderDayBucket: bucket),
      now,
    );
  }

  @override
  bool get isSecretKeyConfigured => _verifier.isConfigured;

  @override
  bool verifySecretKey(String secretKey) => _verifier.verify(secretKey);

  @override
  Future<TrialExtensionResult> extendTrialWithSecretKey({
    required String secretKey,
    required int days,
    int? nowUtcMillis,
  }) async {
    if (!isSecretKeyConfigured) {
      throw const DomainValidationException(
        'TRIAL_EXTEND_NOT_CONFIGURED',
        'Trial extension key is not configured for this build.',
      );
    }
    if (!verifySecretKey(secretKey)) {
      throw const DomainValidationException(
        'INVALID_TRIAL_EXTEND_KEY',
        'Invalid secret extension key.',
      );
    }
    if (days < EntitlementPolicy.minExtensionDays ||
        days > EntitlementPolicy.maxExtensionDays) {
      throw const DomainValidationException(
        'INVALID_TRIAL_EXTEND_DAYS',
        'Extension days must be between 1 and 365.',
      );
    }

    final now = nowUtcMillis ?? IstDateTimeHelper.nowUtcMillis();
    await initializeOrLoadEntitlement(nowUtcMillis: now);
    final current = (await _loadMergedStoredEntitlement())!;
    final previousJson = jsonEncode(current.toJson());
    final previousExpiry = current.trialExpiresAtUtc;
    final baseUtc = now > previousExpiry ? now : previousExpiry;
    final newExpiry = baseUtc + (days * Duration.millisecondsPerDay);

    final updated = current.copyWith(
      trialExpiresAtUtc: newExpiry,
      trialExtendedDaysTotal: current.trialExtendedDaysTotal + days,
      trialExtensionsCount: current.trialExtensionsCount + 1,
      // Reset reminder bucket so the customer sees fresh remaining countdown.
      clearLastReminderDayBucket: true,
      maxSeenUtcMs: now > current.maxSeenUtcMs ? now : current.maxSeenUtcMs,
    );

    final snapshot = await _persistAndEvaluate(
      updated,
      now,
      auditAction: 'UPDATE',
      auditReason: 'TRIAL_EXTENDED_BY_${days}_DAYS',
      previousJson: previousJson,
    );

    return TrialExtensionResult(
      addedDays: days,
      previousExpiryUtc: previousExpiry,
      newExpiryUtc: newExpiry,
      snapshot: snapshot,
    );
  }

  @override
  Future<EntitlementSnapshot> activateVerifiedSubscription({
    required SubscriptionPlan plan,
    required BillingCycle billingCycle,
    required int startedAtUtc,
    required int expiresAtUtc,
    int? verifiedAtUtc,
  }) async {
    final now = verifiedAtUtc ?? IstDateTimeHelper.nowUtcMillis();
    await initializeOrLoadEntitlement(nowUtcMillis: now);
    final current = (await _loadMergedStoredEntitlement())!;
    final previousJson = jsonEncode(current.toJson());

    final updated = current.copyWith(
      activePlanId: plan.id,
      billingCycle: billingCycle.dbValue,
      subscriptionStartedAtUtc: startedAtUtc,
      subscriptionExpiresAtUtc: expiresAtUtc,
      lastVerifiedAtUtc: now,
      hasSeenTrialWelcome: true,
    );

    return _persistAndEvaluate(
      updated,
      now,
      auditAction: 'UPDATE',
      auditReason: 'SUBSCRIPTION_ACTIVATED_${plan.tier.code.toUpperCase()}',
      previousJson: previousJson,
    );
  }

  @override
  Future<EntitlementSnapshot> setCloudSyncConsent(bool consented) async {
    final now = IstDateTimeHelper.nowUtcMillis();
    await initializeOrLoadEntitlement(nowUtcMillis: now);
    final current = (await _loadMergedStoredEntitlement())!;
    final previousJson = jsonEncode(current.toJson());
    return _persistAndEvaluate(
      current.copyWith(cloudSyncConsented: consented),
      now,
      auditAction: 'UPDATE',
      auditReason: consented
          ? 'CLOUD_SYNC_CONSENT_GRANTED'
          : 'CLOUD_SYNC_CONSENT_REVOKED',
      previousJson: previousJson,
    );
  }
}

final class _StoredEntitlement {
  const _StoredEntitlement({
    required this.installationId,
    required this.trialStartedAtUtc,
    required this.trialExpiresAtUtc,
    required this.trialExtendedDaysTotal,
    required this.trialExtensionsCount,
    required this.maxSeenUtcMs,
    required this.cloudSyncConsented,
    required this.hasSeenTrialWelcome,
    this.activePlanId,
    this.billingCycle,
    this.subscriptionStartedAtUtc,
    this.subscriptionExpiresAtUtc,
    this.lastReminderDayBucket,
    this.lastVerifiedAtUtc,
  });

  factory _StoredEntitlement.fromDbRow(LocalEntitlementRow row) {
    return _StoredEntitlement(
      installationId: row.installationId,
      trialStartedAtUtc: row.trialStartedAtUtc,
      trialExpiresAtUtc: row.trialExpiresAtUtc,
      trialExtendedDaysTotal: row.trialExtendedDaysTotal,
      trialExtensionsCount: row.trialExtensionsCount,
      activePlanId: row.activePlanId,
      billingCycle: row.billingCycle,
      subscriptionStartedAtUtc: row.subscriptionStartedAtUtc,
      subscriptionExpiresAtUtc: row.subscriptionExpiresAtUtc,
      maxSeenUtcMs: row.maxSeenUtcMs,
      cloudSyncConsented: row.cloudSyncConsented == 1,
      hasSeenTrialWelcome: row.hasSeenTrialWelcome == 1,
      lastReminderDayBucket: row.lastReminderDayBucket,
      lastVerifiedAtUtc: row.lastVerifiedAtUtc,
    );
  }

  factory _StoredEntitlement.fromJson(Map<String, dynamic> map) {
    return _StoredEntitlement(
      installationId: map['installationId'] as String,
      trialStartedAtUtc: (map['trialStartedAtUtc'] as num).toInt(),
      trialExpiresAtUtc: (map['trialExpiresAtUtc'] as num).toInt(),
      trialExtendedDaysTotal: (map['trialExtendedDaysTotal'] as num).toInt(),
      trialExtensionsCount: (map['trialExtensionsCount'] as num).toInt(),
      activePlanId: map['activePlanId'] as String?,
      billingCycle: map['billingCycle'] as String?,
      subscriptionStartedAtUtc:
          (map['subscriptionStartedAtUtc'] as num?)?.toInt(),
      subscriptionExpiresAtUtc:
          (map['subscriptionExpiresAtUtc'] as num?)?.toInt(),
      maxSeenUtcMs: (map['maxSeenUtcMs'] as num).toInt(),
      cloudSyncConsented: (map['cloudSyncConsented'] as bool?) ?? false,
      hasSeenTrialWelcome: (map['hasSeenTrialWelcome'] as bool?) ?? false,
      lastReminderDayBucket: (map['lastReminderDayBucket'] as num?)?.toInt(),
      lastVerifiedAtUtc: (map['lastVerifiedAtUtc'] as num?)?.toInt(),
    );
  }

  final String installationId;
  final int trialStartedAtUtc;
  final int trialExpiresAtUtc;
  final int trialExtendedDaysTotal;
  final int trialExtensionsCount;
  final String? activePlanId;
  final String? billingCycle;
  final int? subscriptionStartedAtUtc;
  final int? subscriptionExpiresAtUtc;
  final int maxSeenUtcMs;
  final bool cloudSyncConsented;
  final bool hasSeenTrialWelcome;
  final int? lastReminderDayBucket;
  final int? lastVerifiedAtUtc;

  Map<String, Object?> toJson() => {
    'installationId': installationId,
    'trialStartedAtUtc': trialStartedAtUtc,
    'trialExpiresAtUtc': trialExpiresAtUtc,
    'trialExtendedDaysTotal': trialExtendedDaysTotal,
    'trialExtensionsCount': trialExtensionsCount,
    'activePlanId': activePlanId,
    'billingCycle': billingCycle,
    'subscriptionStartedAtUtc': subscriptionStartedAtUtc,
    'subscriptionExpiresAtUtc': subscriptionExpiresAtUtc,
    'maxSeenUtcMs': maxSeenUtcMs,
    'cloudSyncConsented': cloudSyncConsented,
    'hasSeenTrialWelcome': hasSeenTrialWelcome,
    'lastReminderDayBucket': lastReminderDayBucket,
    'lastVerifiedAtUtc': lastVerifiedAtUtc,
  };

  _StoredEntitlement copyWith({
    int? trialExpiresAtUtc,
    int? trialExtendedDaysTotal,
    int? trialExtensionsCount,
    String? activePlanId,
    String? billingCycle,
    int? subscriptionStartedAtUtc,
    int? subscriptionExpiresAtUtc,
    int? maxSeenUtcMs,
    bool? cloudSyncConsented,
    bool? hasSeenTrialWelcome,
    int? lastReminderDayBucket,
    bool clearLastReminderDayBucket = false,
    int? lastVerifiedAtUtc,
  }) {
    return _StoredEntitlement(
      installationId: installationId,
      trialStartedAtUtc: trialStartedAtUtc,
      trialExpiresAtUtc: trialExpiresAtUtc ?? this.trialExpiresAtUtc,
      trialExtendedDaysTotal:
          trialExtendedDaysTotal ?? this.trialExtendedDaysTotal,
      trialExtensionsCount: trialExtensionsCount ?? this.trialExtensionsCount,
      activePlanId: activePlanId ?? this.activePlanId,
      billingCycle: billingCycle ?? this.billingCycle,
      subscriptionStartedAtUtc:
          subscriptionStartedAtUtc ?? this.subscriptionStartedAtUtc,
      subscriptionExpiresAtUtc:
          subscriptionExpiresAtUtc ?? this.subscriptionExpiresAtUtc,
      maxSeenUtcMs: maxSeenUtcMs ?? this.maxSeenUtcMs,
      cloudSyncConsented: cloudSyncConsented ?? this.cloudSyncConsented,
      hasSeenTrialWelcome: hasSeenTrialWelcome ?? this.hasSeenTrialWelcome,
      lastReminderDayBucket: clearLastReminderDayBucket
          ? null
          : (lastReminderDayBucket ?? this.lastReminderDayBucket),
      lastVerifiedAtUtc: lastVerifiedAtUtc ?? this.lastVerifiedAtUtc,
    );
  }
}
