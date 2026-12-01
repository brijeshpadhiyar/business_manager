/// Pure-Dart shared models for StitchFlow's offline-first smartness layer.
///
/// Zero Flutter or Drift imports so every feature domain calculator can emit
/// deterministic scores, alerts, and briefings that are unit-tested directly.
library;

/// Priority/urgency level for smart briefings, alerts, and anomaly warnings.
enum SmartSeverity {
  info,
  advisory,
  warning,
  urgent,
}

/// A candidate item ranked by deterministic domain heuristics (`0..100`).
final class SmartScore<T> {
  const SmartScore({
    required this.item,
    required this.score,
    this.reasonCodes = const [],
  });

  final T item;

  /// Deterministic suitability score (`0..100`, higher is better).
  final int score;

  /// Machine-readable reason tokens localized at the presentation layer.
  final List<String> reasonCodes;
}

/// Actionable morning/daily briefing item surfaced on Dashboard and Reports.
final class SmartBriefingItem {
  const SmartBriefingItem({
    required this.id,
    required this.severity,
    required this.code,
    required this.route,
    this.count = 0,
    this.amountPaise = 0,
    this.labelParam,
  });

  final String id;
  final SmartSeverity severity;

  /// Machine-readable briefing code (e.g., `overdue_issues`, `pending_qc`).
  final String code;

  /// Target GoRouter route to act on this item immediately.
  final String route;

  final int count;
  final int amountPaise;
  final String? labelParam;
}

/// Non-blocking soft warning emitted before saving a form or action.
final class SmartAnomalyWarning {
  const SmartAnomalyWarning({
    required this.code,
    required this.severity,
    this.actualPercent,
    this.baselinePercent,
    this.amountPaise = 0,
  });

  final String code;
  final SmartSeverity severity;
  final double? actualPercent;
  final double? baselinePercent;
  final int amountPaise;
}
