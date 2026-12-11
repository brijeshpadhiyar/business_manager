import 'package:business_manager/core/router/route_settle.dart';
import 'package:business_manager/core/design_system/app_icons.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/core/validation/validation_localizer.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/auth/presentation/widgets/permission_gate.dart';
import 'package:business_manager/features/licensing/domain/entities/entitlement_entities.dart';
import 'package:business_manager/features/licensing/presentation/widgets/entitlement_guard.dart';
import 'package:business_manager/features/parties/domain/entities/party_entities.dart';
import 'package:business_manager/features/parties/presentation/bloc/parties_cubit.dart';
import 'package:business_manager/features/parties/presentation/bloc/party_detail_cubit.dart';
import 'package:business_manager/features/parties/presentation/pages/party_detail_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// `/parties` — Searchable Party / Buyer directory & receivables overview.
final class PartiesListPage extends StatelessWidget {
  const PartiesListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PartiesCubit>(
      create: (_) => getIt<PartiesCubit>()..loadParties(),
      child: const _PartiesListView(),
    );
  }
}

final class _PartiesListView extends StatefulWidget {
  const _PartiesListView();

  @override
  State<_PartiesListView> createState() => _PartiesListViewState();
}

final class _PartiesListViewState extends State<_PartiesListView> {
  String? _selectedPartyId;

  String _partyTypeLabel(BuildContext context, PartyType type) {
    final l10n = context.l10n;
    return switch (type) {
      PartyType.buyer => l10n.partyTypeBuyer,
      PartyType.jobClient => l10n.partyTypeJobClient,
      PartyType.both => l10n.partyTypeBoth,
    };
  }

