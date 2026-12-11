import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Explicit opt-in consent dialog shown after activating an eligible paid
/// subscription (`Business`) before enabling cloud synchronization of private
/// workshop records.
final class CloudSyncConsentDialog {
  static Future<bool> show(BuildContext context) async {
    final l10n = context.l10n;
    final res = await AppDialog.showConfirmation(
      context,
      title: l10n.cloudSyncConsentTitle,
      message: l10n.cloudSyncConsentBody,
      confirmLabel: l10n.cloudSyncConsentConfirmAction,
      cancelLabel: l10n.cloudSyncConsentKeepLocalAction,
    );
    return res == true;
  }

  /// Helper widget card used inside Sync Center when Business plan is active
  /// but the workshop owner has not yet opted into cloud uploads.
  static Widget buildConsentCard(
    BuildContext context, {
    required VoidCallback onEnableConsent,
  }) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(AppIcons.cloudUpload, color: colorScheme.primary),
              const AppGap.hSm(),
              Expanded(
                child: AppText(
                  l10n.cloudSyncConsentTitle,
                  variant: AppTextVariant.bodyLarge,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const AppGap.xs(),
          AppText(
            l10n.cloudSyncConsentBody,
            variant: AppTextVariant.bodySmall,
            color: colorScheme.onSurfaceVariant,
          ),
          const AppGap.md(),
          AppButton(
            label: l10n.cloudSyncConsentConfirmAction,
            icon: AppIcons.cloudSync,
            isExpanded: true,
            onPressed: onEnableConsent,
          ),
        ],
      ),
    );
  }
}
