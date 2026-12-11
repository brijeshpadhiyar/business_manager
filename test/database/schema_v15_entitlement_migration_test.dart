import 'dart:io';

import 'package:business_manager/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sq;

Future<File> _seedV14Database(Directory dir) async {
  final file = File(p.join(dir.path, 'legacy_v14.sqlite'));
  final seed = AppDatabase.forTesting(NativeDatabase(file));
  try {
    await seed.customSelect('SELECT 1').getSingle();
    await seed.customInsert(
      'INSERT INTO lots (id, lot_number, title, status, recorded_at, transaction_at, created_at, updated_at) '
      "VALUES ('lot-v14', 'LOT-140', 'Patola Kurta', 'ACTIVE', 1767225600000, 1767225600000, 1767225600000, 1767225600000)",
    );
    await seed.customInsert(
      'INSERT INTO members (id, name, is_active, created_at, updated_at) '
      "VALUES ('w-v14', 'Ramesh Karigar', 1, 1767225600000, 1767225600000)",
    );
  } finally {
    await seed.close();
  }

  final raw = sq.sqlite3.open(file.path);
  raw.execute('DROP TABLE IF EXISTS local_entitlement;');
  raw.execute('DROP TABLE IF EXISTS subscription_plans_cache;');
  raw.execute('DROP TABLE IF EXISTS payment_transactions;');
  raw.execute('PRAGMA user_version = 14;');
  raw.close();
  return file;
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('sf_v14_to_v15_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {
        // Ignore transient Windows SQLite file lock on temp cleanup.
      }
    }
  });

  test('upgrades v14 database to v15 without losing lots or workers', () async {
    final file = await _seedV14Database(tempDir);
    final db = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(db.close);

    final pragmaVer = await db.customSelect('PRAGMA user_version;').getSingle();
    expect(pragmaVer.read<int>('user_version'), 15);

    final lotCount = await db.customSelect('SELECT COUNT(*) AS c FROM lots').getSingle();
    final workerCount = await db.customSelect('SELECT COUNT(*) AS c FROM members').getSingle();
    expect(lotCount.read<int>('c'), 1);
    expect(workerCount.read<int>('c'), 1);

    // New v15 tables exist and are queryable
    expect(await db.licensingDao.getEntitlement(), isNull);
    expect(await db.licensingDao.getCachedPlans(), isEmpty);
    expect(await db.licensingDao.getPaymentTransactions(), isEmpty);
  });
}
