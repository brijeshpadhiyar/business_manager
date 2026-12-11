import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/database/migrations/schema_indexes.dart';
import 'package:business_manager/core/database/migrations/sync_schema.dart';
import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:drift/drift.dart';

/// Creates the final local schema and seeds its required singleton rows.
///
/// Go-live baseline is schema v11. Older development databases (v1-v10) are
/// not upgraded: opening one fails with [UnsupportedSchemaException], and the
/// app must be reinstalled or restored from a current backup.
abstract final class DatabaseMigrationManager {
  static const int currentSchemaVersion = 15;

  /// Oldest schema this build can open or restore from a backup.
  static const int minimumSupportedSchemaVersion = 11;
  static const String defaultBusinessProfileId = 'default';

  static Future<void> handleOnCreate(Migrator m, AppDatabase db) async {
    await m.createAll();
    for (final statement in SchemaIndexes.allIndexStatements) {
      await db.customStatement(statement);
    }
    final now = IstDateTimeHelper.nowUtcMillis();
    await SyncSchema.seedSessionState(db, nowUtcMillis: now);
    await seedDefaultBusinessProfile(db);
    await seedDefaultColourMaster(db);
    await SyncSchema.installTriggers(db);
  }

  /// Future schema changes (v12+) add additive, idempotent steps here.
  static Future<void> handleOnUpgrade(
    Migrator m,
    AppDatabase db,
    int from,
    int to,
  ) async {
    if (from < minimumSupportedSchemaVersion) {
      throw UnsupportedSchemaException(
        foundVersion: from,
        minimumVersion: minimumSupportedSchemaVersion,
      );
    }

    if (from < 12) {
      await m.createTable(db.parties);
      await m.createTable(db.dispatchChallans);
      await m.createTable(db.dispatchItems);
      await m.createTable(db.buyerReturns);
      await m.createTable(db.buyerReturnItems);
      await m.createTable(db.partyPayments);
      await m.createTable(db.lotDirectCosts);
    }

    if (from < 13) {
      await m.createTable(db.workshopExpenses);
      await m.createTable(db.cashbookEntries);
      await _rebuildAttachmentsAllowingWorkshopExpense(db);
    }

    if (from < 14) {
      await _upgradeBusinessProfileToV14(m, db);
    }

    if (from < 15) {
      await m.createTable(db.localEntitlements);
      await m.createTable(db.subscriptionPlansCache);
      await m.createTable(db.paymentTransactions);
    }

    // Keep idempotent indexes, seeds and sync triggers current.
    for (final statement in SchemaIndexes.allIndexStatements) {
      await db.customStatement(statement);
    }
    await seedDefaultColourMaster(db);
    await SyncSchema.installTriggers(db);
  }

  /// Rebuilds `attachments` so `entity_type` allows `'WORKSHOP_EXPENSE'`
  /// on databases upgraded from v11/v12 without losing existing attachments.
  static Future<void> _rebuildAttachmentsAllowingWorkshopExpense(
    AppDatabase db,
  ) async {
    await db.customStatement('DROP TABLE IF EXISTS attachments_v13;');
    await db.customStatement('''
      CREATE TABLE attachments_v13 (
        id TEXT NOT NULL PRIMARY KEY,
        entity_type TEXT NOT NULL CHECK(entity_type IN ('LOT', 'STOCK_MOVEMENT', 'PAYMENT', 'BUSINESS_PROFILE', 'WORKSHOP_EXPENSE')),
        entity_id TEXT NOT NULL,
        relative_path TEXT NOT NULL,
        mime_type TEXT NOT NULL,
        file_size_bytes INTEGER NOT NULL,
        sha256 TEXT NOT NULL,
        caption TEXT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER NULL
      );
    ''');
    await db.customStatement('''
      INSERT INTO attachments_v13 (
        id, entity_type, entity_id, relative_path, mime_type,
        file_size_bytes, sha256, caption, created_at, updated_at, deleted_at
      )
      SELECT
        id, entity_type, entity_id, relative_path, mime_type,
        file_size_bytes, sha256, caption, created_at, updated_at, deleted_at
      FROM attachments;
    ''');
    await db.customStatement('DROP TABLE attachments;');
    await db.customStatement(
      'ALTER TABLE attachments_v13 RENAME TO attachments;',
    );
  }

