// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'licensing_dao.dart';

// ignore_for_file: type=lint
mixin _$LicensingDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocalEntitlementsTable get localEntitlements =>
      attachedDatabase.localEntitlements;
  $SubscriptionPlansCacheTable get subscriptionPlansCache =>
      attachedDatabase.subscriptionPlansCache;
  $PaymentTransactionsTable get paymentTransactions =>
      attachedDatabase.paymentTransactions;
  LicensingDaoManager get managers => LicensingDaoManager(this);
}

class LicensingDaoManager {
  final _$LicensingDaoMixin _db;
  LicensingDaoManager(this._db);
  $$LocalEntitlementsTableTableManager get localEntitlements =>
      $$LocalEntitlementsTableTableManager(
        _db.attachedDatabase,
        _db.localEntitlements,
      );
  $$SubscriptionPlansCacheTableTableManager get subscriptionPlansCache =>
      $$SubscriptionPlansCacheTableTableManager(
        _db.attachedDatabase,
        _db.subscriptionPlansCache,
      );
  $$PaymentTransactionsTableTableManager get paymentTransactions =>
      $$PaymentTransactionsTableTableManager(
        _db.attachedDatabase,
        _db.paymentTransactions,
      );
}
