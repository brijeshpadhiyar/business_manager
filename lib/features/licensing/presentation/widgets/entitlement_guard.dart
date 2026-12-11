import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:business_manager/features/licensing/presentation/widgets/trial_extension_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Centralized UI access guard.
///
/// Never scatters trial expiry math across individual screens; delegates every
/// capability & quota check to [EntitlementCubit] and displays a consistent
/// upgrade / secret-key-extension / backup path when restricted.
abstract final class EntitlementGuard {
  /// Returns `true` if [feature] (and optional worker/lot quotas) is allowed.
  /// Otherwise opens a clear non-destructive dialog and returns `false`.
  static Future<bool> ensureAllowed(
    BuildContext context, {
    AppFeature feature = AppFeature.createOrEditData,
    int? currentWorkersCount,
    int? currentActiveLotsCount,
  }) async {
    final cubit = context.read<EntitlementCubit?>();
    if (cubit == null) return true;

    final snap = cubit.state.snapshot;
    if (snap == null) return true;

    final hasFeature = snap.hasFeature(feature);
    final withinWorkerQuota =
        currentWorkersCount == null || cubit.canAddWorker(currentWorkersCount);
    final withinLotQuota =
        currentActiveLotsCount == null ||
        cubit.canAddLot(currentActiveLotsCount);

    if (hasFeature && withinWorkerQuota && withinLotQuota) {
      return true;
    }

    final l10n = context.l10n;
    final String title;
    final String message;

    if (snap.isExpired) {
      title = snap.isClockTampered
          ? l10n.licenseClockTamperTitle
          : l10n.licenseExpiredDialogTitle;
      message = snap.isClockTampered
          ? l10n.licenseClockTamperMessage
          : l10n.licenseExpiredDialogMessage;
    } else if (!withinWorkerQuota || !withinLotQuota) {
      title = l10n.licenseQuotaReachedTitle;
      message = l10n.licenseQuotaReachedMessage;
    } else {
      title = l10n.licenseFeatureLockedTitle;
      message = l10n.licenseFeatureLockedMessage;
    }

    final action = await AppDialog.showChoices<_BlockedAction>(
      context,
      title: title,
      message: message,
      icon: snap.isExpired ? AppIcons.lock : AppIcons.subscription,
      choices: [
        AppDialogAction(
          label: l10n.actionCancel,
          value: _BlockedAction.cancel,
          variant: AppButtonVariant.text,
        ),
        if (snap.isExpired || snap.isTrial)
          AppDialogAction(
            label: l10n.trialExtendWithKeyAction,
            value: _BlockedAction.extendKey,
            variant: AppButtonVariant.outlined,
          ),
        AppDialogAction(
          label: l10n.settingsBackupTitle,
          value: _BlockedAction.backup,
          variant: AppButtonVariant.outlined,
        ),
        AppDialogAction(
          label: l10n.subscriptionChoosePlanAction,
          value: _BlockedAction.upgrade,
          variant: AppButtonVariant.primary,
        ),
      ],
    );

    if (!context.mounted) return false;
    switch (action) {
      case _BlockedAction.upgrade:
        await context.push(RoutePaths.subscriptionPlans);
      case _BlockedAction.extendKey:
        await TrialExtensionSheet.show(context);
      case _BlockedAction.backup:
        await context.push(RoutePaths.settingsBackup);
      case _BlockedAction.cancel:
      case null:
        break;
    }
    return false;
  }
}

enum _BlockedAction { cancel, upgrade, extendKey, backup }
