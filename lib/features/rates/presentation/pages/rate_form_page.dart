import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/processes/domain/entities/process_entities.dart';
import 'package:business_manager/features/processes/domain/repositories/process_repository.dart';
import 'package:business_manager/features/rates/domain/repositories/rate_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:business_manager/core/design_system/app_icons.dart';

/// Add a new historical per-piece rate, or safely edit an unreferenced rate.
final class RateFormPage extends StatefulWidget {
  const RateFormPage({
    super.key,
    required this.workerId,
    this.initialProcessId,
    this.rateId,
  });

  final String workerId;
  final String? initialProcessId;
  final String? rateId;

  bool get isEdit => rateId != null;

  @override
  State<RateFormPage> createState() => _RateFormPageState();
}

final class _RateFormPageState extends State<RateFormPage> {
  final _dirty = AppFormDirtyTracker();

  /// setState for a user edit: also marks the form as unsaved.
  void _edit(VoidCallback fn) {
    _dirty.markDirty();
    setState(fn);
  }

  final _formKey = GlobalKey<FormState>();
  final _rateFieldKey = GlobalKey<FormFieldState<String>>();
  final _notesFieldKey = GlobalKey<FormFieldState<String>>();
  final _effectiveToAnchorKey = GlobalKey();
  final _rateCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _rateFocus = FocusNode();
  final _notesFocus = FocusNode();
  final _processRepo = getIt<ProcessRepository>();
  final _rateRepo = getIt<RateRepository>();

  ({int ratePaise, String from, String? to, String? notes})? _original;
  List<ProcessEntity> _processes = const [];
  String? _selectedProcessId;
  int _effectiveFromUtcMillis = _isoToUtcMillis(
    IstDateTimeHelper.toIstBusinessDate(IstDateTimeHelper.nowUtcMillis()),
  );
  int? _effectiveToUtcMillis;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _submittedOnce = false;
  bool _isLockedByHistory = false;
  String? _loadError;
  String? _submitError;

  static int _isoToUtcMillis(String iso) {
    final parts = iso.split('-');
    return DateTime.utc(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    ).millisecondsSinceEpoch;
  }

  static int? _parseRupeesToPaise(String raw) {
    return AppValidators.parseRupeesToPaiseExact(raw, allowZero: true).paise;
  }

  static String _paiseToEditableRupees(int paise) {
    return MoneyFormatter.formatPaiseForInput(paise);
  }

