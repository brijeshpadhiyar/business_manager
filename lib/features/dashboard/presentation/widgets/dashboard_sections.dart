import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_motion.dart';
import 'package:business_manager/core/localization/domain_label_localizer.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/smart/smart_recommendation_models.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/auth/presentation/widgets/permission_gate.dart';
import 'package:business_manager/features/dashboard/domain/calculators/dashboard_smart_briefing_calculator.dart';
import 'package:business_manager/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:business_manager/features/reports/domain/calculators/workshop_daily_calculator.dart';
import 'package:business_manager/features/reports/domain/entities/advanced_report_entities.dart';
import 'package:business_manager/features/reports/domain/entities/dashboard_report_entities.dart';
import 'package:business_manager/features/reports/presentation/widgets/report_trend_chart.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

typedef DashboardPushAndRefresh = Future<void> Function(String path);

/// Above-the-fold v2.0 Business Cash & Receivables summary strip on [DashboardPage].
final class DashboardCashReceivablesSection extends StatelessWidget {
  const DashboardCashReceivablesSection({
    super.key,
    required this.snapshot,
    required this.onPushAndRefresh,
  });

  final DashboardSnapshot snapshot;
  final DashboardPushAndRefresh onPushAndRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canViewCashbook = PermissionGate.hasPermission(
      context,
      AppPermission.viewCashbookAndExpenses,
    );
    final totalCashBank = snapshot.cashBalancePaise + snapshot.bankBalancePaise;

    return AppMotionEntrance(
      index: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeading(
            l10n.dashboardCashReceivablesHeading,
            level: AppHeadingLevel.h3,
          ),
          const AppGap.xs(),
          AppResponsiveGrid(
            compactColumns: 2,
            mediumColumns: 3,
            expandedColumns: 3,
            compactModeExtraCompact: 0,
            compactModeExtraMedium: 0,
            compactModeExtraExpanded: 0,
            children: [
              if (canViewCashbook)
                AppMetricTile(
                  dense: true,
                  backdropKey: null,
                  label: l10n.dashboardCashAndBankLabel,
                  value: totalCashBank,
                  isCurrencyPaise: true,
                  subtitle:
                      '${l10n.cashbookFilterCash}: ${MoneyFormatter.formatPaise(snapshot.cashBalancePaise)} • ${l10n.cashbookFilterBank}: ${MoneyFormatter.formatPaise(snapshot.bankBalancePaise)}',
                  icon: AppIcons.cashbook,
                  tone: totalCashBank >= 0
                      ? AppStatusTone.good
                      : AppStatusTone.damaged,
                  onTap: () => onPushAndRefresh(RoutePaths.cashbook),
                ),
              AppMetricTile(
                dense: true,
                backdropKey: null,
                label: l10n.partyTotalReceivableLabel,
                value: snapshot.totalPartyReceivablePaise,
                isCurrencyPaise: true,
                subtitle: snapshot.totalPartyAdvanceCreditPaise > 0
                    ? '${l10n.partyAdvanceCreditLabel}: ${MoneyFormatter.formatPaise(snapshot.totalPartyAdvanceCreditPaise)}'
                    : null,
                icon: AppIcons.party,
                tone: snapshot.totalPartyReceivablePaise > 0
                    ? AppStatusTone.pending
                    : AppStatusTone.good,
                onTap: () => onPushAndRefresh(RoutePaths.parties),
              ),
              if (canViewCashbook)
                AppMetricTile(
                  dense: true,
                  backdropKey: null,
                  label: l10n.cashbookTodayExpensesLabel,
                  value: snapshot.todayExpensesPaise,
                  isCurrencyPaise: true,
                  subtitle: snapshot.unpaidBillsPaise > 0
                      ? '${l10n.cashbookPendingBillsLabel}: ${MoneyFormatter.formatPaise(snapshot.unpaidBillsPaise)}'
                      : null,
                  icon: AppIcons.expense,
                  tone: snapshot.unpaidBillsPaise > 0
                      ? AppStatusTone.pending
                      : AppStatusTone.neutral,
                  onTap: () => onPushAndRefresh(RoutePaths.cashbook),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Weekly issued vs good-returned trend chart section on [DashboardPage].
final class DashboardWeekTrendSection extends StatelessWidget {
  const DashboardWeekTrendSection({
    super.key,
    required this.weekTrend,
    required this.onPushAndRefresh,
  });

  final List<ProductionTrendPoint> weekTrend;
  final DashboardPushAndRefresh onPushAndRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeading(
            l10n.dashboardWeekTrendHeading,
            level: AppHeadingLevel.h3,
            trailing: AppButton(
              label: l10n.navReports,
              variant: AppButtonVariant.text,
              onPressed: () => onPushAndRefresh(RoutePaths.reports),
            ),
          ),
          const AppGap.sm(),
          ReportTrendChart(
            points: weekTrend,
            issuedLabel: l10n.stockIssuedLabel,
            goodReturnedLabel: l10n.stockGoodReturnedLabel,
          ),
        ],
      ),
    );
  }
}

/// Important and oldest pending worker issues list on [DashboardPage].
final class DashboardImportantPendingSection extends StatelessWidget {
  const DashboardImportantPendingSection({
    super.key,
    required this.snapshot,
    required this.onPushAndRefresh,
  });

