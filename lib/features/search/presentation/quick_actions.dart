import 'package:business_manager/core/router/route_settle.dart';
import 'package:business_manager/core/design_system/app_breakpoints.dart';
import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_density.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/services/form_draft_service.dart';
import 'package:business_manager/core/widgets/app_gap.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/auth/presentation/widgets/permission_gate.dart';
import 'package:business_manager/features/guidance/domain/entities/guide_entities.dart';
import 'package:business_manager/features/guidance/presentation/registry/guide_target_registry.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/presentation/widgets/entitlement_guard.dart';
import 'package:material_ui/material_ui.dart';

/// One everyday task the user can start in a single tap.
final class AppQuickAction {
  const AppQuickAction({
    required this.id,
    required this.icon,
    required this.label,
    required this.route,
  });

  final String id;
  final IconData icon;
  final String label;
  final String route;
}

/// The daily tasks of a job-work business, filtered by role and adaptively
/// ordered by user habit frequency while keeping primary workflows upfront.
List<AppQuickAction> buildQuickActions(BuildContext context) {
  final l10n = context.l10n;
  final role = PermissionGate.effectiveRole(context);
  final all = <(AppQuickAction action, AppPermission? perm)>[
    (
      AppQuickAction(
        id: 'issue',
        icon: AppIcons.stockIssue,
        label: l10n.uxActionIssueStock,
        route: RoutePaths.stockIssuePath,
      ),
      AppPermission.issueAndRouteStock,
    ),
    (
      AppQuickAction(
        id: 'receive',
        icon: AppIcons.receiveReturn,
        label: l10n.uxActionReceiveWork,
        route: RoutePaths.stockReturnPicker,
      ),
      AppPermission.issueAndRouteStock,
    ),
    (
      AppQuickAction(
        id: 'payment',
        icon: AppIcons.payment,
        label: l10n.uxActionRecordPayment,
        route: RoutePaths.paymentCreatePath,
      ),
      AppPermission.recordPaymentsAndAdjustments,
    ),
    (
      AppQuickAction(
        id: 'dispatch',
        icon: AppIcons.dispatch,
        label: l10n.dispatchNewAction,
        route: RoutePaths.dispatchCreatePath,
      ),
      AppPermission.createDispatchAndReturns,
    ),
    (
      AppQuickAction(
        id: 'expense',
        icon: AppIcons.expense,
        label: l10n.cashbookRecordExpenseAction,
        route: RoutePaths.expenseCreate,
      ),
      AppPermission.recordCashExpense,
    ),
    (
      AppQuickAction(
        id: 'lot',
        icon: AppIcons.lotAdd,
        label: l10n.uxActionNewLot,
        route: RoutePaths.lotCreate,
      ),
      AppPermission.editLotsAndMasterData,
    ),
    (
      AppQuickAction(
        id: 'inspect',
        icon: AppIcons.qcInspect,
        label: l10n.uxActionInspections,
        route: RoutePaths.inspectionQueue,
      ),
      AppPermission.performQcInspection,
    ),
    (
      AppQuickAction(
        id: 'worker',
        icon: AppIcons.workerAdd,
        label: l10n.uxActionAddWorker,
        route: RoutePaths.workerCreate,
      ),
      AppPermission.editLotsAndMasterData,
    ),
    (
      AppQuickAction(
        id: 'workStage',
        icon: AppIcons.process,
        label: l10n.processQuickCreateAction,
        route: RoutePaths.processCreate,
      ),
      AppPermission.editLotsAndMasterData,
    ),
  ];

  final permitted = [
    for (final entry in all)
      if (entry.$2 == null || RbacPolicy.can(role, entry.$2!)) entry.$1,
  ];

  if (!getIt.isRegistered<FormDraftService>()) {
    return permitted;
  }
  final counts = getIt<FormDraftService>().getQuickActionUsageCounts();
  if (counts.isEmpty) return permitted;

  final primary = <AppQuickAction>[];
  final secondary = <AppQuickAction>[];
  for (final a in permitted) {
    if (a.id == 'issue' || a.id == 'receive') {
      primary.add(a);
    } else {
      secondary.add(a);
    }
  }
  secondary.sort((a, b) => (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0));
  return [...primary, ...secondary];
}

