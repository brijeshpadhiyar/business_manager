import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Settings screen to manage the optional user-supplied Gemini API key in
/// `flutter_secure_storage`, TTS auto-speak, and RBAC privacy info.
final class AiAssistantSettingsPage extends StatefulWidget {
  const AiAssistantSettingsPage({super.key});

  @override
  State<AiAssistantSettingsPage> createState() =>
      _AiAssistantSettingsPageState();
}

final class _AiAssistantSettingsPageState extends State<AiAssistantSettingsPage> {
  final _keyCtrl = TextEditingController();
  final _repo = getIt<AiAssistantRepository>();

  bool _loading = true;
  bool _saving = false;
  String? _maskedKey;
  bool _autoSpeak = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final masked = await _repo.readMaskedApiKey();
    final autoSpeak = _repo.isAutoSpeakEnabled();
    if (!mounted) return;
    setState(() {
      _maskedKey = masked;
      _autoSpeak = autoSpeak;
      _loading = false;
    });
  }

  Future<void> _saveKey() async {
    final text = _keyCtrl.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() => _saving = true);
    await _repo.saveApiKey(text);
    _keyCtrl.clear();
    await _load();
    if (mounted) {
      setState(() => _saving = false);
      AppFeedback.showSuccess(context, context.l10n.aiSettingsKeySavedBadge);
    }
  }

  Future<void> _clearKey() async {
    if (_saving) return;
    setState(() => _saving = true);
    await _repo.clearApiKey();
    await _load();
    if (mounted) {
      setState(() => _saving = false);
      AppFeedback.showInfo(context, context.l10n.aiSettingsKeyNotSetBadge);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppScaffold(
      title: l10n.aiSettingsTitle,
      contentWidth: AppContentWidth.narrow,
      body: _loading
          ? const AppLoader()
          : ListView(
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppStatusBadge(
                        label: _maskedKey != null
                            ? '${l10n.aiSettingsKeySavedBadge} ($_maskedKey)'
                            : l10n.aiSettingsKeyNotSetBadge,
                        tone: _maskedKey != null
                            ? AppStatusTone.good
                            : AppStatusTone.info,
                        icon: _maskedKey != null
                            ? AppIcons.security
                            : AppIcons.aiCopilot,
                      ),
                      const AppGap.md(),
                      AppTextField(
                        controller: _keyCtrl,
                        label: l10n.aiSettingsApiKeyLabel,
                        hint: l10n.aiSettingsApiKeyHint,
                        prefixIcon: AppIcons.recoveryKey,
                        obscureText: true,
                      ),
                      const AppGap.md(),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          AppButton(
                            label: l10n.aiSettingsSaveKeyAction,
                            icon: AppIcons.save,
                            isLoading: _saving,
                            onPressed: _saving ? null : _saveKey,
                          ),
                          if (_maskedKey != null)
                            AppButton(
                              label: l10n.aiSettingsClearKeyAction,
                              icon: AppIcons.delete,
                              variant: AppButtonVariant.destructive,
                              onPressed: _saving ? null : _clearKey,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const AppGap.md(),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppSwitch(
                        label: l10n.aiSettingsAutoSpeakLabel,
                        value: _autoSpeak,
                        onChanged: (v) async {
                          await _repo.setAutoSpeakEnabled(v);
                          if (mounted) setState(() => _autoSpeak = v);
                        },
                      ),
                    ],
                  ),
                ),
                const AppGap.md(),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            AppIcons.shield,
                            size: context.density.iconSm,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const AppGap.hXs(),
                          Expanded(
                            child: AppHeading(
                              l10n.aiSettingsPrivacySummaryTitle,
                              level: AppHeadingLevel.h3,
                            ),
                          ),
                        ],
                      ),
                      const AppGap.xs(),
                      AppText(
                        l10n.aiSettingsPrivacySummaryBody,
                        variant: AppTextVariant.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
