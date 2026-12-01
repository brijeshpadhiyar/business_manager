import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/utils/indian_states.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/auth/presentation/widgets/permission_gate.dart';
import 'package:business_manager/features/business_profile/domain/calculators/profile_completeness_calculator.dart';
import 'package:business_manager/features/business_profile/domain/entities/business_profile_entity.dart';
import 'package:business_manager/features/business_profile/presentation/bloc/business_profile_cubit.dart';
import 'package:business_manager/features/business_profile/presentation/bloc/business_profile_state.dart';
import 'package:business_manager/features/business_profile/presentation/widgets/profile_field_labels.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

final class BusinessProfilePage extends StatelessWidget {
  const BusinessProfilePage({super.key, this.showAppBar = false});

  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    // Only the owner may change business details (RBAC).
    if (!PermissionGate.hasPermission(
      context,
      AppPermission.manageBusinessProfile,
    )) {
      final l10n = context.l10n;
      final empty = AppEmptyState(
        icon: AppIcons.business,
        title: l10n.businessProfileHeading,
        subtitle: l10n.businessProfileOwnerOnly,
      );
      return showAppBar
          ? AppScaffold(title: l10n.businessProfileHeading, body: empty)
          : empty;
    }
    return BlocProvider<BusinessProfileCubit>(
      create: (_) => getIt<BusinessProfileCubit>()..loadProfile(),
      child: _BusinessProfileView(showAppBar: showAppBar),
    );
  }
}

final class _BusinessProfileView extends StatefulWidget {
  const _BusinessProfileView({required this.showAppBar});

  final bool showAppBar;

  @override
  State<_BusinessProfileView> createState() => _BusinessProfileViewState();
}

final class _BusinessProfileViewState extends State<_BusinessProfileView> {
  static const _calculator = ProfileCompletenessCalculator();

  final _dirty = AppFormDirtyTracker();
  final _formKey = GlobalKey<FormState>();

  /// One text controller per text field.
  final _text = <ProfileField, TextEditingController>{
    for (final f in _textFields) f: TextEditingController(),
  };

  /// Scroll anchors for every field (missing-item chips jump here).
  final _anchors = <ProfileField, GlobalKey>{
    for (final f in ProfileField.values) f: GlobalKey(),
  };

  /// Form-field keys for validated text fields.
  final _fieldKeys = <ProfileField, GlobalKey<FormFieldState<String>>>{
    for (final f in _textFields) f: GlobalKey<FormFieldState<String>>(),
  };

  static const _textFields = [
    ProfileField.name,
    ProfileField.ownerName,
    ProfileField.phone,
    ProfileField.gstin,
    ProfileField.pan,
    ProfileField.udyamNo,
    ProfileField.whatsapp,
    ProfileField.email,
    ProfileField.address,
    ProfileField.city,
    ProfileField.pinCode,
    ProfileField.bankAccountName,
    ProfileField.bankAccountNo,
    ProfileField.bankIfsc,
    ProfileField.bankName,
    ProfileField.upiId,
    ProfileField.challanPrefix,
    ProfileField.slipFooter,
  ];

  BillingMode _billingMode = BillingMode.receivedQty;
  BusinessType? _businessType;
  String? _stateCode;
  double? _latitude;
  double? _longitude;
  bool _hydrated = false;
  bool _submittedOnce = false;

