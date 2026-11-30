import 'dart:typed_data';

import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';

abstract interface class BusinessProfileRepository {
  Future<BusinessProfileEntity> getProfile();

  /// Saves every editable field. The single business name is stored in both
  /// `name_en` and `name_gu`.
  Future<BusinessProfileEntity> updateProfile(BusinessProfileInput input);

  /// First-launch setup: saves [input] and marks the profile configured.
  Future<BusinessProfileEntity> completeSetup(BusinessProfileInput input);

  /// False until first-launch setup has been completed.
  Future<bool> isConfigured();

  /// Stores [bytes] as the business logo, replacing any previous logo.
  Future<BusinessProfileEntity> setLogo({
    required Uint8List bytes,
    required String fileExtension,
    required String mimeType,
  });

  Future<BusinessProfileEntity> removeLogo();

  /// The current logo image, or null when there is none.
  Future<Uint8List?> readLogoBytes();
}
