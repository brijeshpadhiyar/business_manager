import 'package:business_manager/features/guidance/domain/entities/guide_entities.dart';
import 'package:business_manager/features/guidance/domain/services/guide_voice_service.dart';
import 'package:injectable/injectable.dart';

/// No-op [GuideVoiceService] used when native TTS is disabled.
@LazySingleton(as: GuideVoiceService)
final class NoopGuideVoiceService implements GuideVoiceService {
  const NoopGuideVoiceService();

  @override
  Stream<bool> get isSpeakingStream => const Stream<bool>.empty();

  @override
  Stream<bool> get voicePackMissingStream => const Stream<bool>.empty();

  @override
  Future<bool> isLocaleAvailable(String localeCode) async => false;

  @override
  Future<void> setRate(GuideSpeechRate rate) async {}

  @override
  Future<void> speak(
    String text, {
    required String localeCode,
    GuideSpeechRate rate = GuideSpeechRate.normal,
  }) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
