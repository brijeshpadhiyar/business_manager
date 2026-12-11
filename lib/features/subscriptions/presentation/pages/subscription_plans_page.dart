import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:business_manager/features/licensing/presentation/widgets/trial_extension_sheet.dart';
import 'package:business_manager/features/subscriptions/presentation/bloc/subscription_cubit.dart';
import 'package:business_manager/features/subscriptions/presentation/widgets/cloud_sync_consent_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Professional Subscription, Plan Comparison, Payment Checkout & Transaction
/// History screen.
final class SubscriptionPlansPage extends StatelessWidget {
  const SubscriptionPlansPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SubscriptionCubit>(
      create: (_) => getIt<SubscriptionCubit>()..load(),
      child: const _SubscriptionPlansView(),
    );
  }
}

final class _SubscriptionPlansView extends StatelessWidget {
  const _SubscriptionPlansView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = context.density;
    final colorScheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode;

    return AppScaffold(
      title: l10n.subscriptionPlansHeading,
      contentWidth: AppContentWidth.wide,
      body: BlocConsumer<SubscriptionCubit, SubscriptionState>(
        listener: (context, state) async {
          if (state.phase == SubscriptionCheckoutPhase.activated) {
            AppFeedback.showSuccess(context, l10n.subscriptionActivatedSuccess);
            if (state.offerCloudSyncConsent) {
              final consented = await CloudSyncConsentDialog.show(context);
              if (context.mounted) {
                if (consented) {
                  await context
                      .read<EntitlementCubit>()
                      .setCloudSyncConsent(true);
                  if (context.mounted) {
                    context.push(RoutePaths.settingsSync);
                  }
                }
                if (context.mounted) {
                  context.read<SubscriptionCubit>().clearCloudSyncOffer();
                }
              }
            }
          } else if (state.phase == SubscriptionCheckoutPhase.cancelled) {
            AppFeedback.showInfo(context, l10n.paymentCancelledMessage);
          } else if (state.phase == SubscriptionCheckoutPhase.failed &&
              state.errorCode != null) {
            final msg = switch (state.errorCode) {
              'PAYMENT_BACKEND_NOT_CONFIGURED' ||
              'GATEWAY_NOT_CONFIGURED' ||
              'NATIVE_GATEWAY_BRIDGE_MISSING' =>
                l10n.paymentBackendRequiredMessage,
              _ => l10n.paymentFailedMessage,
            };
            AppFeedback.showError(context, msg);
          }
        },
        builder: (context, subState) {
          final entState = context.watch<EntitlementCubit?>()?.state;
          final snap = entState?.snapshot;
          final cubit = context.read<SubscriptionCubit>();

          return ListView(
            padding: d.screenAll,
            children: [
              // 1. Current Entitlement Status Summary
              if (snap != null)
                _CurrentStatusCard(
                  snapshot: snap,
                  localeCode: locale,
                  onExtendTap: () => TrialExtensionSheet.show(context),
                ),
              const AppGap.md(),

              // 2. Billing Cycle Toggle (Monthly / Yearly)
              AppCard(
                elevated: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppHeading(
                            l10n.subscriptionChooseCycleLabel,
                            level: AppHeadingLevel.h3,
                          ),
                        ),
                        AppStatusBadge(
                          label: l10n.subscriptionYearlySavingsBadge,
                          tone: AppStatusTone.good,
                        ),
                      ],
                    ),
                    const AppGap.sm(),
                    Wrap(
                      spacing: d.sm,
                      runSpacing: d.xs,
                      children: [
                        AppChip(
                          label: l10n.subscriptionMonthlyLabel,
                          selected:
                              subState.billingCycle == BillingCycle.monthly,
                          onSelected: (_) =>
                              cubit.setBillingCycle(BillingCycle.monthly),
                        ),
                        AppChip(
                          label: l10n.subscriptionYearlyLabel,
                          selected:
                              subState.billingCycle == BillingCycle.yearly,
                          onSelected: (_) =>
                              cubit.setBillingCycle(BillingCycle.yearly),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const AppGap.md(),

              if (!subState.isBackendAvailable) ...[
                AppCard(
                  elevated: false,
                  color: colorScheme.primaryContainer.withValues(alpha: 0.25),
                  child: Row(
                    children: [
                      Icon(AppIcons.info, color: colorScheme.primary),
                      const AppGap.hSm(),
                      Expanded(
                        child: AppText(
                          l10n.paymentGatewayPendingConfigNotice,
                          variant: AppTextVariant.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const AppGap.md(),
              ],

              // 3. Plan Cards Grid
              if (subState.phase == SubscriptionCheckoutPhase.loading)
                const Center(child: AppSpinner())
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = AppBreakpoints.gridColumns(
                      constraints.maxWidth,
                      compact: 1,
                      medium: 2,
                      expanded: 3,
                    );
                    if (cols == 1) {
                      return Column(
                        children: [
                          for (final plan in subState.plans) ...[
                            _PlanCard(
                              plan: plan,
                              cycle: subState.billingCycle,
                              localeCode: locale,
                              isCurrent:
                                  snap != null &&
                                  snap.isSubscribed &&
                                  snap.activePlanId == plan.id,
                              isProcessing:
                                  subState.phase ==
                                      SubscriptionCheckoutPhase
                                          .processingPayment &&
                                  subState.selectedPlanId == plan.id,
                              onChoose: () => cubit.startPurchase(plan),
                            ),
                            const AppGap.md(),
                          ],
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < subState.plans.length; i++) ...[
                          if (i > 0) const AppGap.hMd(),
                          Expanded(
                            child: _PlanCard(
                              plan: subState.plans[i],
                              cycle: subState.billingCycle,
                              localeCode: locale,
                              isCurrent:
                                  snap != null &&
                                  snap.isSubscribed &&
                                  snap.activePlanId == subState.plans[i].id,
                              isProcessing:
                                  subState.phase ==
                                      SubscriptionCheckoutPhase
                                          .processingPayment &&
                                  subState.selectedPlanId ==
                                      subState.plans[i].id,
                              onChoose: () =>
                                  cubit.startPurchase(subState.plans[i]),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),

              const AppGap.lg(),

              // 4. Plan Comparison Table
              if (subState.plans.isNotEmpty) ...[
                AppHeading(
                  l10n.subscriptionComparisonHeading,
                  level: AppHeadingLevel.h3,
                ),
                const AppGap.sm(),
                _PlanComparisonCard(
                  plans: subState.plans,
                  localeCode: locale,
                ),
                const AppGap.lg(),
              ],

              // 5. Transaction History
              AppHeading(
                l10n.subscriptionTransactionsHeading,
                level: AppHeadingLevel.h3,
              ),
              const AppGap.sm(),
              if (subState.transactions.isEmpty)
                AppCard(
                  elevated: false,
                  child: AppText(
                    l10n.subscriptionNoTransactionsLabel,
                    variant: AppTextVariant.bodySmall,
                    color: colorScheme.onSurfaceVariant,
                  ),
                )
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < subState.transactions.length; i++) ...[
                        if (i > 0) const AppDivider(),
                        _TransactionRow(tx: subState.transactions[i]),
                      ],
                    ],
                  ),
                ),
              const AppGap.xl(),
            ],
          );
        },
      ),
    );
  }
}

final class _CurrentStatusCard extends StatelessWidget {
  const _CurrentStatusCard({
    required this.snapshot,
    required this.localeCode,
    required this.onExtendTap,
  });

  final EntitlementSnapshot snapshot;
  final String localeCode;
  final VoidCallback onExtendTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final startStr = IstDateTimeHelper.formatIstDate(
      snapshot.isSubscribed && snapshot.subscriptionStartedAtUtc != null
          ? snapshot.subscriptionStartedAtUtc!
          : snapshot.trialStartedAtUtc,
    );
    final expStr = IstDateTimeHelper.formatIstDate(
      snapshot.effectiveExpiresAtUtc,
    );

    final String statusTitle;
    final AppStatusTone tone;
    if (snapshot.isExpired) {
      statusTitle = l10n.licenseStatusExpired;
      tone = AppStatusTone.damaged;
    } else if (snapshot.isSubscribed) {
      statusTitle = localeCode == 'gu'
          ? (snapshot.activePlanNameGu ?? l10n.subscriptionActiveLabel)
          : (snapshot.activePlanNameEn ?? l10n.subscriptionActiveLabel);
      tone = AppStatusTone.good;
    } else {
      statusTitle = l10n.trialFreeTrialTitle;
      tone = snapshot.isTrialApproachingExpiry
          ? AppStatusTone.pending
          : AppStatusTone.info;
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      l10n.subscriptionCurrentStatusLabel,
                      variant: AppTextVariant.bodySmall,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    Text(
                      statusTitle,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              AppStatusBadge(
                label: snapshot.isExpired
                    ? l10n.licenseStatusExpired
                    : l10n.trialDaysRemainingBadge(snapshot.remainingDays),
                tone: tone,
              ),
            ],
          ),
          const AppGap.sm(),
          Wrap(
            spacing: context.density.lg,
            runSpacing: context.density.xs,
            children: [
              AppText(
                '${l10n.trialStartDateLabel}: $startStr',
                variant: AppTextVariant.bodySmall,
                color: colorScheme.onSurfaceVariant,
              ),
              AppText(
                '${l10n.trialExpiryDateLabel}: $expStr',
                variant: AppTextVariant.bodySmall,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          if (!snapshot.isSubscribed) ...[
            const AppGap.sm(),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: l10n.trialExtendWithKeyAction,
                icon: AppIcons.recoveryKey,
                variant: AppButtonVariant.outlined,
                onPressed: onExtendTap,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

final class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.cycle,
    required this.localeCode,
    required this.isCurrent,
    required this.isProcessing,
    required this.onChoose,
  });

  final SubscriptionPlan plan;
  final BillingCycle cycle;
  final String localeCode;
  final bool isCurrent;
  final bool isProcessing;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;
    final pricePaise = plan.pricePaiseFor(cycle);
    final durationLabel = cycle == BillingCycle.yearly
        ? l10n.subscriptionPerYearLabel
        : l10n.subscriptionPerMonthLabel;

    final featureLines = _featureLines(context, plan);

    return AppCard(
      borderColor: plan.isRecommended
          ? colorScheme.secondary
          : (isCurrent ? colorScheme.primary : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.localizedName(localeCode),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (plan.isRecommended)
                AppStatusBadge(
                  label: l10n.subscriptionRecommendedBadge,
                  tone: AppStatusTone.info,
                )
              else if (isCurrent)
                AppStatusBadge(
                  label: l10n.subscriptionCurrentBadge,
                  tone: AppStatusTone.good,
                ),
            ],
          ),
          const AppGap.xs(),
          AppText(
            plan.localizedSubtitle(localeCode),
            variant: AppTextVariant.bodySmall,
            color: colorScheme.onSurfaceVariant,
          ),
          const AppGap.md(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                MoneyFormatter.formatPaise(pricePaise),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.primary,
                ),
              ),
              const AppGap.hXs(),
              AppText(
                durationLabel,
                variant: AppTextVariant.bodySmall,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const AppDivider(height: 20),
          for (final line in featureLines) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  AppIcons.confirm,
                  size: 16,
                  color: semantic.goodStock,
                ),
                const AppGap.hXs(),
                Expanded(
                  child: AppText(line, variant: AppTextVariant.bodySmall),
                ),
              ],
            ),
            const AppGap.xs(),
          ],
          const AppGap.md(),
          AppButton(
            label: isCurrent
                ? l10n.subscriptionRenewPlanAction
                : l10n.subscriptionChoosePlanAction,
            icon: AppIcons.subscription,
            variant: plan.isRecommended
                ? AppButtonVariant.primary
                : AppButtonVariant.outlined,
            isExpanded: true,
            isLoading: isProcessing,
            onPressed: isProcessing ? null : onChoose,
          ),
        ],
      ),
    );
  }

  List<String> _featureLines(BuildContext context, SubscriptionPlan plan) {
    final l10n = context.l10n;
    return [
      plan.maxWorkers == null
          ? l10n.planFeatureUnlimitedWorkers
          : l10n.planFeatureMaxWorkers(plan.maxWorkers!),
      plan.maxActiveLots == null
          ? l10n.planFeatureUnlimitedLots
          : l10n.planFeatureMaxLots(plan.maxActiveLots!),
      l10n.planFeatureCoreWorkshop,
      if (plan.features.contains(AppFeature.partiesAndPnl))
        l10n.planFeaturePartiesAndPnl,
      if (plan.features.contains(AppFeature.cashbookAndExpenses))
        l10n.planFeatureCashbook,
      if (plan.features.contains(AppFeature.advancedReports))
        l10n.planFeatureAdvancedReports,
      if (plan.features.contains(AppFeature.cloudSync))
        l10n.planFeatureCloudSync,
      if (plan.features.contains(AppFeature.teamManagement))
        l10n.planFeatureTeamRbac,
    ];
  }
}

