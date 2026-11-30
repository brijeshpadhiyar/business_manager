import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/core/validation/validation.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/processes/domain/entities/process_entities.dart';
import 'package:business_manager/features/workers/domain/entities/worker_entities.dart';
import 'package:business_manager/features/workers/presentation/bloc/worker_assignments_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:business_manager/core/design_system/app_icons.dart';

/// Manage many-to-many process assignments and optional custom per-process
/// labour rates for a specific worker while preserving historical records on
/// deactivation.
final class WorkerAssignmentsPage extends StatelessWidget {
  const WorkerAssignmentsPage({super.key, required this.workerId});

  final String workerId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<WorkerAssignmentsCubit>(
      create: (_) => getIt<WorkerAssignmentsCubit>()..load(workerId),
      child: _WorkerAssignmentsView(workerId: workerId),
    );
  }
}

final class _WorkerAssignmentsView extends StatefulWidget {
  const _WorkerAssignmentsView({required this.workerId});

  final String workerId;

  @override
  State<_WorkerAssignmentsView> createState() => _WorkerAssignmentsViewState();
}

final class _WorkerAssignmentsViewState extends State<_WorkerAssignmentsView> {
  final _customRateCtrl = TextEditingController();
  String? _selectedProcessId;
  String? _actionError;
  bool _isAssigning = false;

  @override
  void dispose() {
    _customRateCtrl.dispose();
    super.dispose();
  }

  String _mapError(BuildContext context, String code) {
    final l10n = context.l10n;
    return switch (code) {
      'duplicate_assignment' => l10n.assignmentsDuplicateError,
      'inactive_worker' => l10n.assignmentsInactiveWorkerError,
      'inactive_process' => l10n.assignmentsInactiveProcessError,
      _ => ValidationLocalizer.localizeDomainCode(l10n, code, fallback: code),
    };
  }

