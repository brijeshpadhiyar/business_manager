import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';

/// Profile sections, with how much each counts towards 100%.
enum ProfileSection {
  business(25),
  tax(20),
  contact(25),
  bank(20),
  branding(10);

  const ProfileSection(this.weight);
  final int weight;
}

/// Every profile detail that counts towards completion.
enum ProfileField {
  name(ProfileSection.business),
  businessType(ProfileSection.business),
  ownerName(ProfileSection.business),
  phone(ProfileSection.business),
  gstin(ProfileSection.tax),
  pan(ProfileSection.tax),
  udyamNo(ProfileSection.tax),
  whatsapp(ProfileSection.contact),
  email(ProfileSection.contact),
  address(ProfileSection.contact),
  city(ProfileSection.contact),
  state(ProfileSection.contact),
  pinCode(ProfileSection.contact),
  bankAccountName(ProfileSection.bank),
  bankAccountNo(ProfileSection.bank),
  bankIfsc(ProfileSection.bank),
  bankName(ProfileSection.bank),
  upiId(ProfileSection.bank),
  logo(ProfileSection.branding),
  challanPrefix(ProfileSection.branding),
  slipFooter(ProfileSection.branding);

  const ProfileField(this.section);
  final ProfileSection section;
}

final class SectionProgress {
  const SectionProgress(this.filled, this.total);
  final int filled;
  final int total;
  bool get isComplete => filled == total;
}

final class ProfileCompleteness {
  const ProfileCompleteness({
    required this.percent,
    required this.sections,
    required this.missing,
  });

  /// 0–100, weighted by [ProfileSection.weight].
  final int percent;
  final Map<ProfileSection, SectionProgress> sections;

  /// Fields still empty, in form order.
  final List<ProfileField> missing;

  bool get isComplete => missing.isEmpty;
}

/// Pure calculation of how complete the business profile is. Works on the
/// live form values, so the bar moves while the user types.
final class ProfileCompletenessCalculator {
  const ProfileCompletenessCalculator();

  ProfileCompleteness calculate(
    BusinessProfileInput input, {
    required bool hasLogo,
  }) {
    bool has(String? v) => v != null && v.trim().isNotEmpty;
    final filled = <ProfileField, bool>{
      ProfileField.name: has(input.name),
      ProfileField.businessType: input.businessType != null,
      ProfileField.ownerName: has(input.ownerName),
      ProfileField.phone: has(input.phone),
      ProfileField.gstin: has(input.gstin),
      ProfileField.pan: has(input.pan),
      ProfileField.udyamNo: has(input.udyamNo),
      ProfileField.whatsapp: has(input.whatsapp),
      ProfileField.email: has(input.email),
      ProfileField.address: has(input.address),
      ProfileField.city: has(input.city),
      ProfileField.state: has(input.stateCode),
      ProfileField.pinCode: has(input.pinCode),
      ProfileField.bankAccountName: has(input.bankAccountName),
      ProfileField.bankAccountNo: has(input.bankAccountNo),
      ProfileField.bankIfsc: has(input.bankIfsc),
      ProfileField.bankName: has(input.bankName),
      ProfileField.upiId: has(input.upiId),
      ProfileField.logo: hasLogo,
      ProfileField.challanPrefix: has(input.challanPrefix),
      ProfileField.slipFooter: has(input.slipFooter),
    };

    final sections = <ProfileSection, SectionProgress>{};
    var weighted = 0.0;
    for (final section in ProfileSection.values) {
      final fields = ProfileField.values.where((f) => f.section == section);
      final total = fields.length;
      final done = fields.where((f) => filled[f]!).length;
      sections[section] = SectionProgress(done, total);
      weighted += section.weight * done / total;
    }
    return ProfileCompleteness(
      percent: weighted.round().clamp(0, 100),
      sections: sections,
      missing: [
        for (final f in ProfileField.values)
          if (!filled[f]!) f,
      ],
    );
  }
}
