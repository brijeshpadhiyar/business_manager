import 'package:business_manager/features/business_profile/domain/repositories/business_profile_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Whether first-launch business setup is done. The router listens to this
/// and keeps the user on the setup screen until it is.
///
/// [isConfigured] is null until the first [refresh] finishes; the router
/// does not redirect while it is unknown.
@lazySingleton
final class BusinessSetupStatus extends ChangeNotifier {
  BusinessSetupStatus(this._repository);

  final BusinessProfileRepository _repository;

  bool? _configured;
  bool? get isConfigured => _configured;

  /// Re-reads the flag from the database (after setup, a sync pull or a
  /// restore). Errors keep the last known value.
  Future<void> refresh() async {
    try {
      _set(await _repository.isConfigured());
    } catch (_) {
      // Keep the last known value; the next refresh will try again.
    }
  }

  /// Called right after setup is saved, so the redirect lifts at once.
  void markConfigured() => _set(true);

  void _set(bool value) {
    if (_configured == value) return;
    _configured = value;
    notifyListeners();
  }
}
