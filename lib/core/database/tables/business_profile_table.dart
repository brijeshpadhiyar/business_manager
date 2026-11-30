import 'package:business_manager/core/database/tables/attachment_audit_tables.dart';
import 'package:drift/drift.dart';

/// 2.1 `business_profile` — Singleton configurable branding & global defaults.
@DataClassName('BusinessProfileRow')
class BusinessProfiles extends Table {
  @override
  String get tableName => 'business_profile';

  TextColumn get id => text()();
  TextColumn get nameEn =>
      text().withDefault(const Constant('Business Manager'))();
  TextColumn get nameGu =>
      text().withDefault(const Constant('બિઝનેસ મેનેજર'))();
  TextColumn get ownerName => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get logoAttachmentId => text().nullable().references(
    Attachments,
    #id,
    onDelete: KeyAction.restrict,
  )();
  TextColumn get defaultBillingMode =>
      text().withDefault(const Constant('RECEIVED_QTY'))();

  // v14: first-run setup flag and extended profile details.
  /// 1 once the owner has completed first-launch setup.
  IntColumn get isConfigured => integer().withDefault(const Constant(0))();
  TextColumn get businessType => text().nullable()();
  TextColumn get gstin => text().nullable()();
  TextColumn get pan => text().nullable()();
  TextColumn get udyamNo => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get whatsapp => text().nullable()();
  TextColumn get city => text().nullable()();

  /// Two-digit GST state code, e.g. '24' for Gujarat.
  TextColumn get stateCode => text().nullable()();
  TextColumn get pinCode => text().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get bankAccountName => text().nullable()();
  TextColumn get bankAccountNo => text().nullable()();
  TextColumn get bankIfsc => text().nullable()();
  TextColumn get bankName => text().nullable()();
  TextColumn get upiId => text().nullable()();
  TextColumn get challanPrefix => text().nullable()();
  TextColumn get slipFooter => text().nullable()();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    "CHECK(default_billing_mode IN ('RECEIVED_QTY', 'GIVEN_QTY'))",
  ];
}
