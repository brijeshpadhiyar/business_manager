import 'package:business_manager/core/router/route_settle.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/app_date_time_formatter.dart';
import 'package:business_manager/core/utils/id_generator.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/production_history/domain/entities/production_history_entities.dart';
import 'package:business_manager/features/production_history/presentation/bloc/inspection_queue_cubit.dart';
import 'package:business_manager/features/production_history/presentation/bloc/production_history_dashboard_cubit.dart';
import 'package:business_manager/features/security/presentation/widgets/security_reauth_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:business_manager/core/design_system/app_icons.dart';

/// Screen 9: QC Inspection Queue & Rejection Repair / Re-Approval Management.
///
/// Enforces:
/// - Rule 1: Earnings strictly `AcceptedQty × HistoricalLockedRate`.
/// - Rule 3: Rejected pieces generate ₹0; repair -> reinspection -> immutable
///   re-approval credits original worker (or zero for in-house repair) without
///   allowing duplicate approvals.
/// - Rule 6: PIN / Biometric authorization via `SecurityReauthDialog` before
///   approving quantities and generating earnings.
final class InspectionQueuePage extends StatelessWidget {
  const InspectionQueuePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<InspectionQueueCubit>(
      create: (_) => getIt<InspectionQueueCubit>()..load(),
      child: const _InspectionQueueView(),
    );
  }
}

final class _InspectionQueueView extends StatefulWidget {
  const _InspectionQueueView();

  @override
  State<_InspectionQueueView> createState() => _InspectionQueueViewState();
}

final class _InspectionQueueViewState extends State<_InspectionQueueView> {
  int _tabIndex = 0;

