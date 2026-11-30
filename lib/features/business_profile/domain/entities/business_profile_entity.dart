import 'package:freezed_annotation/freezed_annotation.dart';

part 'business_profile_entity.freezed.dart';

enum BillingMode {
  receivedQty('RECEIVED_QTY'),
  givenQty('GIVEN_QTY');

  const BillingMode(this.dbValue);
  final String dbValue;

  static BillingMode fromDbValue(String raw) {
    return BillingMode.values.firstWhere(
      (e) => e.dbValue == raw,
      orElse: () => BillingMode.receivedQty,
    );
  }
}

/// What the workshop does: makes its own goods, does job work for others,
/// or both.
enum BusinessType {
  manufacturer('MANUFACTURER'),
  jobWorker('JOB_WORKER'),
  both('BOTH');

  const BusinessType(this.dbValue);
  final String dbValue;

  static BusinessType? fromDbValue(String? raw) {
    for (final t in BusinessType.values) {
      if (t.dbValue == raw) return t;
    }
    return null;
  }
}

@freezed
sealed class BusinessProfileEntity with _$BusinessProfileEntity {
  const BusinessProfileEntity._();

  const factory BusinessProfileEntity({
    required String id,
    required String nameEn,

    /// Always equal to [nameEn] from schema v14; kept for sync and backups.
    required String nameGu,
    String? ownerName,
    String? phone,
    String? address,
    String? logoAttachmentId,
    required BillingMode defaultBillingMode,
    @Default(false) bool isConfigured,
    BusinessType? businessType,
    String? gstin,
    String? pan,
    String? udyamNo,
    String? email,
    String? whatsapp,
    String? city,
    String? stateCode,
    String? pinCode,
    double? latitude,
    double? longitude,
    String? bankAccountName,
    String? bankAccountNo,
    String? bankIfsc,
    String? bankName,
    String? upiId,
    String? challanPrefix,
    String? slipFooter,
    required int createdAt,
    required int updatedAt,
  }) = _BusinessProfileEntity;

  bool get hasLocation => latitude != null && longitude != null;
}

/// Everything the owner can edit on the business profile. The logo is
/// managed separately (it is an attachment).
final class BusinessProfileInput {
  const BusinessProfileInput({
    required this.name,
    this.ownerName,
    this.phone,
    this.address,
    this.defaultBillingMode = BillingMode.receivedQty,
    this.businessType,
    this.gstin,
    this.pan,
    this.udyamNo,
    this.email,
    this.whatsapp,
    this.city,
    this.stateCode,
    this.pinCode,
    this.latitude,
    this.longitude,
    this.bankAccountName,
    this.bankAccountNo,
    this.bankIfsc,
    this.bankName,
    this.upiId,
    this.challanPrefix,
    this.slipFooter,
  });

  /// Builds an input holding every current value of [p], so a caller can
  /// change only some fields.
  factory BusinessProfileInput.fromEntity(BusinessProfileEntity p) =>
      BusinessProfileInput(
        name: p.nameEn,
        ownerName: p.ownerName,
        phone: p.phone,
        address: p.address,
        defaultBillingMode: p.defaultBillingMode,
        businessType: p.businessType,
        gstin: p.gstin,
        pan: p.pan,
        udyamNo: p.udyamNo,
        email: p.email,
        whatsapp: p.whatsapp,
        city: p.city,
        stateCode: p.stateCode,
        pinCode: p.pinCode,
        latitude: p.latitude,
        longitude: p.longitude,
        bankAccountName: p.bankAccountName,
        bankAccountNo: p.bankAccountNo,
        bankIfsc: p.bankIfsc,
        bankName: p.bankName,
        upiId: p.upiId,
        challanPrefix: p.challanPrefix,
        slipFooter: p.slipFooter,
      );

  final String name;
  final String? ownerName;
  final String? phone;
  final String? address;
  final BillingMode defaultBillingMode;
  final BusinessType? businessType;
  final String? gstin;
  final String? pan;
  final String? udyamNo;
  final String? email;
  final String? whatsapp;
  final String? city;
  final String? stateCode;
  final String? pinCode;
  final double? latitude;
  final double? longitude;
  final String? bankAccountName;
  final String? bankAccountNo;
  final String? bankIfsc;
  final String? bankName;
  final String? upiId;
  final String? challanPrefix;
  final String? slipFooter;
}
