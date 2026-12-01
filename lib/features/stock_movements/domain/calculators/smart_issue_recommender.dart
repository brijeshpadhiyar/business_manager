import 'package:business_manager/core/smart/smart_recommendation_models.dart';
import 'package:business_manager/features/processes/domain/entities/process_entities.dart';
import 'package:business_manager/features/stock_movements/domain/entities/stock_movement_entities.dart';

/// Pure-Dart smart worker recommender and settlement anomaly detector for
/// `StockIssuePage` and `StockSettlementPage`.
final class SmartIssueRecommender {
  const SmartIssueRecommender();

  /// Ranks [candidates] by suitability (`0..100`) using:
  /// - Active configured/default rate (`+30`)
  /// - Lowest current WIP pending load (`+30`)
  /// - Historical Good% quality (`+25`)
  /// - Habit match for `(designColourId, processId)` (`+15`)
  List<SmartScore<ProcessAssignedWorkerSummary>> rankWorkers({
    required List<ProcessAssignedWorkerSummary> candidates,
    required Map<String, WorkerStockSummary> workerStatsById,
    required Set<String> workersWithRateIds,
    required bool hasProcessDefaultRate,
    String? lastHabitWorkerId,
  }) {
    if (candidates.isEmpty) return const [];

    final maxPending = candidates.fold<int>(1, (maxVal, w) {
      final p = workerStatsById[w.workerId]?.pending ?? 0;
      return p > maxVal ? p : maxVal;
    });

    final scored = <SmartScore<ProcessAssignedWorkerSummary>>[];
    for (final worker in candidates) {
      var score = 0;
      final reasons = <String>[];

      final hasRate =
          workersWithRateIds.contains(worker.workerId) || hasProcessDefaultRate;
      if (hasRate) {
        score += 30;
        reasons.add('active_rate');
      }

      final stats = workerStatsById[worker.workerId];
      final pending = stats?.pending ?? 0;
      final loadRatio = maxPending == 0 ? 0.0 : pending / maxPending;
      final loadScore = ((1.0 - loadRatio) * 30).round().clamp(0, 30);
      score += loadScore;
      if (pending == 0 || loadScore >= 22) {
        reasons.add('light_load');
      }

      if (stats != null) {
        final totalSettled =
            stats.goodReturned + stats.damaged + stats.lost + stats.shortage;
        if (totalSettled > 0) {
          final goodRatio = stats.goodReturned / totalSettled;
          final qualityScore = (goodRatio * 25).round().clamp(0, 25);
          score += qualityScore;
          if (goodRatio >= 0.95) {
            reasons.add('high_quality');
          }
        } else {
          // Neutral baseline for new workers without settled history yet.
          score += 18;
        }
      } else {
        score += 18;
      }

      if (lastHabitWorkerId != null && worker.workerId == lastHabitWorkerId) {
        score += 15;
        reasons.add('last_used');
      }

      scored.add(
        SmartScore(
          item: worker,
          score: score.clamp(0, 100),
          reasonCodes: reasons,
        ),
      );
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      return a.item.workerName.compareTo(b.item.workerName);
    });
    return scored;
  }

  /// Checks whether a settlement has an unusual loss/damage ratio (`> 10%` or
  /// `> 2x` worker's historical defect rate).
  SmartAnomalyWarning? checkSettlementAnomaly({
    required int goodQty,
    required int damagedQty,
    required int lostQty,
    required int shortageQty,
    WorkerStockSummary? workerHistory,
  }) {
    final total = goodQty + damagedQty + lostQty + shortageQty;
    if (total <= 0) return null;
    final problemQty = damagedQty + lostQty + shortageQty;
    if (problemQty <= 0) return null;

    final defectPercent = (problemQty * 100.0) / total;

    double? baselinePercent;
    if (workerHistory != null) {
      final histTotal =
          workerHistory.goodReturned +
          workerHistory.damaged +
          workerHistory.lost +
          workerHistory.shortage;
      if (histTotal >= 10) {
        final histProblem =
            workerHistory.damaged +
            workerHistory.lost +
            workerHistory.shortage;
        baselinePercent = (histProblem * 100.0) / histTotal;
      }
    }

    final exceedsAbsolute = defectPercent >= 10.0;
    final exceedsDoubleBaseline =
        baselinePercent != null &&
        baselinePercent > 0 &&
        defectPercent >= (baselinePercent * 2.0) &&
        defectPercent >= 5.0;

    if (!exceedsAbsolute && !exceedsDoubleBaseline) return null;

    return SmartAnomalyWarning(
      code: exceedsDoubleBaseline ? 'defect_spike_vs_avg' : 'high_defect_ratio',
      severity: defectPercent >= 25.0
          ? SmartSeverity.urgent
          : SmartSeverity.warning,
      actualPercent: defectPercent,
      baselinePercent: baselinePercent,
    );
  }
}
