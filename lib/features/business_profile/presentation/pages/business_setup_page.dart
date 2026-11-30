import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/localization/locale_cubit.dart';
import 'package:business_manager/core/localization/locale_state.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:business_manager/features/business_profile/domain/repositories/business_profile_repository.dart';
import 'package:business_manager/features/business_profile/presentation/business_setup_status.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// First-launch screen. The app stays here until a business name is saved.
/// Every other profile detail can be added later in Settings.
final class BusinessSetupPage extends StatefulWidget {
  const BusinessSetupPage({super.key});

  @override
  State<BusinessSetupPage> createState() => _BusinessSetupPageState();
}

final class _BusinessSetupPageState extends State<BusinessSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameKey = GlobalKey<FormFieldState<String>>();
  final _ownerKey = GlobalKey<FormFieldState<String>>();
  final _phoneKey = GlobalKey<FormFieldState<String>>();
  final _nameCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  final _ownerFocus = FocusNode();
  final _phoneFocus = FocusNode();
  BillingMode _billingMode = BillingMode.receivedQty;
  bool _saving = false;
  bool _submittedOnce = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _nameFocus.dispose();
    _ownerFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  String _billingLabel(BillingMode m) => m == BillingMode.givenQty
      ? context.l10n.billingModeGivenQty
      : context.l10n.billingModeReceivedQty;

  Future<void> _submit() async {
    if (_saving) return;
    if (!_submittedOnce) setState(() => _submittedOnce = true);
    final valid = FormValidationHelper.validateAndFocusFirstInvalid(
      formKey: _formKey,
      orderedAnchors: [
        ValidatedFieldAnchor(fieldKey: _nameKey, focusNode: _nameFocus),
        ValidatedFieldAnchor(fieldKey: _ownerKey, focusNode: _ownerFocus),
        ValidatedFieldAnchor(fieldKey: _phoneKey, focusNode: _phoneFocus),
      ],
    );
    if (!valid) return;
    final l10n = context.l10n;
    final ok = await AppConfirmChanges.show(
      context,
      title: l10n.confirmCreateTitle,
      confirmLabel: l10n.setupStartAction,
      rows: [
        ConfirmRow(l10n.businessNameLabel, _nameCtrl.text.trim()),
        if (_ownerCtrl.text.trim().isNotEmpty)
          ConfirmRow(l10n.businessOwnerLabel, _ownerCtrl.text.trim()),
        if (_phoneCtrl.text.trim().isNotEmpty)
          ConfirmRow(l10n.businessPhoneLabel, _phoneCtrl.text.trim()),
        ConfirmRow(
          l10n.businessDefaultBillingLabel,
          _billingLabel(_billingMode),
        ),
      ],
    );
    if (!ok || !mounted) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await getIt<BusinessProfileRepository>().completeSetup(
        BusinessProfileInput(
          name: _nameCtrl.text,
          ownerName: _ownerCtrl.text,
          phone: _phoneCtrl.text,
          defaultBillingMode: _billingMode,
        ),
      );
      if (!mounted) return;
      AppFeedback.showSuccess(context, l10n.setupSavedSuccess);
      getIt<BusinessSetupStatus>().markConfigured();
      context.go(RoutePaths.home);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = ValidationLocalizer.describeError(l10n, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeCubit = getIt.isRegistered<LocaleCubit>()
        ? getIt<LocaleCubit>()
        : null;
    final localeCode = Localizations.localeOf(context).languageCode;

    return AppScaffold(
      title: l10n.setupTitle,
      contentWidth: AppContentWidth.narrow,
      bottomAction: AppButton(
        key: const Key('business-setup-save'),
        label: l10n.setupStartAction,
        icon: AppIcons.confirm,
        isExpanded: true,
        isLoading: _saving,
        onPressed: _saving ? null : _submit,
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: _submittedOnce
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (localeCubit != null)
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  AppChip(
                    icon: AppIcons.language,
                    label: l10n.languageEnglish,
                    dense: true,
                    selected: localeCode != 'gu',
                    onSelected: (_) =>
                        localeCubit.setPreference(AppLocalePreference.en),
                  ),
                  AppChip(
                    icon: AppIcons.language,
                    label: l10n.languageGujarati,
                    dense: true,
                    selected: localeCode == 'gu',
                    onSelected: (_) =>
                        localeCubit.setPreference(AppLocalePreference.gu),
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.md),
            AppHeading(l10n.setupHeading, level: AppHeadingLevel.h2),
            const SizedBox(height: AppSpacing.xs),
            AppText(
              l10n.setupSubtitle,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    fieldKey: _nameKey,
                    controller: _nameCtrl,
                    focusNode: _nameFocus,
                    label: l10n.businessNameLabel,
                    hint: l10n.setupNameHint,
                    prefixIcon: AppIcons.business,
                    textInputAction: TextInputAction.next,
                    maxLength: ValidationLimits.maxPersonNameLength,
                    validator: ValidationLocalizer.wrap(
                      l10n,
                      (v) => AppValidators.nameValidator(
                        v,
                        maxLength: ValidationLimits.maxPersonNameLength,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    fieldKey: _ownerKey,
                    controller: _ownerCtrl,
                    focusNode: _ownerFocus,
                    label: l10n.businessOwnerLabel,
                    prefixIcon: AppIcons.worker,
                    textInputAction: TextInputAction.next,
                    maxLength: ValidationLimits.maxPersonNameLength,
                    validator: ValidationLocalizer.wrap(
                      l10n,
                      (v) => AppValidators.maxLengthValidator(
                        v,
                        maxLength: ValidationLimits.maxPersonNameLength,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    fieldKey: _phoneKey,
                    controller: _phoneCtrl,
                    focusNode: _phoneFocus,
                    label: l10n.businessPhoneLabel,
                    prefixIcon: AppIcons.phone,
                    keyboardType: TextInputType.phone,
                    validator: ValidationLocalizer.wrap(
                      l10n,
                      (v) => AppValidators.mobileNumberValidator(v),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppText(
                    l10n.businessDefaultBillingLabel,
                    variant: AppTextVariant.label,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppRadio<BillingMode>(
                    groupValue: _billingMode,
                    onChanged: (mode) {
                      if (mode != null) setState(() => _billingMode = mode);
                    },
                    options: [
                      AppRadioOption(
                        value: BillingMode.receivedQty,
                        label: l10n.billingModeReceivedQty,
                        subtitle: l10n.settingsGlobalBillingExplanationReceived,
                      ),
                      AppRadioOption(
                        value: BillingMode.givenQty,
                        label: l10n.billingModeGivenQty,
                        subtitle: l10n.settingsGlobalBillingExplanationGiven,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppText(_error!, color: theme.colorScheme.error),
            ],
            const SizedBox(height: AppSpacing.sm),
            AppText(
              l10n.setupMoreLaterHint,
              variant: AppTextVariant.bodySmall,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.setupRestoreLink,
              icon: AppIcons.cloudUpload,
              variant: AppButtonVariant.text,
              onPressed: () => context.push(RoutePaths.authLogin),
            ),
          ],
        ),
      ),
    );
  }
}