  @override
  void initState() {
    super.initState();
    for (final c in _text.values) {
      c.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _dirty.dispose();
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onTextChanged() {
    // Rebuild so the completion bar follows the typing.
    if (mounted && _hydrated) setState(() {});
  }

  String _t(ProfileField f) => _text[f]!.text;

  void _hydrateFrom(BusinessProfileEntity p) {
    if (_hydrated) return;
    void set(ProfileField f, String? v) => _text[f]!.text = v ?? '';
    // Before first-launch setup the stored name is only a placeholder.
    set(ProfileField.name, p.isConfigured ? p.nameEn : '');
    set(ProfileField.ownerName, p.ownerName);
    set(ProfileField.phone, p.phone);
    set(ProfileField.gstin, p.gstin);
    set(ProfileField.pan, p.pan);
    set(ProfileField.udyamNo, p.udyamNo);
    set(ProfileField.whatsapp, p.whatsapp);
    set(ProfileField.email, p.email);
    set(ProfileField.address, p.address);
    set(ProfileField.city, p.city);
    set(ProfileField.pinCode, p.pinCode);
    set(ProfileField.bankAccountName, p.bankAccountName);
    set(ProfileField.bankAccountNo, p.bankAccountNo);
    set(ProfileField.bankIfsc, p.bankIfsc);
    set(ProfileField.bankName, p.bankName);
    set(ProfileField.upiId, p.upiId);
    set(ProfileField.challanPrefix, p.challanPrefix);
    set(ProfileField.slipFooter, p.slipFooter);
    _billingMode = p.defaultBillingMode;
    _businessType = p.businessType;
    _stateCode = p.stateCode;
    _latitude = p.latitude;
    _longitude = p.longitude;
    _hydrated = true;
    // Loaded values are the saved state; edits from here on are unsaved.
    _dirty.watch(_text.values.toList());
  }

  BusinessProfileInput _currentInput() => BusinessProfileInput(
    name: _t(ProfileField.name),
    ownerName: _t(ProfileField.ownerName),
    phone: _t(ProfileField.phone),
    address: _t(ProfileField.address),
    defaultBillingMode: _billingMode,
    businessType: _businessType,
    gstin: _t(ProfileField.gstin),
    pan: _t(ProfileField.pan),
    udyamNo: _t(ProfileField.udyamNo),
    email: _t(ProfileField.email),
    whatsapp: _t(ProfileField.whatsapp),
    city: _t(ProfileField.city),
    stateCode: _stateCode,
    pinCode: _t(ProfileField.pinCode),
    latitude: _latitude,
    longitude: _longitude,
    bankAccountName: _t(ProfileField.bankAccountName),
    bankAccountNo: _t(ProfileField.bankAccountNo),
    bankIfsc: _t(ProfileField.bankIfsc),
    bankName: _t(ProfileField.bankName),
    upiId: _t(ProfileField.upiId),
    challanPrefix: _t(ProfileField.challanPrefix),
    slipFooter: _t(ProfileField.slipFooter),
  );

  void _edit(VoidCallback change) {
    _dirty.markDirty();
    setState(change);
  }

  /// A valid GSTIN carries the state code and the PAN; fill them in.
  void _onGstinChanged(String value) {
    final v = value.trim().toUpperCase();
    if (!AppValidators.gstinValidator(v).isValid || v.length != 15) return;
    final state = v.substring(0, 2);
    final pan = v.substring(2, 12);
    var filled = false;
    if (_stateCode != state) {
      _stateCode = state;
      filled = true;
    }
    if (_t(ProfileField.pan).trim().isEmpty) {
      _text[ProfileField.pan]!.text = pan;
      filled = true;
    }
    if (filled) {
      _edit(() {});
      AppFeedback.showInfo(context, context.l10n.businessGstinAutofilled);
    }
  }

  void _jumpTo(ProfileField f) {
    final key = _anchors[f]!;
    FormValidationHelper.scrollToAnchor(key);
  }

  Future<void> _pickLogo(ImageSource source) async {
    final l10n = context.l10n;
    final cubit = context.read<BusinessProfileCubit>();
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 800,
      imageQuality: 90,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty || !mounted) return;
    final png = picked.name.toLowerCase().endsWith('.png');
    final hadLogo = cubit.state.logoBytes != null;
    final ok = await AppConfirmChanges.show(
      context,
      title: hadLogo ? l10n.businessLogoChange : l10n.businessLogoAdd,
      rows: [ConfirmRow(l10n.businessLogoLabel, picked.name)],
    );
    if (!ok || !mounted) return;
    await cubit.setLogo(
      bytes: bytes,
      fileExtension: png ? 'png' : 'jpg',
      mimeType: png ? 'image/png' : 'image/jpeg',
    );
  }

  Future<void> _removeLogo() async {
    final l10n = context.l10n;
    final cubit = context.read<BusinessProfileCubit>();
    final ok = await AppConfirmChanges.show(
      context,
      title: l10n.businessLogoRemove,
      message: l10n.businessLogoHint,
      isDestructive: true,
    );
    if (ok) await cubit.removeLogo();
  }

  Future<void> _submit() async {
    if (!_submittedOnce) setState(() => _submittedOnce = true);
    final valid = FormValidationHelper.validateAndFocusFirstInvalid(
      formKey: _formKey,
      orderedAnchors: [
        for (final f in _textFields)
          ValidatedFieldAnchor(fieldKey: _fieldKeys[f]!),
      ],
    );
    if (!valid) return;
    final cubit = context.read<BusinessProfileCubit>();
    final o = cubit.state.profile;
    if (o == null) return;
    final l10n = context.l10n;
    final input = _currentInput();
    final rows = _diffRows(l10n, o, input);
    final ok = await AppConfirmChanges.showDiff(
      context,
      title: l10n.confirmSaveTitle,
      warnings: o.defaultBillingMode != input.defaultBillingMode
          ? [l10n.businessDefaultBillingLabel]
          : const [],
      rows: rows,
    );
    if (!ok || !mounted) return;
    await cubit.saveProfile(input);
  }

  List<ConfirmRow> _diffRows(
    AppLocalizations l10n,
    BusinessProfileEntity o,
    BusinessProfileInput n,
  ) {
    const t = AppConfirmChanges.text;
    String billing(BillingMode m) => m == BillingMode.givenQty
        ? l10n.billingModeGivenQty
        : l10n.billingModeReceivedQty;
    String type(BusinessType? v) =>
        v == null ? '—' : businessTypeLabel(l10n, v);
    String state(String? code) => t(IndianStates.byCode(code)?.name);
    String up(String? v) => t(v?.trim().toUpperCase());
    ConfirmRow row(ProfileField f, String old, String now) =>
        ConfirmRow.diff(profileFieldLabel(l10n, f), old, now);
    return [
      row(
        ProfileField.name,
        o.isConfigured ? t(o.nameEn) : '—',
        t(n.name),
      ),
      row(ProfileField.businessType, type(o.businessType), type(n.businessType)),
      row(ProfileField.ownerName, t(o.ownerName), t(n.ownerName)),
      row(ProfileField.phone, t(o.phone), t(n.phone)),
      ConfirmRow.diff(
        l10n.businessDefaultBillingLabel,
        billing(o.defaultBillingMode),
        billing(n.defaultBillingMode),
      ),
      row(ProfileField.gstin, t(o.gstin), up(n.gstin)),
      row(ProfileField.pan, t(o.pan), up(n.pan)),
      row(ProfileField.udyamNo, t(o.udyamNo), up(n.udyamNo)),
      row(ProfileField.whatsapp, t(o.whatsapp), t(n.whatsapp)),
      row(ProfileField.email, t(o.email), t(n.email)),
      row(ProfileField.address, t(o.address), t(n.address)),
      row(ProfileField.city, t(o.city), t(n.city)),
      row(ProfileField.state, state(o.stateCode), state(n.stateCode)),
      row(ProfileField.pinCode, t(o.pinCode), t(n.pinCode)),
      row(ProfileField.bankAccountName, t(o.bankAccountName), t(n.bankAccountName)),
      row(ProfileField.bankAccountNo, t(o.bankAccountNo), t(n.bankAccountNo)),
      row(ProfileField.bankIfsc, t(o.bankIfsc), up(n.bankIfsc)),
      row(ProfileField.bankName, t(o.bankName), t(n.bankName)),
      row(ProfileField.upiId, t(o.upiId), t(n.upiId)),
      row(ProfileField.challanPrefix, t(o.challanPrefix), up(n.challanPrefix)),
      row(ProfileField.slipFooter, t(o.slipFooter), t(n.slipFooter)),
    ];
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final body = BlocConsumer<BusinessProfileCubit, BusinessProfileState>(
      listener: (context, state) {
        if (state.profile != null) _hydrateFrom(state.profile!);
        if (state.status == BusinessProfileStatus.saved) {
          _dirty.reset();
          AppFeedback.showSuccess(context, l10n.businessProfileSaved);
        }
      },
      builder: (context, state) {
        if (state.status == BusinessProfileStatus.initial ||
            state.status == BusinessProfileStatus.loading) {
          return const AppLoader();
        }
        if (state.status == BusinessProfileStatus.error &&
            state.profile == null) {
          return AppErrorView(
            title: l10n.errorUnexpected,
            message: state.errorMessage,
            retryLabel: l10n.actionRetry,
            onRetry: () => context.read<BusinessProfileCubit>().loadProfile(),
          );
        }
        if (state.profile != null) _hydrateFrom(state.profile!);

        final isSaving = state.status == BusinessProfileStatus.saving;
        final completeness = _calculator.calculate(
          _currentInput(),
          hasLogo: state.logoBytes != null,
        );

        return Form(
          key: _formKey,
          autovalidateMode: _submittedOnce
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: context.density.screenAll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              if (!widget.showAppBar) ...[
                AppHeading(
                  l10n.businessProfileHeading,
                  level: AppHeadingLevel.h2,
                  subtitle: l10n.businessProfileSubtitle,
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              _CompletenessCard(
                completeness: completeness,
                onMissingTap: _jumpTo,
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                l10n.profileSectionBusiness,
                AppIcons.business,
                completeness.sections[ProfileSection.business]!,
                _businessFields(l10n),
              ),
              _section(
                l10n.profileSectionTax,
                AppIcons.tax,
                completeness.sections[ProfileSection.tax]!,
                _taxFields(l10n),
              ),
              _section(
                l10n.profileSectionContact,
                AppIcons.location,
                completeness.sections[ProfileSection.contact]!,
                _contactFields(l10n),
              ),
              _section(
                l10n.profileSectionBank,
                AppIcons.bank,
                completeness.sections[ProfileSection.bank]!,
                _bankFields(l10n),
              ),
              _section(
                l10n.profileSectionBranding,
                AppIcons.image,
                completeness.sections[ProfileSection.branding]!,
                _brandingFields(l10n, state.logoBytes),
              ),
              if (state.status == BusinessProfileStatus.error &&
                  state.errorMessage != null) ...[
                AppText(
                  ValidationLocalizer.localizeDomainCode(
                    l10n,
                    state.errorMessage!,
                    fallback: state.errorMessage,
                  ),
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppButton(
                key: const Key('business-profile-save'),
                label: l10n.actionSave,
                icon: AppIcons.save,
                isLoading: isSaving,
                isExpanded: true,
                onPressed: isSaving ? null : _submit,
              ),
              const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        );
      },
    );

    if (widget.showAppBar) {
      return AppUnsavedChangesGuard.tracked(
        tracker: _dirty,
        child: AppScaffold(
          title: l10n.businessProfileHeading,
          contentWidth: AppContentWidth.narrow,
          padding: EdgeInsets.zero,
          constrainMaxWidth: false,
          body: body,
        ),
      );
    }
    return body;
  }

  Widget _section(
    String title,
    IconData icon,
    SectionProgress progress,
    List<Widget> children,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppHeading(title, level: AppHeadingLevel.h3),
                ),
                AppStatusBadge(
                  label: progress.isComplete
                      ? context.l10n.profileSectionDone
                      : '${progress.filled}/${progress.total}',
                  tone: progress.isComplete
                      ? AppStatusTone.good
                      : AppStatusTone.neutral,
                  icon: progress.isComplete ? AppIcons.confirm : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }

  /// A text field wired to its controller, anchor, key and validator.
  Widget _field(
    ProfileField f, {
    required String label,
    IconData? icon,
    String? hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    ValidationResult Function(String?)? validator,
    TextCapitalization capitalization = TextCapitalization.none,
    int? maxLength,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    final l10n = context.l10n;
    return Padding(
      key: _anchors[f],
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppTextField(
        fieldKey: _fieldKeys[f],
        controller: _text[f],
        label: label,
        hint: hint,
        prefixIcon: icon,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: capitalization,
        maxLength: maxLength,
        maxLines: maxLines,
        onChanged: onChanged,
        validator: validator == null
            ? null
            : ValidationLocalizer.wrap(l10n, validator),
      ),
    );
  }

  ValidationResult _maxLen(String? v, int max) =>
      AppValidators.maxLengthValidator(v, maxLength: max);

  List<Widget> _businessFields(AppLocalizations l10n) => [
    _field(
      ProfileField.name,
      label: l10n.businessNameLabel,
      icon: AppIcons.business,
      maxLength: ValidationLimits.maxPersonNameLength,
      validator: (v) => AppValidators.nameValidator(
        v,
        maxLength: ValidationLimits.maxPersonNameLength,
      ),
    ),
    KeyedSubtree(
      key: _anchors[ProfileField.businessType],
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: AppDropdown<BusinessType>(
          label: l10n.businessTypeLabel,
          value: _businessType,
          items: BusinessType.values,
          itemLabelBuilder: (t) => businessTypeLabel(l10n, t),
          onChanged: (v) => _edit(() => _businessType = v),
        ),
      ),
    ),
    _field(
      ProfileField.ownerName,
      label: l10n.businessOwnerLabel,
      icon: AppIcons.worker,
      maxLength: ValidationLimits.maxPersonNameLength,
      validator: (v) => _maxLen(v, ValidationLimits.maxPersonNameLength),
    ),
    _field(
      ProfileField.phone,
      label: l10n.businessPhoneLabel,
      icon: AppIcons.phone,
      keyboardType: TextInputType.phone,
      validator: AppValidators.mobileNumberValidator,
    ),
    AppText(l10n.businessDefaultBillingLabel, variant: AppTextVariant.label),
    const SizedBox(height: AppSpacing.xs),
    AppRadio<BillingMode>(
      groupValue: _billingMode,
      onChanged: (mode) {
        if (mode != null) _edit(() => _billingMode = mode);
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
  ];

  List<Widget> _taxFields(AppLocalizations l10n) => [
    _field(
      ProfileField.gstin,
      label: l10n.businessGstinLabel,
      hint: l10n.businessGstinHint,
      capitalization: TextCapitalization.characters,
      maxLength: 15,
      validator: AppValidators.gstinValidator,
      onChanged: _onGstinChanged,
    ),
    _field(
      ProfileField.pan,
      label: l10n.businessPanLabel,
      hint: l10n.businessPanHint,
      capitalization: TextCapitalization.characters,
      maxLength: 10,
      validator: AppValidators.panValidator,
    ),
    _field(
      ProfileField.udyamNo,
      label: l10n.businessUdyamLabel,
      hint: l10n.businessUdyamHint,
      capitalization: TextCapitalization.characters,
      validator: AppValidators.udyamValidator,
    ),
  ];

  List<Widget> _contactFields(AppLocalizations l10n) {
    return [
      _field(
        ProfileField.whatsapp,
        label: l10n.businessWhatsappLabel,
        icon: AppIcons.phone,
        keyboardType: TextInputType.phone,
        validator: AppValidators.mobileNumberValidator,
      ),
      _field(
        ProfileField.email,
        label: l10n.businessEmailLabel,
        keyboardType: TextInputType.emailAddress,
        validator: AppValidators.emailValidator,
      ),
      _field(
        ProfileField.address,
        label: l10n.businessAddressLabel,
        icon: AppIcons.location,
        maxLines: 3,
        maxLength: ValidationLimits.maxAddressLength,
        validator: (v) => _maxLen(v, ValidationLimits.maxAddressLength),
      ),
      _field(
        ProfileField.city,
        label: l10n.businessCityLabel,
        maxLength: ValidationLimits.maxShortNameLength,
        validator: (v) => _maxLen(v, ValidationLimits.maxShortNameLength),
      ),
      KeyedSubtree(
        key: _anchors[ProfileField.state],
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: AppSelect<String>(
            label: l10n.businessStateLabel,
            value: _stateCode,
            items: [for (final s in IndianStates.all) s.code],
            itemLabelBuilder: (code) => IndianStates.byCode(code)?.name ?? code,
            itemSubtitleBuilder: (code) => code,
            clearable: true,
            onChanged: (v) => _edit(() => _stateCode = v),
          ),
        ),
      ),
      _field(
        ProfileField.pinCode,
        label: l10n.businessPinCodeLabel,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 6,
        validator: AppValidators.pinCodeValidator,
      ),
    ];
  }

  List<Widget> _bankFields(AppLocalizations l10n) => [
    _field(
      ProfileField.bankAccountName,
      label: l10n.businessBankAccountNameLabel,
      maxLength: ValidationLimits.maxPersonNameLength,
      validator: (v) => _maxLen(v, ValidationLimits.maxPersonNameLength),
    ),
    _field(
      ProfileField.bankAccountNo,
      label: l10n.businessBankAccountNoLabel,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      maxLength: 18,
      validator: AppValidators.bankAccountValidator,
    ),
    _field(
      ProfileField.bankIfsc,
      label: l10n.businessBankIfscLabel,
      hint: l10n.businessIfscHint,
      capitalization: TextCapitalization.characters,
      maxLength: 11,
      validator: AppValidators.ifscValidator,
    ),
    _field(
      ProfileField.bankName,
      label: l10n.businessBankNameLabel,
      maxLength: ValidationLimits.maxPersonNameLength,
      validator: (v) => _maxLen(v, ValidationLimits.maxPersonNameLength),
    ),
    _field(
      ProfileField.upiId,
      label: l10n.businessUpiLabel,
      icon: AppIcons.upi,
      hint: l10n.businessUpiHint,
      keyboardType: TextInputType.emailAddress,
      validator: AppValidators.upiIdValidator,
    ),
  ];

  List<Widget> _brandingFields(AppLocalizations l10n, Uint8List? logo) => [
    KeyedSubtree(
      key: _anchors[ProfileField.logo],
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: AppRadius.lgBorder,
              child: Container(
                width: 72,
                height: 72,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: logo == null
                    ? const Icon(AppIcons.image)
                    : Image.memory(logo, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppButton(
                    label: logo == null
                        ? l10n.businessLogoAdd
                        : l10n.businessLogoChange,
                    icon: AppIcons.gallery,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _pickLogo(ImageSource.gallery),
                  ),
                  if (logo != null)
                    AppButton(
                      label: l10n.businessLogoRemove,
                      variant: AppButtonVariant.text,
                      onPressed: _removeLogo,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    _field(
      ProfileField.challanPrefix,
      label: l10n.businessChallanPrefixLabel,
      hint: l10n.businessChallanPrefixHint,
      capitalization: TextCapitalization.characters,
      maxLength: 10,
      validator: (v) => _maxLen(v, 10),
    ),
    _field(
      ProfileField.slipFooter,
      label: l10n.businessSlipFooterLabel,
      hint: l10n.businessSlipFooterHint,
      maxLines: 2,
      maxLength: ValidationLimits.maxNotesLength,
      validator: (v) => _maxLen(v, ValidationLimits.maxNotesLength),
    ),
  ];
}

/// Top card: overall % bar plus chips for every missing detail.
final class _CompletenessCard extends StatelessWidget {
  const _CompletenessCard({
    required this.completeness,
    required this.onMissingTap,
  });

  final ProfileCompleteness completeness;
  final ValueChanged<ProfileField> onMissingTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = completeness;
    return AppCard(
      key: const Key('profile-completeness'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            c.isComplete
                ? l10n.profileCompleteDone
                : l10n.profileCompletePercent(c.percent),
            fontWeight: FontWeight.w700,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppProgressBar(
            value: c.percent / 100,
            minHeight: 8,
            tone: c.percent >= 80
                ? AppStatusTone.good
                : (c.percent >= 40 ? AppStatusTone.info : AppStatusTone.pending),
          ),
          if (!c.isComplete) ...[
            const SizedBox(height: AppSpacing.sm),
            AppText(
              l10n.profileMissingTitle,
              variant: AppTextVariant.bodySmall,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final f in c.missing)
                  AppChip(
                    label: profileFieldLabel(l10n, f),
                    dense: true,
                    onPressed: () => onMissingTap(f),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
