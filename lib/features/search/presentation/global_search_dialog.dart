import 'dart:async';
import 'dart:math' as math;

import 'package:business_manager/core/design_system/app_colors.dart';
import 'package:business_manager/core/design_system/app_glass_quality.dart';
import 'package:business_manager/core/design_system/app_radius.dart';
import 'package:business_manager/core/design_system/app_shadows.dart';
import 'package:business_manager/core/design_system/app_spacing.dart';
import 'package:business_manager/core/di/injection.dart';
import 'package:business_manager/core/localization/l10n_extensions.dart';
import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/smart/smart_search_intent_parser.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/features/ai_assistant/presentation/widgets/ai_copilot_sheet.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/auth/presentation/widgets/permission_gate.dart';
import 'package:business_manager/features/lots/domain/entities/lot_entities.dart';
import 'package:business_manager/features/lots/domain/repositories/lot_repository.dart';
import 'package:business_manager/features/parties/domain/entities/party_entities.dart';
import 'package:business_manager/features/parties/domain/repositories/party_repository.dart';
import 'package:business_manager/features/processes/domain/entities/process_entities.dart';
import 'package:business_manager/features/processes/domain/repositories/process_repository.dart';
import 'package:business_manager/features/search/presentation/quick_actions.dart';
import 'package:business_manager/features/stock_movements/domain/entities/stock_movement_entities.dart';
import 'package:business_manager/features/stock_movements/domain/repositories/stock_movement_repository.dart';
import 'package:business_manager/features/workers/domain/entities/worker_entities.dart';
import 'package:business_manager/features/workers/domain/repositories/worker_repository.dart';
import 'package:business_manager/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:business_manager/core/widgets/widgets.dart';
import 'package:business_manager/core/design_system/app_icons.dart';

/// Opens the global search: one box that finds a lot, worker or process and
/// jumps to it. With an empty box it shows the quick actions, so it also works
/// as a launcher for everyday tasks (Ctrl+K on desktop and web).
Future<void> showGlobalSearch(BuildContext context) async {
  final router = GoRouter.of(context);
  final route = await AppDialog.showCustom<String>(
    context,
    builder: (_) => const GlobalSearchDialog(),
  );
  if (route == '__AI_COPILOT__' && context.mounted) {
    await showAiCopilotSheet(context);
    return;
  }
  if (route != null) {
    await router.push<Object?>(route);
  }
}

/// The search dialog. Pops with the route to open, or null.
final class GlobalSearchDialog extends StatefulWidget {
  const GlobalSearchDialog({super.key});

  @override
  State<GlobalSearchDialog> createState() => _GlobalSearchDialogState();
}

final class _SearchResults {
  const _SearchResults({
    this.lots = const [],
    this.workers = const [],
    this.processes = const [],
    this.parties = const [],
    this.colours = const [],
    this.intents = const [],
  });

  static const empty = _SearchResults();

  final List<LotEntity> lots;
  final List<WorkerEntity> workers;
  final List<ProcessEntity> processes;
  final List<PartyFinancialSummary> parties;
  final List<DesignColourStockBalance> colours;
  final List<ParsedSearchIntent> intents;

  bool get isEmpty =>
      lots.isEmpty &&
      workers.isEmpty &&
      processes.isEmpty &&
      parties.isEmpty &&
      colours.isEmpty &&
      intents.isEmpty;
}

final class _GlobalSearchDialogState extends State<GlobalSearchDialog> {
  static const _maxPerSection = 6;