  final DashboardSnapshot snapshot;
  final DashboardPushAndRefresh onPushAndRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = context.density;
    return AppMotionEntrance(
      index: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeading(
            l10n.dashboardImportantPendingHeading,
            level: AppHeadingLevel.h3,
            trailing: AppButton(
              label: l10n.dashboardViewAllPendingAction,
              variant: AppButtonVariant.text,
              onPressed: () => onPushAndRefresh(RoutePaths.stockReturnPicker),
            ),
          ),
          const AppGap.xs(),
          AppCard.listItem(
            child: Column(
              children: [
                for (
                  var i = 0;
                  i < snapshot.importantPendingIssues.length;
                  i++
                ) ...[
                  Builder(
                    builder: (context) {
                      final item = snapshot.importantPendingIssues[i];
                      final v = item.issueView;
                      final ageDays = WorkshopDailyCalculator.pendingAgeDays(
                        v.movement.transactionAt,
                        IstDateTimeHelper.nowUtcMillis(),
                      );
                      final ageLabel = ageDays == 0
                          ? l10n.reportPresetToday
                          : l10n.pendingAgeDaysBadge(ageDays);
                      return InkWell(
                        onTap: () => onPushAndRefresh(
                          RoutePaths.stockReturn(v.movement.id),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: d.xs),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      '${v.workerName ?? '-'} • ${v.processName ?? '-'}',
                                      fontWeight: FontWeight.w700,
                                    ),
                                    AppText(
                                      '${v.lotNumber} • ${v.designName} • ${v.colourName}',
                                      variant: AppTextVariant.bodySmall,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                              const AppGap.hXs(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  AppStatusBadge(
                                    label:
                                        '${item.remainingPending} ${l10n.piecesUnit}',
                                    tone: AppStatusTone.pending,
                                  ),
                                  const AppGap.xxs(),
                                  AppText(
                                    ageLabel,
                                    variant: AppTextVariant.bodySmall,
                                    color: ageDays >= 7
                                        ? Theme.of(context).colorScheme.error
                                        : Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  if (i < snapshot.importantPendingIssues.length - 1)
                    const AppDivider(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Live stock & production health KPI grid on [DashboardPage].
final class DashboardStockHealthSection extends StatelessWidget {
  const DashboardStockHealthSection({
    super.key,
    required this.status,
    required this.snapshot,
    required this.onNavigateTab,
    required this.onPushAndRefresh,
  });

  final DashboardStatus status;
  final DashboardSnapshot? snapshot;
  final ValueChanged<int> onNavigateTab;
  final DashboardPushAndRefresh onPushAndRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final snap = snapshot;
    return AppMotionEntrance(
      index: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeading(l10n.dashboardStockHealth, level: AppHeadingLevel.h3),
          const AppGap.sm(),
          AppStateTransition(
            stateKey: ValueKey<bool>(
              status == DashboardStatus.loading && snap == null,
            ),
            child: status == DashboardStatus.loading && snap == null
                ? const AppSkeletonList(itemCount: 2)
                : snap == null
                ? const SizedBox.shrink()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (snap.availableGoodStock +
                              snap.pendingWorkerStock +
                              snap.pendingInspectionStock +
                              snap.damagedStock +
                              snap.dispatchedStock >
                          0) ...[
                        AppCard.listItem(
                          child: AppProportionBar(
                            height: 10,
                            segments: [
                              AppProportionSegment(
                                label: l10n.stockAvailableGoodLabel,
                                value: snap.availableGoodStock,
                                color: context.semanticColors.goodStock,
                                displayValue: '${snap.availableGoodStock}',
                              ),
                              AppProportionSegment(
                                label: l10n.stockPendingWorkerLabel,
                                value: snap.pendingWorkerStock,
                                color: context.semanticColors.pending,
                                displayValue: '${snap.pendingWorkerStock}',
                              ),
                              if (snap.pendingInspectionStock > 0)
                                AppProportionSegment(
                                  label: l10n.stockPendingQcLabel,
                                  value: snap.pendingInspectionStock,
                                  color: context.semanticColors.reversed,
                                  displayValue: '${snap.pendingInspectionStock}',
                                ),
                              if (snap.damagedStock > 0)
                                AppProportionSegment(
                                  label: l10n.stockDamagedBucketLabel,
                                  value: snap.damagedStock,
                                  color: context.semanticColors.damaged,
                                  displayValue: '${snap.damagedStock}',
                                ),
                              if (snap.dispatchedStock > 0)
                                AppProportionSegment(
                                  label: l10n.dispatchDispatchedStockLabel,
                                  value: snap.dispatchedStock,
                                  color: context.semanticColors.advanceCredit,
                                  displayValue: '${snap.dispatchedStock}',
                                ),
                            ],
                          ),
                        ),
                        const AppGap.sm(),
                      ],
                      AppResponsiveGrid(
                        compactColumns: 2,
                        mediumColumns: 3,
                        expandedColumns: 4,
                        largeExpandedColumns: 6,
                        compactModeExtraCompact: 1,
                        compactModeExtraMedium: 1,
                        compactModeExtraExpanded: 2,
                        children: [
                      AppMetricTile(
                        backdropKey: null,
                        label: l10n.dashboardTotalLotsLabel,
                        value: snap.totalLots,
                        subtitle:
                            '${snap.totalDesigns} / ${snap.totalColours} ${l10n.dashboardTotalDesignsColoursLabel}',
                        icon: AppIcons.lot,
                        tone: AppStatusTone.neutral,
                        onTap: () => onNavigateTab(1),
                      ),
                      AppMetricTile(
                        backdropKey: null,
                        label: l10n.stockAvailableGoodLabel,
                        value: snap.availableGoodStock,
                        suffix: l10n.piecesUnit,
                        icon: AppIcons.successOutline,
                        tone: AppStatusTone.good,
                        onTap: () => onNavigateTab(2),
                      ),
                      AppMetricTile(
                        backdropKey: null,
                        label: l10n.stockPendingWorkerLabel,
                        value: snap.pendingWorkerStock,
                        suffix: l10n.piecesUnit,
                        icon: AppIcons.pending,
                        tone: snap.pendingWorkerStock > 0
                            ? AppStatusTone.pending
                            : AppStatusTone.good,
                        onTap: () =>
                            onPushAndRefresh(RoutePaths.stockReturnPicker),
                      ),
                      AppMetricTile(
                        backdropKey: null,
                        label: l10n.stockPendingQcLabel,
                        value: snap.pendingInspectionStock,
                        suffix: l10n.piecesUnit,
                        icon: AppIcons.qcInspect,
                        tone: snap.pendingInspectionStock > 0
                            ? AppStatusTone.pending
                            : AppStatusTone.neutral,
                        onTap: () =>
                            onPushAndRefresh(RoutePaths.inspectionQueue),
                      ),
                      AppMetricTile(
                        backdropKey: null,
                        label: l10n.stockDamagedBucketLabel,
                        value: snap.damagedStock,
                        suffix: l10n.piecesUnit,
                        icon: AppIcons.damaged,
                        tone: snap.damagedStock > 0
                            ? AppStatusTone.damaged
                            : AppStatusTone.neutral,
                        onTap: () => onPushAndRefresh(RoutePaths.stockRepair),
                      ),
                      AppMetricTile(
                        backdropKey: null,
                        label: l10n.dispatchDispatchedStockLabel,
                        value: snap.dispatchedStock,
                        suffix: l10n.piecesUnit,
                        icon: AppIcons.dispatch,
                        tone: AppStatusTone.info,
                        onTap: () => onPushAndRefresh(RoutePaths.parties),
                      ),
                    ],
                  ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Live worker accounting summary KPI grid on [DashboardPage].
final class DashboardFinanceHealthSection extends StatelessWidget {
  const DashboardFinanceHealthSection({
    super.key,
    required this.snapshot,
    required this.onPushAndRefresh,
  });

  final DashboardSnapshot snapshot;
  final DashboardPushAndRefresh onPushAndRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppMotionEntrance(
      index: 5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeading(
            l10n.dashboardFinanceHealth,
            level: AppHeadingLevel.h3,
            trailing: AppButton(
              label: l10n.navAccounting,
              variant: AppButtonVariant.text,
              onPressed: () => onPushAndRefresh(RoutePaths.accounting),
            ),
          ),
          const AppGap.sm(),
          AppResponsiveGrid(
            compactColumns: 2,
            mediumColumns: 4,
            expandedColumns: 4,
            largeExpandedColumns: 4,
            compactModeExtraCompact: 1,
            compactModeExtraMedium: 0,
            compactModeExtraExpanded: 0,
            children: [
              AppMetricTile(
                dense: true,
                backdropKey: null,
                label: l10n.accountingEarnedLabourLabel,
                value: snapshot.totalEarnedLabourPaise,
                isCurrencyPaise: true,
                icon: AppIcons.work,
                tone: AppStatusTone.good,
                onTap: () => onPushAndRefresh(RoutePaths.accounting),
              ),
              AppMetricTile(
                dense: true,
                backdropKey: null,
                label: l10n.accountingOutstandingPayableLabel,
                value: snapshot.totalOutstandingPayablePaise,
                isCurrencyPaise: true,
                icon: AppIcons.accounting,
                tone: snapshot.totalOutstandingPayablePaise > 0
                    ? AppStatusTone.pending
                    : AppStatusTone.good,
                onTap: () => onPushAndRefresh(RoutePaths.accounting),
              ),
              AppMetricTile(
                dense: true,
                backdropKey: null,
                label: l10n.accountingAdvanceCreditLabel,
                value: snapshot.totalAdvanceCreditPaise,
                isCurrencyPaise: true,
                subtitle:
                    '${l10n.accountingAdvancePaidLabel}: ${MoneyFormatter.formatPaise(snapshot.totalAdvancePaymentsPaise)}',
                icon: AppIcons.trend,
                tone: AppStatusTone.info,
                onTap: () => onPushAndRefresh(RoutePaths.accounting),
              ),
              AppMetricTile(
                dense: true,
                backdropKey: null,
                label: l10n.accountingRegularPaidLabel,
                value: snapshot.totalRegularPaymentsPaise,
                isCurrencyPaise: true,
                icon: AppIcons.payment,
                tone: AppStatusTone.neutral,
                onTap: () => onPushAndRefresh(RoutePaths.accounting),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Process-wise pending breakdown card on [DashboardPage].
final class DashboardProcessPendingSection extends StatelessWidget {
  const DashboardProcessPendingSection({
    super.key,
    required this.snapshot,
    required this.onPushAndRefresh,
  });

  final DashboardSnapshot snapshot;
  final DashboardPushAndRefresh onPushAndRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = context.density;
    return AppMotionEntrance(
      index: 6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeading(l10n.dashboardProcessPending, level: AppHeadingLevel.h3),
          const AppGap.sm(),
          if (snapshot.processPendingList.isEmpty)
            AppCard.listItem(
              child: AppText(
                l10n.dashboardNoProcessPending,
                variant: AppTextVariant.bodySmall,
              ),
            )
          else
            AppCard.listItem(
              child: Column(
                children: [
                  for (
                    int i = 0;
                    i < snapshot.processPendingList.length;
                    i++
                  ) ...[
                    InkWell(
                      onTap: () => onPushAndRefresh(
                        RoutePaths.stockReturnPickerFiltered(
                          processId: snapshot.processPendingList[i].processId,
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: d.xs),
                        child: AppActionRow(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          content: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                snapshot.processPendingList[i].processName,
                                fontWeight: FontWeight.w600,
                              ),
                              AppText(
                                '${l10n.stockIssuedLabel}: ${snapshot.processPendingList[i].issued} ${l10n.piecesUnit}',
                                variant: AppTextVariant.bodySmall,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              if (snapshot.processPendingList[i].issued > 0) ...[
                                const AppGap.xs(),
                                AppProgressBar(
                                  value:
                                      (snapshot
                                                  .processPendingList[i]
                                                  .pending /
                                              snapshot
                                                  .processPendingList[i]
                                                  .issued)
                                          .clamp(0.0, 1.0),
                                  tone:
                                      snapshot
                                              .processPendingList[i]
                                              .pending >
                                          0
                                      ? AppStatusTone.pending
                                      : AppStatusTone.good,
                                ),
                              ],
                            ],
                          ),
                          actions: [
                            AppStatusBadge(
                              label:
                                  '${snapshot.processPendingList[i].pending} ${l10n.piecesUnit}',
                              tone: snapshot.processPendingList[i].pending > 0
                                  ? AppStatusTone.pending
                                  : AppStatusTone.good,
                            ),
                            Icon(AppIcons.chevronRight, size: d.iconMd),
                          ],
                        ),
                      ),
                    ),
                    if (i < snapshot.processPendingList.length - 1)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: d.sm),
                        child: const AppDivider(),
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Recent audit activity feed card on [DashboardPage].
final class DashboardRecentActivitySection extends StatelessWidget {
  const DashboardRecentActivitySection({
    super.key,
    required this.snapshot,
    required this.localeCode,
  });

  final DashboardSnapshot snapshot;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = context.density;
    return AppMotionEntrance(
      index: 7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeading(l10n.dashboardRecentActivity, level: AppHeadingLevel.h3),
          const AppGap.sm(),
          if (snapshot.recentActivity.isEmpty)
            AppCard.listItem(
              child: AppText(
                l10n.dashboardNoRecentActivity,
                variant: AppTextVariant.bodySmall,
              ),
            )
          else
            AppCard.listItem(
              child: Column(
                children: [
                  for (
                    int i = 0;
                    i < snapshot.recentActivity.length.clamp(0, 6);
                    i++
                  ) ...[
                    Wrap(
                      spacing: d.sm,
                      runSpacing: d.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppStatusBadge(
                          label: DomainLabelLocalizer.auditAction(
                            l10n,
                            snapshot.recentActivity[i].actionType,
                          ),
                          tone:
                              snapshot.recentActivity[i].actionType ==
                                  'REVERSAL'
                              ? AppStatusTone.damaged
                              : AppStatusTone.info,
                        ),
                        AppText(
                          DomainLabelLocalizer.auditEntity(
                            l10n,
                            snapshot.recentActivity[i].entityType,
                          ),
                          fontWeight: FontWeight.w600,
                        ),
                        AppText(
                          IstDateTimeHelper.formatIstDateTime(
                            snapshot.recentActivity[i].recordedAt,
                            locale: localeCode,
                          ),
                          variant: AppTextVariant.bodySmall,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    if (i < snapshot.recentActivity.length.clamp(0, 6) - 1)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: d.xs + d.xxs,
                        ),
                        child: const AppDivider(),
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Role-aware "Today's Smart Briefing" prioritized action card on [DashboardPage].
final class DashboardSmartBriefingSection extends StatelessWidget {
  const DashboardSmartBriefingSection({
    super.key,
    required this.snapshot,
    required this.weekTrend,
    required this.onPushAndRefresh,
  });

  final DashboardSnapshot snapshot;
  final List<ProductionTrendPoint> weekTrend;
  final DashboardPushAndRefresh onPushAndRefresh;

  static const _calc = DashboardSmartBriefingCalculator();

  String _describeItem(AppLocalizations l10n, SmartBriefingItem item) {
    return switch (item.code) {
      'overdue_issues' =>
        l10n.smartBriefOverdueIssues(item.count, item.amountPaise),
      'pending_qc' => l10n.smartBriefPendingQc(item.count),
      'cash_shortfall' =>
        l10n.smartBriefCashShortfall(MoneyFormatter.formatPaise(item.amountPaise)),
      'worker_payables_due' => l10n.smartBriefWorkerPayables(
        MoneyFormatter.formatPaise(item.amountPaise),
      ),
      'party_receivable' => l10n.smartBriefPartyReceivable(
        MoneyFormatter.formatPaise(item.amountPaise),
      ),
      'damaged_backlog' => l10n.smartBriefDamagedBacklog(item.count),
      'ready_dispatch' => l10n.smartBriefReadyDispatch(item.count),
      'unpaid_bills' =>
        l10n.smartBriefUnpaidBills(MoneyFormatter.formatPaise(item.amountPaise)),
      _ => item.code,
    };
  }

  Color _colorFor(BuildContext context, SmartSeverity severity) {
    final semantic = context.semanticColors;
    return switch (severity) {
      SmartSeverity.urgent => semantic.damaged,
      SmartSeverity.warning => semantic.pending,
      SmartSeverity.advisory => Theme.of(context).colorScheme.primary,
      SmartSeverity.info => semantic.goodStock,
    };
  }

  IconData _iconFor(SmartSeverity severity) {
    return switch (severity) {
      SmartSeverity.urgent => AppIcons.warning,
      SmartSeverity.warning => AppIcons.pending,
      SmartSeverity.advisory => AppIcons.tip,
      SmartSeverity.info => AppIcons.spotlight,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = context.density;
    final role = PermissionGate.effectiveRole(context);
    final result = _calc.build(
      snapshot: snapshot,
      weekTrend: weekTrend,
      role: role,
      nowUtcMillis: IstDateTimeHelper.nowUtcMillis(),
    );

    if (result.items.isEmpty && result.weekPaceDeltaPercent == null) {
      return const SizedBox.shrink();
    }

    return AppMotionEntrance(
      index: 1,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  AppIcons.spotlight,
                  size: d.iconSm,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const AppGap.hXs(),
                Expanded(
                  child: AppHeading(
                    l10n.smartBriefingHeading,
                    level: AppHeadingLevel.h3,
                  ),
                ),
              ],
            ),
            if (result.weekPaceDeltaPercent != null) ...[
              const AppGap.xs(),
              Wrap(
                children: [
                  AppStatusBadge(
                    label: result.weekPaceDeltaPercent! >= 0
                        ? l10n.smartPaceAhead(
                            result.weekPaceDeltaPercent!.round().toString(),
                          )
                        : l10n.smartPaceBehind(
                            result.weekPaceDeltaPercent!
                                .abs()
                                .round()
                                .toString(),
                          ),
                    tone: result.weekPaceDeltaPercent! >= 0
                        ? AppStatusTone.good
                        : AppStatusTone.pending,
                  ),
                ],
              ),
            ],
            if (result.items.isEmpty) ...[
              const AppGap.xs(),
              AppText(
                l10n.smartBriefingAllClear,
                variant: AppTextVariant.bodySmall,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ] else ...[
              const AppGap.xs(),
              for (var i = 0; i < result.items.length; i++) ...[
                AppListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _iconFor(result.items[i].severity),
                    color: _colorFor(context, result.items[i].severity),
                  ),
                  title: AppText(
                    _describeItem(l10n, result.items[i]),
                    variant: AppTextVariant.bodyMedium,
                    fontWeight: FontWeight.w600,
                  ),
                  trailing: const Icon(AppIcons.chevronRight),
                  onTap: () => onPushAndRefresh(result.items[i].route),
                ),
                if (i < result.items.length - 1) const AppDivider(),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