  static Future<void> seedDefaultColourMaster(GeneratedDatabase db) async {
    final now = IstDateTimeHelper.nowUtcMillis();
    const defaults = <(String, String, String)>[
      ('cm-red', 'Red', '#DC2626'),
      ('cm-maroon', 'Maroon', '#7F1D1D'),
      ('cm-navy', 'Navy Blue', '#1E3A8A'),
      ('cm-blue', 'Blue', '#2563EB'),
      ('cm-sky', 'Sky Blue', '#38BDF8'),
      ('cm-teal', 'Teal', '#0D9488'),
      ('cm-green', 'Green', '#16A34A'),
      ('cm-bottle', 'Bottle Green', '#14532D'),
      ('cm-mustard', 'Mustard', '#CA8A04'),
      ('cm-yellow', 'Yellow', '#FACC15'),
      ('cm-orange', 'Orange', '#EA580C'),
      ('cm-peach', 'Peach', '#FDBA74'),
      ('cm-pink', 'Pink', '#EC4899'),
      ('cm-magenta', 'Magenta', '#BE185D'),
      ('cm-purple', 'Purple', '#7C3AED'),
      ('cm-white', 'White', '#FFFFFF'),
      ('cm-ivory', 'Ivory', '#FFFFF0'),
      ('cm-cream', 'Cream', '#FEF3C7'),
      ('cm-beige', 'Beige', '#D6C7AE'),
      ('cm-grey', 'Grey', '#6B7280'),
      ('cm-black', 'Black', '#111827'),
    ];
    for (final (id, name, hex) in defaults) {
      await db.customInsert(
        'INSERT OR IGNORE INTO colour_master '
        '(id, name, hex_code, is_custom, created_at, updated_at) '
        'VALUES (?, ?, ?, 0, ?, ?)',
        variables: [
          Variable<String>(id),
          Variable<String>(name),
          Variable<String>(hex),
          Variable<int>(now),
          Variable<int>(now),
        ],
      );
    }
  }

  /// v14: first-run flag, extended profile details, and one business name
  /// (`name_gu` now always mirrors `name_en`).
  static Future<void> _upgradeBusinessProfileToV14(
    Migrator m,
    AppDatabase db,
  ) async {
    final t = db.businessProfiles;
    // Skip columns that already exist so the step is safe to re-run.
    final existing = {
      for (final row in await db
          .customSelect('PRAGMA table_info(business_profile)')
          .get())
        row.read<String>('name'),
    };
    for (final column in <GeneratedColumn<Object>>[
      t.isConfigured,
      t.businessType,
      t.gstin,
      t.pan,
      t.udyamNo,
      t.email,
      t.whatsapp,
      t.city,
      t.stateCode,
      t.pinCode,
      t.latitude,
      t.longitude,
      t.bankAccountName,
      t.bankAccountNo,
      t.bankIfsc,
      t.bankName,
      t.upiId,
      t.challanPrefix,
      t.slipFooter,
    ]) {
      if (existing.contains(column.name)) continue;
      await m.addColumn(t, column);
    }
    await db.customStatement('UPDATE business_profile SET name_gu = name_en');
    // An install that is already in use skips first-launch setup.
    await db.customStatement(
      "UPDATE business_profile SET is_configured = 1 "
      "WHERE name_en <> 'Business Manager' "
      'OR EXISTS (SELECT 1 FROM lots) '
      'OR EXISTS (SELECT 1 FROM members) '
      'OR EXISTS (SELECT 1 FROM processes)',
    );
  }

  static Future<void> seedDefaultBusinessProfile(GeneratedDatabase db) async {
    final now = IstDateTimeHelper.nowUtcMillis();
    await db.customInsert(
      'INSERT OR IGNORE INTO business_profile '
      '(id, name_en, name_gu, default_billing_mode, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      variables: [
        const Variable<String>(defaultBusinessProfileId),
        const Variable<String>('Business Manager'),
        const Variable<String>('બિઝનેસ મેનેજર'),
        const Variable<String>('RECEIVED_QTY'),
        Variable<int>(now),
        Variable<int>(now),
      ],
    );
  }
}
