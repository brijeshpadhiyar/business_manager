import 'dart:typed_data';

import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:business_manager/features/business_profile/domain/repositories/business_profile_repository.dart';
import 'package:business_manager/features/business_profile/presentation/bloc/business_profile_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

@injectable
final class BusinessProfileCubit extends Cubit<BusinessProfileState> {
  BusinessProfileCubit(this._repository) : super(const BusinessProfileState());

  final BusinessProfileRepository _repository;

  Future<void> loadProfile() async {
    emit(
      state.copyWith(status: BusinessProfileStatus.loading, errorMessage: null),
    );
    try {
      final profile = await _repository.getProfile();
      final logo = await _repository.readLogoBytes();
      emit(
        state.copyWith(
          status: BusinessProfileStatus.loaded,
          profile: profile,
          logoBytes: logo,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: BusinessProfileStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> saveProfile(BusinessProfileInput input) async {
    if (state.status == BusinessProfileStatus.saving) return;
    emit(
      state.copyWith(status: BusinessProfileStatus.saving, errorMessage: null),
    );
    try {
      final updated = await _repository.updateProfile(input);
      emit(
        state.copyWith(status: BusinessProfileStatus.saved, profile: updated),
      );
    } on DomainValidationException catch (e) {
      emit(
        state.copyWith(
          status: BusinessProfileStatus.error,
          errorMessage: e.code,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: BusinessProfileStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> setLogo({
    required Uint8List bytes,
    required String fileExtension,
    required String mimeType,
  }) => _logoChange(
    () => _repository.setLogo(
      bytes: bytes,
      fileExtension: fileExtension,
      mimeType: mimeType,
    ),
    bytes,
  );

  Future<void> removeLogo() => _logoChange(_repository.removeLogo, null);

  Future<void> _logoChange(
    Future<BusinessProfileEntity> Function() change,
    Uint8List? newBytes,
  ) async {
    try {
      final updated = await change();
      emit(
        state.copyWith(
          status: BusinessProfileStatus.loaded,
          profile: updated,
          logoBytes: newBytes,
        ),
      );
    } on DomainValidationException catch (e) {
      emit(
        state.copyWith(
          status: BusinessProfileStatus.error,
          errorMessage: e.code,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: BusinessProfileStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }
}
