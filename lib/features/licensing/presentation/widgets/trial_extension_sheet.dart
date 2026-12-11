import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/licensing/domain/services/entitlement_policy.dart';
import 'package:business_manager/features/licensing/presentation/bloc/entitlement_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Two-step modal sheet for extending a trial using a verified Secret Key:
/// 1. Enter Secret Key -> verify against salted digest.
/// 2. Choose "How many days to extend?" (quick chips or custom 1..365 days) ->
///    extend trial atomically while preserving all workshop data.
final class TrialExtensionSheet extends StatefulWidget {
  const TrialExtensionSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return AppBottomSheet.show<bool>(
      context,
      title: context.l10n.trialExtendSheetTitle,
      builder: (_) => const TrialExtensionSheet(),
    );
  }

  @override
  State<TrialExtensionSheet> createState() => _TrialExtensionSheetState();
}

final class _TrialExtensionSheetState extends State<TrialExtensionSheet> {
  final _keyFormKey = GlobalKey<FormState>();
  final _daysFormKey = GlobalKey<FormState>();
  final _secretKeyCtrl = TextEditingController();
  final _daysCtrl = TextEditingController(text: '30');

  bool _keyVerified = false;
  bool _obscureKey = true;
  bool _submitting = false;
  String? _keyError;
  String? _daysError;

  static const List<int> _quickDays = [7, 15, 30, 60];

  @override
  void dispose() {
    _secretKeyCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  void _verifyKey() {
    final l10n = context.l10n;
    final cubit = context.read<EntitlementCubit>();
    if (!(_keyFormKey.currentState?.validate() ?? false)) return;

    if (!cubit.isSecretKeyConfigured) {
      setState(() => _keyError = l10n.trialExtendNotConfiguredError);
      return;
    }

    final ok = cubit.verifySecretKey(_secretKeyCtrl.text);
    if (!ok) {
      setState(() => _keyError = l10n.trialExtendInvalidKeyError);
      return;
    }

    setState(() {
      _keyVerified = true;
      _keyError = null;
    });
  }

  Future<void> _applyExtension() async {
    if (_submitting) return;
    final l10n = context.l10n;
    if (!(_daysFormKey.currentState?.validate() ?? false)) return;

    final days = int.tryParse(_daysCtrl.text.trim());
    if (days == null ||
        days < EntitlementPolicy.minExtensionDays ||
        days > EntitlementPolicy.maxExtensionDays) {
      setState(() => _daysError = l10n.trialExtendInvalidDaysError);
      return;
    }

    setState(() {
      _submitting = true;
      _daysError = null;
    });

    try {
      final result = await context.read<EntitlementCubit>().extendTrial(
        secretKey: _secretKeyCtrl.text,
        days: days,
      );
      if (!mounted) return;
      final newDate = IstDateTimeHelper.formatIstDate(result.newExpiryUtc);
      AppFeedback.showSuccess(
        context,
        l10n.trialExtendSuccessMessage(result.addedDays, newDate),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _daysError = ValidationLocalizer.describeError(l10n, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;

    if (!_keyVerified) {
      return Form(
        key: _keyFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(
              l10n.trialExtendKeyStepSubtitle,
              variant: AppTextVariant.bodySmall,
              color: colorScheme.onSurfaceVariant,
            ),
            const AppGap.md(),
            AppTextField(
              controller: _secretKeyCtrl,
              label: l10n.trialExtendKeyLabel,
              hint: l10n.trialExtendKeyHint,
              prefixIcon: AppIcons.recoveryKey,
              obscureText: _obscureKey,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _verifyKey(),
              suffixIcon: AppIconButton(
                icon: _obscureKey ? AppIcons.info : AppIcons.close,
                tooltip: l10n.trialExtendKeyLabel,
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.trialExtendKeyRequiredError
                  : null,
            ),
            if (_keyError != null) ...[
              const AppGap.sm(),
              AppStatusBadge(
                label: _keyError!,
                tone: AppStatusTone.damaged,
                icon: AppIcons.error,
              ),
            ],
            const AppGap.lg(),
            AppButton(
              key: const Key('trial-extend-verify-key'),
              label: l10n.trialExtendVerifyKeyAction,
              icon: AppIcons.unlock,
              isExpanded: true,
              onPressed: _verifyKey,
            ),
          ],
        ),
      );
    }

    final selectedDays = int.tryParse(_daysCtrl.text.trim());
    return Form(
      key: _daysFormKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppStatusBadge(
            label: l10n.trialExtendKeyVerifiedBadge,
            tone: AppStatusTone.good,
            icon: AppIcons.success,
          ),
          const AppGap.md(),
          AppText(
            l10n.trialExtendDaysPrompt,
            variant: AppTextVariant.bodyLarge,
            fontWeight: FontWeight.w600,
          ),
          const AppGap.sm(),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final d in _quickDays)
                AppChip(
                  label: l10n.trialDaysShortChip(d),
                  selected: selectedDays == d,
                  onSelected: (_) {
                    setState(() {
                      _daysCtrl.text = '$d';
                      _daysError = null;
                    });
                  },
                ),
            ],
          ),
          const AppGap.md(),
          AppTextField(
            controller: _daysCtrl,
            label: l10n.trialExtendDaysLabel,
            hint: l10n.trialExtendDaysHint,
            prefixIcon: AppIcons.date,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _applyExtension(),
            validator: (v) {
              final parsed = int.tryParse(v?.trim() ?? '');
              if (parsed == null ||
                  parsed < EntitlementPolicy.minExtensionDays ||
                  parsed > EntitlementPolicy.maxExtensionDays) {
                return l10n.trialExtendInvalidDaysError;
              }
              return null;
            },
          ),
          if (_daysError != null) ...[
            const AppGap.sm(),
            AppStatusBadge(
              label: _daysError!,
              tone: AppStatusTone.damaged,
              icon: AppIcons.error,
            ),
          ],
          const AppGap.sm(),
          AppText(
            l10n.trialExtendPreserveDataHint,
            variant: AppTextVariant.bodySmall,
            color: semantic.goodStock,
          ),
          const AppGap.lg(),
          AppButton(
            key: const Key('trial-extend-apply'),
            label: l10n.trialExtendConfirmAction,
            icon: AppIcons.confirm,
            isExpanded: true,
            isLoading: _submitting,
            onPressed: _submitting ? null : _applyExtension,
          ),
        ],
      ),
    );
  }
}
