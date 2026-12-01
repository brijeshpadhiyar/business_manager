import 'package:business_manager/features/ai_assistant/domain/entities/ai_assistant_entities.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';

abstract interface class AiAssistantRepository {
  Future<bool> hasApiKey();

  Future<String?> readMaskedApiKey();

  Future<void> saveApiKey(String apiKey);

  Future<void> clearApiKey();

  bool isAutoSpeakEnabled();

  Future<void> setAutoSpeakEnabled(bool enabled);

  Future<SanitizedWorkshopContext> loadSanitizedContext(BusinessRole role);

  Future<AiAssistantResponse> askQuestion({
    required String question,
    required BusinessRole role,
    required String localeCode,
  });
}