  Future<void> _assign(
    BuildContext context, {
    required String workerName,
    required String processName,
  }) async {
    final procId = _selectedProcessId;
    if (procId == null || _isAssigning) return;

    int? customRatePaise;
    final rawRate = _customRateCtrl.text.trim();
    if (rawRate.isNotEmpty) {
      final parsed = AppValidators.parseRupeesToPaiseExact(
        rawRate,
        isRequired: false,
        allowZero: true,
      );
      if (!parsed.validation.isValid || parsed.paise == null) {
        setState(
          () => _actionError = 'Enter a valid non-negative custom rate.',
        );
        return;
      }
      customRatePaise = parsed.paise;
    }

    final l10n = context.l10n;
    final ok = await AppConfirmChanges.show(
      context,
      title: l10n.confirmCreateTitle,
      confirmLabel: l10n.assignmentsAddAction,
      rows: [
        ConfirmRow(l10n.workerNameLabel, workerName),
        ConfirmRow(l10n.assignmentsAddLabel, processName),
        ConfirmRow(
          l10n.workerCustomRateLabel,
          customRatePaise == null
              ? l10n.confirmAssignedDefaultRate
              : MoneyFormatter.formatPaise(customRatePaise),
        ),
      ],
    );
    if (!ok || !mounted || !context.mounted) return;

    setState(() {
      _isAssigning = true;
      _actionError = null;
    });
    final err = await context.read<WorkerAssignmentsCubit>().assignProcess(
      procId,
      customRatePaise: customRatePaise,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _isAssigning = false;
        _actionError = _mapError(this.context, err);
      });
    } else {
      setState(() {
        _isAssigning = false;
        _selectedProcessId = null;
        _customRateCtrl.clear();
      });
    }
  }

  Future<void> _reactivate(
    BuildContext context,
    String processId,
    String processName,
  ) async {
    if (_isAssigning) return;
    final l10n = context.l10n;
    final ok = await AppConfirmChanges.show(
      context,
      title: l10n.confirmReactivateTitle,
      confirmLabel: l10n.assignmentsReactivateAction,
      rows: [ConfirmRow(l10n.assignmentsAddLabel, processName)],
    );
    if (!ok || !mounted || !context.mounted) return;
    setState(() {
      _isAssigning = true;
      _actionError = null;
    });
    final err = await context.read<WorkerAssignmentsCubit>().assignProcess(
      processId,
    );
    if (!mounted) return;
    setState(() {
      _isAssigning = false;
      if (err != null) _actionError = _mapError(this.context, err);
    });
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WorkerProcessAssignmentEntity assignment,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.showConfirmation(
      context,
      title: l10n.assignmentsRemoveConfirmTitle,
      message: l10n.assignmentsRemoveConfirmMessage,
      confirmLabel: l10n.assignmentsRemoveAction,
      cancelLabel: l10n.actionCancel,
      isDestructive: true,
    );
    if (confirmed == true && context.mounted) {
      final err = await context
          .read<WorkerAssignmentsCubit>()
          .deactivateAssignment(assignment.processId);
      if (!mounted) return;
      if (err != null) {
        setState(() => _actionError = _mapError(this.context, err));
        return;
      }
      // Removing is reversible: offer a quick undo instead of making the
      // user find the Reactivate button further down.
      final l10n = this.context.l10n;
      AppFeedback.showSuccess(
        this.context,
        l10n.assignmentsRemovedToast(assignment.processName),
        duration: const Duration(seconds: 6),
        actionLabel: l10n.uxUndo,
        onAction: () {
          if (mounted) {
            _reactivate(
              this.context,
              assignment.processId,
              assignment.processName,
            );
          }
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    return BlocBuilder<WorkerAssignmentsCubit, WorkerAssignmentsState>(
      builder: (context, state) {
        if (state.status == WorkerAssignmentsStatus.loading ||
            state.status == WorkerAssignmentsStatus.initial) {
          return AppScaffold(
            title: l10n.assignmentsHeading,
            body: const AppLoader(),
          );
        }
        if (state.status == WorkerAssignmentsStatus.error ||
            state.worker == null) {
          return AppScaffold(
            title: l10n.assignmentsHeading,
            body: AppErrorView(
              title: l10n.errorUnexpected,
              message: state.errorMessage,
              retryLabel: l10n.actionRetry,
              onRetry: () =>
                  context.read<WorkerAssignmentsCubit>().load(widget.workerId),
            ),
          );
        }

        final worker = state.worker!;
        final assignedIds = state.assignments.map((a) => a.processId).toSet();
        final availableProcesses = state.activeProcesses
            .where((p) => !assignedIds.contains(p.id))
            .toList();
        final effectiveSelection =
            availableProcesses.any((p) => p.id == _selectedProcessId)
            ? _selectedProcessId
            : (availableProcesses.isNotEmpty
                  ? availableProcesses.first.id
                  : null);
        if (effectiveSelection != _selectedProcessId) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _selectedProcessId = effectiveSelection);
            }
          });
        }
        final selectedProc = availableProcesses
            .where((p) => p.id == effectiveSelection)
            .firstOrNull;

        return AppScaffold(
          title: '${worker.name} — ${l10n.assignmentsHeading}',
          body: ListView(
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText(
                      l10n.assignmentsSubtitle,
                      variant: AppTextVariant.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (!worker.isActive)
                      AppText(
                        l10n.assignmentsInactiveWorkerError,
                        color: colorScheme.error,
                      )
                    else if (availableProcesses.isEmpty)
                      AppText(
                        l10n.assignmentsNoAvailableProcesses,
                        variant: AppTextVariant.bodySmall,
                      )
                    else ...[
                      AppSelect<ProcessEntity>(
                        compareFn: (a, b) => a.id == b.id,
                        key: ValueKey(
                          'assign_${availableProcesses.map((e) => e.id).join(',')}',
                        ),
                        label: l10n.assignmentsAddLabel,
                        value: selectedProc ?? availableProcesses.first,
                        items: availableProcesses,
                        itemLabelBuilder: (p) => p.defaultRatePaise > 0
                            ? '${p.name} (Default: ${MoneyFormatter.formatRatePaise(p.defaultRatePaise, pricingUnit: p.defaultPricingUnit)})'
                            : p.name,
                        onChanged: (p) =>
                            setState(() => _selectedProcessId = p?.id),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _customRateCtrl,
                        validator: ValidationLocalizer.wrap(
                          context.l10n,
                          (v) => AppValidators.nonNegativeAmountValidator(
                            v,
                            isRequired: false,
                          ),
                        ),
                        label: l10n.workerCustomRateLabel,
                        hint:
                            (selectedProc != null &&
                                selectedProc.defaultRatePaise > 0)
                            ? 'Leave blank to inherit ${MoneyFormatter.formatRatePaise(selectedProc.defaultRatePaise, pricingUnit: selectedProc.defaultPricingUnit)}'
                            : 'Leave blank to use process default',
                        prefixIcon: AppIcons.rupee,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [AppInputFormatters.currencyDecimal],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: l10n.assignmentsAddAction,
                        icon: AppIcons.linkAdd,
                        isExpanded: true,
                        isLoading: _isAssigning,
                        onPressed: effectiveSelection == null || _isAssigning
                            ? null
                            : () => _assign(
                                context,
                                workerName: worker.name,
                                processName: selectedProc?.name ?? '-',
                              ),
                      ),
                    ],
                    if (_actionError != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      AppText(_actionError!, color: colorScheme.error),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (state.assignments.isEmpty)
                AppEmptyState(
                  icon: AppIcons.unlink,
                  title: l10n.assignmentsEmptyTitle,
                  subtitle: l10n.assignmentsEmptySubtitle,
                )
              else
                ...state.assignments.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppCard.listItem(
                      key: ValueKey<String>('active_assign_${a.id}'),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  a.processName,
                                  variant: AppTextVariant.bodyLarge,
                                  fontWeight: FontWeight.w600,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                AppStatusBadge(
                                  label: a.processIsActive
                                      ? l10n.statusActive
                                      : l10n.statusInactive,
                                  tone: a.processIsActive
                                      ? AppStatusTone.good
                                      : AppStatusTone.neutral,
                                ),
                              ],
                            ),
                          ),
                          AppIconButton(
                            icon: AppIcons.pieceRate,
                            tooltip: l10n.workerViewRateHistoryAction,
                            onPressed: () => context.push(
                              RoutePaths.workerRates(
                                worker.id,
                                processId: a.processId,
                              ),
                            ),
                          ),
                          AppIconButton(
                            icon: AppIcons.unlink,
                            tooltip: l10n.assignmentsRemoveAction,
                            onPressed: () => _confirmRemove(context, a),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (state.inactiveAssignments.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                AppHeading(
                  l10n.assignmentsDeactivatedHeading(
                    state.inactiveAssignments.length,
                  ),
                  level: AppHeadingLevel.h3,
                  subtitle: l10n.assignmentsHistoryPreservedNote,
                ),
                const SizedBox(height: AppSpacing.sm),
                ...state.inactiveAssignments.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppCard.listItem(
                      key: ValueKey<String>('inactive_assign_${a.id}'),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  a.processName,
                                  variant: AppTextVariant.bodyLarge,
                                  fontWeight: FontWeight.w600,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                AppStatusBadge(
                                  label: l10n.statusInactive,
                                  tone: AppStatusTone.neutral,
                                ),
                              ],
                            ),
                          ),
                          if (worker.isActive && a.processIsActive)
                            AppButton(
                              label: l10n.assignmentsReactivateAction,
                              icon: AppIcons.resume,
                              variant: AppButtonVariant.outlined,
                              onPressed: _isAssigning
                                  ? null
                                  : () => _reactivate(
                                      context,
                                      a.processId,
                                      a.processName,
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
