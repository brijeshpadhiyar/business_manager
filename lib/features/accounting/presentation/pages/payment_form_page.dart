import 'package:business_manager/core/config/app_logger.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/core/localization/domain_label_localizer.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/services/form_draft_service.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/accounting/domain/entities/accounting_entities.dart';
import 'package:business_manager/features/accounting/domain/repositories/accounting_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:business_manager/core/design_system/app_icons.dart';

/// Record Regular Payment, Advance Payment, or Advance Refund for a worker.
final class PaymentFormPage extends StatefulWidget {
  const PaymentFormPage({super.key, this.initialWorkerId});

  final String? initialWorkerId;

  @override
  State<PaymentFormPage> createState() => _PaymentFormPageState();
}

final class _PaymentFormPageState extends State<PaymentFormPage> {
  final _dirty = AppFormDirtyTracker();

  /// setState for a user edit: also marks the form as unsaved.
  void _edit(VoidCallback fn) {
    _dirty.markDirty();
    setState(fn);
  }

  final _formKey = GlobalKey<FormState>();
  final _workerFieldKey = GlobalKey<FormFieldState<String>>();
  final _amountFieldKey = GlobalKey<FormFieldState<String>>();
  final _refFieldKey = GlobalKey<FormFieldState<String>>();
  final _notesFieldKey = GlobalKey<FormFieldState<String>>();

  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  final _amountFocus = FocusNode();
  final _refFocus = FocusNode();
  final _notesFocus = FocusNode();

  final _repo = getIt<AccountingRepository>();
  final _clientRequestId = getIt<IdGenerator>().nextRequestId();

  List<WorkerFinancialSummary> _workers = const [];
  String? _selectedWorkerId;
  PaymentType _paymentType = PaymentType.regular;
  PaymentMode _paymentMode = PaymentMode.cash;
  int _transactionAtUtc = IstDateTimeHelper.nowUtcMillis();
  bool _loading = true;
  bool _saving = false;
  bool _submittedOnce = false;
  bool _draftRestored = false;
  String? _submitError;

  static const String _draftKey = 'payment_form';

  FormDraftService? get _drafts =>
      getIt.isRegistered<FormDraftService>() ? getIt<FormDraftService>() : null;

  @override
  void initState() {
    super.initState();
    _dirty.watch([_amountCtrl, _refCtrl, _notesCtrl]);
    _amountCtrl.addListener(_persistDraft);
    _refCtrl.addListener(_persistDraft);
    _notesCtrl.addListener(_persistDraft);
    _load();
  }

  void _persistDraft() {
    if (_loading || _saving) return;
    _drafts?.saveDraft(_draftKey, {
      'workerId': _selectedWorkerId,
      'amount': _amountCtrl.text,
      'ref': _refCtrl.text,
      'notes': _notesCtrl.text,
      'paymentType': _paymentType.dbValue,
      'paymentMode': _paymentMode.dbValue,
    });
  }

  Future<void> _clearDraft() async {
    final l10n = context.l10n;
    final ok = await AppConfirmChanges.show(
      context,
      title: l10n.confirmDiscardDraftTitle,
      message: l10n.confirmDiscardDraftMessage,
      confirmLabel: l10n.draftClearAction,
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    await _drafts?.clearDraft(_draftKey);
    if (!mounted) return;
    setState(() {
      _draftRestored = false;
      _amountCtrl.clear();
      _refCtrl.clear();
      _notesCtrl.clear();
    });
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_persistDraft);
    _refCtrl.removeListener(_persistDraft);
    _notesCtrl.removeListener(_persistDraft);
    _dirty.dispose();
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    _amountFocus.dispose();
    _refFocus.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final workers = await _repo.getAllWorkerSummaries();
    if (!mounted) return;
    final drafts = _drafts;
    final rememberedModeRaw = drafts?.lastPaymentMode;
    PaymentMode initialMode = PaymentMode.cash;
    if (rememberedModeRaw != null) {
      initialMode = PaymentMode.values.firstWhere(
        (m) => m.dbValue == rememberedModeRaw,
        orElse: () => PaymentMode.cash,
      );
    }

    final savedDraft = drafts?.readDraft(_draftKey);
    var restored = false;
    String? draftWorkerId;
    if (savedDraft != null) {
      final draftAmount = (savedDraft['amount'] as String?) ?? '';
      final draftRef = (savedDraft['ref'] as String?) ?? '';
      final draftNotes = (savedDraft['notes'] as String?) ?? '';
      if (draftAmount.isNotEmpty ||
          draftRef.isNotEmpty ||
          draftNotes.isNotEmpty) {
        _amountCtrl.text = draftAmount;
        _refCtrl.text = draftRef;
        _notesCtrl.text = draftNotes;
        final savedMode = savedDraft['paymentMode'] as String?;
        if (savedMode != null) {
          initialMode = PaymentMode.values.firstWhere(
            (m) => m.dbValue == savedMode,
            orElse: () => initialMode,
          );
        }
        draftWorkerId = savedDraft['workerId'] as String?;
        restored = true;
      }
    }

    setState(() {
      _workers = workers;
      _paymentMode = initialMode;
      _draftRestored = restored;
      final candidateWorker =
          widget.initialWorkerId ??
          (draftWorkerId != null &&
                  workers.any((w) => w.workerId == draftWorkerId)
              ? draftWorkerId
              : (workers.isNotEmpty ? workers.first.workerId : null));
      _selectedWorkerId = candidateWorker;
      _loading = false;
    });
  }

