import 'package:business_manager/features/business_profile/domain/calculators/profile_completeness_calculator.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';

/// Localized label for a profile field (form labels and "missing" chips).
String profileFieldLabel(AppLocalizations l10n, ProfileField f) =>
    switch (f) {
      ProfileField.name => l10n.businessNameLabel,
      ProfileField.businessType => l10n.businessTypeLabel,
      ProfileField.ownerName => l10n.businessOwnerLabel,
      ProfileField.phone => l10n.businessPhoneLabel,
      ProfileField.gstin => l10n.businessGstinLabel,
      ProfileField.pan => l10n.businessPanLabel,
      ProfileField.udyamNo => l10n.businessUdyamLabel,
      ProfileField.whatsapp => l10n.businessWhatsappLabel,
      ProfileField.email => l10n.businessEmailLabel,
      ProfileField.address => l10n.businessAddressLabel,
      ProfileField.city => l10n.businessCityLabel,
      ProfileField.state => l10n.businessStateLabel,
      ProfileField.pinCode => l10n.businessPinCodeLabel,
      ProfileField.bankAccountName => l10n.businessBankAccountNameLabel,
      ProfileField.bankAccountNo => l10n.businessBankAccountNoLabel,
      ProfileField.bankIfsc => l10n.businessBankIfscLabel,
      ProfileField.bankName => l10n.businessBankNameLabel,
      ProfileField.upiId => l10n.businessUpiLabel,
      ProfileField.logo => l10n.businessLogoLabel,
      ProfileField.challanPrefix => l10n.businessChallanPrefixLabel,
      ProfileField.slipFooter => l10n.businessSlipFooterLabel,
    };

String businessTypeLabel(AppLocalizations l10n, BusinessType t) =>
    switch (t) {
      BusinessType.manufacturer => l10n.businessTypeManufacturer,
      BusinessType.jobWorker => l10n.businessTypeJobWorker,
      BusinessType.both => l10n.businessTypeBoth,
    };