/// Thumb-friendly action pills for everyday tasks.
///
/// Renders a single horizontal scrollable strip on compact screens (`< 600dp`)
/// so Today's KPIs remain above the fold, and a clean wrapping dock on
/// tablet/desktop (`>= 600dp`).
final class QuickActionsPanel extends StatelessWidget {
  const QuickActionsPanel({super.key, this.onReturn, this.showTitle = true});

  /// Hide the built-in title when the host page already has a heading.
  final bool showTitle;

  /// Called after the user comes back from a quick action, so the dashboard
  /// can refresh its numbers.
  final VoidCallback? onReturn;

  String? _guideTargetFor(String id) {
    return switch (id) {
      'issue' => GuideTargetId.dashQuickIssue,
      'receive' => GuideTargetId.dashQuickReceive,
      'payment' => GuideTargetId.dashQuickPayment,
      'lot' => GuideTargetId.dashQuickNewLot,
      'inspect' => GuideTargetId.dashQuickInspect,
      'worker' => GuideTargetId.dashQuickAddWorker,
      _ => null,
    };
  }

  Widget _wrapTarget(AppQuickAction action, Widget child) {
    final targetId = _guideTargetFor(action.id);
    return targetId == null ? child : GuideTarget(id: targetId, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final actions = buildQuickActions(context);
    final theme = Theme.of(context);
    final d = context.density;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle) ...[
          Text(
            context.l10n.uxQuickActions,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const AppGap.sm(),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final isCompactWidth =
                AppBreakpoints.fromWidth(constraints.maxWidth).isCompact;
            if (isCompactWidth) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const AppGap.hSm(),
                      _wrapTarget(
                        actions[i],
                        _QuickActionPill(
                          action: actions[i],
                          onReturn: onReturn,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }

            return Wrap(
              spacing: d.sm,
              runSpacing: d.sm,
              children: [
                for (final a in actions)
                  _wrapTarget(
                    a,
                    _QuickActionPill(action: a, onReturn: onReturn),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

final class _QuickActionPill extends StatelessWidget {
  const _QuickActionPill({required this.action, this.onReturn});

  final AppQuickAction action;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final d = context.density;
    final isPrimary = action.id == 'issue' || action.id == 'receive';

    final bgColor = isPrimary
        ? scheme.primaryContainer.withValues(alpha: isDark ? 0.45 : 0.72)
        : (isDark
              ? AppColors.darkSurfaceContainer
              : scheme.surfaceContainerLowest);
    final borderColor = isPrimary
        ? scheme.primary.withValues(alpha: 0.35)
        : (isDark ? AppColors.darkBorder : AppColors.lightBorder);
    final iconBg = isPrimary
        ? scheme.primary.withValues(alpha: 0.14)
        : scheme.secondaryContainer.withValues(alpha: 0.65);
    final iconColor = isPrimary ? scheme.primary : scheme.onSecondaryContainer;
    final labelColor = isPrimary ? scheme.onPrimaryContainer : scheme.onSurface;

    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: d.radiusLgBorder,
          side: BorderSide(color: borderColor, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            final feature = switch (action.id) {
              'dispatch' => AppFeature.partiesAndPnl,
              'expense' => AppFeature.cashbookAndExpenses,
              _ => AppFeature.createOrEditData,
            };
            if (!await EntitlementGuard.ensureAllowed(
              context,
              feature: feature,
            )) {
              return;
            }
            if (!context.mounted) return;
            if (getIt.isRegistered<FormDraftService>()) {
              await getIt<FormDraftService>().recordQuickActionUse(action.id);
            }
            if (!context.mounted) return;
            await pushThenSettle<Object?>(context, action.route);
            onReturn?.call();
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: d.touchTargetMin),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: d.isCompact ? d.sm : d.md,
                vertical: d.isCompact ? d.xs : d.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(d.xs + d.xxs),
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: d.radiusSmBorder,
                    ),
                    child: Icon(
                      action.icon,
                      size: d.iconSm + 2,
                      color: iconColor,
                    ),
                  ),
                  const AppGap.hSm(),
                  Text(
                    action.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (d.isCompact
                                ? theme.textTheme.labelMedium
                                : theme.textTheme.labelLarge)
                            ?.copyWith(
                              color: labelColor,
                              fontWeight: FontWeight.w600,
                            ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