  int? _parsePaise(String text) {
    return AppValidators.parseRupeesToPaiseExact(text, allowZero: false).paise;
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_submittedOnce) {
      setState(() => _submittedOnce = true);
    }
    final valid = FormValidationHelper.validateAndFocusFirstInvalid(
      formKey: _formKey,
      orderedAnchors: [
        ValidatedFieldAnchor(fieldKey: _workerFieldKey),
        ValidatedFieldAnchor(
          fieldKey: _amountFieldKey,
          focusNode: _amountFocus,
        ),
        ValidatedFieldAnchor(fieldKey: _refFieldKey, focusNode: _refFocus),
        ValidatedFieldAnchor(fieldKey: _notesFieldKey, focusNode: _notesFocus),
      ],
    );
    if (!valid || _selectedWorkerId == null) return;
    final l10n = context.l10n;
    final paise = _parsePaise(_amountCtrl.text);
    if (paise == null) return;
    final workerName =
        _workers
            .where((w) => w.workerId == _selectedWorkerId)
            .firstOrNull
            ?.workerName ??
        '-';
    final warnings = <String>[
      if (_paymentType == PaymentType.advance)
        ..._workers
            .where(
              (w) =>
                  w.workerId == _selectedWorkerId &&
                  w.advanceCreditBalancePaise > 0,
            )
            .map(
              (w) => l10n.smartAdvanceCreditAlreadyWarning(
                MoneyFormatter.formatPaise(w.advanceCreditBalancePaise),
              ),
            ),
    ];
    final ok = await AppConfirmChanges.show(
      context,
      title: l10n.confirmPaymentTitle,
      warnings: warnings,
      rows: [
        ConfirmRow(l10n.workerNameLabel, workerName),
        ConfirmRow(
          l10n.accountingPaymentTypeLabel,
          DomainLabelLocalizer.paymentType(l10n, _paymentType),
        ),
        ConfirmRow(
          l10n.accountingAmountLabel,
          MoneyFormatter.formatPaise(paise),
        ),
        ConfirmRow(
          l10n.accountingPaymentModeLabel,
          DomainLabelLocalizer.paymentMode(l10n, _paymentMode),
        ),
        ConfirmRow(
          l10n.stockTransactionDateTimeLabel,
          IstDateTimeHelper.formatIstDateTime(
            _transactionAtUtc,
            locale: Localizations.localeOf(context).languageCode,
          ),
        ),
        if (_refCtrl.text.trim().isNotEmpty)
          ConfirmRow(l10n.accountingReferenceLabel, _refCtrl.text.trim()),
        if (_notesCtrl.text.trim().isNotEmpty)
          ConfirmRow(l10n.stockNotesLabel, _notesCtrl.text.trim()),
      ],
    );
    if (!ok || !mounted) return;

    setState(() {
      _saving = true;
      _submitError = null;
    });

