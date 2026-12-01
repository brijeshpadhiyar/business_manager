import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local-only persistence for unfinished form drafts and remembered workshop
/// defaults (last-used Process ID, Payment Mode, dismissed Setup Checklist).
///
/// Zero database impact and 100% Web/Native compatible via [SharedPreferences].
@lazySingleton
final class FormDraftService {
  FormDraftService(this._prefs);

  final SharedPreferences _prefs;

  static const String _draftPrefix = 'stitchflow_form_draft_v1_';
  static const String _lastProcessKey = 'stitchflow_default_last_process_id';
  static const String _lastPaymentModeKey =
      'stitchflow_default_last_payment_mode';
  static const String _setupDismissedKey =
      'stitchflow_setup_checklist_dismissed';
  static const String _workerHabitPrefix = 'stitchflow_habit_worker_v1_';
  static const String _partyRatePrefix = 'stitchflow_habit_party_rate_v1_';
  static const String _slipLocalePrefix = 'stitchflow_habit_slip_locale_v1_';
  static const String _expensePatternsKey = 'stitchflow_habit_expense_patterns_v1';
  static const String _quickActionUsageKey = 'stitchflow_habit_quick_actions_v1';
  static const String _lastIssueComboKey = 'stitchflow_habit_last_issue_v1';

  Future<void> saveDraft(String formKey, Map<String, Object?> payload) async {
    await _prefs.setString('$_draftPrefix$formKey', jsonEncode(payload));
  }

  Map<String, Object?>? readDraft(String formKey) {
    final raw = _prefs.getString('$_draftPrefix$formKey');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> clearDraft(String formKey) async {
    await _prefs.remove('$_draftPrefix$formKey');
  }

  String? get lastProcessId => _prefs.getString(_lastProcessKey);

  Future<void> setLastProcessId(String processId) =>
      _prefs.setString(_lastProcessKey, processId);

  String? get lastPaymentMode => _prefs.getString(_lastPaymentModeKey);

  Future<void> setLastPaymentMode(String paymentModeDbValue) =>
      _prefs.setString(_lastPaymentModeKey, paymentModeDbValue);

  bool get isSetupChecklistDismissed =>
      _prefs.getBool(_setupDismissedKey) ?? false;

  Future<void> setSetupChecklistDismissed(bool dismissed) =>
      _prefs.setBool(_setupDismissedKey, dismissed);

  /// Remembers the last worker issued for a `(designColourId, processId)` pair.
  String? getLastWorkerFor({
    required String designColourId,
    required String processId,
  }) => _prefs.getString('$_workerHabitPrefix${designColourId}_$processId');

  Future<void> setLastWorkerFor({
    required String designColourId,
    required String processId,
    required String workerId,
  }) => _prefs.setString(
    '$_workerHabitPrefix${designColourId}_$processId',
    workerId,
  );

  /// Remembers the most recent successful Stock Issue combination for 1-tap repeat.
  ({String designColourId, String processId, String workerId, int qty})?
  get lastIssueCombo {
    final raw = _prefs.getString(_lastIssueComboKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final dcId = decoded['dc']?.toString();
      final pId = decoded['p']?.toString();
      final wId = decoded['w']?.toString();
      final qty = (decoded['q'] as num?)?.toInt();
      if (dcId == null ||
          dcId.isEmpty ||
          pId == null ||
          pId.isEmpty ||
          wId == null ||
          wId.isEmpty ||
          qty == null ||
          qty <= 0) {
        return null;
      }
      return (designColourId: dcId, processId: pId, workerId: wId, qty: qty);
    } catch (_) {
      return null;
    }
  }

  Future<void> setLastIssueCombo({
    required String designColourId,
    required String processId,
    required String workerId,
    required int qty,
  }) => _prefs.setString(
    _lastIssueComboKey,
    jsonEncode({
      'dc': designColourId,
      'p': processId,
      'w': workerId,
      'q': qty,
    }),
  );

  /// Remembers the last rate (in paise) billed to a specific buyer for a SKU.
  int? getLastPartyRate({
    required String partyId,
    required String designColourId,
  }) => _prefs.getInt('$_partyRatePrefix${partyId}_$designColourId');

  Future<void> setLastPartyRate({
    required String partyId,
    required String designColourId,
    required int ratePaise,
  }) => _prefs.setInt('$_partyRatePrefix${partyId}_$designColourId', ratePaise);

  /// Remembers preferred slip language (`'en'` or `'gu'`) per contact ID.
  String? getPreferredSlipLocale(String contactKey) =>
      _prefs.getString('$_slipLocalePrefix$contactKey');

  Future<void> setPreferredSlipLocale(String contactKey, String localeCode) =>
      _prefs.setString('$_slipLocalePrefix$contactKey', localeCode);

  /// Records a normalized keyword -> `{category, mode}` hint from saved expenses.
  Future<void> recordExpensePattern({
    required String description,
    required String categoryDbValue,
    required String paymentModeDbValue,
  }) async {
    final key = description.trim().toLowerCase();
    if (key.length < 2) return;
    final map = _readStringMap(_expensePatternsKey);
    // Keep map bounded to the 60 most recent distinct descriptions.
    map.remove(key);
    map[key] = jsonEncode({'c': categoryDbValue, 'm': paymentModeDbValue});
    if (map.length > 60) {
      map.remove(map.keys.first);
    }
    await _prefs.setString(_expensePatternsKey, jsonEncode(map));
  }

  /// Finds a learned `{categoryDb, paymentModeDb}` hint matching [text].
  ({String categoryDbValue, String paymentModeDbValue})? suggestExpensePattern(
    String text,
  ) {
    final query = text.trim().toLowerCase();
    if (query.length < 2) return null;
    final map = _readStringMap(_expensePatternsKey);
    for (final entry in map.entries.toList().reversed) {
      if (entry.key == query ||
          entry.key.contains(query) ||
          query.contains(entry.key)) {
        try {
          final decoded = jsonDecode(entry.value);
          if (decoded is Map) {
            final c = decoded['c']?.toString();
            final m = decoded['m']?.toString();
            if (c != null && m != null) {
              return (categoryDbValue: c, paymentModeDbValue: m);
            }
          }
        } catch (_) {
          continue;
        }
      }
    }
    return null;
  }

  /// Tracks quick-action frequency so everyday tasks bubble to the front.
  Future<void> recordQuickActionUse(String actionId) async {
    final counts = getQuickActionUsageCounts();
    counts[actionId] = (counts[actionId] ?? 0) + 1;
    await _prefs.setString(_quickActionUsageKey, jsonEncode(counts));
  }

  Map<String, int> getQuickActionUsageCounts() {
    final raw = _prefs.getString(_quickActionUsageKey);
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {
          for (final e in decoded.entries)
            if (e.value is num) e.key.toString(): (e.value as num).toInt(),
        };
      }
    } catch (_) {
      return <String, int>{};
    }
    return <String, int>{};
  }

  Map<String, String> _readStringMap(String prefKey) {
    final raw = _prefs.getString(prefKey);
    if (raw == null || raw.isEmpty) return <String, String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {for (final e in decoded.entries) e.key.toString(): e.value.toString()};
      }
    } catch (_) {
      return <String, String>{};
    }
    return <String, String>{};
  }
}
