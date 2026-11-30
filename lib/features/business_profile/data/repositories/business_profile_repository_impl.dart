import 'dart:convert';

import 'package:business_manager/core/database/app_database.dart';
import 'package:business_manager/core/database/database_transaction_runner.dart';
import 'package:business_manager/core/database/mappers/actor_resolver.dart';
import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/core/platform/media_storage_service.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/indian_states.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:business_manager/features/business_profile/domain/repositories/business_profile_repository.dart';
import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: BusinessProfileRepository)
final class BusinessProfileRepositoryImpl implements BusinessProfileRepository {
  BusinessProfileRepositoryImpl(
    this._db,
    this._txRunner,
    this._idGenerator,
    this._mediaStorage,
  );

  final AppDatabase _db;
  final DatabaseTransactionRunner _txRunner;
  final IdGenerator _idGenerator;
  final MediaStorageService _mediaStorage;

  static const _profileId = 'default';
  static const _logoEntityType = 'BUSINESS_PROFILE';

  @override
  Future<BusinessProfileEntity> getProfile() async {
    final row = await _db.businessProfileDao.getProfile();
    if (row == null) {
      throw const LocalStorageException('Default business profile not found.');
    }
    return _toEntity(row);
  }

  @override
  Future<bool> isConfigured() async {
    final row = await _db.businessProfileDao.getProfile();
    return (row?.isConfigured ?? 0) == 1;
  }

  @override
  Future<BusinessProfileEntity> updateProfile(BusinessProfileInput input) =>
      _save(input, markConfigured: false);

  @override
  Future<BusinessProfileEntity> completeSetup(BusinessProfileInput input) =>
      _save(input, markConfigured: true);

  Future<BusinessProfileEntity> _save(
    BusinessProfileInput input, {
    required bool markConfigured,
  }) async {
    final clean = _validate(input);

    return _txRunner.runInTransaction(() async {
      final existing = await _db.businessProfileDao.getProfile();
      if (existing == null) {
        throw const LocalStorageException(
          'Default business profile not found.',
        );
      }

      final now = IstDateTimeHelper.nowUtcMillis();
      final configured = markConfigured || existing.isConfigured == 1;

      await _db.businessProfileDao.upsertProfile(
        BusinessProfilesCompanion(
          id: const Value(_profileId),
          nameEn: Value(clean.name),
          // One business name everywhere: name_gu mirrors name_en.
          nameGu: Value(clean.name),
          ownerName: Value(clean.ownerName),
          phone: Value(clean.phone),
          address: Value(clean.address),
          logoAttachmentId: Value(existing.logoAttachmentId),
          defaultBillingMode: Value(clean.defaultBillingMode.dbValue),
          isConfigured: Value(configured ? 1 : 0),
          businessType: Value(clean.businessType?.dbValue),
          gstin: Value(clean.gstin),
          pan: Value(clean.pan),
          udyamNo: Value(clean.udyamNo),
          email: Value(clean.email),
          whatsapp: Value(clean.whatsapp),
          city: Value(clean.city),
          stateCode: Value(clean.stateCode),
          pinCode: Value(clean.pinCode),
          latitude: Value(clean.latitude),
          longitude: Value(clean.longitude),
          bankAccountName: Value(clean.bankAccountName),
          bankAccountNo: Value(clean.bankAccountNo),
          bankIfsc: Value(clean.bankIfsc),
          bankName: Value(clean.bankName),
          upiId: Value(clean.upiId),
          challanPrefix: Value(clean.challanPrefix),
          slipFooter: Value(clean.slipFooter),
          createdAt: Value(existing.createdAt),
          updatedAt: Value(now),
        ),
      );

      await _db.attachmentAuditDao.insertAuditLog(
        AuditLogsCompanion(
          id: Value(_idGenerator.nextEntityId()),
          entityType: const Value('business_profile'),
          entityId: const Value(_profileId),
          actionType: const Value('UPDATE'),
          actor: Value(clean.ownerName ?? existing.ownerName),
          previousValueJson: Value(jsonEncode(_rowJson(existing))),
          newValueJson: Value(
            jsonEncode(_inputJson(clean, configured: configured)),
          ),
          transactionAt: Value(now),
          recordedAt: Value(now),
        ),
      );

      final updated = await _db.businessProfileDao.getProfile();
      return _toEntity(updated!);
    });
  }

