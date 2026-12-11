import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_sizing.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:business_manager/features/auth/domain/entities/auth_entities.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:business_manager/features/subscriptions/presentation/widgets/cloud_sync_consent_dialog.dart';
import 'package:business_manager/features/sync/domain/entities/sync_entities.dart';
import 'package:business_manager/features/sync/presentation/bloc/sync_cubit.dart';
import 'package:business_manager/features/sync/presentation/widgets/first_login_merge_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated Settings → Cloud Sync Center screen showing live connectivity,
/// last synced IST timestamp, pending outbox & media queue counts, manual
/// "Sync Now", first-login merge prompt, and failed-item retry.
final class SyncCenterPage extends StatelessWidget {
  const SyncCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    return AppScaffold(
      title: l10n.syncCenterTitle,
      constrainMaxWidth: false,
      padding: EdgeInsets.zero,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSizing.narrowContentWidth,
          ),
          child: BlocConsumer<SyncCubit, SyncState>(
            listener: (context, state) async {
              final conflictsResolved =
                  state.lastSummary?.conflictsResolved ?? 0;
              if (conflictsResolved > 0 && state.unresolvedConflictCount > 0) {
                AppFeedback.showWarning(
                  context,
                  l10n.syncConflictsDetectedBanner(
                    state.unresolvedConflictCount,
                  ),
                );
              }
              if (state.phase == SyncPhase.awaitingMergeChoice &&
                  state.pendingMergeSummary != null) {
                // Choices that replace data ask once more; cancelling goes
                // back to the choice dialog so the merge is never left
                // unanswered.
                while (true) {
                  if (!context.mounted) break;
                  final choice = await FirstLoginMergeDialog.show(
                    context,
                    state.pendingMergeSummary!,
                  );
                  if (choice == null || !context.mounted) break;
                  if (choice != FirstLoginMergeChoice.mergeBoth) {
                    final keepCloud =
                        choice == FirstLoginMergeChoice.keepCloudOnly;
                    final ok = await AppConfirmChanges.show(
                      context,
                      title: l10n.confirmMergeTitle,
                      message: keepCloud
                          ? l10n.syncKeepCloudDesc
                          : l10n.syncKeepLocalDesc,
                      confirmLabel: keepCloud
                          ? l10n.syncKeepCloudAction
                          : l10n.syncKeepLocalAction,
                      isDestructive: true,
                    );
                    if (!ok) continue;
                    if (!context.mounted) break;
                  }
                  await context.read<SyncCubit>().resolveFirstLoginMerge(
                    choice,
                  );
                  break;
                }
              }
            },
            builder: (context, state) {
              final authState = context.watch<AuthCubit>().state;
              final entState = context.watch<EntitlementCubit?>()?.state;
              final snap = entState?.snapshot;
              final syncFeatureAllowed =
                  snap == null || snap.hasFeature(AppFeature.cloudSync);
              final syncConsented =
                  snap == null || snap.cloudSyncConsented;
              final isSyncing = state.phase == SyncPhase.syncing;
              final d = context.density;

              return ListView(
                padding: d.screenAll,
                children: [
                  AppHeading(
                    l10n.syncCenterTitle,
                    level: AppHeadingLevel.h2,
                    subtitle: l10n.syncCenterSubtitle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (!syncFeatureAllowed) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                AppIcons.subscription,
                                color: colorScheme.primary,
                              ),
                              const AppGap.hSm(),
                              Expanded(
                                child: AppText(
                                  l10n.cloudSyncRequiresBusinessTitle,
                                  variant: AppTextVariant.bodyLarge,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const AppGap.xs(),
                          AppText(
                            l10n.cloudSyncRequiresBusinessBody,
                            variant: AppTextVariant.bodySmall,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const AppGap.md(),
                          AppButton(
                            label: l10n.subscriptionViewPlansAction,
                            icon: AppIcons.subscription,
                            isExpanded: true,
                            onPressed: () =>
                                context.push(RoutePaths.subscriptionPlans),
                          ),
                        ],
                      ),
                    ),
                  ] else if (!syncConsented) ...[
                    CloudSyncConsentDialog.buildConsentCard(
                      context,
                      onEnableConsent: () async {
                        await context
                            .read<EntitlementCubit>()
                            .setCloudSyncConsent(true);
                      },
                    ),
                  ] else if (!authState.isAuthenticated) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppText(
                            l10n.authSignInPromptCardSubtitle,
                            variant: AppTextVariant.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppButton(
                            label: l10n.authSignInHeading,
                            icon: AppIcons.signIn,
                            isExpanded: true,
                            onPressed: () => context.push(RoutePaths.authLogin),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                state.isOnline
                                    ? (isSyncing
                                          ? AppIcons.cloudSync
                                          : AppIcons.cloudDone)
                                    : AppIcons.cloudOff,
                                size: 32,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      switch (state.phase) {
                                        SyncPhase.synced =>
                                          l10n.syncStatusSynced,
                                        SyncPhase.syncing =>
                                          l10n.syncStatusSyncing,
                                        SyncPhase.offline =>
                                          l10n.syncStatusOffline,
                                        SyncPhase.needsAttention =>
                                          l10n.syncStatusNeedsAttention,
                                        SyncPhase.awaitingMergeChoice =>
                                          l10n.syncMergeTitle,
                                        SyncPhase.localOnly =>
                                          l10n.syncStatusLocalOnly,
                                      },
                                      variant: AppTextVariant.bodyLarge,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    const SizedBox(height: AppSpacing.xxs),
                                    AppText(
                                      '${l10n.syncLastSyncedLabel}: '
                                      '${state.lastSyncedAtUtcMillis != null ? IstDateTimeHelper.formatIstDateTime(state.lastSyncedAtUtcMillis!) : l10n.syncNeverSynced}',
                                      variant: AppTextVariant.bodySmall,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const AppDivider(height: AppSpacing.lg),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              AppText(
                                l10n.syncPendingRowsLabel,
                                variant: AppTextVariant.bodyMedium,
                              ),
                              AppStatusBadge(
                                label: '${state.pendingOutboxCount}',
                                tone: state.pendingOutboxCount > 0
                                    ? AppStatusTone.pending
                                    : AppStatusTone.good,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              AppText(
                                l10n.syncPendingMediaLabel,
                                variant: AppTextVariant.bodyMedium,
                              ),
                              AppStatusBadge(
                                label: '${state.pendingMediaCount}',
                                tone: state.pendingMediaCount > 0
                                    ? AppStatusTone.pending
                                    : AppStatusTone.good,
                              ),
                            ],
                          ),
                          if (state.pendingOutboxCount > 0 &&
                              (state.lastSyncedAtUtcMillis == null ||
                                  (IstDateTimeHelper.nowUtcMillis() -
                                          state.lastSyncedAtUtcMillis!) >=
                                      48 * 3600000)) ...[
                            const SizedBox(height: AppSpacing.md),
                            AppStatusBadge(
                              label: l10n.smartSyncAgedWarning,
                              tone: AppStatusTone.pending,
                              icon: AppIcons.warning,
                            ),
                          ],
                          if (state.unresolvedConflictCount > 0) ...[
                            const SizedBox(height: AppSpacing.md),
                            AppStatusBadge(
                              label: l10n.syncConflictsDetectedBanner(
                                state.unresolvedConflictCount,
                              ),
                              tone: AppStatusTone.pending,
                              icon: AppIcons.conflict,
                            ),
                          ],
                          if (state.errorMessage != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            AppStatusBadge(
                              label: state.errorMessage!,
                              tone: AppStatusTone.damaged,
                              icon: AppIcons.error,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: l10n.syncNowAction,
                            icon: AppIcons.sync,
                            isExpanded: true,
                            isLoading: isSyncing,
                            onPressed: state.isOnline && !isSyncing
                                ? () => context.read<SyncCubit>().syncNow()
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppButton(
                            label: l10n.syncConflictsOpenAction,
                            icon: AppIcons.conflict,
                            variant: AppButtonVariant.outlined,
                            isExpanded: true,
                            onPressed: () =>
                                context.push(RoutePaths.settingsSyncConflicts),
                          ),
                          if (state.failedItems.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            AppButton(
                              label: l10n.syncRetryFailedAction,
                              icon: AppIcons.refresh,
                              variant: AppButtonVariant.secondary,
                              isExpanded: true,
                              onPressed: state.isOnline && !isSyncing
                                  ? () =>
                                        context.read<SyncCubit>().retryFailed()
                                  : null,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (state.failedItems.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppHeading(
                        l10n.syncFailedItemsHeading,
                        level: AppHeadingLevel.h3,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppCard(
                        child: Column(
                          children: [
                            for (
                              var i = 0;
                              i < state.failedItems.length;
                              i++
                            ) ...[
                              if (i > 0)
                                const AppDivider(height: AppSpacing.md),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    AppIcons.syncProblem,
                                    color: colorScheme.error,
                                    size: 20,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        AppText(
                                          '${state.failedItems[i].tableName} • ${state.failedItems[i].rowId}',
                                          variant: AppTextVariant.bodyMedium,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        AppText(
                                          state.failedItems[i].lastError,
                                          variant: AppTextVariant.bodySmall,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
