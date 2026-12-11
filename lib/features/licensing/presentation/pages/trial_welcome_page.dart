import 'package:business_manager/core/config/app_identity.dart';
import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/localization/locale_cubit.dart';
import 'package:business_manager/core/localization/locale_state.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/business_profile/presentation/business_setup_status.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Premium first-install 30-day Free Trial onboarding screen.
///
/// Displays StitchFlow Navy & Teal identity, welcome message, trial activation
/// status, start date, expiry date, remaining days, and "Start Using StitchFlow"
/// CTA without requiring login or internet connectivity.
final class TrialWelcomePage extends StatelessWidget {
  const TrialWelcomePage({super.key});

  Future<void> _startUsing(BuildContext context) async {
    await context.read<EntitlementCubit>().completeTrialWelcome();
    if (!context.mounted) return;
    final configured = getIt.isRegistered<BusinessSetupStatus>()
        ? (getIt<BusinessSetupStatus>().isConfigured ?? false)
        : false;
    context.go(configured ? RoutePaths.home : RoutePaths.businessSetup);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;
    final localeCubit = getIt.isRegistered<LocaleCubit>()
        ? getIt<LocaleCubit>()
        : null;
    final localeCode = Localizations.localeOf(context).languageCode;

    return AppScaffold(
      title: l10n.appTitle,
      contentWidth: AppContentWidth.narrow,
      bottomAction: AppButton(
        key: const Key('trial-welcome-start'),
        label: l10n.trialWelcomeStartAction,
        icon: AppIcons.getStarted,
        isExpanded: true,
        onPressed: () => _startUsing(context),
      ),
      body: BlocBuilder<EntitlementCubit, EntitlementState>(
        builder: (context, state) {
          final snap = state.snapshot;
          final startDate = snap != null
              ? IstDateTimeHelper.formatIstDate(snap.trialStartedAtUtc)
              : '—';
          final expiryDate = snap != null
              ? IstDateTimeHelper.formatIstDate(snap.trialExpiresAtUtc)
              : '—';
          final remainingDays = snap?.remainingDays ?? 30;

          return ListView(
            padding: AppSpacing.screenAll,
            children: [
              if (localeCubit != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      AppChip(
                        icon: AppIcons.language,
                        label: l10n.languageEnglish,
                        dense: true,
                        selected: localeCode != 'gu',
                        onSelected: (_) =>
                            localeCubit.setPreference(AppLocalePreference.en),
                      ),
                      AppChip(
                        icon: AppIcons.language,
                        label: l10n.languageGujarati,
                        dense: true,
                        selected: localeCode == 'gu',
                        onSelected: (_) =>
                            localeCubit.setPreference(AppLocalePreference.gu),
                      ),
                    ],
                  ),
                ),
              const AppGap.md(),
              AppCard(
                gradient: context.themePresetPalette.heroGradientFor(
                  Theme.of(context).brightness,
                ),
                borderRadius: AppRadius.xlBorder,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.onHero.withValues(alpha: 0.14),
                        borderRadius: AppRadius.lgBorder,
                        border: Border.all(
                          color: AppColors.onHero.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Image.asset(
                        AppIdentity.symbolPngAsset,
                        width: 64,
                        height: 64,
                        cacheWidth: 192,
                        cacheHeight: 192,
                        errorBuilder: (_, _, _) => const Icon(
                          AppIcons.brand,
                          color: AppColors.onHero,
                          size: 48,
                        ),
                      ),
                    ),
                    const AppGap.md(),
                    Text(
                      l10n.trialWelcomeTitle,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.onHero,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const AppGap.xs(),
                    AppText(
                      l10n.trialWelcomeSubtitle,
                      variant: AppTextVariant.bodyMedium,
                      color: AppColors.onHeroMuted,
                      textAlign: TextAlign.center,
                    ),
                    const AppGap.md(),
                    AppStatusBadge(
                      label: l10n.trialActivatedBadge(remainingDays),
                      tone: AppStatusTone.good,
                      icon: AppIcons.success,
                    ),
                  ],
                ),
              ),
              const AppGap.lg(),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppHeading(
                      l10n.trialDetailsHeading,
                      level: AppHeadingLevel.h3,
                    ),
                    const AppGap.sm(),
                    _DateMetaRow(
                      label: l10n.trialStartDateLabel,
                      value: startDate,
                      icon: AppIcons.date,
                    ),
                    const AppDivider(height: AppSpacing.md),
                    _DateMetaRow(
                      label: l10n.trialExpiryDateLabel,
                      value: expiryDate,
                      icon: AppIcons.time,
                    ),
                    const AppDivider(height: AppSpacing.md),
                    _DateMetaRow(
                      label: l10n.trialRemainingDaysLabel,
                      value: l10n.trialDaysRemainingBadge(remainingDays),
                      icon: AppIcons.trial,
                      highlightColor: colorScheme.primary,
                    ),
                  ],
                ),
              ),
              const AppGap.md(),
              AppCard(
                elevated: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          AppIcons.security,
                          color: semantic.goodStock,
                          size: 20,
                        ),
                        const AppGap.hSm(),
                        Expanded(
                          child: AppText(
                            l10n.trialOfflineGuaranteeTitle,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const AppGap.xs(),
                    AppText(
                      l10n.trialOfflineGuaranteeBody,
                      variant: AppTextVariant.bodySmall,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

final class _DateMetaRow extends StatelessWidget {
  const _DateMetaRow({
    required this.label,
    required this.value,
    required this.icon,
    this.highlightColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: highlightColor ?? colorScheme.secondary),
        const AppGap.hSm(),
        Expanded(
          child: AppText(
            label,
            variant: AppTextVariant.bodyMedium,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        AppText(
          value,
          variant: AppTextVariant.numeric,
          fontWeight: FontWeight.w700,
          color: highlightColor ?? colorScheme.onSurface,
        ),
      ],
    );
  }
}