  /// Validates and normalizes [input] (trims, upper-cases codes, turns blank
  /// text into null). Throws on invalid data.
  BusinessProfileInput _validate(BusinessProfileInput input) {
    final name = input.name.trim();
    if (name.isEmpty) {
      throw ArgumentError('Business name cannot be empty.');
    }
    if (name.length > ValidationLimits.maxPersonNameLength ||
        (input.ownerName?.trim().length ?? 0) >
            ValidationLimits.maxPersonNameLength ||
        (input.address?.trim().length ?? 0) >
            ValidationLimits.maxAddressLength ||
        (input.slipFooter?.trim().length ?? 0) >
            ValidationLimits.maxNotesLength) {
      throw const DomainValidationException(
        'text_too_long',
        'Entered text exceeds maximum allowed length.',
      );
    }
    for (final phone in [input.phone, input.whatsapp]) {
      final res = AppValidators.mobileNumberValidator(phone);
      if (!res.isValid) {
        final code = switch (res.code) {
          ValidationErrorCode.mobileInvalidChars => 'mobile_invalid_chars',
          ValidationErrorCode.mobileInvalidInternational =>
            'mobile_invalid_international',
          _ => 'mobile_invalid_indian',
        };
        throw DomainValidationException(code, 'Invalid mobile number.');
      }
    }
    void check(ValidationResult r, String code) {
      if (!r.isValid) throw DomainValidationException(code, code);
    }

    check(AppValidators.gstinValidator(input.gstin), 'gstin_invalid');
    check(AppValidators.panValidator(input.pan), 'pan_invalid');
    check(AppValidators.udyamValidator(input.udyamNo), 'udyam_invalid');
    check(AppValidators.emailValidator(input.email), 'email_invalid');
    check(AppValidators.pinCodeValidator(input.pinCode), 'pin_code_invalid');
    check(AppValidators.ifscValidator(input.bankIfsc), 'ifsc_invalid');
    check(
      AppValidators.bankAccountValidator(input.bankAccountNo),
      'bank_account_invalid',
    );
    check(AppValidators.upiIdValidator(input.upiId), 'upi_invalid');
    final stateCode = _blankToNull(input.stateCode);
    if (stateCode != null && !IndianStates.isValidCode(stateCode)) {
      throw const DomainValidationException('state_invalid', 'Unknown state.');
    }
    final lat = input.latitude;
    final lng = input.longitude;
    if ((lat == null) != (lng == null) ||
        (lat != null && (lat < -90 || lat > 90)) ||
        (lng != null && (lng < -180 || lng > 180))) {
      throw const DomainValidationException(
        'location_invalid',
        'Invalid map location.',
      );
    }

    String? upper(String? v) => _blankToNull(v)?.toUpperCase();
    return BusinessProfileInput(
      name: name,
      ownerName: _blankToNull(input.ownerName),
      phone: _blankToNull(input.phone),
      address: _blankToNull(input.address),
      defaultBillingMode: input.defaultBillingMode,
      businessType: input.businessType,
      gstin: upper(input.gstin),
      pan: upper(input.pan),
      udyamNo: upper(input.udyamNo),
      email: _blankToNull(input.email),
      whatsapp: _blankToNull(input.whatsapp),
      city: _blankToNull(input.city),
      stateCode: stateCode,
      pinCode: _blankToNull(input.pinCode),
      latitude: lat,
      longitude: lng,
      bankAccountName: _blankToNull(input.bankAccountName),
      bankAccountNo: _blankToNull(input.bankAccountNo),
      bankIfsc: upper(input.bankIfsc),
      bankName: _blankToNull(input.bankName),
      upiId: _blankToNull(input.upiId),
      challanPrefix: upper(input.challanPrefix),
      slipFooter: _blankToNull(input.slipFooter),
    );
  }

