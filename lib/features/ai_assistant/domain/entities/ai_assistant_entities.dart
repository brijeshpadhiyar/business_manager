/// Pure-Dart domain entities for the optional StitchFlow AI Copilot.
library;

final class AiChatMessage {
  const AiChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestampUtcMillis,
    this.suggestedRoute,
    this.fromOfflineFallback = false,
  });

  final String id;
  final bool isUser;
  final String text;
  final int timestampUtcMillis;
  final String? suggestedRoute;
  final bool fromOfflineFallback;
}

/// Strictly aggregated, PII-free workshop summary filtered by `BusinessRole`.
final class SanitizedWorkshopContext {
  const SanitizedWorkshopContext({
    required this.roleName,
    required this.activeLotsCount,
    required this.activeProcessesCount,
    required this.activeWorkersCount,
    required this.availableGoodStock,
    required this.pendingWithWorkersStock,
    required this.pendingQcStock,
    required this.damagedStock,
    required this.todayIssuedQty,
    required this.todayGoodReturnedQty,
    this.topBottleneckProcessName,
    this.topBottleneckPendingQty = 0,
    this.workerOutstandingPayablePaise,
    this.partyReceivablePaise,
    this.cashPlusBankBalancePaise,
    this.unpaidBillsPaise,
  });

  final String roleName;
  final int activeLotsCount;
  final int activeProcessesCount;
  final int activeWorkersCount;
  final int availableGoodStock;
  final int pendingWithWorkersStock;
  final int pendingQcStock;
  final int damagedStock;
  final int todayIssuedQty;
  final int todayGoodReturnedQty;
  final String? topBottleneckProcessName;
  final int topBottleneckPendingQty;

  /// Null when the caller's role is not permitted to view financial totals.
  final int? workerOutstandingPayablePaise;
  final int? partyReceivablePaise;
  final int? cashPlusBankBalancePaise;
  final int? unpaidBillsPaise;

  Map<String, Object?> toSanitizedJson() {
    return {
      'role': roleName,
      'active_lots': activeLotsCount,
      'active_processes': activeProcessesCount,
      'active_workers': activeWorkersCount,
      'in_house_good_pcs': availableGoodStock,
      'with_workers_pcs': pendingWithWorkersStock,
      'pending_qc_pcs': pendingQcStock,
      'damaged_pcs': damagedStock,
      'today_issued_pcs': todayIssuedQty,
      'today_good_returned_pcs': todayGoodReturnedQty,
      if (topBottleneckProcessName != null)
        'top_bottleneck': {
          'process': topBottleneckProcessName,
          'pending_pcs': topBottleneckPendingQty,
        },
      if (workerOutstandingPayablePaise != null)
        'worker_payable_rupees': (workerOutstandingPayablePaise! / 100.0)
            .toStringAsFixed(0),
      if (partyReceivablePaise != null)
        'party_receivable_rupees': (partyReceivablePaise! / 100.0)
            .toStringAsFixed(0),
      if (cashPlusBankBalancePaise != null)
        'cash_plus_bank_rupees': (cashPlusBankBalancePaise! / 100.0)
            .toStringAsFixed(0),
      if (unpaidBillsPaise != null)
        'unpaid_bills_rupees': (unpaidBillsPaise! / 100.0).toStringAsFixed(0),
    };
  }
}

final class AiAssistantResponse {
  const AiAssistantResponse({
    required this.text,
    this.suggestedRoute,
    this.usedGemini = false,
    this.isOffline = false,
    this.missingKey = false,
  });

  final String text;
  final String? suggestedRoute;
  final bool usedGemini;
  final bool isOffline;
  final bool missingKey;
}
