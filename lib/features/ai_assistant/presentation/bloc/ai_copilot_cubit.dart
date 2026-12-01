import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/features/ai_assistant/domain/entities/ai_assistant_entities.dart';
import 'package:business_manager/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/guidance/domain/services/guide_voice_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

final class AiCopilotState {
  const AiCopilotState({
    this.messages = const [],
    this.isBusy = false,
    this.hasApiKey = false,
    this.autoSpeak = false,
    this.isOffline = false,
    this.missingKey = false,
  });

  final List<AiChatMessage> messages;
  final bool isBusy;
  final bool hasApiKey;
  final bool autoSpeak;
  final bool isOffline;
  final bool missingKey;

  AiCopilotState copyWith({
    List<AiChatMessage>? messages,
    bool? isBusy,
    bool? hasApiKey,
    bool? autoSpeak,
    bool? isOffline,
    bool? missingKey,
  }) {
    return AiCopilotState(
      messages: messages ?? this.messages,
      isBusy: isBusy ?? this.isBusy,
      hasApiKey: hasApiKey ?? this.hasApiKey,
      autoSpeak: autoSpeak ?? this.autoSpeak,
      isOffline: isOffline ?? this.isOffline,
      missingKey: missingKey ?? this.missingKey,
    );
  }
}

@injectable
final class AiCopilotCubit extends Cubit<AiCopilotState> {
  AiCopilotCubit(this._repo, this._voiceService, this._idGen)
    : super(const AiCopilotState());

  final AiAssistantRepository _repo;
  final GuideVoiceService _voiceService;
  final IdGenerator _idGen;

  Future<void> initialize() async {
    final hasKey = await _repo.hasApiKey();
    final autoSpeak = _repo.isAutoSpeakEnabled();
    if (isClosed) return;
    emit(
      state.copyWith(
        hasApiKey: hasKey,
        autoSpeak: autoSpeak,
        missingKey: !hasKey,
      ),
    );
  }

  Future<void> ask({
    required String question,
    required BusinessRole role,
    required String localeCode,
  }) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || state.isBusy) return;

    final userMsg = AiChatMessage(
      id: _idGen.nextEntityId(),
      isUser: true,
      text: trimmed,
      timestampUtcMillis: IstDateTimeHelper.nowUtcMillis(),
    );
    emit(
      state.copyWith(
        messages: [...state.messages, userMsg],
        isBusy: true,
      ),
    );

    final response = await _repo.askQuestion(
      question: trimmed,
      role: role,
      localeCode: localeCode,
    );
    if (isClosed) return;

    final aiMsg = AiChatMessage(
      id: _idGen.nextEntityId(),
      isUser: false,
      text: response.text,
      timestampUtcMillis: IstDateTimeHelper.nowUtcMillis(),
      suggestedRoute: response.suggestedRoute,
      fromOfflineFallback: !response.usedGemini,
    );

    emit(
      state.copyWith(
        messages: [...state.messages, aiMsg],
        isBusy: false,
        isOffline: response.isOffline,
        missingKey: response.missingKey,
      ),
    );

    if (state.autoSpeak) {
      await _voiceService.speak(response.text, localeCode: localeCode);
    }
  }

  Future<void> speakText(String text, String localeCode) {
    return _voiceService.speak(text, localeCode: localeCode);
  }

  @override
  Future<void> close() async {
    await _voiceService.stop();
    return super.close();
  }
}
