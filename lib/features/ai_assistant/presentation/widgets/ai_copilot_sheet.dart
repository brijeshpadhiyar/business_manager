import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/ai_assistant/presentation/bloc/ai_copilot_cubit.dart';
import 'package:business_manager/features/auth/presentation/widgets/permission_gate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the optional bilingual StitchFlow AI Copilot sheet.
Future<void> showAiCopilotSheet(BuildContext context) async {
  final router = GoRouter.of(context);
  final route = await AppBottomSheet.show<String>(
    context,
    title: context.l10n.aiCopilotTitle,
    builder: (_) => BlocProvider<AiCopilotCubit>(
      create: (_) => getIt<AiCopilotCubit>()..initialize(),
      child: const _AiCopilotView(),
    ),
  );
  if (route != null && route.isNotEmpty) {
    await router.push<Object?>(route);
  }
}

final class _AiCopilotView extends StatefulWidget {
  const _AiCopilotView();

  @override
  State<_AiCopilotView> createState() => _AiCopilotViewState();
}

final class _AiCopilotViewState extends State<_AiCopilotView> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send(String text) {
    final q = text.trim();
    if (q.isEmpty) return;
    _ctrl.clear();
    final role = PermissionGate.effectiveRole(context);
    final locale = Localizations.localeOf(context).languageCode;
    context.read<AiCopilotCubit>().ask(
      question: q,
      role: role,
      localeCode: locale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final colorScheme = Theme.of(context).colorScheme;

    final starterPrompts = [
      l10n.aiCopilotPromptTodaySummary,
      l10n.aiCopilotPromptBottlenecks,
      l10n.aiCopilotPromptPayables,
      l10n.aiCopilotPromptReceivables,
    ];

    return BlocBuilder<AiCopilotCubit, AiCopilotState>(
      builder: (context, state) {
        return ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.missingKey) ...[
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppText(
                          l10n.aiCopilotMissingKeyNotice,
                          variant: AppTextVariant.bodySmall,
                        ),
                      ),
                      const AppGap.hXs(),
                      AppButton(
                        label: l10n.aiCopilotOpenSettingsAction,
                        variant: AppButtonVariant.text,
                        onPressed: () => Navigator.of(
                          context,
                        ).pop(RoutePaths.settingsAiAssistant),
                      ),
                    ],
                  ),
                ),
                const AppGap.sm(),
              ] else if (state.isOffline) ...[
                AppStatusBadge(
                  label: l10n.aiCopilotOfflineNotice,
                  tone: AppStatusTone.info,
                  icon: AppIcons.cloudOff,
                ),
                const AppGap.sm(),
              ],
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final prompt in starterPrompts)
                    AppChip.action(
                      icon: AppIcons.spotlight,
                      label: prompt,
                      onPressed: state.isBusy ? null : () => _send(prompt),
                    ),
                ],
              ),
              const AppGap.sm(),
              if (state.messages.isNotEmpty)
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: state.messages.length,
                    separatorBuilder: (_, _) => const AppGap.xs(),
                    itemBuilder: (ctx, i) {
                      final m = state.messages[i];
                      return AppCard(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        borderColor: m.isUser
                            ? colorScheme.primary.withValues(alpha: 0.35)
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  m.isUser
                                      ? AppIcons.account
                                      : AppIcons.aiCopilot,
                                  size: context.density.iconSm,
                                  color: m.isUser
                                      ? colorScheme.onSurfaceVariant
                                      : colorScheme.primary,
                                ),
                                const AppGap.hXs(),
                                Expanded(child: AppText(m.text)),
                                if (!m.isUser)
                                  AppIconButton(
                                    icon: AppIcons.voiceOn,
                                    tooltip: l10n.aiCopilotSpeakReplyTooltip,
                                    onPressed: () => context
                                        .read<AiCopilotCubit>()
                                        .speakText(m.text, locale),
                                  ),
                              ],
                            ),
                            if (!m.isUser && m.suggestedRoute != null) ...[
                              const AppGap.xs(),
                              AppButton(
                                label: l10n.aiCopilotOpenActionLabel,
                                icon: AppIcons.nextStep,
                                variant: AppButtonVariant.outlined,
                                onPressed: () => Navigator.of(
                                  context,
                                ).pop(m.suggestedRoute!),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              if (state.isBusy) ...[
                const AppGap.sm(),
                const AppProgressBar(),
              ],
              const AppGap.sm(),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _ctrl,
                      label: l10n.aiCopilotInputHint,
                      textInputAction: TextInputAction.send,
                      onFieldSubmitted: _send,
                    ),
                  ),
                  const AppGap.hXs(),
                  AppIconButton(
                    icon: AppIcons.send,
                    tooltip: l10n.aiCopilotSendTooltip,
                    onPressed: state.isBusy ? null : () => _send(_ctrl.text),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
