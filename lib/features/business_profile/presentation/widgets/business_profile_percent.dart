import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/features/business_profile/domain/calculators/profile_completeness_calculator.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:business_manager/features/business_profile/domain/repositories/business_profile_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Loads the saved profile once and builds [builder] with its completion
/// percentage (null while loading or when it cannot be read).
final class BusinessProfilePercentBuilder extends StatelessWidget {
  const BusinessProfilePercentBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, int? percent) builder;

  static Future<int?> _load() async {
    if (!getIt.isRegistered<BusinessProfileRepository>()) return null;
    try {
      final p = await getIt<BusinessProfileRepository>().getProfile();
      if (!p.isConfigured) return 0;
      return const ProfileCompletenessCalculator()
          .calculate(
            BusinessProfileInput.fromEntity(p),
            hasLogo: p.logoAttachmentId != null,
          )
          .percent;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<int?>(
    future: _load(),
    builder: (context, snap) => builder(context, snap.data),
  );
}