  Future<void> _showInspectReturnSheet(
    BuildContext context,
    PendingReturnView item,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<InspectionQueueCubit>();
    final idGen = getIt<IdGenerator>();
    final reqId = idGen.nextRequestId();
    final accCtrl = TextEditingController(
      text: '${item.remainingPendingInspectionQty}',
    );
    final rejCtrl = TextEditingController(text: '0');
    final reasonCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final sheetFormKey = GlobalKey<FormState>();
    bool accManuallyEdited = false;
    bool submitted = false;
    String? error;
    bool saving = false;

    try {
      await AppBottomSheet.show<void>(
        context,
        title: l10n.prodHistoryApproveAction,
        builder: (sheetCtx) => StatefulBuilder(
          builder: (ctx, setSheetState) {
            final acc = int.tryParse(accCtrl.text.trim()) ?? 0;
            final rej = int.tryParse(rejCtrl.text.trim()) ?? 0;
            final maxPending = item.remainingPendingInspectionQty;
            final previewEarn = acc * item.lockedRatePaise;
            return SingleChildScrollView(
              child: Form(
                key: sheetFormKey,
                autovalidateMode: submitted
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText(
                      '${item.lotNumber} • ${item.designName} • ${item.colourName}',
                      fontWeight: FontWeight.w700,
                    ),
                    AppText(
                      '${item.workerName} • ${item.processName} • Pending QC: $maxPending pcs @ ${MoneyFormatter.formatPaise(item.lockedRatePaise)}/pc',
                      variant: AppTextVariant.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        AppChip.action(
                          avatar: const Icon(AppIcons.doneAll, size: 16),
                          label: '${l10n.stockFillAllRemaining} ($maxPending)',
                          onPressed: () {
                            setSheetState(() {
                              accManuallyEdited = false;
                              accCtrl.text = '$maxPending';
                              rejCtrl.text = '0';
                              error = null;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppQuantityField(
                      controller: accCtrl,
                      minValue: 0,
                      maxValue: (maxPending - rej).clamp(0, maxPending),
                      textInputAction: TextInputAction.next,
                      validator: ValidationLocalizer.wrap(
                        context.l10n,
                        (v) => AppValidators.nonNegativeQuantityValidator(
                          v,
                          isRequired: true,
                        ),
                      ),
                      label: l10n.prodHistoryTotalAccepted,
                      onChanged: (_) => setSheetState(() {
                        accManuallyEdited = true;
                        error = null;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppQuantityField(
                      controller: rejCtrl,
                      minValue: 0,
                      maxValue: maxPending,
                      textInputAction: rej > 0
                          ? TextInputAction.next
                          : TextInputAction.done,
                      validator: ValidationLocalizer.wrap(
                        context.l10n,
                        (v) => AppValidators.nonNegativeQuantityValidator(v),
                      ),
                      label: l10n.prodHistoryTotalRejected,
                      onChanged: (v) => setSheetState(() {
                        final nextRej = int.tryParse(v.trim()) ?? 0;
                        if (!accManuallyEdited) {
                          accCtrl.text =
                              '${(maxPending - nextRej).clamp(0, maxPending)}';
                        }
                        error = null;
                      }),
                    ),
                    if (rej > 0) ...[
                      const SizedBox(height: AppSpacing.sm),
                      AppTextField(
                        controller: reasonCtrl,
                        validator: ValidationLocalizer.wrap(
                          context.l10n,
                          (v) => AppValidators.requiredValidator(v),
                        ),
                        label: l10n.stockSettlementReasonLabel,
                        maxLines: 2,
                        onChanged: (_) => setSheetState(() => error = null),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: notesCtrl,
                      label: l10n.stockNotesLabel,
                      maxLines: 2,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppStatusBadge(
                      label:
                          'Earnings generated: ${MoneyFormatter.formatPaise(previewEarn)} (Rejected earns ₹0)',
                      tone: AppStatusTone.good,
                    ),
                    if (error != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      AppText(error!, color: Theme.of(ctx).colorScheme.error),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: l10n.prodHistoryApproveAction,
                      icon: AppIcons.qcPassed,
                      isExpanded: true,
                      isLoading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              if (!submitted) {
                                setSheetState(() => submitted = true);
                              }
                              if (!(sheetFormKey.currentState?.validate() ??
                                  false)) {
                                return;
                              }
                              if (acc + rej <= 0) {
                                setSheetState(
                                  () => error = l10n.stockSettlementEmptyError,
                                );
                                return;
                              }
                              if (acc + rej > maxPending) {
                                setSheetState(
                                  () => error =
                                      l10n.validationExceedsPendingInspection,
                                );
                                return;
                              }
                              if (rej > 0 && reasonCtrl.text.trim().isEmpty) {
                                setSheetState(
                                  () => error =
                                      l10n.stockSettlementReasonRequiredError,
                                );
                                return;
                              }
                            final ok = await AppConfirmChanges.show(
                              ctx,
                              title: l10n.confirmQcTitle,
                              confirmLabel: l10n.prodHistoryApproveAction,
                              rows: [
                                ConfirmRow(
                                  l10n.lotLabelShort,
                                  '${item.lotNumber} • ${item.designName} • ${item.colourName}',
                                ),
                                ConfirmRow(
                                  l10n.workerNameLabel,
                                  '${item.workerName} • ${item.processName}',
                                ),
                                ConfirmRow(
                                  l10n.prodHistoryTotalAccepted,
                                  '$acc',
                                ),
                                ConfirmRow(
                                  l10n.prodHistoryTotalRejected,
                                  '$rej',
                                ),
                                if (rej > 0)
                                  ConfirmRow(
                                    l10n.stockSettlementReasonLabel,
                                    reasonCtrl.text.trim(),
                                  ),
                                ConfirmRow(
                                  l10n.stockConsequenceLabourEarned,
                                  MoneyFormatter.formatPaise(previewEarn),
                                ),
                              ],
                            );
                            if (!ok || !sheetCtx.mounted) return;

                            final auth =
                                await SecurityReauthDialog.verifyForApproval(
                                  context,
                                  title: l10n.prodHistoryApprovalAuthTitle,
                                  subtitle:
                                      l10n.prodHistoryApprovalAuthSubtitle,
                                );
                            if (!auth.approved || !sheetCtx.mounted) return;

                            setSheetState(() => saving = true);
                            final err = await cubit.approveReturn(
                              productionReturnId: item.productionReturn.id,
                              acceptedQuantity: acc,
                              rejectedQuantity: rej,
                              rejectionReason: reasonCtrl.text,
                              notes: notesCtrl.text,
                              authorizedViaPin: auth.authorizedViaPin,
                              clientRequestId: reqId,
                            );
                            if (err != null) {
                              if (sheetCtx.mounted) {
                                setSheetState(() {
                                  saving = false;
                                  error =
                                      ValidationLocalizer.localizeDomainCode(
                                        l10n,
                                        err,
                                        fallback: err,
                                      );
                                });
                              }
                            } else if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                              if (context.mounted) {
                                AppFeedback.showSuccess(
                                  context,
                                  'Approved $acc pcs • Rejected $rej pcs.',
                                );
                              }
                            }
                          },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    } finally {
      accCtrl.dispose();
      rejCtrl.dispose();
      reasonCtrl.dispose();
      notesCtrl.dispose();
    }
  }

  Future<void> _showLogRepairSheet(
    BuildContext context,
    RejectionRecordView rej,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<InspectionQueueCubit>();
    final reqId = getIt<IdGenerator>().nextRequestId();
    final qtyCtrl = TextEditingController(text: '${rej.openUnrepairedQty}');
    final notesCtrl = TextEditingController();
    var source = RepairSource.originalWorker;
    String? error;
    bool saving = false;

    try {
      await AppBottomSheet.show<void>(
        context,
        title: l10n.prodHistoryRecordRepairAction,
        builder: (sheetCtx) => StatefulBuilder(
          builder: (ctx, setSheetState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(
                  '${rej.lotNumber} • ${rej.processName} • ${rej.workerName}',
                  fontWeight: FontWeight.w700,
                ),
                AppText(
                  'Open rejected: ${rej.openUnrepairedQty} pcs • Reason: ${rej.record.rejectionReason}',
                  variant: AppTextVariant.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: qtyCtrl,
                  validator: ValidationLocalizer.wrap(
                    context.l10n,
                    (v) => AppValidators.quantityValidator(v),
                  ),
                  label: l10n.stockRepairQuantityLabel,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: AppSpacing.sm),
                AppRadio<RepairSource>(
                  groupValue: source,
                  onChanged: (v) {
                    if (v != null) setSheetState(() => source = v);
                  },
                  options: [
                    AppRadioOption(
                      value: RepairSource.originalWorker,
                      label: l10n.prodHistoryRepairSourceOriginal,
                    ),
                    AppRadioOption(
                      value: RepairSource.inHouse,
                      label: l10n.prodHistoryRepairSourceInHouse,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  controller: notesCtrl,
                  label: l10n.stockNotesLabel,
                  maxLines: 2,
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  AppText(error!, color: Theme.of(ctx).colorScheme.error),
                ],
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: l10n.prodHistoryRecordRepairAction,
                  icon: AppIcons.repair,
                  isExpanded: true,
                  isLoading: saving,
                  onPressed: saving
                      ? null
                      : () async {
                          final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                          if (qty <= 0 || qty > rej.openUnrepairedQty) {
                            setSheetState(
                              () => error = l10n.validationExceedsRejectedQty,
                            );
                            return;
                          }
                          final ok = await AppConfirmChanges.show(
                            ctx,
                            title: l10n.prodHistoryRecordRepairAction,
                            rows: [
                              ConfirmRow(
                                l10n.lotLabelShort,
                                '${rej.lotNumber} • ${rej.processName} • ${rej.workerName}',
                              ),
                              ConfirmRow(l10n.stockRepairQuantityLabel, '$qty'),
                              ConfirmRow(
                                l10n.confirmFieldRepairSource,
                                source == RepairSource.originalWorker
                                    ? l10n.prodHistoryRepairSourceOriginal
                                    : l10n.prodHistoryRepairSourceInHouse,
                              ),
                              if (notesCtrl.text.trim().isNotEmpty)
                                ConfirmRow(
                                  l10n.stockNotesLabel,
                                  notesCtrl.text.trim(),
                                ),
                            ],
                          );
                          if (!ok || !sheetCtx.mounted) return;
                          setSheetState(() => saving = true);
                          final err = await cubit.recordRepair(
                            rejectionRecordId: rej.record.id,
                            repairedQuantity: qty,
                            repairSource: source,
                            notes: notesCtrl.text,
                            clientRequestId: reqId,
                          );
                          if (err != null) {
                            if (sheetCtx.mounted) {
                              setSheetState(() {
                                saving = false;
                                error = ValidationLocalizer.localizeDomainCode(
                                  l10n,
                                  err,
                                  fallback: err,
                                );
                              });
                            }
                          } else if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                            if (context.mounted) {
                              AppFeedback.showSuccess(
                                context,
                                'Logged repair for $qty pcs — awaiting QC Re-Inspection.',
                              );
                            }
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      qtyCtrl.dispose();
      notesCtrl.dispose();
    }
  }

  Future<void> _showReinspectSheet(
    BuildContext context,
    RejectionRecordView rej,
    RejectionRepairView repairView,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<InspectionQueueCubit>();
    final reqId = getIt<IdGenerator>().nextRequestId();
    final accCtrl = TextEditingController(
      text: '${repairView.pendingReinspectionQty}',
    );
    final rejAgainCtrl = TextEditingController(text: '0');
    final reasonCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String? error;
    bool saving = false;
    final creditWorker =
        repairView.repair.repairSource == RepairSource.originalWorker;

    try {
      await AppBottomSheet.show<void>(
        context,
        title: l10n.prodHistoryReinspectAction,
        builder: (sheetCtx) => StatefulBuilder(
          builder: (ctx, setSheetState) {
            final acc = int.tryParse(accCtrl.text.trim()) ?? 0;
            final rejAgain = int.tryParse(rejAgainCtrl.text.trim()) ?? 0;
            final earnPreview = creditWorker ? acc * rej.lockedRatePaise : 0;
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText(
                    '${rej.lotNumber} • ${rej.processName} • ${rej.workerName}',
                    fontWeight: FontWeight.w700,
                  ),
                  AppText(
                    'Pending Re-Inspection: ${repairView.pendingReinspectionQty} pcs • Locked Rate: ${MoneyFormatter.formatPaise(rej.lockedRatePaise)}/pc',
                    variant: AppTextVariant.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: accCtrl,
                    validator: ValidationLocalizer.wrap(
                      context.l10n,
                      (v) => AppValidators.nonNegativeQuantityValidator(
                        v,
                        isRequired: true,
                      ),
                    ),
                    label: l10n.prodHistoryTotalAccepted,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setSheetState(() => error = null),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: rejAgainCtrl,
                    validator: ValidationLocalizer.wrap(
                      context.l10n,
                      (v) => AppValidators.nonNegativeQuantityValidator(v),
                    ),
                    label: context.l10n.inspectionStillDefectiveLabel,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setSheetState(() => error = null),
                  ),
                  if (rejAgain > 0) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: reasonCtrl,
                      validator: ValidationLocalizer.wrap(
                        context.l10n,
                        (v) => AppValidators.requiredValidator(v),
                      ),
                      label: l10n.stockSettlementReasonLabel,
                      maxLines: 2,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: notesCtrl,
                    label: l10n.stockNotesLabel,
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppStatusBadge(
                    label: creditWorker
                        ? 'Worker earning generated: ${MoneyFormatter.formatPaise(earnPreview)}'
                        : 'In-House Repair: ₹0 worker earning',
                    tone: creditWorker
                        ? AppStatusTone.good
                        : AppStatusTone.info,
                  ),
                  if (error != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    AppText(error!, color: Theme.of(ctx).colorScheme.error),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: l10n.prodHistoryReinspectAction,
                    icon: AppIcons.qcPassed,
                    isExpanded: true,
                    isLoading: saving,
                    onPressed: saving
                        ? null
                        : () async {
                            if (acc + rejAgain <= 0 ||
                                acc + rejAgain >
                                    repairView.pendingReinspectionQty) {
                              setSheetState(
                                () => error = l10n.validationExceedsRepairedQty,
                              );
                              return;
                            }
                            if (rejAgain > 0 &&
                                reasonCtrl.text.trim().isEmpty) {
                              setSheetState(
                                () => error =
                                    l10n.stockSettlementReasonRequiredError,
                              );
                              return;
                            }
                            final ok = await AppConfirmChanges.show(
                              ctx,
                              title: l10n.confirmQcTitle,
                              confirmLabel: l10n.prodHistoryReinspectAction,
                              rows: [
                                ConfirmRow(
                                  l10n.lotLabelShort,
                                  '${rej.lotNumber} • ${rej.processName} • ${rej.workerName}',
                                ),
                                ConfirmRow(
                                  l10n.prodHistoryTotalAccepted,
                                  '$acc',
                                ),
                                ConfirmRow(
                                  l10n.inspectionStillDefectiveLabel,
                                  '$rejAgain',
                                ),
                                if (rejAgain > 0)
                                  ConfirmRow(
                                    l10n.stockSettlementReasonLabel,
                                    reasonCtrl.text.trim(),
                                  ),
                                ConfirmRow(
                                  l10n.stockConsequenceLabourEarned,
                                  MoneyFormatter.formatPaise(earnPreview),
                                ),
                              ],
                            );
                            if (!ok || !sheetCtx.mounted) return;
                            final auth =
                                await SecurityReauthDialog.verifyForApproval(
                                  context,
                                  title: l10n.prodHistoryApprovalAuthTitle,
                                  subtitle:
                                      l10n.prodHistoryApprovalAuthSubtitle,
                                );
                            if (!auth.approved || !sheetCtx.mounted) return;

                            setSheetState(() => saving = true);
                            final err = await cubit.approveReinspection(
                              rejectionRepairId: repairView.repair.id,
                              acceptedQuantity: acc,
                              rejectedAgainQuantity: rejAgain,
                              rejectionReason: reasonCtrl.text,
                              notes: notesCtrl.text,
                              authorizedViaPin: auth.authorizedViaPin,
                              clientRequestId: reqId,
                            );
                            if (err != null) {
                              if (sheetCtx.mounted) {
                                setSheetState(() {
                                  saving = false;
                                  error =
                                      ValidationLocalizer.localizeDomainCode(
                                        l10n,
                                        err,
                                        fallback: err,
                                      );
                                });
                              }
                            } else if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                              if (context.mounted) {
                                AppFeedback.showSuccess(
                                  context,
                                  'Re-approved $acc pcs successfully.',
                                );
                              }
                            }
                          },
                  ),
                ],
              ),
            );
          },
        ),
      );
    } finally {
      accCtrl.dispose();
      rejAgainCtrl.dispose();
      reasonCtrl.dispose();
      notesCtrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;

    return BlocBuilder<InspectionQueueCubit, InspectionQueueState>(
      builder: (context, state) {
        final cubit = context.read<InspectionQueueCubit>();
        final d = context.density;
        final isInitialLoading =
            (state.status == ProductionHistoryLoadStatus.initial ||
                state.status == ProductionHistoryLoadStatus.loading) &&
            state.pendingReturns.isEmpty &&
            state.rejections.isEmpty;

        return AppScaffold(
          scrollMode: AppScrollMode.collapsible,
          contentWidth: AppContentWidth.wide,
          onRefresh: () => cubit.load(),
          header: AppCollapsibleHeader(
            title: l10n.prodHistoryInspectionQueueTitle,
            expandedHeight: 164,
            actions: [
              AppIconButton(
                icon: AppIcons.receiveReturn,
                tooltip: l10n.stockReturnAction,
                onPressed: () async {
                  await pushThenSettle(context, RoutePaths.stockReturnPicker);
                  if (context.mounted) await cubit.load();
                },
              ),
              AppIconButton(
                icon: AppIcons.refresh,
                tooltip: l10n.actionRetry,
                onPressed: () => cubit.load(),
              ),
            ],
            summary: AppSummaryStrip(
              metrics: [
                AppSummaryMetric(
                  label: l10n.prodHistoryTabPendingInspection,
                  value: '${state.pendingReturns.length}',
                  tone: state.pendingReturns.isNotEmpty
                      ? AppStatusTone.pending
                      : AppStatusTone.good,
                  icon: AppIcons.qcInspect,
                ),
                AppSummaryMetric(
                  label: l10n.prodHistoryTabRejections,
                  value: '${state.rejections.length}',
                  tone: state.rejections.isNotEmpty
                      ? AppStatusTone.damaged
                      : AppStatusTone.neutral,
                  icon: AppIcons.damaged,
                ),
              ],
            ),
          ),
          pinnedHeaderHeight: 60,
          pinnedHeader: Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  AppChip(
                    label:
                        '${l10n.prodHistoryTabPendingInspection} (${state.pendingReturns.length})',
                    selected: _tabIndex == 0,
                    onSelected: (_) => setState(() => _tabIndex = 0),
                  ),
                  const AppGap.hSm(),
                  AppChip(
                    label:
                        '${l10n.prodHistoryTabRejections} (${state.rejections.length})',
                    selected: _tabIndex == 1,
                    onSelected: (_) => setState(() => _tabIndex = 1),
                  ),
                ],
              ),
            ),
          ),
          slivers: [
            if (isInitialLoading)
              SliverPadding(
                padding: d.screenAll,
                sliver: const SliverToBoxAdapter(
                  child: AppSkeletonList(itemCount: 4),
                ),
              )
            else if (state.status == ProductionHistoryLoadStatus.error)
              SliverPadding(
                padding: d.screenAll,
                sliver: SliverToBoxAdapter(
                  child: AppErrorView(
                    title: l10n.errorUnexpected,
                    message: state.errorMessage,
                    retryLabel: l10n.actionRetry,
                    onRetry: () => cubit.load(),
                  ),
                ),
              )
            else if (_tabIndex == 0)
              ..._buildPendingReturnsSlivers(context, state, localeCode)
            else
              SliverPadding(
                padding: d.screenAll,
                sliver: SliverToBoxAdapter(
                  child: _buildRejectionsContent(context, state, localeCode),
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _buildPendingReturnsSlivers(
    BuildContext context,
    InspectionQueueState state,
    String localeCode,
  ) {
    final l10n = context.l10n;
    final d = context.density;
    if (state.pendingReturns.isEmpty) {
      return [
        SliverPadding(
          padding: d.screenAll,
          sliver: SliverToBoxAdapter(
            child: AppEmptyState(
              icon: AppIcons.qcPassed,
              title: l10n.inspectionQueueEmptyTitle,
              subtitle: l10n.inspectionQueueEmptySubtitle,
              actionLabel: l10n.stockReturnAction,
              onAction: () => context.push(RoutePaths.stockReturnPicker),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: d.screenAll,
        sliver: SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(bottom: d.sm),
            child: AppStatusBadge(
              label: l10n.smartQcRiskSortedHint,
              tone: AppStatusTone.info,
              icon: AppIcons.spotlight,
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: d.lg),
        sliver: SliverList.separated(
          itemCount: state.pendingReturns.length,
          separatorBuilder: (_, _) => const AppGap.sm(),
          itemBuilder: (ctx, i) {
            final item = state.pendingReturns[i];
            return AppCard.listItem(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppActionRow(
                    content: AppText(
                      '${item.workerName} • ${item.processName}',
                      fontWeight: FontWeight.w700,
                    ),
                    actions: [
                      AppStatusBadge(
                        label:
                            '${item.remainingPendingInspectionQty} ${l10n.piecesUnit}',
                        tone: AppStatusTone.pending,
                      ),
                    ],
                  ),
                  const AppGap.xxs(),
                  AppText(
                    '${item.lotNumber} • ${item.designName} • ${item.colourName}',
                    variant: AppTextVariant.bodySmall,
                  ),
                  AppText(
                    '${l10n.stockGoodReturnedLabel}: ${item.productionReturn.returnedQuantity} • ${MoneyFormatter.formatPaise(item.lockedRatePaise)}/pc • ${AppDateTimeFormatter.formatDateTime(item.productionReturn.transactionAt, locale: localeCode)}',
                    variant: AppTextVariant.bodySmall,
                  ),
                  const AppGap.sm(),
                  AppActionRow(
                    content: AppButton(
                      label: l10n.prodHistoryApproveAction,
                      icon: AppIcons.qcInspect,
                      onPressed: () => _showInspectReturnSheet(context, item),
                    ),
                    actions: [
                      AppActionOverflowMenu(
                        items: [
                          AppOverflowMenuItem(
                            id: 'lot',
                            label: l10n.prodHistoryOpenLot,
                            icon: AppIcons.lot,
                          ),
                          AppOverflowMenuItem(
                            id: 'worker',
                            label: l10n.prodHistoryOpenWorker,
                            icon: AppIcons.worker,
                          ),
                        ],
                        onSelected: (id) {
                          if (id == 'lot') {
                            context.push(
                              RoutePaths.lotHistory(
                                item.productionReturn.lotId,
                              ),
                            );
                          } else if (id == 'worker') {
                            context.push(
                              RoutePaths.workerDetail(
                                item.productionReturn.memberId,
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ];
  }

  Widget _buildRejectionsContent(
    BuildContext context,
    InspectionQueueState state,
    String localeCode,
  ) {
    final l10n = context.l10n;
    final cubit = context.read<InspectionQueueCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AppChip.filter(
            label: l10n.prodHistoryOnlyPending,
            selected: state.showOnlyOpenRejections,
            onSelected: (v) => cubit.load(onlyOpenRejections: v),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.rejections.isEmpty)
          AppEmptyState(
            icon: AppIcons.qcPassed,
            title: l10n.stockNoDamagedAvailable,
          )
        else
          AppLazySection(
            key: const ValueKey('state.rejections'),
            initialCount: 15,
            items: state.rejections,
            itemBuilder: (context, rej, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard.listItem(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppActionRow(
                        content: AppText(
                          '${rej.lotNumber} • ${rej.processName} • ${rej.workerName}',
                          fontWeight: FontWeight.w700,
                        ),
                        actions: [
                          AppStatusBadge(
                            label: rej.record.status.dbValue,
                            tone: rej.openUnrepairedQty > 0
                                ? AppStatusTone.damaged
                                : (rej.pendingReinspectionQty > 0
                                      ? AppStatusTone.pending
                                      : AppStatusTone.good),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      AppText(
                        '${rej.designName} • ${rej.colourName} • Reason: ${rej.record.rejectionReason}',
                        variant: AppTextVariant.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: 4,
                        children: [
                          AppStatusBadge(
                            label: context.l10n.lotRejectedValue(
                              rej.record.rejectedQuantity,
                            ),
                            tone: AppStatusTone.damaged,
                          ),
                          AppStatusBadge(
                            label: context.l10n.lotOpenValue(
                              rej.openUnrepairedQty,
                            ),
                            tone: rej.openUnrepairedQty > 0
                                ? AppStatusTone.pending
                                : AppStatusTone.neutral,
                          ),
                          AppStatusBadge(
                            label: context.l10n.lotReapprovedValue(
                              rej.totalReapprovedQty,
                            ),
                            tone: AppStatusTone.good,
                          ),
                          if (rej.pendingReinspectionQty > 0)
                            AppStatusBadge(
                              label:
                                  'Awaiting Re-QC: ${rej.pendingReinspectionQty}',
                              tone: AppStatusTone.info,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (rej.openUnrepairedQty > 0)
                            AppButton(
                              label: l10n.prodHistoryRecordRepairAction,
                              icon: AppIcons.repair,
                              variant: AppButtonVariant.secondary,
                              onPressed: () =>
                                  _showLogRepairSheet(context, rej),
                            ),
                          for (final rep in rej.repairs)
                            if (rep.pendingReinspectionQty > 0)
                              AppButton(
                                label:
                                    '${l10n.prodHistoryReinspectAction} (${rep.pendingReinspectionQty})',
                                icon: AppIcons.qcPassed,
                                onPressed: () =>
                                    _showReinspectSheet(context, rej, rep),
                              ),
                          AppButton(
                            label: l10n.prodHistoryTxDetailTitle,
                            variant: AppButtonVariant.text,
                            onPressed: () => context.push(
                              RoutePaths.productionTransactionDetail(
                                ProductionTransactionKind
                                    .rejection
                                    .routeSegment,
                                rej.record.id,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
      ],
    );
  }
}
