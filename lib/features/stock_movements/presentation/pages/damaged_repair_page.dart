import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/error/exceptions.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/ist_datetime_helper.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/stock_movements/domain/entities/stock_movement_entities.dart';
import 'package:business_manager/features/stock_movements/domain/repositories/stock_movement_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:business_manager/core/design_system/app_icons.dart';

/// Audited Damaged-to-Good repair adjustment screen.
final class DamagedRepairPage extends StatefulWidget {
  const DamagedRepairPage({super.key});

  @override
  State<DamagedRepairPage> createState() => _DamagedRepairPageState();
}

final class _DamagedRepairPageState extends State<DamagedRepairPage> {
  final _formKey = GlobalKey<FormState>();
  final _qtyFieldKey = GlobalKey<FormFieldState<String>>();
  final _reasonFieldKey = GlobalKey<FormFieldState<String>>();
  final _notesFieldKey = GlobalKey<FormFieldState<String>>();

  final _qtyCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  final _qtyFocus = FocusNode();
  final _reasonFocus = FocusNode();
  final _notesFocus = FocusNode();

  late final _dirty = AppFormDirtyTracker()
    ..watch([_qtyCtrl, _reasonCtrl, _notesCtrl]);

  final _repo = getIt<StockMovementRepository>();
  final _clientRequestId = getIt<IdGenerator>().nextRequestId();

