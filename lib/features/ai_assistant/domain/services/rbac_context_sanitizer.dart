import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/smart/smart_search_intent_parser.dart';
import 'package:business_manager/core/utils/money_formatter.dart';
import 'package:business_manager/features/ai_assistant/domain/entities/ai_assistant_entities.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/reports/domain/entities/dashboard_report_entities.dart';

/// Pure-Dart RBAC context sanitizer & offline deterministic responder.
///
/// Guarantees:
/// - Never includes phone numbers, bank/UPI references, addresses, or raw DB rows.
/// - Strips financial & party totals for roles without matching [AppPermission].
/// - Answers common workshop questions deterministically even when 100% offline.
final class RbacContextSanitizer {
  const RbacContextSanitizer();

  SanitizedWorkshopContext buildContext({
    required BusinessRole role,
    required DashboardSnapshot snapshot,
  }) {
    final sortedPending = List.of(snapshot.processPendingList)
      ..sort((a, b) => b.pending.compareTo(a.pending));
    final topBottleneck = sortedPending.where((p) => p.pending > 0).firstOrNull;

    final canAccounting = RbacPolicy.can(
      role,
      AppPermission.viewAccountingAndKhata,
    );
    final canParties = RbacPolicy.can(
      role,
      AppPermission.viewPartiesAndDispatch,
    );
    final canCashbook = RbacPolicy.can(
      role,
      AppPermission.viewCashbookAndExpenses,
    );

    return SanitizedWorkshopContext(
      roleName: role.dbValue,
      activeLotsCount: snapshot.totalLots,
      activeProcessesCount: snapshot.activeProcessesCount,
      activeWorkersCount: snapshot.activeWorkersCount,
      availableGoodStock: snapshot.availableGoodStock,
      pendingWithWorkersStock: snapshot.pendingWorkerStock,
      pendingQcStock: snapshot.pendingInspectionStock,
      damagedStock: snapshot.damagedStock,
      todayIssuedQty: snapshot.todayIssuedQty,
      todayGoodReturnedQty: snapshot.todayReceivedGoodQty,
      topBottleneckProcessName: topBottleneck?.processName,
      topBottleneckPendingQty: topBottleneck?.pending ?? 0,
      workerOutstandingPayablePaise: canAccounting
          ? snapshot.totalOutstandingPayablePaise
          : null,
      partyReceivablePaise: canParties
          ? snapshot.totalPartyReceivablePaise
          : null,
      cashPlusBankBalancePaise: canCashbook
          ? (snapshot.cashBalancePaise + snapshot.bankBalancePaise)
          : null,
      unpaidBillsPaise: canCashbook ? snapshot.unpaidBillsPaise : null,
    );
  }

  /// Resolves an intent route (gated by [role]) from the user's question.
  String? resolvePermittedRoute({
    required String question,
    required BusinessRole role,
  }) {
    final intents = SmartSearchIntentParser.parse(question);
    for (final intent in intents) {
      if (intent.isAiShortcut) continue;
      final allowed = switch (intent.kind) {
        SearchIntentKind.issueStock || SearchIntentKind.receiveWork =>
          RbacPolicy.can(role, AppPermission.issueAndRouteStock),
        SearchIntentKind.recordPayment =>
          RbacPolicy.can(role, AppPermission.recordPaymentsAndAdjustments),
        SearchIntentKind.inspectQc =>
          RbacPolicy.can(role, AppPermission.performQcInspection),
        SearchIntentKind.newDispatch =>
          RbacPolicy.can(role, AppPermission.createDispatchAndReturns),
        SearchIntentKind.newExpense =>
          RbacPolicy.can(role, AppPermission.recordCashExpense),
        SearchIntentKind.openParties =>
          RbacPolicy.can(role, AppPermission.viewPartiesAndDispatch),
        SearchIntentKind.openCashbook =>
          RbacPolicy.can(role, AppPermission.viewCashbookAndExpenses),
        _ => true,
      };
      if (allowed) return intent.targetRoute;
    }
    return null;
  }

