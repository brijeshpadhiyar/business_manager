import 'dart:io';
import 'dart:typed_data';

import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/database/database_transaction_runner.dart';
import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/core/platform/media_storage_service_native.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/features/business_profile/data/repositories/business_profile_repository_impl.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('sf_profile_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  BusinessProfileRepositoryImpl repoFor(AppDatabase db) {
    final ids = IdGenerator();
    return BusinessProfileRepositoryImpl(
      db,
      DatabaseTransactionRunner(db),
      ids,
      NativeMediaStorageService(
        config: AppConfig.dev(),
        idGenerator: ids,
        baseDirectoryOverride: tempDir,
      ),
    );
  }

  test(
    'a fresh database is not configured; setup marks it configured',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final repo = repoFor(db);

      expect(await repo.isConfigured(), isFalse);
      final seeded = await repo.getProfile();
      expect(seeded.isConfigured, isFalse);

      final saved = await repo.completeSetup(
        const BusinessProfileInput(
          name: '  Shree Ganesh Garments ',
          ownerName: 'Rameshbhai',
          phone: '9876543210',
          defaultBillingMode: BillingMode.givenQty,
        ),
      );
      expect(saved.isConfigured, isTrue);
      expect(saved.nameEn, 'Shree Ganesh Garments');
      // One business name everywhere: name_gu mirrors name_en.
      expect(saved.nameGu, 'Shree Ganesh Garments');
      expect(saved.defaultBillingMode, BillingMode.givenQty);
      expect(await repo.isConfigured(), isTrue);

      // A later plain update keeps the configured flag.
      final updated = await repo.updateProfile(
        BusinessProfileInput.fromEntity(saved),
      );
      expect(updated.isConfigured, isTrue);
      await db.close();
    },
  );

  test(
    'saves every extended field, audits it, and persists across reopen',
    () async {
      final dbFile = File('${tempDir.path}/profile_test.sqlite');
      final db1 = AppDatabase.forTesting(NativeDatabase(dbFile));
      final repo1 = repoFor(db1);

      final updated = await repo1.updateProfile(
        const BusinessProfileInput(
          name: 'Patel Garments',
          ownerName: 'Rameshbhai',
          phone: '9876543210',
          address: 'Surat Textile Market',
          defaultBillingMode: BillingMode.givenQty,
          businessType: BusinessType.jobWorker,
          gstin: '24aaacr5055k1zd',
          pan: 'aaacr5055k',
          udyamNo: 'udyam-gj-01-1234567',
          email: 'patel@example.com',
          whatsapp: '9876543210',
          city: 'Surat',
          stateCode: '24',
          pinCode: '395003',
          latitude: 21.1702,
          longitude: 72.8311,
          bankAccountName: 'Patel Garments',
          bankAccountNo: '123456789012',
          bankIfsc: 'sbin0001234',
          bankName: 'SBI Ring Road',
          upiId: 'patel@okaxis',
          challanPrefix: 'pg/',
          slipFooter: 'Thank you',
        ),
      );

      expect(updated.nameEn, 'Patel Garments');
      expect(updated.nameGu, 'Patel Garments');
      expect(updated.businessType, BusinessType.jobWorker);
      // Codes are stored upper-case.
      expect(updated.gstin, '24AAACR5055K1ZD');
      expect(updated.pan, 'AAACR5055K');
      expect(updated.udyamNo, 'UDYAM-GJ-01-1234567');
      expect(updated.bankIfsc, 'SBIN0001234');
      expect(updated.challanPrefix, 'PG/');
      expect(updated.hasLocation, isTrue);

      final audits = await db1.attachmentAuditDao.getAuditLogsForEntity(
        'business_profile',
        'default',
      );
      expect(audits.length, 1);
      expect(audits.first.actionType, 'UPDATE');
      expect(audits.first.newValueJson, contains('24AAACR5055K1ZD'));
      await db1.close();

      final db2 = AppDatabase.forTesting(NativeDatabase(dbFile));
      final reopened = await repoFor(db2).getProfile();
      expect(reopened.nameEn, 'Patel Garments');
      expect(reopened.stateCode, '24');
      expect(reopened.pinCode, '395003');
      expect(reopened.upiId, 'patel@okaxis');
      expect(reopened.latitude, closeTo(21.1702, 1e-9));
      await db2.close();
    },
  );

  test('rejects a blank name and invalid tax, bank and contact details', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repo = repoFor(db);

    await expectLater(
      repo.updateProfile(const BusinessProfileInput(name: '   ')),
      throwsArgumentError,
    );

    Future<void> expectCode(BusinessProfileInput input, String code) =>
        expectLater(
          repo.updateProfile(input),
          throwsA(
            isA<DomainValidationException>().having((e) => e.code, 'code', code),
          ),
        );

    await expectCode(
      const BusinessProfileInput(name: 'P', gstin: '24AAACR5055K1ZA'),
      'gstin_invalid',
    );
    await expectCode(
      const BusinessProfileInput(name: 'P', pan: 'ABC123'),
      'pan_invalid',
    );
    await expectCode(
      const BusinessProfileInput(name: 'P', bankIfsc: 'SBIN1234567'),
      'ifsc_invalid',
    );
    await expectCode(
      const BusinessProfileInput(name: 'P', pinCode: '012345'),
      'pin_code_invalid',
    );
    await expectCode(
      const BusinessProfileInput(name: 'P', upiId: 'no-at-sign'),
      'upi_invalid',
    );
    await expectCode(
      const BusinessProfileInput(name: 'P', stateCode: '99'),
      'state_invalid',
    );
    await expectCode(
      const BusinessProfileInput(name: 'P', latitude: 21.0),
      'location_invalid',
    );
    await expectCode(
      const BusinessProfileInput(name: 'P', whatsapp: '5555555555'),
      'mobile_invalid_indian',
    );
    await db.close();
  });

  test('sets, replaces and removes the logo', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repo = repoFor(db);
    final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);

    expect(await repo.readLogoBytes(), isNull);
    final withLogo = await repo.setLogo(
      bytes: png,
      fileExtension: 'png',
      mimeType: 'image/png',
    );
    expect(withLogo.logoAttachmentId, isNotNull);
    expect(await repo.readLogoBytes(), png);

    final replaced = await repo.setLogo(
      bytes: Uint8List.fromList([9, 9, 9]),
      fileExtension: 'jpg',
      mimeType: 'image/jpeg',
    );
    expect(replaced.logoAttachmentId, isNot(withLogo.logoAttachmentId));
    expect(await repo.readLogoBytes(), [9, 9, 9]);

    final removed = await repo.removeLogo();
    expect(removed.logoAttachmentId, isNull);
    expect(await repo.readLogoBytes(), isNull);
    await db.close();
  });
}
