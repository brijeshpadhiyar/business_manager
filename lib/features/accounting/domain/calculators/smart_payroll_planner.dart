import 'package:business_manager/features/accounting/domain/entities/accounting_entities.dart';

final class PayrollWorkerSuggestion {
  const PayrollWorkerSuggestion({
    required this.worker,
    required this.recommendedPayPaise,
    required this.hasAdvanceCredit,
  });

  final WorkerFinancialSummary worker;
  final int recommendedPayPaise;
  final bool hasAdvanceCredit;
}

final class SmartPayrollPlan {
  const SmartPayrollPlan({
    required this.dueWorkers,
    required this.totalPayablePaise,
    required this.availableLiquidPaise,
    required this.hasLiquidityShortfall,
    required this.shortfallPaise,
  });

  final List<PayrollWorkerSuggestion> dueWorkers;
  final int totalPayablePaise;
  final int availableLiquidPaise;
  final bool hasLiquidityShortfall;
  final int shortfallPaise;
}

/// Pure-Dart weekly/daily worker settlement planner with Cash+Bank liquidity check.
final class SmartPayrollPlanner {
  const SmartPayrollPlanner();

  SmartPayrollPlan buildPlan({
    required List<WorkerFinancialSummary> workers,
    required int cashBalancePaise,
    required int bankBalancePaise,
  }) {
    final activeDue = workers
        .where((w) => w.outstandingPayablePaise > 0)
        .toList()
      ..sort(
        (a, b) => b.outstandingPayablePaise.compareTo(a.outstandingPayablePaise),
      );

    final totalPayable = activeDue.fold<int>(
      0,
      (s, w) => s + w.outstandingPayablePaise,
    );
    final liquid = cashBalancePaise + bankBalancePaise;
    final shortfall = totalPayable > liquid ? totalPayable - liquid : 0;

    return SmartPayrollPlan(
      dueWorkers: activeDue
          .map(
            (w) => PayrollWorkerSuggestion(
              worker: w,
              recommendedPayPaise: w.outstandingPayablePaise,
              hasAdvanceCredit: w.advanceCreditBalancePaise > 0,
            ),
          )
          .toList(),
      totalPayablePaise: totalPayable,
      availableLiquidPaise: liquid,
      hasLiquidityShortfall: shortfall > 0,
      shortfallPaise: shortfall,
    );
  }
}