  @override
  void initState() {
    super.initState();
    _dirty.watch([_rateCtrl, _notesCtrl]);
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final processes = await _processRepo.getProcesses();
      if (!mounted) return;
      _processes = processes;

      if (widget.isEdit) {
        final existing = await _rateRepo.getRateById(widget.rateId!);
        if (!mounted) return;
        if (existing == null) {
          setState(() {
            _isLoading = false;
            _loadError = 'Rate not found.';
          });
          return;
        }
        final locked = await _rateRepo.isRateLockedByHistory(existing.id);
        if (!mounted) return;
        _selectedProcessId = existing.processId;
        _rateCtrl.text = _paiseToEditableRupees(existing.ratePaise);
        _effectiveFromUtcMillis = _isoToUtcMillis(existing.effectiveFrom);
        _effectiveToUtcMillis = existing.effectiveTo != null
            ? _isoToUtcMillis(existing.effectiveTo!)
            : null;
        _notesCtrl.text = existing.notes ?? '';
        _original = (
          ratePaise: existing.ratePaise,
          from: existing.effectiveFrom,
          to: existing.effectiveTo,
          notes: existing.notes,
        );
        _isLockedByHistory = locked;
      } else {
        _selectedProcessId =
            widget.initialProcessId ??
            (processes.isNotEmpty ? processes.first.id : null);
      }
      _dirty.reset();
      setState(() => _isLoading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = ValidationLocalizer.describeError(context.l10n, e);
      });
    }
  }

  @override
  void dispose() {
    _dirty.dispose();
    _rateCtrl.dispose();
    _notesCtrl.dispose();
    _rateFocus.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  String? _inlineDateRangeError(BuildContext context) {
    if (_effectiveToUtcMillis == null) return null;
    final fromIso = IstDateTimeHelper.toIstBusinessDate(
      _effectiveFromUtcMillis,
    );
    final toIso = IstDateTimeHelper.toIstBusinessDate(_effectiveToUtcMillis!);
    final check = AppValidators.isoDateRangeValidator(
      startIso: fromIso,
      endIso: toIso,
    );
    return check.isValid ? null : context.l10n.ratesToBeforeFromError;
  }

  Future<void> _save() async {
    if (_isSaving || _isLockedByHistory) return;
    if (!_submittedOnce) {
      setState(() => _submittedOnce = true);
    }
    final formValid = FormValidationHelper.validateAndFocusFirstInvalid(
      formKey: _formKey,
      orderedAnchors: [
        ValidatedFieldAnchor(fieldKey: _rateFieldKey, focusNode: _rateFocus),
        ValidatedFieldAnchor(fieldKey: _notesFieldKey, focusNode: _notesFocus),
      ],
    );
    if (!formValid) return;

    final dateErr = _inlineDateRangeError(context);
    if (dateErr != null) {
      FormValidationHelper.scrollToAnchor(_effectiveToAnchorKey);
      return;
    }

    final processId = _selectedProcessId;
    if (processId == null) return;

    final ratePaise = _parseRupeesToPaise(_rateCtrl.text);
    if (ratePaise == null) return;

    final effectiveFromIso = IstDateTimeHelper.toIstBusinessDate(
      _effectiveFromUtcMillis,
    );
    final effectiveToIso = _effectiveToUtcMillis != null
        ? IstDateTimeHelper.toIstBusinessDate(_effectiveToUtcMillis!)
        : null;

    final l10n = context.l10n;
    const t = AppConfirmChanges.text;
    final processName =
        _processes.where((p) => p.id == processId).firstOrNull?.name ?? '-';
    bool ok;
    var autoClose = false;
    final o = _original;
    if (widget.isEdit && o != null) {
      ok = await AppConfirmChanges.showDiff(
        context,
        title: l10n.confirmSaveTitle,
        info: [ConfirmRow(l10n.ratesFilterProcessLabel, processName)],
        rows: [
          ConfirmRow.diff(
            l10n.ratesAmountLabel,
            MoneyFormatter.formatPaise(o.ratePaise),
            MoneyFormatter.formatPaise(ratePaise),
          ),
          ConfirmRow.diff(
            l10n.ratesEffectiveFromLabel,
            o.from,
            effectiveFromIso,
          ),
          ConfirmRow.diff(
            l10n.ratesEffectiveToLabel,
            t(o.to),
            t(effectiveToIso),
          ),
          ConfirmRow.diff(l10n.ratesNotesLabel, t(o.notes), t(_notesCtrl.text)),
        ],
      );
    } else {
      Object? openRate;
      try {
        openRate = await _rateRepo.findAutoClosableOpenRate(
          workerId: widget.workerId,
          processId: processId,
          newEffectiveFrom: effectiveFromIso,
        );
      } catch (e) {
        if (mounted) {
          setState(
            () => _submitError = ValidationLocalizer.describeError(l10n, e),
          );
        }
        return;
      }
      if (!mounted) return;
      autoClose = openRate != null;
      final procDefaultPaise =
          _processes.where((p) => p.id == processId).firstOrNull?.defaultRatePaise ??
          0;
      final isOutlier =
          procDefaultPaise > 0 &&
          (ratePaise > procDefaultPaise * 2 ||
              (ratePaise > 0 && ratePaise * 2 < procDefaultPaise));
      ok = await AppConfirmChanges.show(
        context,
        title: autoClose ? l10n.ratesAutoCloseTitle : l10n.confirmCreateTitle,
        warnings: [
          if (autoClose) l10n.ratesAutoCloseMessage,
          if (isOutlier) l10n.smartRateOutlierWarning,
        ],
        rows: [
          ConfirmRow(l10n.ratesFilterProcessLabel, processName),
          ConfirmRow(
            l10n.ratesAmountLabel,
            MoneyFormatter.formatPaise(ratePaise),
          ),
          ConfirmRow(l10n.ratesEffectiveFromLabel, effectiveFromIso),
          ConfirmRow(l10n.ratesEffectiveToLabel, t(effectiveToIso)),
          if (_notesCtrl.text.trim().isNotEmpty)
            ConfirmRow(l10n.ratesNotesLabel, _notesCtrl.text.trim()),
        ],
      );
    }
    if (!ok || !mounted) return;

    setState(() {
      _isSaving = true;
      _submitError = null;
    });

    try {
      if (widget.isEdit) {
        await _rateRepo.updateRate(
          rateId: widget.rateId!,
          ratePaise: ratePaise,
          effectiveFrom: effectiveFromIso,
          effectiveTo: effectiveToIso,
          notes: _notesCtrl.text,
        );
      } else {
        // autoClose was shown to and confirmed by the user above.
        await _rateRepo.addRate(
          workerId: widget.workerId,
          processId: processId,
          ratePaise: ratePaise,
          effectiveFrom: effectiveFromIso,
          effectiveTo: effectiveToIso,
          notes: _notesCtrl.text,
          autoClosePreviousOpenRate: autoClose,
        );
      }

      if (mounted) {
        context.pop(true);
      }
    } on DomainValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = ValidationLocalizer.localizeDomainException(
          context.l10n,
          e,
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = ValidationLocalizer.describeError(context.l10n, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = widget.isEdit ? l10n.ratesEditHeading : l10n.ratesAddHeading;

    if (_isLoading) {
      return AppScaffold(title: title, body: const AppLoader());
    }
    if (_loadError != null) {
      return AppScaffold(
        title: title,
        body: AppErrorView(
          title: l10n.errorUnexpected,
          message: _loadError,
          retryLabel: l10n.actionRetry,
          onRetry: _loadInitial,
        ),
      );
    }

    final selectedProcess = _processes
        .where((p) => p.id == _selectedProcessId)
        .firstOrNull;

    return AppUnsavedChangesGuard.tracked(
      tracker: _dirty,
      child: AppScaffold(
        title: title,
        contentWidth: AppContentWidth.narrow,
        body: Form(
          key: _formKey,
          autovalidateMode: _submittedOnce
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isLockedByHistory) ...[
                      AppText(
                        l10n.ratesLockedByHistoryError,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppSelect<ProcessEntity>(
                      compareFn: (a, b) => a.id == b.id,
                      label: l10n.ratesFilterProcessLabel,
                      hint: l10n.ratesSelectProcessHint,
                      value: selectedProcess,
                      enabled: !widget.isEdit && !_isLockedByHistory,
                      items: _processes,
                      itemLabelBuilder: (p) => p.name,
                      validator: (v) =>
                          v == null ? l10n.validationRequired : null,
                      onChanged: (p) => _edit(() => _selectedProcessId = p?.id),
                    ),
                    if (selectedProcess != null &&
                        selectedProcess.defaultRatePaise > 0) ...[
                      const AppGap.xs(),
                      AppStatusBadge(
                        label: l10n.smartRateBenchmarkHint(
                          MoneyFormatter.formatPaise(
                            (selectedProcess.defaultRatePaise * 0.75).round(),
                          ),
                          MoneyFormatter.formatPaise(
                            selectedProcess.defaultRatePaise,
                          ),
                          MoneyFormatter.formatPaise(
                            (selectedProcess.defaultRatePaise * 1.25).round(),
                          ),
                        ),
                        tone: AppStatusTone.info,
                        icon: AppIcons.spotlight,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: _rateFieldKey,
                      controller: _rateCtrl,
                      focusNode: _rateFocus,
                      label: l10n.ratesAmountLabel,
                      prefixIcon: AppIcons.rupee,
                      enabled: !_isLockedByHistory,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) {
                        if (_submitError != null) {
                          setState(() => _submitError = null);
                        }
                      },
                      validator: ValidationLocalizer.wrap(
                        l10n,
                        (v) => AppValidators.nonNegativeAmountValidator(v),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppDatePicker(
                      label: l10n.ratesEffectiveFromLabel,
                      selectedUtcMillis: _effectiveFromUtcMillis,
                      enabled: !_isLockedByHistory,
                      onDateSelectedUtcMillis: (utc) => _edit(() {
                        _effectiveFromUtcMillis = utc;
                        _submitError = null;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppDatePicker(
                      key: _effectiveToAnchorKey,
                      label: l10n.ratesEffectiveToLabel,
                      hint: l10n.ratesOngoingLabel,
                      selectedUtcMillis: _effectiveToUtcMillis,
                      enabled: !_isLockedByHistory,
                      errorText: _inlineDateRangeError(context),
                      onDateSelectedUtcMillis: (utc) => _edit(() {
                        _effectiveToUtcMillis = utc;
                        _submitError = null;
                      }),
                    ),
                    if (_effectiveToUtcMillis != null &&
                        !_isLockedByHistory) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Align(
                        alignment: Alignment.centerRight,
                        child: AppButton(
                          label: l10n.ratesClearEffectiveTo,
                          variant: AppButtonVariant.text,
                          onPressed: () => setState(() {
                            _effectiveToUtcMillis = null;
                            _submitError = null;
                          }),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: _notesFieldKey,
                      controller: _notesCtrl,
                      focusNode: _notesFocus,
                      label: l10n.ratesNotesLabel,
                      enabled: !_isLockedByHistory,
                      maxLines: 2,
                      maxLength: ValidationLimits.maxNotesLength,
                      validator: ValidationLocalizer.wrap(
                        l10n,
                        (v) => AppValidators.maxLengthValidator(
                          v,
                          maxLength: ValidationLimits.maxNotesLength,
                        ),
                      ),
                    ),
                    if (_submitError != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      AppText(
                        _submitError!,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: l10n.actionSave,
                      icon: AppIcons.confirm,
                      isExpanded: true,
                      isLoading: _isSaving,
                      onPressed: _isLockedByHistory ? null : _save,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