  @override
  Future<BusinessProfileEntity> setLogo({
    required Uint8List bytes,
    required String fileExtension,
    required String mimeType,
  }) async {
    final saved = await _mediaStorage.saveBytes(
      bytes: bytes,
      category: MediaCategory.profile,
      entityId: _profileId,
      fileExtension: fileExtension,
      mimeType: mimeType,
    );
    try {
      return await _txRunner.runInTransaction(() async {
        final existing = await _db.businessProfileDao.getProfile();
        if (existing == null) {
          throw const LocalStorageException(
            'Default business profile not found.',
          );
        }
        final now = IstDateTimeHelper.nowUtcMillis();
        final actor = await ActorResolver.resolveOptional(_db);
        final id = _idGenerator.nextEntityId();
        await _db.attachmentAuditDao.insertAttachment(
          AttachmentsCompanion(
            id: Value(id),
            entityType: const Value(_logoEntityType),
            entityId: const Value(_profileId),
            relativePath: Value(saved.relativePath),
            mimeType: Value(saved.mimeType),
            fileSizeBytes: Value(saved.fileSizeBytes),
            sha256: Value(saved.sha256Hex),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
        final previous = existing.logoAttachmentId;
        await _setLogoId(existing, id, now);
        if (previous != null) {
          await _db.attachmentAuditDao.softDeleteAttachment(previous, now);
        }
        await _db.attachmentAuditDao.insertAuditLog(
          AuditLogsCompanion(
            id: Value(_idGenerator.nextEntityId()),
            entityType: const Value('business_profile'),
            entityId: const Value(_profileId),
            actionType: const Value('UPDATE'),
            actor: Value(actor),
            previousValueJson: Value(
              jsonEncode({'logo_attachment_id': previous}),
            ),
            newValueJson: Value(jsonEncode({'logo_attachment_id': id})),
            transactionAt: Value(now),
            recordedAt: Value(now),
          ),
        );
        return _toEntity((await _db.businessProfileDao.getProfile())!);
      });
    } catch (_) {
      await _mediaStorage.deleteIfExists(saved.relativePath);
      rethrow;
    }
  }

  @override
  Future<BusinessProfileEntity> removeLogo() {
    return _txRunner.runInTransaction(() async {
      final existing = await _db.businessProfileDao.getProfile();
      if (existing == null) {
        throw const LocalStorageException(
          'Default business profile not found.',
        );
      }
      final previous = existing.logoAttachmentId;
      if (previous == null) return _toEntity(existing);
      final now = IstDateTimeHelper.nowUtcMillis();
      final actor = await ActorResolver.resolveOptional(_db);
      await _setLogoId(existing, null, now);
      await _db.attachmentAuditDao.softDeleteAttachment(previous, now);
      await _db.attachmentAuditDao.insertAuditLog(
        AuditLogsCompanion(
          id: Value(_idGenerator.nextEntityId()),
          entityType: const Value('business_profile'),
          entityId: const Value(_profileId),
          actionType: const Value('UPDATE'),
          actor: Value(actor),
          previousValueJson: Value(
            jsonEncode({'logo_attachment_id': previous}),
          ),
          newValueJson: Value(jsonEncode({'logo_attachment_id': null})),
          transactionAt: Value(now),
          recordedAt: Value(now),
        ),
      );
      return _toEntity((await _db.businessProfileDao.getProfile())!);
    });
  }

  @override
  Future<Uint8List?> readLogoBytes() async {
    final row = await _db.businessProfileDao.getProfile();
    final logoId = row?.logoAttachmentId;
    if (logoId == null) return null;
    final attachments = await _db.attachmentAuditDao.getActiveAttachments(
      _logoEntityType,
      _profileId,
    );
    for (final a in attachments) {
      if (a.id == logoId) return _mediaStorage.readBytes(a.relativePath);
    }
    return null;
  }

  Future<void> _setLogoId(BusinessProfileRow existing, String? id, int now) =>
      _db.businessProfileDao.upsertProfile(
        existing
            .toCompanion(false)
            .copyWith(logoAttachmentId: Value(id), updatedAt: Value(now)),
      );

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static Map<String, Object?> _rowJson(BusinessProfileRow r) => {
    'name_en': r.nameEn,
    'name_gu': r.nameGu,
    'owner_name': r.ownerName,
    'phone': r.phone,
    'address': r.address,
    'default_billing_mode': r.defaultBillingMode,
    'is_configured': r.isConfigured,
    'business_type': r.businessType,
    'gstin': r.gstin,
    'pan': r.pan,
    'udyam_no': r.udyamNo,
    'email': r.email,
    'whatsapp': r.whatsapp,
    'city': r.city,
    'state_code': r.stateCode,
    'pin_code': r.pinCode,
    'latitude': r.latitude,
    'longitude': r.longitude,
    'bank_account_name': r.bankAccountName,
    'bank_account_no': r.bankAccountNo,
    'bank_ifsc': r.bankIfsc,
    'bank_name': r.bankName,
    'upi_id': r.upiId,
    'challan_prefix': r.challanPrefix,
    'slip_footer': r.slipFooter,
  };

  static Map<String, Object?> _inputJson(
    BusinessProfileInput i, {
    required bool configured,
  }) => {
    'name_en': i.name,
    'name_gu': i.name,
    'owner_name': i.ownerName,
    'phone': i.phone,
    'address': i.address,
    'default_billing_mode': i.defaultBillingMode.dbValue,
    'is_configured': configured ? 1 : 0,
    'business_type': i.businessType?.dbValue,
    'gstin': i.gstin,
    'pan': i.pan,
    'udyam_no': i.udyamNo,
    'email': i.email,
    'whatsapp': i.whatsapp,
    'city': i.city,
    'state_code': i.stateCode,
    'pin_code': i.pinCode,
    'latitude': i.latitude,
    'longitude': i.longitude,
    'bank_account_name': i.bankAccountName,
    'bank_account_no': i.bankAccountNo,
    'bank_ifsc': i.bankIfsc,
    'bank_name': i.bankName,
    'upi_id': i.upiId,
    'challan_prefix': i.challanPrefix,
    'slip_footer': i.slipFooter,
  };

  BusinessProfileEntity _toEntity(BusinessProfileRow row) {
    return BusinessProfileEntity(
      id: row.id,
      nameEn: row.nameEn,
      nameGu: row.nameGu,
      ownerName: row.ownerName,
      phone: row.phone,
      address: row.address,
      logoAttachmentId: row.logoAttachmentId,
      defaultBillingMode: BillingMode.fromDbValue(row.defaultBillingMode),
      isConfigured: row.isConfigured == 1,
      businessType: BusinessType.fromDbValue(row.businessType),
      gstin: row.gstin,
      pan: row.pan,
      udyamNo: row.udyamNo,
      email: row.email,
      whatsapp: row.whatsapp,
      city: row.city,
      stateCode: row.stateCode,
      pinCode: row.pinCode,
      latitude: row.latitude,
      longitude: row.longitude,
      bankAccountName: row.bankAccountName,
      bankAccountNo: row.bankAccountNo,
      bankIfsc: row.bankIfsc,
      bankName: row.bankName,
      upiId: row.upiId,
      challanPrefix: row.challanPrefix,
      slipFooter: row.slipFooter,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
