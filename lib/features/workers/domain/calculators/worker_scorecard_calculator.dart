import 'package:business_manager/features/stock_movements/domain/entities/stock_movement_entities.dart';

enum WorkerQualityTier { excellent, steady, needsAttention, newWorker }

final class WorkerScorecard {
  const WorkerScorecard({
    required this.goodQualityPercent,
    required this.totalSettledQty,
    required this.currentPendingQty,
    required this.openIssuesCount,
    required this.missingRateProcessCount,
    required this.tier,
  });

  final double goodQualityPercent;
  final int totalSettledQty;
  final int currentPendingQty;
  final int openIssuesCount;
  final int missingRateProcessCount;
  final WorkerQualityTier tier;
}

/// Pure-Dart worker quality, workload, and rate-readiness scorecard.
final class WorkerScorecardCalculator {
  const WorkerScorecardCalculator();

  WorkerScorecard compute({
    required WorkerStockSummary stockSummary,
    required int missingRateProcessCount,
  }) {
    final settled =
        stockSummary.goodReturned +
        stockSummary.damaged +
        stockSummary.lost +
        stockSummary.shortage;

    if (settled == 0) {
      return WorkerScorecard(
        goodQualityPercent: 100.0,
        totalSettledQty: 0,
        currentPendingQty: stockSummary.pending,
        openIssuesCount: stockSummary.openIssuesCount,
        missingRateProcessCount: missingRateProcessCount,
        tier: WorkerQualityTier.newWorker,
      );
    }

    final goodPct = (stockSummary.goodReturned * 100.0) / settled;
    final tier = goodPct >= 96.0
        ? WorkerQualityTier.excellent
        : (goodPct >= 88.0
              ? WorkerQualityTier.steady
              : WorkerQualityTier.needsAttention);

    return WorkerScorecard(
      goodQualityPercent: goodPct,
      totalSettledQty: settled,
      currentPendingQty: stockSummary.pending,
      openIssuesCount: stockSummary.openIssuesCount,
      missingRateProcessCount: missingRateProcessCount,
      tier: tier,
    );
  }
}