  /// Generates a clear bilingual EN/GU answer strictly from local aggregates.
  AiAssistantResponse answerOffline({
    required String question,
    required BusinessRole role,
    required DashboardSnapshot snapshot,
    required String localeCode,
    bool isOffline = false,
    bool missingKey = false,
  }) {
    final ctx = buildContext(role: role, snapshot: snapshot);
    final isGu = localeCode == 'gu';
    final q = question.toLowerCase();
    final route = resolvePermittedRoute(question: question, role: role);

    if (q.contains('bottleneck') ||
        q.contains('pending') ||
        q.contains('અટક') ||
        q.contains('બાકી કામ')) {
      final text = ctx.topBottleneckProcessName != null
          ? (isGu
                ? 'હાલ સૌથી વધુ બાકી કામ "${ctx.topBottleneckProcessName}" માં ${ctx.topBottleneckPendingQty} પીસ છે. કુલ ${ctx.pendingWithWorkersStock} પીસ કારીગરો પાસે અને ${ctx.pendingQcStock} પીસ QC માં બાકી છે.'
                : 'Top bottleneck right now is ${ctx.topBottleneckProcessName} with ${ctx.topBottleneckPendingQty} pcs pending. Total ${ctx.pendingWithWorkersStock} pcs are with workers and ${ctx.pendingQcStock} pcs await QC.')
          : (isGu
                ? 'હાલ કોઈ પ્રોસેસમાં બાકી કામ અટક્યું નથી. ગોડાઉનમાં ${ctx.availableGoodStock} સારા પીસ ઉપલબ્ધ છે.'
                : 'No process bottlenecks right now. ${ctx.availableGoodStock} good pcs are available in-house.');
      return AiAssistantResponse(
        text: text,
        suggestedRoute: route ?? RoutePaths.stockReturnPicker,
        isOffline: isOffline,
        missingKey: missingKey,
      );
    }

    if (q.contains('pay') ||
        q.contains('worker') ||
        q.contains('પગાર') ||
        q.contains('કારીગર')) {
      if (ctx.workerOutstandingPayablePaise == null) {
        return AiAssistantResponse(
          text: isGu
              ? 'તમારા રોલ માટે પગારની વિગતો જોવાની મંજૂરી નથી.'
              : 'Your role does not have permission to view worker payables.',
          isOffline: isOffline,
          missingKey: missingKey,
        );
      }
      final dueStr = MoneyFormatter.formatPaise(
        ctx.workerOutstandingPayablePaise!,
      );
      final cashPart = ctx.cashPlusBankBalancePaise != null
          ? (isGu
                ? ' રોકડ + બેંક સિલક: ${MoneyFormatter.formatPaise(ctx.cashPlusBankBalancePaise!)}.'
                : ' Cash + Bank balance: ${MoneyFormatter.formatPaise(ctx.cashPlusBankBalancePaise!)}.')
          : '';
      return AiAssistantResponse(
        text: isGu
            ? 'કારીગરોને કુલ $dueStr ચુકવવાના બાકી છે.$cashPart'
            : 'Total worker payable is $dueStr.$cashPart',
        suggestedRoute: route ?? RoutePaths.accounting,
        isOffline: isOffline,
        missingKey: missingKey,
      );
    }

    if (q.contains('party') ||
        q.contains('buyer') ||
        q.contains('receivable') ||
        q.contains('પાર્ટી') ||
        q.contains('ઉઘરાણી')) {
      if (ctx.partyReceivablePaise == null) {
        return AiAssistantResponse(
          text: isGu
              ? 'તમારા રોલ માટે પાર્ટી હિસાબ જોવાની મંજૂરી નથી.'
              : 'Your role does not have permission to view party receivables.',
          isOffline: isOffline,
          missingKey: missingKey,
        );
      }
      final recStr = MoneyFormatter.formatPaise(ctx.partyReceivablePaise!);
      return AiAssistantResponse(
        text: isGu
            ? 'પાર્ટીઓ પાસેથી કુલ $recStr ઉઘરાણી બાકી છે.'
            : 'Total buyer receivables pending collection: $recStr.',
        suggestedRoute: route ?? RoutePaths.parties,
        isOffline: isOffline,
        missingKey: missingKey,
      );
    }

    // General workshop summary
    final buf = StringBuffer();
    if (isGu) {
      buf.write(
        'આજે ${ctx.todayIssuedQty} પીસ ઇશ્યૂ અને ${ctx.todayGoodReturnedQty} સારા પીસ પરત થયા છે. '
        'હાલ ${ctx.availableGoodStock} સારા, ${ctx.pendingWithWorkersStock} કારીગરો પાસે, '
        'અને ${ctx.pendingQcStock} QC માં બાકી છે.',
      );
      if (ctx.workerOutstandingPayablePaise != null) {
        buf.write(
          ' બાકી પગાર: ${MoneyFormatter.formatPaise(ctx.workerOutstandingPayablePaise!)}.',
        );
      }
      if (ctx.partyReceivablePaise != null) {
        buf.write(
          ' પાર્ટી ઉઘરાણી: ${MoneyFormatter.formatPaise(ctx.partyReceivablePaise!)}.',
        );
      }
    } else {
      buf.write(
        'Today: ${ctx.todayIssuedQty} pcs issued, ${ctx.todayGoodReturnedQty} good pcs returned. '
        'Stock: ${ctx.availableGoodStock} in-house good, ${ctx.pendingWithWorkersStock} with workers, '
        '${ctx.pendingQcStock} awaiting QC.',
      );
      if (ctx.workerOutstandingPayablePaise != null) {
        buf.write(
          ' Worker payable: ${MoneyFormatter.formatPaise(ctx.workerOutstandingPayablePaise!)}.',
        );
      }
      if (ctx.partyReceivablePaise != null) {
        buf.write(
          ' Buyer receivable: ${MoneyFormatter.formatPaise(ctx.partyReceivablePaise!)}.',
        );
      }
    }

    return AiAssistantResponse(
      text: buf.toString(),
      suggestedRoute: route,
      isOffline: isOffline,
      missingKey: missingKey,
    );
  }
}
