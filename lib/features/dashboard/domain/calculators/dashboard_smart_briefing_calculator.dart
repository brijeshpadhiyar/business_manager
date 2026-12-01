import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/smart/smart_recommendation_models.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/reports/domain/calculators/workshop_daily_calculator.dart';
import 'package:business_manager/features/reports/domain/entities/advanced_report_entities.dart';
import 'package:business_manager/features/reports/domain/entities/dashboard_report_entities.dart';

final class DashboardSmartBriefingResult {
  const DashboardSmartBriefingResult({
    required this.items,
    this.weekPaceDeltaPercent,
  });

  final List<SmartBriefingItem> items;

  /// Percentage change of today's good returns compared to the active days'
  /// average in `weekTrend`, or `null` when there is insufficient history.
  final double? weekPaceDeltaPercent;
}

/// Pure-Dart generator for role-aware morning briefings and pace deltas.
final class DashboardSmartBriefingCalculator {
  const DashboardSmartBriefingCalculator();

  DashboardSmartBriefingResult build({
    required DashboardSnapshot snapshot,
    required List<ProductionTrendPoint> weekTrend,
    required BusinessRole role,
    required int nowUtcMillis,
    int overdueDaysThreshold = 3,
  }) {
    final items = <SmartBriefingItem>[];

    // 1. Overdue open worker issues (requires issueAndRouteStock)
    if (RbacPolicy.can(role, AppPermission.issueAndRouteStock)) {
      final overdue = snapshot.importantPendingIssues.where((issue) {
        final age = WorkshopDailyCalculator.pendingAgeDays(
          issue.issueView.movement.transactionAt,
          nowUtcMillis,
        );
        return age >= overdueDaysThreshold;
      }).toList();
      if (overdue.isNotEmpty) {
        final totalQty = overdue.fold<int>(0, (s, i) => s + i.remainingPending);
        items.add(
          SmartBriefingItem(
            id: 'overdue_issues',
            severity: SmartSeverity.urgent,
            code: 'overdue_issues',
            route: RoutePaths.stockReturnPicker,
            count: overdue.length,
            amountPaise: totalQty,
          ),
        );
      }
    }

    // 2. Pending QC inspection queue (requires performQcInspection)
    if (RbacPolicy.can(role, AppPermission.performQcInspection) &&
        snapshot.pendingInspectionStock > 0) {
      items.add(
        SmartBriefingItem(
          id: 'pending_qc',
          severity: snapshot.pendingInspectionStock >= 50
              ? SmartSeverity.urgent
              : SmartSeverity.warning,
          code: 'pending_qc',
          route: RoutePaths.inspectionQueue,
          count: snapshot.pendingInspectionStock,
        ),
      );
    }

    // 3. Cashbook liquidity vs worker payables (requires accounting & cashbook)
    if (RbacPolicy.can(role, AppPermission.viewAccountingAndKhata) &&
        RbacPolicy.can(role, AppPermission.viewCashbookAndExpenses) &&
        snapshot.totalOutstandingPayablePaise > 0) {
      final liquidPaise = snapshot.cashBalancePaise + snapshot.bankBalancePaise;
      if (liquidPaise < snapshot.totalOutstandingPayablePaise) {
        items.add(
          SmartBriefingItem(
            id: 'cash_shortfall',
            severity: SmartSeverity.warning,
            code: 'cash_shortfall',
            route: RoutePaths.accounting,
            amountPaise: snapshot.totalOutstandingPayablePaise - liquidPaise,
          ),
        );
      } else {
        items.add(
          SmartBriefingItem(
            id: 'worker_payables_due',
            severity: SmartSeverity.advisory,
            code: 'worker_payables_due',
            route: RoutePaths.accounting,
            amountPaise: snapshot.totalOutstandingPayablePaise,
          ),
        );
      }
    }

    // 4. Party receivables (requires viewPartiesAndDispatch)
    if (RbacPolicy.can(role, AppPermission.viewPartiesAndDispatch) &&
        snapshot.totalPartyReceivablePaise > 0) {
      items.add(
        SmartBriefingItem(
          id: 'party_receivable',
          severity: SmartSeverity.advisory,
          code: 'party_receivable',
          route: RoutePaths.parties,
          amountPaise: snapshot.totalPartyReceivablePaise,
        ),
      );
    }

    // 5. Damaged salvage backlog (requires issueAndRouteStock)
    if (RbacPolicy.can(role, AppPermission.issueAndRouteStock) &&
        snapshot.damagedStock > 0) {
      items.add(
        SmartBriefingItem(
          id: 'damaged_backlog',
          severity: snapshot.damagedStock >= 20
              ? SmartSeverity.warning
              : SmartSeverity.info,
          code: 'damaged_backlog',
          route: RoutePaths.stockRepair,
          count: snapshot.damagedStock,
        ),
      );
    }

    // 6. Ready-to-dispatch stock (requires createDispatchAndReturns)
    if (RbacPolicy.can(role, AppPermission.createDispatchAndReturns) &&
        snapshot.availableGoodStock > 0 &&
        snapshot.pendingWorkerStock == 0) {
      items.add(
        SmartBriefingItem(
          id: 'ready_dispatch',
          severity: SmartSeverity.info,
          code: 'ready_dispatch',
          route: RoutePaths.dispatchCreatePath,
          count: snapshot.availableGoodStock,
        ),
      );
    }

    // 7. Unpaid supplier/expense bills
    if (RbacPolicy.can(role, AppPermission.viewCashbookAndExpenses) &&
        snapshot.unpaidBillsPaise > 0) {
      items.add(
        SmartBriefingItem(
          id: 'unpaid_bills',
          severity: SmartSeverity.advisory,
          code: 'unpaid_bills',
          route: RoutePaths.cashbook,
          amountPaise: snapshot.unpaidBillsPaise,
        ),
      );
    }

    items.sort((a, b) => b.severity.index.compareTo(a.severity.index));

    // Pace vs 7-day average
    double? paceDelta;
    final activeDays = weekTrend
        .where((p) => p.goodReturnedQty > 0)
        .toList();
    if (activeDays.isNotEmpty && snapshot.todayReceivedGoodQty > 0) {
      final avg =
          activeDays.fold<int>(0, (s, p) => s + p.goodReturnedQty) /
          activeDays.length;
      if (avg > 0) {
        paceDelta = ((snapshot.todayReceivedGoodQty - avg) / avg) * 100.0;
      }
    }

    return DashboardSmartBriefingResult(
      items: items.take(4).toList(),
      weekPaceDeltaPercent: paceDelta,
    );
  }
}
