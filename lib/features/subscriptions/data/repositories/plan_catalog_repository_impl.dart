import 'dart:convert';

import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/config/app_logger.dart';
import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/platform/platform_env.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/domain/services/entitlement_policy.dart';
import 'package:business_manager/features/subscriptions/domain/repositories/plan_catalog_repository.dart';
import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

/// Configurable subscription plan catalog loader:
/// 1. Attempts to refresh active plans from Supabase `subscription_plans` when
///    cloud is configured and reachable.
/// 2. Persists fetched plans into local Drift `subscription_plans_cache`.
/// 3. Falls back cleanly to cached plans or [EntitlementPolicy.defaultPlans]
///    when offline so plan browsing always works without internet.
@LazySingleton(as: PlanCatalogRepository)
final class PlanCatalogRepositoryImpl implements PlanCatalogRepository {
  PlanCatalogRepositoryImpl(this._config, this._db, this._logger);

  final AppConfig _config;
  final AppDatabase _db;
  final AppLogger _logger;

  @override
  Future<List<SubscriptionPlan>> loadPlans() async {
    if (_config.isCloudConfigured && !isFlutterTestEnv) {
      try {
        final rows = await supa.Supabase.instance.client
            .from('subscription_plans')
            .select()
            .eq('is_active', true)
            .order('sort_order', ascending: true);
        if (rows.isNotEmpty) {
          final now = IstDateTimeHelper.nowUtcMillis();
          final companions = <SubscriptionPlansCacheCompanion>[];
          final parsed = <SubscriptionPlan>[];
          for (final raw in rows) {
            final tier = PlanTier.fromCode(raw['tier_code'] as String?);
            final features = _parseFeatures(
              raw['features_json'],
              fallbackTier: tier,
            );
            final id = raw['id'] as String;
            final nameEn = raw['name_en'] as String;
            final nameGu = raw['name_gu'] as String? ?? nameEn;
            final subtitleEn = raw['subtitle_en'] as String? ?? '';
            final subtitleGu = raw['subtitle_gu'] as String? ?? subtitleEn;
            final monthly = (raw['monthly_price_paise'] as num).toInt();
            final yearly = (raw['yearly_price_paise'] as num).toInt();
            final maxWorkers = (raw['max_workers'] as num?)?.toInt();
            final maxActiveLots = (raw['max_active_lots'] as num?)?.toInt();
            final sortOrder = (raw['sort_order'] as num?)?.toInt() ?? 0;
            final isRec = (raw['is_recommended'] as bool?) ??
                (tier == PlanTier.professional);

            parsed.add(
              SubscriptionPlan(
                id: id,
                tier: tier,
                nameEn: nameEn,
                nameGu: nameGu,
                subtitleEn: subtitleEn,
                subtitleGu: subtitleGu,
                monthlyPricePaise: monthly,
                yearlyPricePaise: yearly,
                maxWorkers: maxWorkers,
                maxActiveLots: maxActiveLots,
                features: features,
                sortOrder: sortOrder,
                isRecommended: isRec,
              ),
            );
            companions.add(
              SubscriptionPlansCacheCompanion(
                id: Value(id),
                tierCode: Value(tier.code),
                nameEn: Value(nameEn),
                nameGu: Value(nameGu),
                subtitleEn: Value(subtitleEn),
                subtitleGu: Value(subtitleGu),
                monthlyPricePaise: Value(monthly),
                yearlyPricePaise: Value(yearly),
                maxWorkers: Value(maxWorkers),
                maxActiveLots: Value(maxActiveLots),
                featuresJson: Value(
                  jsonEncode(features.map((f) => f.name).toList()),
                ),
                sortOrder: Value(sortOrder),
                isActive: const Value(1),
                updatedAt: Value(now),
              ),
            );
          }
          await _db.licensingDao.replaceCachedPlans(companions);
          return parsed;
        }
      } catch (e) {
        _logger.info(
          'Using cached/default subscription plans (remote unavailable: $e)',
        );
      }
    }

    final cached = await _db.licensingDao.getCachedPlans();
    if (cached.isNotEmpty) {
      return cached.map((row) {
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
          features: _parseFeatures(row.featuresJson, fallbackTier: tier),
          sortOrder: row.sortOrder,
          isRecommended: tier == PlanTier.professional,
        );
      }).toList(growable: false);
    }

    return EntitlementPolicy.defaultPlans();
  }

  Set<AppFeature> _parseFeatures(
    Object? rawJson, {
    required PlanTier fallbackTier,
  }) {
    try {
      final list = rawJson is String
          ? (jsonDecode(rawJson) as List<dynamic>)
          : (rawJson is List<dynamic> ? rawJson : null);
      if (list == null) return EntitlementPolicy.featuresForTier(fallbackTier);
      final mapped = <AppFeature>{AppFeature.viewAndExportData};
      for (final item in list) {
        final name = item.toString();
        for (final feat in AppFeature.values) {
          if (feat.name == name) mapped.add(feat);
        }
      }
      return mapped;
    } catch (_) {
      return EntitlementPolicy.featuresForTier(fallbackTier);
    }
  }
}
