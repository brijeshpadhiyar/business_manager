import 'package:business_manager/features/process_routing/domain/entities/process_routing_entities.dart';
import 'package:business_manager/features/processes/domain/entities/process_entities.dart';
import 'package:business_manager/features/stock_movements/domain/entities/stock_movement_entities.dart';

final class StageHealthAdvice {
  const StageHealthAdvice({
    required this.processId,
    required this.processName,
    required this.pendingQty,
    required this.isStalled,
    required this.oldestAgeDays,
  });

  final String processId;
  final String processName;
  final int pendingQty;
  final bool isStalled;
  final int oldestAgeDays;
}

/// Pure-Dart advisor for dynamic process routing: learns common process sequences
/// from existing movements (zero hardcoded processes) and flags stalled stages.
final class SmartRoutingAdvisor {
  const SmartRoutingAdvisor();

  static const int _millisPerDay = 86400000;

  /// Infers the most common ordered sequence of processes across recent active
  /// lots by analyzing earliest `ISSUE` timestamp per `(lotId, processId)`.
  List<ProcessEntity> suggestCommonProcessSequence({
    required List<StockMovementEntity> historicalMovements,
    required List<ProcessEntity> activeProcesses,
  }) {
    if (activeProcesses.isEmpty) return const [];
    final activeById = {for (final p in activeProcesses) p.id: p};

    // Group earliest issue timestamp per lot -> process.
    final lotProcessFirstSeen = <String, Map<String, int>>{};
    for (final m in historicalMovements) {
      if (m.movementType != StockMovementType.issue || m.processId == null) {
        continue;
      }
      if (!activeById.containsKey(m.processId)) continue;
      final byProc = lotProcessFirstSeen.putIfAbsent(m.lotId, () => {});
      final prev = byProc[m.processId!];
      if (prev == null || m.transactionAt < prev) {
        byProc[m.processId!] = m.transactionAt;
      }
    }

    if (lotProcessFirstSeen.isEmpty) {
      return activeProcesses;
    }

    final rankSums = <String, int>{};
    final rankCounts = <String, int>{};
    for (final byProc in lotProcessFirstSeen.values) {
      final sorted = byProc.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      for (var i = 0; i < sorted.length; i++) {
        final pid = sorted[i].key;
        rankSums[pid] = (rankSums[pid] ?? 0) + i;
        rankCounts[pid] = (rankCounts[pid] ?? 0) + 1;
      }
    }

    final ordered = List<ProcessEntity>.from(activeProcesses);
    ordered.sort((a, b) {
      final countA = rankCounts[a.id] ?? 0;
      final countB = rankCounts[b.id] ?? 0;
      if (countA == 0 && countB == 0) return a.name.compareTo(b.name);
      if (countA == 0) return 1;
      if (countB == 0) return -1;
      final avgA = rankSums[a.id]! / countA;
      final avgB = rankSums[b.id]! / countB;
      final cmp = avgA.compareTo(avgB);
      if (cmp != 0) return cmp;
      return countB.compareTo(countA);
    });
    return ordered;
  }

  /// Flags stages with pending WIP older than [stallThresholdDays].
  List<StageHealthAdvice> evaluateStageHealth({
    required List<JobProcessEntity> jobProcesses,
    required int nowUtcMillis,
    int stallThresholdDays = 3,
  }) {
    final result = <StageHealthAdvice>[];
    for (final jp in jobProcesses) {
      if (jp.status.isTerminal) continue;
      final pending = jp.pendingQuantity;
      if (pending <= 0) continue;
      final ageMs = nowUtcMillis - jp.updatedAt;
      final ageDays = ageMs <= 0 ? 0 : ageMs ~/ _millisPerDay;
      result.add(
        StageHealthAdvice(
          processId: jp.processId,
          processName: jp.processName,
          pendingQty: pending,
          isStalled: ageDays >= stallThresholdDays,
          oldestAgeDays: ageDays,
        ),
      );
    }
    result.sort((a, b) => b.oldestAgeDays.compareTo(a.oldestAgeDays));
    return result;
  }
}