final class _PlanComparisonCard extends StatelessWidget {
  const _PlanComparisonCard({
    required this.plans,
    required this.localeCode,
  });

  final List<SubscriptionPlan> plans;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = <(String, bool Function(SubscriptionPlan))>[
      (l10n.planFeatureCoreWorkshop, (_) => true),
      (
        l10n.planFeaturePartiesAndPnl,
        (p) => p.features.contains(AppFeature.partiesAndPnl),
      ),
      (
        l10n.planFeatureCashbook,
        (p) => p.features.contains(AppFeature.cashbookAndExpenses),
      ),
      (
        l10n.planFeatureAdvancedReports,
        (p) => p.features.contains(AppFeature.advancedReports),
      ),
      (
        l10n.planFeatureCloudSync,
        (p) => p.features.contains(AppFeature.cloudSync),
      ),
      (
        l10n.planFeatureTeamRbac,
        (p) => p.features.contains(AppFeature.teamManagement),
      ),
    ];

    return AppCard(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: [
            DataColumn(label: Text(l10n.subscriptionComparisonFeatureCol)),
            for (final p in plans)
              DataColumn(label: Text(p.localizedName(localeCode))),
          ],
          rows: [
            for (final (label, check) in rows)
              DataRow(
                cells: [
                  DataCell(Text(label)),
                  for (final p in plans)
                    DataCell(
                      Icon(
                        check(p) ? AppIcons.confirm : AppIcons.close,
                        size: 18,
                        color: check(p)
                            ? context.semanticColors.goodStock
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

final class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.tx});

  final PaymentTransactionEntity tx;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tone = switch (tx.status) {
      PaymentTransactionStatus.verified => AppStatusTone.good,
      PaymentTransactionStatus.pending ||
      PaymentTransactionStatus.created => AppStatusTone.pending,
      PaymentTransactionStatus.failed => AppStatusTone.damaged,
      PaymentTransactionStatus.cancelled => AppStatusTone.neutral,
    };
    final statusLabel = switch (tx.status) {
      PaymentTransactionStatus.verified => l10n.paymentStatusVerified,
      PaymentTransactionStatus.pending => l10n.paymentStatusPending,
      PaymentTransactionStatus.created => l10n.paymentStatusCreated,
      PaymentTransactionStatus.failed => l10n.paymentStatusFailed,
      PaymentTransactionStatus.cancelled => l10n.paymentStatusCancelled,
    };
    final dateStr = IstDateTimeHelper.formatIstDateTime(tx.createdAtUtc);
    return AppListTile.text(
      title: '${tx.planName} • ${MoneyFormatter.formatPaise(tx.amountPaise)}',
      subtitle: '$dateStr • ${tx.provider.toUpperCase()}',
      trailing: AppStatusBadge(label: statusLabel, tone: tone),
    );
  }
}
