import 'package:business_manager/core/utils/indian_states.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/features/business_profile/domain/calculators/profile_completeness_calculator.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Indian business validators', () {
    test('GSTIN: format, known state code and check digit', () {
      expect(AppValidators.gstinValidator(null).isValid, isTrue);
      expect(AppValidators.gstinValidator('').isValid, isTrue);
      // Published sample GSTIN with a correct check digit.
      expect(AppValidators.gstinValidator('27AAPFU0939F1ZV').isValid, isTrue);
      expect(AppValidators.gstinValidator('27aapfu0939f1zv').isValid, isTrue);
      // Wrong check digit.
      expect(
        AppValidators.gstinValidator('27AAPFU0939F1ZA').code,
        ValidationErrorCode.invalidGstin,
      );
      // Unknown state code 99.
      expect(AppValidators.gstinValidator('99AAPFU0939F1ZV').isValid, isFalse);
      // Too short.
      expect(AppValidators.gstinValidator('27AAPFU0939F1Z').isValid, isFalse);
      expect(AppValidators.gstinCheckDigit('27AAPFU0939F1Z'), 'V');
    });

    test('PAN, IFSC, PIN code, UPI, Udyam and bank account', () {
      expect(AppValidators.panValidator('ABCDE1234F').isValid, isTrue);
      expect(AppValidators.panValidator('ABCD1234F').isValid, isFalse);

      expect(AppValidators.ifscValidator('SBIN0001234').isValid, isTrue);
      expect(AppValidators.ifscValidator('sbin0001234').isValid, isTrue);
      // Fifth character must be 0.
      expect(AppValidators.ifscValidator('SBIN1001234').isValid, isFalse);

      expect(AppValidators.pinCodeValidator('395003').isValid, isTrue);
      expect(AppValidators.pinCodeValidator('095003').isValid, isFalse);
      expect(AppValidators.pinCodeValidator('39500').isValid, isFalse);

      expect(AppValidators.upiIdValidator('shop.name@okaxis').isValid, isTrue);
      expect(AppValidators.upiIdValidator('shopname').isValid, isFalse);
      expect(AppValidators.upiIdValidator('a@1bank').isValid, isFalse);

      expect(
        AppValidators.udyamValidator('UDYAM-GJ-01-1234567').isValid,
        isTrue,
      );
      expect(AppValidators.udyamValidator('UDYAM-GJ-1-1234567').isValid, isFalse);

      expect(AppValidators.bankAccountValidator('123456789').isValid, isTrue);
      expect(AppValidators.bankAccountValidator('12345678').isValid, isFalse);
      expect(AppValidators.bankAccountValidator('12AB56789').isValid, isFalse);
    });

    test('state list lookups', () {
      expect(IndianStates.byCode('24')?.name, 'Gujarat');
      expect(IndianStates.byName('gujarat')?.code, '24');
      expect(IndianStates.byName('Jammu & Kashmir')?.code, '01');
      expect(IndianStates.isValidCode('25'), isFalse);
    });
  });

  group('ProfileCompletenessCalculator', () {
    const calc = ProfileCompletenessCalculator();

    test('a name-only profile is a small share of business section', () {
      final c = calc.calculate(
        const BusinessProfileInput(name: 'Shree Ganesh'),
        hasLogo: false,
      );
      // Business section: 1 of 4 fields x 25% = 6.25%.
      expect(c.percent, 6);
      expect(c.sections[ProfileSection.business]!.filled, 1);
      expect(c.missing.first, ProfileField.businessType);
      expect(c.missing, isNot(contains(ProfileField.name)));
      expect(c.isComplete, isFalse);
    });

    test('filling a whole section adds its full weight', () {
      final c = calc.calculate(
        const BusinessProfileInput(
          name: 'Shree Ganesh',
          businessType: BusinessType.both,
          ownerName: 'Ramesh',
          phone: '9876543210',
          bankAccountName: 'Shree Ganesh',
          bankAccountNo: '123456789',
          bankIfsc: 'SBIN0001234',
          bankName: 'SBI',
          upiId: 'sg@okaxis',
        ),
        hasLogo: false,
      );
      expect(c.sections[ProfileSection.business]!.isComplete, isTrue);
      expect(c.sections[ProfileSection.bank]!.isComplete, isTrue);
      expect(c.percent, 45);
    });

    test('a full profile is 100% with nothing missing', () {
      final c = calc.calculate(
        const BusinessProfileInput(
          name: 'Shree Ganesh',
          businessType: BusinessType.both,
          ownerName: 'Ramesh',
          phone: '9876543210',
          gstin: '27AAPFU0939F1ZV',
          pan: 'AAPFU0939F',
          udyamNo: 'UDYAM-MH-01-1234567',
          whatsapp: '9876543210',
          email: 'a@b.in',
          address: 'Ring Road',
          city: 'Surat',
          stateCode: '24',
          pinCode: '395003',
          latitude: 21.17,
          longitude: 72.83,
          bankAccountName: 'Shree Ganesh',
          bankAccountNo: '123456789',
          bankIfsc: 'SBIN0001234',
          bankName: 'SBI',
          upiId: 'sg@okaxis',
          challanPrefix: 'SG/',
          slipFooter: 'Thanks',
        ),
        hasLogo: true,
      );
      expect(c.percent, 100);
      expect(c.missing, isEmpty);
      expect(c.isComplete, isTrue);
    });

    test('blank strings do not count as filled', () {
      final c = calc.calculate(
        const BusinessProfileInput(name: '   ', city: ' '),
        hasLogo: false,
      );
      expect(c.percent, 0);
      expect(c.missing, contains(ProfileField.name));
    });
  });
}