    try {
      final savedPayment = await _repo.recordPayment(
        workerId: _selectedWorkerId!,
        paymentType: _paymentType,
        amountPaise: paise,
        paymentMode: _paymentMode,
        transactionAtUtcMillis: _transactionAtUtc,
        referenceNo: _refCtrl.text,
        notes: _notesCtrl.text,
        clientRequestId: _clientRequestId,
      );
      await _drafts?.setLastPaymentMode(_paymentMode.dbValue);
      await _drafts?.clearDraft(_draftKey);
      if (mounted) {
        final undoRepo = _repo;
        // The page pops below; report undo failures on the root navigator.
        final feedbackContext = Navigator.of(
          context,
          rootNavigator: true,
        ).context;
        AppFeedback.showSuccess(
          context,
          l10n.accountingPaymentSaved,
          duration: const Duration(seconds: 6),
          actionLabel: l10n.uxUndo,
          onAction: () async {
            if (!feedbackContext.mounted) return;
            final undo = await AppConfirmChanges.show(
              feedbackContext,
              title: l10n.confirmUndoPaymentTitle,
              rows: [
                ConfirmRow(l10n.workerNameLabel, workerName),
                ConfirmRow(
                  l10n.accountingAmountLabel,
                  MoneyFormatter.formatPaise(paise),
                ),
              ],
              confirmLabel: l10n.uxUndo,
              isDestructive: true,
            );
            if (!undo) return;
            try {
              await undoRepo.reversePayment(
                paymentId: savedPayment.id,
                reason: 'UNDO_IMMEDIATE',
                transactionAtUtcMillis: IstDateTimeHelper.nowUtcMillis(),
              );
            } catch (e) {
              getIt<AppLogger>().warning('Payment undo failed', error: e);
              if (feedbackContext.mounted) {
                AppFeedback.showError(
                  feedbackContext,
                  l10n.accountingUndoFailed,
                );
              }
            }
          },
        );
        context.pop(true);
      }
    } on DomainValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _submitError = ValidationLocalizer.localizeDomainException(l10n, e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _submitError = ValidationLocalizer.describeError(context.l10n, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_loading) {
      return AppScaffold(
        title: l10n.accountingRecordPaymentAction,
        body: const AppLoader(),
      );
    }
    if (_workers.isEmpty) {
      return AppScaffold(
        title: l10n.accountingRecordPaymentAction,
        body: AppEmptyState(
          icon: AppIcons.worker,
          title: l10n.workersEmptyTitle,
        ),
      );
    }

    final selectedWorker = _workers.firstWhere(
      (w) => w.workerId == _selectedWorkerId,
      orElse: () => _workers.first,
    );

    final enteredPaise = _parsePaise(_amountCtrl.text);
    final balanceAfterPaise =
        _paymentType == PaymentType.regular &&
            selectedWorker.outstandingPayablePaise > 0 &&
            enteredPaise != null
        ? (selectedWorker.outstandingPayablePaise - enteredPaise)
        : null;

    return AppUnsavedChangesGuard.tracked(
      tracker: _dirty,
      child: AppScaffold(
        title: l10n.accountingRecordPaymentAction,
        contentWidth: AppContentWidth.narrow,
        bottomAction: AppButton(
          label: l10n.actionSave,
          icon: AppIcons.confirm,
          isExpanded: true,
          isLoading: _saving,
          onPressed: _submit,
        ),
        body: Form(
          key: _formKey,
          autovalidateMode: _submittedOnce
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              if (_draftRestored) ...[
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: AppActionRow(
                    content: AppText(
                      l10n.draftRestoredBanner,
                      variant: AppTextVariant.bodySmall,
                    ),
                    actions: [
                      AppButton(
                        label: l10n.draftClearAction,
                        variant: AppButtonVariant.text,
                        onPressed: _clearDraft,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSelect<String>(
                      fieldKey: _workerFieldKey,
                      label: l10n.workerNameLabel,
                      value: _selectedWorkerId,
                      items: _workers.map((w) => w.workerId).toList(),
                      itemLabelBuilder: (id) => _workers
                          .firstWhere((w) => w.workerId == id)
                          .workerName,
                      itemSubtitleBuilder: (id) {
                        final w = _workers.firstWhere((w) => w.workerId == id);
                        if (w.outstandingPayablePaise > 0) {
                          return '${l10n.accountingOutstandingPayableLabel}: ${MoneyFormatter.formatPaise(w.outstandingPayablePaise)}';
                        }
                        if (w.advanceCreditBalancePaise > 0) {
                          return '${l10n.accountingAdvanceCreditLabel}: ${MoneyFormatter.formatPaise(w.advanceCreditBalancePaise)}';
                        }
                        return null;
                      },
                      validator: (v) =>
                          v == null ? l10n.validationRequired : null,
                      onChanged: (v) => _edit(() => _selectedWorkerId = v),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        AppStatusBadge(
                          label:
                              '${l10n.accountingOutstandingPayableLabel}: ${MoneyFormatter.formatPaise(selectedWorker.outstandingPayablePaise)}',
                          tone: selectedWorker.outstandingPayablePaise > 0
                              ? AppStatusTone.pending
                              : AppStatusTone.good,
                        ),
                        if (selectedWorker.advanceCreditBalancePaise > 0)
                          AppStatusBadge(
                            label:
                                '${l10n.accountingAdvanceCreditLabel}: ${MoneyFormatter.formatPaise(selectedWorker.advanceCreditBalancePaise)}',
                            tone: AppStatusTone.info,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppDropdown<PaymentType>(
                      label: l10n.accountingPaymentTypeLabel,
                      value: _paymentType,
                      items: const [
                        PaymentType.regular,
                        PaymentType.advance,
                        PaymentType.advanceRefund,
                      ],
                      itemLabelBuilder: (t) => switch (t) {
                        PaymentType.regular =>
                          l10n.accountingPaymentTypeRegular,
                        PaymentType.advance =>
                          l10n.accountingPaymentTypeAdvance,
                        PaymentType.advanceRefund =>
                          l10n.accountingPaymentTypeRefund,
                        PaymentType.reversal => l10n.stockTypeReversal,
                      },
                      onChanged: (v) {
                        _dirty.markDirty();
                        if (v != null) setState(() => _paymentType = v);
                      },
                    ),
                    if (_paymentType == PaymentType.advance &&
                        selectedWorker.advanceCreditBalancePaise > 0) ...[
                      const AppGap.xs(),
                      AppStatusBadge(
                        label: l10n.smartAdvanceCreditAlreadyWarning(
                          MoneyFormatter.formatPaise(
                            selectedWorker.advanceCreditBalancePaise,
                          ),
                        ),
                        tone: AppStatusTone.pending,
                        icon: AppIcons.warning,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: _amountFieldKey,
                      controller: _amountCtrl,
                      focusNode: _amountFocus,
                      label: l10n.accountingAmountLabel,
                      prefixIcon: AppIcons.rupee,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      onChanged: (_) {
                        setState(() {
                          if (_submitError != null) {
                            _submitError = null;
                          }
                        });
                      },
                      validator: ValidationLocalizer.wrap(
                        l10n,
                        (v) => AppValidators.amountValidator(v),
                      ),
                    ),
                    if (balanceAfterPaise != null) ...[
                      const AppGap.xs(),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppStatusBadge(
                          label:
                              '${l10n.paymentBalanceAfterLabel}: ${MoneyFormatter.formatPaise(balanceAfterPaise)}',
                          tone: balanceAfterPaise <= 0
                              ? AppStatusTone.good
                              : AppStatusTone.pending,
                        ),
                      ),
                    ],
                    if (_paymentType == PaymentType.regular &&
                        selectedWorker.outstandingPayablePaise > 0) ...[
                      const AppGap.xs(),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          AppChip.action(
                            icon: AppIcons.rupee,
                            label: l10n.accountingPayFullAction(
                              MoneyFormatter.formatPaise(
                                selectedWorker.outstandingPayablePaise,
                              ),
                            ),
                            onPressed: () => _edit(() {
                              _amountCtrl.text =
                                  MoneyFormatter.formatPaiseForInput(
                                    selectedWorker.outstandingPayablePaise,
                                  );
                              _submitError = null;
                            }),
                          ),
                          if (selectedWorker.outstandingPayablePaise >= 200)
                            AppChip.action(
                              label:
                                  '50% (${MoneyFormatter.formatPaise(selectedWorker.outstandingPayablePaise ~/ 2)})',
                              onPressed: () => _edit(() {
                                _amountCtrl.text =
                                    MoneyFormatter.formatPaiseForInput(
                                      selectedWorker.outstandingPayablePaise ~/
                                          2,
                                    );
                                _submitError = null;
                              }),
                            ),
                        ],
                      ),
                    ],
                    const AppGap.md(),
                    AppText(
                      l10n.accountingPaymentModeLabel,
                      variant: AppTextVariant.label,
                    ),
                    const AppGap.xs(),
                    AppChipGroup<PaymentMode>(
                      scrollable: true,
                      items: PaymentMode.values,
                      value: _paymentMode,
                      itemLabelBuilder: (m) => switch (m) {
                        PaymentMode.cash => l10n.accountingModeCash,
                        PaymentMode.upi => l10n.accountingModeUpi,
                        PaymentMode.bankTransfer => l10n.accountingModeBank,
                        PaymentMode.cheque => l10n.accountingModeCheque,
                        PaymentMode.other => l10n.accountingModeOther,
                      },
                      onChanged: (v) {
                        _dirty.markDirty();
                        setState(() => _paymentMode = v);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppDatePicker(
                      label: l10n.stockTransactionDateTimeLabel,
                      selectedUtcMillis: _transactionAtUtc,
                      includeTime: true,
                      onDateSelectedUtcMillis: (utc) =>
                          _edit(() => _transactionAtUtc = utc),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: _refFieldKey,
                      controller: _refCtrl,
                      focusNode: _refFocus,
                      label: l10n.accountingReferenceLabel,
                      prefixIcon: AppIcons.receipt,
                      textInputAction: TextInputAction.next,
                      maxLength: ValidationLimits.maxShortNameLength,
                      validator: ValidationLocalizer.wrap(
                        l10n,
                        (v) => AppValidators.maxLengthValidator(
                          v,
                          maxLength: ValidationLimits.maxShortNameLength,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: _notesFieldKey,
                      controller: _notesCtrl,
                      focusNode: _notesFocus,
                      label: l10n.stockNotesLabel,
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
                      const AppGap.sm(),
                      AppText(
                        _submitError!,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ],
                  ],
                ),
              ),
              const AppGap.xl(),
            ],
          ),
        ),
      ),
    );
  }
}
