import 'package:business_manager/core/config/app_config.dart';
import 'package:business_manager/features/ai_assistant/data/services/gemini_api_client.dart';
import 'package:business_manager/features/ai_assistant/domain/entities/ai_assistant_entities.dart';
import 'package:business_manager/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:business_manager/features/ai_assistant/domain/services/rbac_context_sanitizer.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/reports/domain/repositories/reports_repository.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@LazySingleton(as: AiAssistantRepository)
final class AiAssistantRepositoryImpl implements AiAssistantRepository {
  AiAssistantRepositoryImpl(
    this._config,
    this._prefs,
    this._reportsRepo, {
    @ignoreParam FlutterSecureStorage? storageOverride,
    @ignoreParam GeminiApiClient? clientOverride,
    @ignoreParam Connectivity? connectivityOverride,
  }) : _storage =
           storageOverride ??
           FlutterSecureStorage(
             aOptions: AndroidOptions(
               resetOnError: false,
               migrateOnAlgorithmChange: true,
               storageNamespace: 'sf_${_config.flavor.name}_ai',
             ),
           ),
       _client = clientOverride ?? GeminiApiClient(),
       _connectivity = connectivityOverride ?? Connectivity();

  final AppConfig _config;
  final SharedPreferences _prefs;
  final ReportsRepository _reportsRepo;
  final FlutterSecureStorage _storage;
  final GeminiApiClient _client;
  final Connectivity _connectivity;

  static const _sanitizer = RbacContextSanitizer();

  String get _apiKeyStorageKey => 'sf_${_config.flavor.name}_gemini_api_key';
  String get _autoSpeakPrefKey => 'sf_${_config.flavor.name}_ai_auto_speak';

  @override
  Future<bool> hasApiKey() async {
    final val = await _storage.read(key: _apiKeyStorageKey);
    return val != null && val.trim().isNotEmpty;
  }

  @override
  Future<String?> readMaskedApiKey() async {
    final val = (await _storage.read(key: _apiKeyStorageKey))?.trim();
    if (val == null || val.isEmpty) return null;
    if (val.length <= 8) return '••••••••';
    return '${val.substring(0, 4)}••••${val.substring(val.length - 4)}';
  }

  @override
  Future<void> saveApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await clearApiKey();
      return;
    }
    await _storage.write(key: _apiKeyStorageKey, value: trimmed);
  }

  @override
  Future<void> clearApiKey() => _storage.delete(key: _apiKeyStorageKey);

  @override
  bool isAutoSpeakEnabled() => _prefs.getBool(_autoSpeakPrefKey) ?? false;

  @override
  Future<void> setAutoSpeakEnabled(bool enabled) =>
      _prefs.setBool(_autoSpeakPrefKey, enabled);

  @override
  Future<SanitizedWorkshopContext> loadSanitizedContext(
    BusinessRole role,
  ) async {
    final snapshot = await _reportsRepo.getDashboardSnapshot();
    return _sanitizer.buildContext(role: role, snapshot: snapshot);
  }

  @override
  Future<AiAssistantResponse> askQuestion({
    required String question,
    required BusinessRole role,
    required String localeCode,
  }) async {
    final snapshot = await _reportsRepo.getDashboardSnapshot();
    final apiKey = (await _storage.read(key: _apiKeyStorageKey))?.trim();
    if (apiKey == null || apiKey.isEmpty) {
      return _sanitizer.answerOffline(
        question: question,
        role: role,
        snapshot: snapshot,
        localeCode: localeCode,
        missingKey: true,
      );
    }

    final connectivity = await _connectivity.checkConnectivity();
    final isOffline = connectivity.every((c) => c == ConnectivityResult.none);
    if (isOffline) {
      return _sanitizer.answerOffline(
        question: question,
        role: role,
        snapshot: snapshot,
        localeCode: localeCode,
        isOffline: true,
      );
    }

    try {
      final sanitized = _sanitizer.buildContext(role: role, snapshot: snapshot);
      final answer = await _client.generateAnswer(
        apiKey: apiKey,
        question: question,
        context: sanitized,
        localeCode: localeCode,
      );
      final route = _sanitizer.resolvePermittedRoute(
        question: question,
        role: role,
      );
      return AiAssistantResponse(
        text: answer,
        suggestedRoute: route,
        usedGemini: true,
      );
    } catch (_) {
      return _sanitizer.answerOffline(
        question: question,
        role: role,
        snapshot: snapshot,
        localeCode: localeCode,
        isOffline: true,
      );
    }
  }
}
