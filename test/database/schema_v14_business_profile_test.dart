import 'dart:io';

import 'package:business_manager/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sq;

const _v14Columns = [
  'is_configured',
  'business_type',
  'gstin',
  'pan',
  'udyam_no',
  'email',
  'whatsapp',
  'city',
  'state_code',
  'pin_code',
  'latitude',
  'longitude',
  'bank_account_name',
  'bank_account_no',
  'bank_ifsc',
  'bank_name',
  'upi_id',
  'challan_prefix',
  'slip_footer',
];

/// Builds a v13 database file: a fresh DB with the v14 columns dropped and
/// the given business names.
Future<File> _legacyV13(Directory dir, {required String nameEn}) async {
  final file = File(p.join(dir.path, 'legacy_v13_$nameEn.sqlite'));
  final seed = AppDatabase.forTesting(NativeDatabase(file));
  await seed.customSelect('SELECT 1').getSingle();
  await seed.close();

  final raw = sq.sqlite3.open(file.path);
  for (final c in _v14Columns) {
    raw.execute('ALTER TABLE business_profile DROP COLUMN $c;');
  }
  raw.execute(
    "UPDATE business_profile SET name_en = '$nameEn', name_gu = 'બિઝનેસ મેનેજર';",
  );
  raw.execute('PRAGMA user_version = 13;');
  raw.close();
  return file;
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('sf_v13_to_v14_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test('fresh v14 database seeds an unconfigured profile', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final row = await db.businessProfileDao.getProfile();
    expect(row, isNotNull);
    expect(row!.isConfigured, 0);
    expect(row.gstin, isNull);
  });

  test(
    'upgrade adds the new columns, mirrors name_gu and keeps a used install configured',
    () async {
      final file = await _legacyV13(tempDir, nameEn: 'Patel Garments');
      final db = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(db.close);

      final columns = {
        for (final r in await db
            .customSelect('PRAGMA table_info(business_profile)')
            .get())
          r.read<String>('name'),
      };
      expect(columns, containsAll(_v14Columns));

      final row = (await db.businessProfileDao.getProfile())!;
      expect(row.nameEn, 'Patel Garments');
      expect(row.nameGu, 'Patel Garments');
      expect(row.isConfigured, 1);

      final integrity = await db.customSelect('PRAGMA integrity_check;').get();
      expect(integrity.first.data.values.first, 'ok');
    },
  );

  test('upgrade of an untouched install still asks for setup', () async {
    final file = await _legacyV13(tempDir, nameEn: 'Business Manager');
    final db = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(db.close);

    final row = (await db.businessProfileDao.getProfile())!;
    expect(row.isConfigured, 0);
    expect(row.nameGu, 'Business Manager');
  });
}