  final _controller = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;
  bool _loading = false;
  _SearchResults _results = _SearchResults.empty;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      _requestId++;
      setState(() {
        _loading = false;
        _results = _SearchResults.empty;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 220), () => _search(query));
  }

  Future<void> _search(String query) async {
    final id = ++_requestId;
    setState(() => _loading = true);
    final qLower = query.toLowerCase();
    final intents = SmartSearchIntentParser.parse(query);
    final canViewParties =
        mounted && PermissionGate.hasPermission(context, AppPermission.viewPartiesAndDispatch);

    try {
      final lotsFuture = getIt<LotRepository>().getLots(searchQuery: query);
      final workersFuture = getIt<WorkerRepository>().getWorkers(
        searchQuery: query,
      );
      final processesFuture = getIt<ProcessRepository>().getProcesses(
        searchQuery: query,
      );
      final partiesFuture =
          (canViewParties && getIt.isRegistered<PartyRepository>())
          ? getIt<PartyRepository>().getAllPartySummaries(includeInactive: true)
          : Future.value(const <PartyFinancialSummary>[]);
      final coloursFuture = getIt.isRegistered<StockMovementRepository>()
          ? getIt<StockMovementRepository>().getAllDesignColourBalances()
          : Future.value(const <DesignColourStockBalance>[]);

      final (lots, workers, processes, allParties, allColours) = await (
        lotsFuture,
        workersFuture,
        processesFuture,
        partiesFuture,
        coloursFuture,
      ).wait;
      if (!mounted || id != _requestId) return;

      final matchedParties = allParties
          .where((p) => p.partyName.toLowerCase().contains(qLower))
          .take(_maxPerSection)
          .toList();
      final matchedColours = allColours
          .where(
            (c) => '${c.lotNumber} ${c.designName} ${c.colourName}'
                .toLowerCase()
                .contains(qLower),
          )
          .take(_maxPerSection)
          .toList();

      setState(() {
        _loading = false;
        _results = _SearchResults(
          lots: lots.take(_maxPerSection).toList(),
          workers: workers.take(_maxPerSection).toList(),
          processes: processes.take(_maxPerSection).toList(),
          parties: matchedParties,
          colours: matchedColours,
          intents: intents,
        );
      });
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _loading = false;
        _results = intents.isNotEmpty
            ? _SearchResults(intents: intents)
            : _SearchResults.empty;
      });
    }
  }

  void _open(String route) => Navigator.of(context).pop(route);

  String _intentLabel(AppLocalizations l10n, SearchIntentKind kind) {
    return switch (kind) {
      SearchIntentKind.issueStock => l10n.smartIntentIssue,
      SearchIntentKind.receiveWork => l10n.smartIntentReceive,
      SearchIntentKind.recordPayment => l10n.smartIntentPayment,
      SearchIntentKind.inspectQc => l10n.smartIntentQc,
      SearchIntentKind.newDispatch => l10n.smartIntentDispatch,
      SearchIntentKind.newExpense => l10n.smartIntentExpense,
      SearchIntentKind.openParties => l10n.smartIntentParties,
      SearchIntentKind.openCashbook => l10n.smartIntentCashbook,
      SearchIntentKind.openReports => l10n.smartIntentReports,
      SearchIntentKind.openSync => l10n.smartIntentSync,
      SearchIntentKind.openBackup => l10n.smartIntentBackup,
      SearchIntentKind.openAiCopilot => l10n.smartIntentAskAi,
    };
  }

  IconData _intentIcon(SearchIntentKind kind) {
    return switch (kind) {
      SearchIntentKind.issueStock => AppIcons.stockIssue,
      SearchIntentKind.receiveWork => AppIcons.receiveReturn,
      SearchIntentKind.recordPayment => AppIcons.payment,
      SearchIntentKind.inspectQc => AppIcons.qcInspect,
      SearchIntentKind.newDispatch => AppIcons.dispatch,
      SearchIntentKind.newExpense => AppIcons.expense,
      SearchIntentKind.openParties => AppIcons.party,
      SearchIntentKind.openCashbook => AppIcons.cashbook,
      SearchIntentKind.openReports => AppIcons.reports,
      SearchIntentKind.openSync => AppIcons.sync,
      SearchIntentKind.openBackup => AppIcons.backup,
      SearchIntentKind.openAiCopilot => AppIcons.aiCopilot,
    };
  }

  void _openFirst() {
    final r = _results;
    if (r.intents.isNotEmpty &&
        r.lots.isEmpty &&
        r.workers.isEmpty &&
        r.processes.isEmpty &&
        r.parties.isEmpty &&
        r.colours.isEmpty) {
      return _open(r.intents.first.targetRoute);
    }
    if (r.lots.isNotEmpty) return _open(RoutePaths.lotDetail(r.lots.first.id));
    if (r.workers.isNotEmpty) {
      return _open(RoutePaths.workerDetail(r.workers.first.id));
    }
    if (r.processes.isNotEmpty) {
      return _open(RoutePaths.processDetail(r.processes.first.id));
    }
    if (r.parties.isNotEmpty) {
      return _open(RoutePaths.partyDetail(r.parties.first.partyId));
    }
    if (r.colours.isNotEmpty) {
      return _open(
        RoutePaths.lotColourDetail(
          r.colours.first.lotId,
          r.colours.first.designColourId,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final compact = AppBreakpoints.fromWidth(size.width).isCompact;
    final query = _controller.text.trim();

    final field = TextField(
      controller: _controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: _onChanged,
      onSubmitted: (_) => _openFirst(),
      decoration: InputDecoration(
        hintText: l10n.uxSearchHint,
        prefixIcon: const Icon(AppIcons.search),
        suffixIcon: _loading
            ? const Padding(
                padding: EdgeInsets.all(14),
                child: AppSpinner(size: 18, strokeWidth: 2),
              )
            : query.isEmpty
            ? null
            : AppIconButton(
                tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                icon: AppIcons.close,
                onPressed: () {
                  _controller.clear();
                  _onChanged('');
                },
              ),
      ),
    );

    final List<Widget> body;
    if (query.isEmpty) {
      body = [
        _SectionTitle(l10n.uxQuickActions),
        for (final a in buildQuickActions(context))
          AppListTile(
            leading: Icon(a.icon),
            title: Text(a.label),
            onTap: () => _open(a.route),
          ),
      ];
    } else if (!_loading && _results.isEmpty) {
      body = [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            l10n.uxSearchNoResults(query),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ];
    } else {
      body = [
        if (_results.intents.isNotEmpty) ...[
          _SectionTitle(l10n.uxSearchShortcuts),
          for (final intent in _results.intents)
            AppListTile(
              leading: Icon(
                _intentIcon(intent.kind),
                color: theme.colorScheme.primary,
              ),
              title: Text(_intentLabel(l10n, intent.kind)),
              trailing: const Icon(AppIcons.chevronRight),
              onTap: () => _open(
                intent.isAiShortcut ? '__AI_COPILOT__' : intent.targetRoute,
              ),
            ),
        ],
        if (_results.lots.isNotEmpty) ...[
          _SectionTitle(l10n.uxSearchLots),
          for (final lot in _results.lots)
            AppListTile(
              leading: const Icon(AppIcons.lot),
              title: Text(lot.lotNumber),
              subtitle: lot.title == null || lot.title!.isEmpty
                  ? null
                  : Text(lot.title!, maxLines: 1),
              onTap: () => _open(RoutePaths.lotDetail(lot.id)),
            ),
        ],
        if (_results.colours.isNotEmpty) ...[
          _SectionTitle(l10n.uxSearchColours),
          for (final c in _results.colours)
            AppListTile(
              leading: const Icon(AppIcons.colour),
              title: Text('${c.designName} • ${c.colourName}'),
              subtitle: Text(
                '${c.lotNumber} • ${c.physicalAvailableInHouse} ${l10n.piecesUnit}',
              ),
              onTap: () =>
                  _open(RoutePaths.lotColourDetail(c.lotId, c.designColourId)),
            ),
        ],
        if (_results.workers.isNotEmpty) ...[
          _SectionTitle(l10n.uxSearchWorkers),
          for (final w in _results.workers)
            AppListTile(
              leading: const Icon(AppIcons.worker),
              title: Text(w.name),
              subtitle: w.phone == null || w.phone!.isEmpty
                  ? null
                  : Text(w.phone!),
              onTap: () => _open(RoutePaths.workerDetail(w.id)),
            ),
        ],
        if (_results.parties.isNotEmpty) ...[
          _SectionTitle(l10n.uxSearchParties),
          for (final p in _results.parties)
            AppListTile(
              leading: const Icon(AppIcons.party),
              title: Text(p.partyName),
              subtitle: p.netBalancePaise != 0
                  ? Text(MoneyFormatter.formatPaise(p.netBalancePaise.abs()))
                  : null,
              onTap: () => _open(RoutePaths.partyDetail(p.partyId)),
            ),
        ],
        if (_results.processes.isNotEmpty) ...[
          _SectionTitle(l10n.uxSearchProcesses),
          for (final p in _results.processes)
            AppListTile(
              leading: const Icon(AppIcons.routeTransfer),
              title: Text(p.name),
              onTap: () => _open(RoutePaths.processDetail(p.id)),
            ),
        ],
      ];
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: const EdgeInsets.all(AppSpacing.md), child: field),
        const AppDivider(height: 1),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            children: body,
          ),
        ),
      ],
    );

    if (compact) {
      final tokens = context.surfaceTokens;
      return Dialog.fullscreen(
        backgroundColor: tokens.dialogGlassFill,
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AppIconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: AppIcons.back,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(child: content),
            ],
          ),
        ),
      );
    }
    // Same glass shell as AppDialog, so search matches every other dialog.
    final tokens = context.surfaceTokens;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxDialogHeight = math.max(
      240.0,
      math.min(size.height * 0.72, size.height - keyboardInset - AppSpacing.xl),
    );
    return Dialog(
      alignment: const Alignment(0, -0.55),
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlBorder),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: maxDialogHeight,
        ),
        child: RepaintBoundary(
          child: AppChromeGlass(
            shadows: AppShadows.of(
              context,
            ).surfaceOverlay(tokens.surfaceStyle),
            role: AppLiquidGlassRole.overlay,
            fill: tokens.dialogGlassFill,
            border: Border.all(color: tokens.glassBorder, width: 1.2),
            borderRadius: AppRadius.xlBorder,
            child: Material(type: MaterialType.transparency, child: content),
          ),
        ),
      ),
    );
  }
}

final class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.secondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
