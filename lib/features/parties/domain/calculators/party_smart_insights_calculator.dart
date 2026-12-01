import 'package:business_manager/features/parties/domain/entities/party_entities.dart';

enum PartyCollectionPriority { settled, normal, followUp, urgent }

final class PartyCollectionAdvice {
  const PartyCollectionAdvice({
    required this.partyId,
    required this.partyName,
    required this.receivablePaise,
    required this.daysSinceLastReceipt,
    required this.priority,
  });

  final String partyId;
  final String partyName;
  final int receivablePaise;
  final int? daysSinceLastReceipt;
  final PartyCollectionPriority priority;
}

final class LotMarginWatch {
  const LotMarginWatch({
    required this.hasWarning,
    required this.code,
    required this.marginPercent,
  });

  final bool hasWarning;
  final String code;
  final double marginPercent;
}

/// Pure-Dart buyer collection priority & lot margin-erosion detector.
final class PartySmartInsightsCalculator {
  const PartySmartInsightsCalculator();

  static const int _millisPerDay = 86400000;

  PartyCollectionAdvice evaluatePartyCollection({
    required PartyFinancialSummary summary,
    required List<PartyLedgerEntry> ledger,
    required int nowUtcMillis,
  }) {
    final receivable = summary.netBalancePaise;
    if (receivable <= 0) {
      return PartyCollectionAdvice(
        partyId: summary.partyId,
        partyName: summary.partyName,
        receivablePaise: 0,
        daysSinceLastReceipt: null,
        priority: PartyCollectionPriority.settled,
      );
    }

    int? latestReceiptAt;
    int? oldestUnpaidDispatchAt;
    for (final entry in ledger) {
      if (entry.isReversed) continue;
      if (entry.kind == PartyLedgerEntryKind.receipt ||
          entry.kind == PartyLedgerEntryKind.advance) {
        if (latestReceiptAt == null || entry.transactionAt > latestReceiptAt) {
          latestReceiptAt = entry.transactionAt;
        }
      } else if (entry.kind == PartyLedgerEntryKind.dispatch) {
        if (oldestUnpaidDispatchAt == null ||
            entry.transactionAt < oldestUnpaidDispatchAt) {
          oldestUnpaidDispatchAt = entry.transactionAt;
        }
      }
    }

    final refAt = latestReceiptAt ?? oldestUnpaidDispatchAt;
    final ageDays = refAt == null || nowUtcMillis <= refAt
        ? 0
        : (nowUtcMillis - refAt) ~/ _millisPerDay;

    final priority = ageDays >= 30 || receivable >= 10000000
        ? PartyCollectionPriority.urgent
        : (ageDays >= 14
              ? PartyCollectionPriority.followUp
              : PartyCollectionPriority.normal);

    return PartyCollectionAdvice(
      partyId: summary.partyId,
      partyName: summary.partyName,
      receivablePaise: receivable,
      daysSinceLastReceipt: refAt == null ? null : ageDays,
      priority: priority,
    );
  }

  LotMarginWatch evaluateLotMargin({
    required int netDispatchedSalesPaise,
    required int workerLabourPaise,
    required int directCostsPaise,
  }) {
    if (netDispatchedSalesPaise <= 0) {
      return const LotMarginWatch(
        hasWarning: false,
        code: 'no_sales_yet',
        marginPercent: 0,
      );
    }
    final netProfit = netDispatchedSalesPaise - workerLabourPaise - directCostsPaise;
    final marginPct = (netProfit * 100.0) / netDispatchedSalesPaise;
    if (netProfit < 0) {
      return LotMarginWatch(
        hasWarning: true,
        code: 'negative_margin',
        marginPercent: marginPct,
      );
    }
    if (marginPct < 10.0) {
      return LotMarginWatch(
        hasWarning: true,
        code: 'thin_margin',
        marginPercent: marginPct,
      );
    }
    return LotMarginWatch(
      hasWarning: false,
      code: 'healthy_margin',
      marginPercent: marginPct,
    );
  }
}