  Widget _balanceBadge(BuildContext context, PartyFinancialSummary s) {
    final l10n = context.l10n;
    if (s.outstandingReceivablePaise > 0) {
      return AppStatusBadge(
        label: MoneyFormatter.formatPaise(s.outstandingReceivablePaise),
        tone: AppStatusTone.pending,
      );
    }
    if (s.advanceCreditPaise > 0) {
      return AppStatusBadge(
        label: MoneyFormatter.formatPaise(s.advanceCreditPaise),
        tone: AppStatusTone.info,
      );
    }
    return AppStatusBadge(
      label: l10n.partyAccountSettledLabel,
      tone: AppStatusTone.good,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = context.density;
    final canDispatch = PermissionGate.hasPermission(
      context,
      AppPermission.createDispatchAndReturns,
    );
    final canCollect = PermissionGate.hasPermission(
      context,
      AppPermission.recordPartyReceipts,
    );

    return BlocBuilder<PartiesCubit, PartiesState>(
      builder: (context, state) {
        final cubit = context.read<PartiesCubit>();
        final filtered = state.filteredSummaries;
        final effectiveSelected =
            filtered.where((p) => p.partyId == _selectedPartyId).firstOrNull ??
            filtered.firstOrNull;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSplitMode =
                AppBreakpoints.supportsMasterDetail(constraints.maxWidth) &&
                getIt.isRegistered<PartyDetailCubit>();

            final masterScaffold = AppScaffold(
              scrollMode: AppScrollMode.collapsible,
              contentWidth: AppContentWidth.wide,
              embedded: isSplitMode,
              onRefresh: () => cubit.loadParties(),
              primaryAction: canDispatch
                  ? AppPrimaryAction(
                      icon: AppIcons.partyAdd,
                      label: l10n.partyAddAction,
                      onPressed: () async {
                        if (!await EntitlementGuard.ensureAllowed(
                          context,
                          feature: AppFeature.partiesAndPnl,
                        )) {
                          return;
                        }
                        if (!context.mounted) return;
                        await pushThenSettle(context, RoutePaths.partyCreate);
                        if (context.mounted) cubit.loadParties();
                      },
                    )
                  : null,
              header: AppCollapsibleHeader(
                title: l10n.partiesHeading,
                automaticallyImplyLeading: !isSplitMode,
                expandedHeight: 168,
                actions: [
                  if (canDispatch)
                    AppIconButton(
                      icon: AppIcons.dispatch,
                      tooltip: l10n.dispatchNewAction,
                      onPressed: () async {
                        await pushThenSettle(context, RoutePaths.dispatchCreate());
                        if (context.mounted) cubit.loadParties();
                      },
                    ),
                ],
                summary: AppSummaryStrip(
                  metrics: [
                    AppSummaryMetric(
                      label: l10n.partyTotalReceivableLabel,
                      value: MoneyFormatter.formatPaise(
                        state.totalReceivablePaise,
                      ),
                      tone: state.totalReceivablePaise > 0
                          ? AppStatusTone.pending
                          : AppStatusTone.good,
                      icon: AppIcons.rupee,
                    ),
                    AppSummaryMetric(
                      label: l10n.partyAdvanceCreditLabel,
                      value: MoneyFormatter.formatPaise(
                        state.totalAdvanceCreditPaise,
                      ),
                      tone: AppStatusTone.info,
                      icon: AppIcons.accounting,
                    ),
                  ],
                ),
              ),
              pinnedHeaderHeight: 124,
              pinnedHeader: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSearchField(
                    label: l10n.partiesSearchHint,
                    onChanged: cubit.setSearchQuery,
                  ),
                  const AppGap.xs(),
                  AppChipGroup<PartyListFilter>(
                    scrollable: true,
                    items: PartyListFilter.values,
                    value: state.filter,
                    onChanged: cubit.setFilter,
                    itemLabelBuilder: (f) => switch (f) {
                      PartyListFilter.all => l10n.partyFilterAll,
                      PartyListFilter.receivableDue => l10n.partyFilterDue,
                      PartyListFilter.advanceCredit => l10n.partyFilterAdvance,
                    },
                  ),
                ],
              ),
              slivers: [
                if (state.status == PartiesStatus.loading &&
                    state.summaries.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: d.screenAll,
                      child: const AppSkeletonList(itemCount: 5),
                    ),
                  )
                else if (state.status == PartiesStatus.error)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: d.screenAll,
                      child: AppErrorView(
                        title: l10n.errorUnexpected,
                        message:
                            ValidationLocalizer.describeMessage(
                              l10n,
                              state.errorMessage,
                            ) ??
                            l10n.errorUnexpected,
                        onRetry: () => cubit.loadParties(),
                      ),
                    ),
                  )
                else if (filtered.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: d.screenAll,
                      child: AppEmptyState(
                        icon: AppIcons.party,
                        title: l10n.partiesEmptyTitle,
                        subtitle: l10n.partiesEmptySubtitle,
                        actionLabel: canDispatch ? l10n.partyAddAction : null,
                        onAction: canDispatch
                            ? () async {
                                await pushThenSettle(context, RoutePaths.partyCreate);
                                if (context.mounted) cubit.loadParties();
                              }
                            : null,
                      ),
                    ),
                  )
                else ...[
                  if (canDispatch)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(d.lg, d.sm, d.lg, d.xs),
                      sliver: SliverToBoxAdapter(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AppButton(
                            label: l10n.dispatchNewAction,
                            icon: AppIcons.dispatch,
                            variant: AppButtonVariant.outlined,
                            onPressed: () async {
                              await pushThenSettle(context, RoutePaths.dispatchCreate());
                              if (context.mounted) cubit.loadParties();
                            },
                          ),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(d.lg, d.sm, d.lg, d.xl),
                    sliver: AppDataTable.buildSliver<PartyFinancialSummary>(
                      context,
                      enablePagination: true,
                      itemKeyBuilder: (s) => ValueKey<String>(s.partyId),
                      onRowTap: (s) async {
                        if (isSplitMode) {
                          setState(() => _selectedPartyId = s.partyId);
                          return;
                        }
                        await pushThenSettle(context, RoutePaths.partyDetail(s.partyId));
                        if (context.mounted) cubit.loadParties();
                      },
                      columns: [
                        AppDataColumn(
                          label: l10n.partyNameLabel,
                          sortable: true,
                        ),
                        AppDataColumn(label: l10n.partyTypeLabel),
                        AppDataColumn(
                          label: l10n.dispatchDispatchedStockLabel,
                          numeric: true,
                          sortable: true,
                          minWidthClass: AppWindowSizeClass.expanded,
                        ),
                        AppDataColumn(
                          label: l10n.partyTotalReceivableLabel,
                          numeric: true,
                          sortable: true,
                        ),
                      ],
                      sortValueBuilder: (s, col) => switch (col) {
                        0 => s.partyName.toLowerCase(),
                        2 => s.totalDispatchedPieces,
                        3 => s.outstandingReceivablePaise - s.advanceCreditPaise,
                        _ => null,
                      },
                      cellsBuilder: (s) => [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppAvatar(name: s.partyName, dimmed: !s.isActive),
                            const AppGap.hSm(),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppText(
                                    s.partyName,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  if (s.partyPhone != null &&
                                      s.partyPhone!.isNotEmpty)
                                    AppText(
                                      s.partyPhone!,
                                      variant: AppTextVariant.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        AppText(_partyTypeLabel(context, s.partyType)),
                        AppText(
                          '${s.totalDispatchedPieces} ${l10n.piecesUnit}',
                          variant: AppTextVariant.numeric,
                        ),
                        _balanceBadge(context, s),
                      ],
                      mobileCardBuilder: (ctx, s) {
                        final isSelected =
                            isSplitMode &&
                            effectiveSelected?.partyId == s.partyId;
                        return AppActionRow(
                          content: Row(
                            children: [
                              AppAvatar(
                                name: s.partyName,
                                dimmed: !s.isActive,
                              ),
                              const AppGap.hSm(),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      s.partyName,
                                      variant: d.isCompact
                                          ? AppTextVariant.bodyMedium
                                          : AppTextVariant.bodyLarge,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Theme.of(ctx).colorScheme.primary
                                          : null,
                                    ),
                                    const AppGap.xxs(),
                                    AppText(
                                      [
                                        _partyTypeLabel(ctx, s.partyType),
                                        if (s.partyPhone != null &&
                                            s.partyPhone!.isNotEmpty)
                                          s.partyPhone!,
                                        '${s.totalDispatchedPieces} ${l10n.piecesUnit}',
                                      ].join(' • '),
                                      variant: AppTextVariant.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          actions: [
                            _balanceBadge(ctx, s),
                            if (canCollect &&
                                s.outstandingReceivablePaise > 0)
                              AppIconButton(
                                icon: AppIcons.payment,
                                tooltip: l10n.partyCollectQuickAction,
                                compact: true,
                                onPressed: () async {
                                  await ctx.push(
                                    RoutePaths.partyPayment(s.partyId),
                                  );
                                  if (ctx.mounted) cubit.loadParties();
                                },
                              ),
                          ],
                        );
                      },
                      items: filtered,
                    ),
                  ),
                ],
              ],
            );

            if (!isSplitMode) {
              return masterScaffold;
            }

            return AppMasterDetailSplit(
              master: masterScaffold,
              detailTitle: effectiveSelected?.partyName,
              emptyIcon: AppIcons.party,
              onOpenFullScreen: effectiveSelected == null
                  ? null
                  : () async {
                      await pushThenSettle(context, 
                        RoutePaths.partyDetail(effectiveSelected.partyId),
                      );
                      if (context.mounted) cubit.loadParties();
                    },
              detail: effectiveSelected == null
                  ? null
                  : PartyDetailPage(
                      key: ValueKey<String>(effectiveSelected.partyId),
                      partyId: effectiveSelected.partyId,
                      embedded: true,
                    ),
            );
          },
        );
      },
    );
  }
}
