import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/database/tables/licensing_tables.dart';
import 'package:drift/drift.dart';

part 'licensing_dao.g.dart';

/// Local-only DAO for trial entitlement state, cached subscription plans, and
/// payment transaction history.
@DriftAccessor(
  tables: [LocalEntitlements, SubscriptionPlansCache, PaymentTransactions],
)
class LicensingDao extends DatabaseAccessor<AppDatabase>
    with _$LicensingDaoMixin {
  LicensingDao(super.db);

  Future<LocalEntitlementRow?> getEntitlement() {
    return (select(localEntitlements)..where((t) => t.id.equals(1)))
        .getSingleOrNull();
  }

  Future<void> upsertEntitlement(LocalEntitlementsCompanion entry) {
    return into(localEntitlements).insertOnConflictUpdate(entry);
  }

  Future<List<SubscriptionPlanCacheRow>> getCachedPlans() {
    return (select(subscriptionPlansCache)
          ..where((t) => t.isActive.equals(1))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
  }

  Future<void> replaceCachedPlans(List<SubscriptionPlansCacheCompanion> rows) {
    return transaction(() async {
      await delete(subscriptionPlansCache).go();
      if (rows.isNotEmpty) {
        await batch((b) => b.insertAll(subscriptionPlansCache, rows));
      }
    });
  }

  Future<List<PaymentTransactionRow>> getPaymentTransactions({
    int limit = 50,
  }) {
    return (select(paymentTransactions)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  Future<void> upsertPaymentTransaction(PaymentTransactionsCompanion entry) {
    return into(paymentTransactions).insertOnConflictUpdate(entry);
  }
}