  List<DesignColourStockBalance> _damagedBalances = const [];
  String? _selectedColourId;
  int _transactionAtUtc = IstDateTimeHelper.nowUtcMillis();
  bool _loading = true;
  bool _saving = false;
  bool _submittedOnce = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    // The tracker unhooks its controller listeners, so it goes first.
    _dirty.dispose();
    _qtyCtrl.dispose();
    _reasonCtrl.dispose();
    _notesCtrl.dispose();
    _qtyFocus.dispose();
    _reasonFocus.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await _repo.getAllDesignColourBalances(onlyWithDamaged: true);
    final sorted = List<DesignColourStockBalance>.from(items)
      ..sort(
        (a, b) => (b.damagedBucket * b.unitPricePaise).compareTo(
          a.damagedBucket * a.unitPricePaise,
        ),
      );
    if (!mounted) return;
    setState(() {
      _damagedBalances = sorted;
      _selectedColourId = sorted.isNotEmpty
          ? sorted.first.designColourId
          : null;
      _loading = false;
    });
  }

  Future<void> _submit() async {
    if (_saving || _selectedColourId == null) return;
    if (!_submittedOnce) {
      setState(() => _submittedOnce = true);
    }
    final valid = FormValidationHelper.validateAndFocusFirstInvalid(
      formKey: _formKey,
      orderedAnchors: [
        ValidatedFieldAnchor(fieldKey: _qtyFieldKey, focusNode: _qtyFocus),
        ValidatedFieldAnchor(
          fieldKey: _reasonFieldKey,
          focusNode: _reasonFocus,
        ),
        ValidatedFieldAnchor(fieldKey: _notesFieldKey, focusNode: _notesFocus),
      ],
    );
    if (!valid) return;
    final l10n = context.l10n;
    final qty = AppValidators.parseQuantityExact(_qtyCtrl.text).value;
    if (qty == null) return;
    final colour = _damagedBalances
        .where((b) => b.designColourId == _selectedColourId)
        .firstOrNull;
    final ok = await AppConfirmChanges.show(
      context,
      title: l10n.confirmRepairTitle,
      rows: [
        if (colour != null)
          ConfirmRow(
            l10n.stockSelectColourLabel,
            '${colour.lotNumber} • ${colour.designName} • ${colour.colourName}',
          ),
        ConfirmRow(l10n.stockRepairQuantityLabel, '$qty'),
        ConfirmRow(l10n.stockRepairReasonLabel, _reasonCtrl.text.trim()),
        ConfirmRow(
          l10n.stockTransactionDateTimeLabel,
          IstDateTimeHelper.formatIstDateTime(
            _transactionAtUtc,
            locale: Localizations.localeOf(context).languageCode,
          ),
        ),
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
      await _repo.recordDamagedToGoodAdjustment(
        designColourId: _selectedColourId!,
        quantity: qty,
        reason: _reasonCtrl.text,
        transactionAtUtcMillis: _transactionAtUtc,
        notes: _notesCtrl.text,
        clientRequestId: _clientRequestId,
      );
      if (mounted) {
        _dirty.reset();
        AppFeedback.showSuccess(context, l10n.stockRepairSuccess);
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
        title: l10n.stockRepairHeading,
        body: const AppLoader(),
      );
    }
    if (_damagedBalances.isEmpty) {
      return AppScaffold(
        title: l10n.stockRepairHeading,
        body: AppEmptyState(
          icon: AppIcons.qcPassed,
          title: l10n.stockNoDamagedAvailable,
        ),
      );
    }

    final selected = _damagedBalances.firstWhere(
      (b) => b.designColourId == _selectedColourId,
    );

    return AppUnsavedChangesGuard.tracked(
      tracker: _dirty,
      child: AppScaffold(
        title: l10n.stockRepairHeading,
        actions: [
          AppIconButton(
            icon: AppIcons.qcInspect,
            tooltip: l10n.navInspectionQueue,
            onPressed: () => context.push(RoutePaths.inspectionQueue),
          ),
        ],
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
                    AppSelect<String>(
                      label: l10n.stockSelectColourLabel,
                      value: _selectedColourId,
                      items: _damagedBalances
                          .map((b) => b.designColourId)
                          .toList(),
                      itemLabelBuilder: (id) {
                        final b = _damagedBalances.firstWhere(
                          (e) => e.designColourId == id,
                        );
                        return '${b.lotNumber} • ${b.designName} • ${b.colourName} (${b.damagedBucket} ${l10n.stockDamagedBucketLabel})';
                      },
                      onChanged: (v) {
                        _dirty.markDirty();
                        setState(() => _selectedColourId = v);
                      },
                    ),
                    if (selected.unitPricePaise > 0) ...[
                      const AppGap.sm(),
                      AppStatusBadge(
                        label: l10n.smartRecoverableValueLabel(
                          MoneyFormatter.formatPaise(
                            selected.damagedBucket * selected.unitPricePaise,
                          ),
                        ),
                        tone: AppStatusTone.info,
                        icon: AppIcons.spotlight,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    AppDatePicker(
                      label: l10n.stockTransactionDateTimeLabel,
                      selectedUtcMillis: _transactionAtUtc,
                      includeTime: true,
                      onDateSelectedUtcMillis: (utc) => setState(() {
                        _dirty.markDirty();
                        _transactionAtUtc = utc;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppQuantityField(
                      fieldKey: _qtyFieldKey,
                      controller: _qtyCtrl,
                      focusNode: _qtyFocus,
                      label: l10n.stockRepairQuantityLabel,
                      minValue: 1,
                      maxValue: selected.damagedBucket,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) {
                        if (_submitError != null) {
                          setState(() => _submitError = null);
                        }
                      },
                      validator: (v) {
                        final parsed = AppValidators.parseQuantityExact(v);
                        if (!parsed.validation.isValid) {
                          return parsed.validation.code ==
                                  ValidationErrorCode.valueTooLarge
                              ? l10n.validationValueTooLarge
                              : l10n.stockInvalidQtyError;
                        }
                        if (parsed.value! > selected.damagedBucket) {
                          return l10n.stockRepairExceedsDamagedError;
                        }
                        return null;
                      },
                    ),
                    if (selected.damagedBucket > 1) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          AppChip.action(
                            avatar: const Icon(AppIcons.doneAll, size: 16),
                            label:
                                '${l10n.stockFillAllRemaining} (${selected.damagedBucket})',
                            onPressed: () {
                              _dirty.markDirty();
                              setState(() {
                                _qtyCtrl.text = '${selected.damagedBucket}';
                                _submitError = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: _reasonFieldKey,
                      controller: _reasonCtrl,
                      focusNode: _reasonFocus,
                      label: l10n.stockRepairReasonLabel,
                      maxLines: 2,
                      maxLength: ValidationLimits.maxNotesLength,
                      validator: ValidationLocalizer.wrap(
                        l10n,
                        (v) => AppValidators.nameValidator(
                          v,
                          maxLength: ValidationLimits.maxNotesLength,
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
                      isLoading: _saving,
                      onPressed: _submit,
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
