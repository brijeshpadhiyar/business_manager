import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/licensing/domain/services/entitlement_policy.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:business_manager/features/licensing/presentation/widgets/trial_extension_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Non-intrusive trial / subscription / read-only status strip displayed on the
/// Dashboard without blocking workflows or nagging with repeated popups.
final class TrialStatusBanner extends StatelessWidget {
  const TrialStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<EntitlementCubit?>();
    if (cubit == null) return const SizedBox.shrink();
    final state = cubit.state;
    final snap = state.snapshot;
    if (snap == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final d = context.density;
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;
    final locale = Localizations.localeOf(context).languageCode;

    if (snap.isExpired) {
      return AppCard(
        color: semantic.damagedContainer.withValues(alpha: 0.45),
        borderColor: semantic.damaged.withValues(alpha: 0.55),
        elevated: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.lock, color: semantic.damaged, size: d.iconLg),
                const AppGap.hSm(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        snap.isClockTampered
                            ? l10n.licenseClockTamperTitle
                            : l10n.licenseExpiredBannerTitle,
                        variant: AppTextVariant.bodyLarge,
                        fontWeight: FontWeight.w700,
                      ),
                      const AppGap.xxs(),
                      AppText(
                        snap.isClockTampered
                            ? l10n.licenseClockTamperMessage
                            : l10n.licenseExpiredBannerSubtitle,
                        variant: AppTextVariant.bodySmall,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const AppGap.sm(),
            Wrap(
              spacing: d.xs,
              runSpacing: d.xs,
              children: [
                AppButton(
                  label: l10n.subscriptionChoosePlanAction,
                  icon: AppIcons.subscription,
                  onPressed: () => context.push(RoutePaths.subscriptionPlans),
                ),
                AppButton(
                  label: l10n.trialExtendWithKeyAction,
                  icon: AppIcons.recoveryKey,
                  variant: AppButtonVariant.outlined,
                  onPressed: () => TrialExtensionSheet.show(context),
                ),
                AppButton(
                  label: l10n.settingsBackupTitle,
                  icon: AppIcons.backup,
                  variant: AppButtonVariant.text,
                  onPressed: () => context.push(RoutePaths.settingsBackup),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (snap.isSubscribed) {
      final planTitle = locale == 'gu'
          ? (snap.activePlanNameGu ?? l10n.subscriptionActiveLabel)
          : (snap.activePlanNameEn ?? l10n.subscriptionActiveLabel);
      final expiryStr = IstDateTimeHelper.formatIstDate(
        snap.effectiveExpiresAtUtc,
      );
      return AppCard(
        elevated: false,
        onTap: () => context.push(RoutePaths.subscriptionPlans),
        child: Row(
          children: [
            Icon(AppIcons.subscription, color: colorScheme.secondary),
            const AppGap.hSm(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    planTitle,
                    variant: AppTextVariant.bodyMedium,
                    fontWeight: FontWeight.w700,
                  ),
                  AppText(
                    l10n.subscriptionValidUntilLabel(expiryStr),
                    variant: AppTextVariant.bodySmall,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
            AppStatusBadge(
              label: l10n.trialDaysRemainingBadge(snap.remainingDays),
              tone: snap.remainingDays <= 7
                  ? AppStatusTone.pending
                  : AppStatusTone.good,
            ),
          ],
        ),
      );
    }

    // Active 30-Day Free Trial (with optional approaching-expiry reminder).
    final days = snap.remainingDays;
    final reminderBucket = cubit.activeReminderBucket();
    final isWarning = snap.isTrialApproachingExpiry;
    final statusLabel = snap.expiresToday
        ? l10n.trialExpiresTodayLabel
        : l10n.trialDaysRemainingBadge(days);
    final totalDays =
        EntitlementPolicy.trialDurationDays + snap.trialExtendedDaysTotal;
    final progress = totalDays > 0 ? (days / totalDays).clamp(0.0, 1.0) : 0.0;

    return AppCard(
      elevated: false,
      color: isWarning
          ? semantic.pendingContainer.withValues(alpha: 0.35)
          : colorScheme.primaryContainer.withValues(alpha: 0.28),
      borderColor: isWarning
          ? semantic.pending.withValues(alpha: 0.5)
          : colorScheme.primary.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.trial,
                color: isWarning ? semantic.pending : colorScheme.primary,
                size: d.iconMd,
              ),
              const AppGap.hSm(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      l10n.trialFreeTrialTitle,
                      variant: AppTextVariant.bodyMedium,
                      fontWeight: FontWeight.w700,
                    ),
                    AppText(
                      reminderBucket != null
                          ? l10n.trialApproachingExpiryNotice(
                              IstDateTimeHelper.formatIstDate(
                                snap.trialExpiresAtUtc,
                              ),
                            )
                          : l10n.trialLocalModeSubtitle,
                      variant: AppTextVariant.bodySmall,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              const AppGap.hXs(),
              AppStatusBadge(
                label: statusLabel,
                tone: isWarning ? AppStatusTone.pending : AppStatusTone.info,
              ),
            ],
          ),
          const AppGap.xs(),
          AppProgressBar(
            value: progress,
            tone: isWarning ? AppStatusTone.pending : null,
          ),
          const AppGap.xs(),
          Wrap(
            spacing: d.xs,
            runSpacing: d.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                label: l10n.subscriptionViewPlansAction,
                icon: AppIcons.subscription,
                variant: AppButtonVariant.outlined,
                onPressed: () => context.push(RoutePaths.subscriptionPlans),
              ),
              if (reminderBucket != null)
                AppButton(
                  label: l10n.trialDismissReminderAction,
                  variant: AppButtonVariant.text,
                  onPressed: () => cubit.acknowledgeReminder(reminderBucket),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
