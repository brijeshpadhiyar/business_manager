import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';

/// Loads configurable subscription plans from remote catalog, local cache, or
/// default fallback configuration.
abstract interface class PlanCatalogRepository {
  Future<List<SubscriptionPlan>> loadPlans();
}
