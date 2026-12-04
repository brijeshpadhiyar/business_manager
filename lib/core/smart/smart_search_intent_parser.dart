import 'package:business_manager/core/router/route_paths.dart';

/// Deterministic intent kinds parsed from Global Search queries.
enum SearchIntentKind {
  issueStock,
  receiveWork,
  recordPayment,
  inspectQc,
  newDispatch,
  newExpense,
  openReports,
  openParties,
  openCashbook,
  openSync,
  openBackup,
  openAiCopilot,
}

final class ParsedSearchIntent {
  const ParsedSearchIntent({
    required this.kind,
    required this.targetRoute,
    this.isAiShortcut = false,
  });

  final SearchIntentKind kind;
  final String targetRoute;
  final bool isAiShortcut;
}

/// Pure-Dart command & keyword intent parser for `GlobalSearchDialog`.
///
/// Recognizes English and transliterated Gujarati/Hindi shop-floor keywords so
/// users can jump directly from search to everyday actions.
abstract final class SmartSearchIntentParser {
  static List<ParsedSearchIntent> parse(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.length < 2) return const [];

    final matches = <ParsedSearchIntent>[];
    void addIf(bool cond, SearchIntentKind kind, String route, {bool ai = false}) {
      if (cond && !matches.any((m) => m.kind == kind)) {
        matches.add(ParsedSearchIntent(kind: kind, targetRoute: route, isAiShortcut: ai));
      }
    }

    addIf(
      _hasAny(q, ['issue', 'give', 'aap', 'mokl', 'ઇશ્યૂ', 'આપ']),
      SearchIntentKind.issueStock,
      RoutePaths.stockIssuePath,
    );
    addIf(
      _hasAny(q, ['return', 'receive', 'jama', 'wapas', 'પરત', 'જમા']),
      SearchIntentKind.receiveWork,
      RoutePaths.stockReturnPicker,
    );
    addIf(
      _hasAny(q, ['pay', 'payment', 'pagaar', 'advance', 'chukav', 'પગાર', 'ચુકવ']),
      SearchIntentKind.recordPayment,
      RoutePaths.paymentCreatePath,
    );
    addIf(
      _hasAny(q, ['qc', 'inspect', 'check', 'approve', 'તપાસ']),
      SearchIntentKind.inspectQc,
      RoutePaths.inspectionQueue,
    );
    addIf(
      _hasAny(q, ['dispatch', 'challan', 'bill', 'gst', 'sale', 'ડિસ્પેચ', 'બિલ']),
      SearchIntentKind.newDispatch,
      RoutePaths.dispatchCreatePath,
    );
    addIf(
      _hasAny(q, ['expense', 'kharch', 'bill', 'petty', 'ખર્ચ']),
      SearchIntentKind.newExpense,
      RoutePaths.expenseCreate,
    );
    addIf(
      _hasAny(q, ['party', 'buyer', 'due', 'udhar', 'khata', 'પાર્ટી', 'બાકી']),
      SearchIntentKind.openParties,
      RoutePaths.parties,
    );
    addIf(
      _hasAny(q, ['cash', 'bank', 'rokad', 'રોકડ', 'બેંક']),
      SearchIntentKind.openCashbook,
      RoutePaths.cashbook,
    );
    addIf(
      _hasAny(q, ['report', 'pnl', 'profit', 'summary', 'રિપોર્ટ', 'નફો']),
      SearchIntentKind.openReports,
      RoutePaths.reports,
    );
    addIf(
      _hasAny(q, ['sync', 'cloud', 'conflict', 'સિંક']),
      SearchIntentKind.openSync,
      RoutePaths.settingsSync,
    );
    addIf(
      _hasAny(q, ['backup', 'restore', 'health', 'બેકઅપ']),
      SearchIntentKind.openBackup,
      RoutePaths.settingsBackup,
    );
    addIf(
      _hasAny(q, ['ask', 'ai', 'smart', 'help', 'gemini', 'પૂછ', 'સ્માર્ટ']),
      SearchIntentKind.openAiCopilot,
      RoutePaths.home,
      ai: true,
    );

    return matches.take(4).toList();
  }

  static bool _hasAny(String q, List<String> keywords) {
    for (final k in keywords) {
      if (q.contains(k)) return true;
    }
    return false;
  }
}
