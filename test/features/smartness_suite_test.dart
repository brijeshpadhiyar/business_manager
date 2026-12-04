import 'dart:convert';

import 'package:business_manager/core/router/route_paths.dart';
import 'package:business_manager/core/smart/smart_recommendation_models.dart';
import 'package:business_manager/core/smart/smart_search_intent_parser.dart';
import 'package:business_manager/features/accounting/domain/calculators/smart_payroll_planner.dart';
import 'package:business_manager/features/accounting/domain/entities/accounting_entities.dart';
import 'package:business_manager/features/ai_assistant/data/services/gemini_api_client.dart';
import 'package:business_manager/features/ai_assistant/domain/services/rbac_context_sanitizer.dart';
import 'package:business_manager/features/auth/domain/services/rbac_policy.dart';
import 'package:business_manager/features/cashbook/domain/calculators/cashbook_smart_calculator.dart';
import 'package:business_manager/features/cashbook/domain/entities/cashbook_entities.dart';
import 'package:business_manager/features/dashboard/domain/calculators/dashboard_smart_briefing_calculator.dart';
import 'package:business_manager/features/notifications/domain/calculators/notification_plan_calculator.dart';
import 'package:business_manager/features/notifications/domain/entities/notification_entities.dart';
import 'package:business_manager/features/parties/domain/calculators/party_smart_insights_calculator.dart';
import 'package:business_manager/features/parties/domain/entities/party_entities.dart';
import 'package:business_manager/features/process_routing/domain/calculators/smart_routing_advisor.dart';
import 'package:business_manager/features/processes/domain/entities/process_entities.dart';
import 'package:business_manager/features/reports/domain/entities/advanced_report_entities.dart';
import 'package:business_manager/features/reports/domain/entities/dashboard_report_entities.dart';
import 'package:business_manager/features/stock_movements/domain/calculators/smart_issue_recommender.dart';
import 'package:business_manager/features/stock_movements/domain/entities/stock_movement_entities.dart';
import 'package:business_manager/features/workers/domain/calculators/worker_scorecard_calculator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const nowUtc = 1764500000000;
  const dayMs = 86400000;

  DashboardSnapshot sampleSnapshot() => const DashboardSnapshot(
    businessNameEn: 'StitchFlow',
    businessNameGu: 'સ્ટિચફ્લો',
    totalLots: 5,
    totalDesigns: 10,
    totalColours: 20,
    activeProcessesCount: 4,
    activeWorkersCount: 8,
    totalInitialStock: 1000,
    availableGoodStock: 200,
    damagedStock: 25,
    pendingWorkerStock: 150,
    lostStock: 5,
    shortageStock: 5,
    pendingInspectionStock: 60,
    dispatchedStock: 555,
    processPendingList: [
      ProcessStockSummary(
        processId: 'p1',
        processName: 'Stitching',
        issued: 400,
        goodReturned: 250,
        damaged: 10,
        lost: 0,
        shortage: 0,
        pending: 140,
      ),
    ],
    totalEarnedLabourPaise: 500000,
    totalAdjustmentNetPaise: 0,
    totalRegularPaymentsPaise: 300000,
    totalAdvancePaymentsPaise: 0,
    totalAdvanceRefundsPaise: 0,
    totalOutstandingPayablePaise: 200000,
    totalAdvanceCreditPaise: 0,
    recentActivity: [],
    todayIssuedQty: 80,
    todayReceivedGoodQty: 90,
    totalPartyReceivablePaise: 450000,
    cashBalancePaise: 50000,
    bankBalancePaise: 50000,
    unpaidBillsPaise: 30000,
  );

  test('SmartSearchIntentParser parses EN and GU/Hinglish shortcuts', () {
    expect(
      SmartSearchIntentParser.parse('pay ramesh').map((e) => e.kind),
      contains(SearchIntentKind.recordPayment),
    );
    expect(
      SmartSearchIntentParser.parse('qc pending').map((e) => e.targetRoute),
      contains(RoutePaths.inspectionQueue),
    );
    expect(
      SmartSearchIntentParser.parse('ખર્ચ').map((e) => e.kind),
      contains(SearchIntentKind.newExpense),
    );
    expect(
      SmartSearchIntentParser.parse('ask ai').first.isAiShortcut,
      isTrue,
    );
  });

  test('DashboardSmartBriefingCalculator filters items by BusinessRole', () {
    const calc = DashboardSmartBriefingCalculator();
    final snap = sampleSnapshot();
    const trend = [
      ProductionTrendPoint(
        bucketKey: 'd1',
        label: 'Mon',
        issuedQty: 50,
        goodReturnedQty: 60,
        damagedLostQty: 0,
        labourCostPaise: 50000,
      ),
    ];

    final qcRes = calc.build(
      snapshot: snap,
      weekTrend: trend,
      role: BusinessRole.qcInspector,
      nowUtcMillis: nowUtc,
    );
    expect(qcRes.items.map((i) => i.code), ['pending_qc']);
    expect(qcRes.weekPaceDeltaPercent, closeTo(50.0, 0.01));

    final ownerRes = calc.build(
      snapshot: snap,
      weekTrend: trend,
      role: BusinessRole.owner,
      nowUtcMillis: nowUtc,
    );
    expect(
      ownerRes.items.map((i) => i.code),
      containsAll(['pending_qc', 'cash_shortfall', 'party_receivable']),
    );
  });

  test('SmartIssueRecommender ranks workers and detects defect spikes', () {
    const rec = SmartIssueRecommender();
    final ranked = rec.rankWorkers(
      candidates: const [
        ProcessAssignedWorkerSummary(
          workerId: 'w1',
          workerName: 'Overloaded Worker',
          workerIsActive: true,
          assignedAt: nowUtc,
        ),
        ProcessAssignedWorkerSummary(
          workerId: 'w2',
          workerName: 'Optimal Worker',
          workerIsActive: true,
          assignedAt: nowUtc,
        ),
      ],
      workerStatsById: const {
        'w1': WorkerStockSummary(
          workerId: 'w1',
          workerName: 'Overloaded Worker',
          issued: 100,
          goodReturned: 70,
          damaged: 10,
          lost: 0,
          shortage: 0,
          pending: 20,
          openIssuesCount: 2,
        ),
        'w2': WorkerStockSummary(
          workerId: 'w2',
          workerName: 'Optimal Worker',
          issued: 100,
          goodReturned: 98,
          damaged: 2,
          lost: 0,
          shortage: 0,
          pending: 0,
          openIssuesCount: 0,
        ),
      },
      workersWithRateIds: const {'w2'},
      hasProcessDefaultRate: false,
      lastHabitWorkerId: 'w2',
    );
    expect(ranked.first.item.workerId, 'w2');
    expect(ranked.first.score, greaterThan(ranked.last.score));

    final anomaly = rec.checkSettlementAnomaly(
      goodQty: 80,
      damagedQty: 15,
      lostQty: 5,
      shortageQty: 0,
    );
    expect(anomaly, isNotNull);
    expect(anomaly!.severity, SmartSeverity.warning);
  });

  test('SmartRoutingAdvisor orders dynamic processes from movement history', () {
    const advisor = SmartRoutingAdvisor();
    const procs = [
      ProcessEntity(
        id: 'p_stitch',
        name: 'Stitching',
        isActive: true,
        includeDamagedInLabour: false,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      ProcessEntity(
        id: 'p_cut',
        name: 'Cutting',
        isActive: true,
        includeDamagedInLabour: false,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];
    final ordered = advisor.suggestCommonProcessSequence(
      activeProcesses: procs,
      historicalMovements: const [
        StockMovementEntity(
          id: 'm1',
          lotId: 'l1',
          lotDesignId: 'd1',
          designColourId: 'c1',
          processId: 'p_cut',
          movementType: StockMovementType.issue,
          quantity: 10,
          appliedRatePaise: 500,
          isRateOverridden: false,
          lockedIncludeDamaged: false,
          transactionAt: nowUtc - 2000,
          recordedAt: nowUtc,
          createdAt: nowUtc,
          updatedAt: nowUtc,
        ),
        StockMovementEntity(
          id: 'm2',
          lotId: 'l1',
          lotDesignId: 'd1',
          designColourId: 'c1',
          processId: 'p_stitch',
          movementType: StockMovementType.issue,
          quantity: 10,
          appliedRatePaise: 1000,
          isRateOverridden: false,
          lockedIncludeDamaged: false,
          transactionAt: nowUtc - 1000,
          recordedAt: nowUtc,
          createdAt: nowUtc,
          updatedAt: nowUtc,
        ),
      ],
    );
    expect(ordered.map((p) => p.id).toList(), ['p_cut', 'p_stitch']);
  });

  test('WorkerScorecardCalculator & PartySmartInsightsCalculator compute tiers', () {
    const workerCalc = WorkerScorecardCalculator();
    final scorecard = workerCalc.compute(
      stockSummary: const WorkerStockSummary(
        workerId: 'w1',
        workerName: 'Ramesh',
        issued: 100,
        goodReturned: 97,
        damaged: 2,
        lost: 1,
        shortage: 0,
        pending: 0,
        openIssuesCount: 0,
      ),
      missingRateProcessCount: 1,
    );
    expect(scorecard.tier, WorkerQualityTier.excellent);
    expect(scorecard.missingRateProcessCount, 1);

    const partyCalc = PartySmartInsightsCalculator();
    final advice = partyCalc.evaluatePartyCollection(
      summary: const PartyFinancialSummary(
        partyId: 'pt1',
        partyName: 'Arihant Traders',
        partyType: PartyType.buyer,
        isActive: true,
        openingBalancePaise: 0,
        totalDispatchedNetPaise: 500000,
        totalBuyerReturnsPaise: 0,
        totalReceiptsPaise: 0,
        totalAdvancesPaise: 0,
        totalRefundsPaise: 0,
        netBalancePaise: 500000,
        totalDispatchedPieces: 100,
        totalReturnedPieces: 0,
      ),
      ledger: const [
        PartyLedgerEntry(
          id: 'le1',
          kind: PartyLedgerEntryKind.dispatch,
          referenceNumber: 'CH-1',
          description: 'Dispatch',
          debitPaise: 500000,
          creditPaise: 0,
          runningBalancePaise: 500000,
          transactionAt: nowUtc - (35 * dayMs),
          recordedAt: nowUtc,
          isReversed: false,
        ),
      ],
      nowUtcMillis: nowUtc,
    );
    expect(advice.priority, PartyCollectionPriority.urgent);

    final margin = partyCalc.evaluateLotMargin(
      netDispatchedSalesPaise: 100000,
      workerLabourPaise: 80000,
      directCostsPaise: 25000,
    );
    expect(margin.hasWarning, isTrue);
    expect(margin.code, 'negative_margin');
  });

  test('SmartPayrollPlanner & CashbookSmartCalculator detect shortfalls and categories', () {
    const payroll = SmartPayrollPlanner();
    final plan = payroll.buildPlan(
      workers: const [
        WorkerFinancialSummary(
          workerId: 'w1',
          workerName: 'A',
          workerIsActive: true,
          totalIssuedLabourPaise: 0,
          totalReceivedLabourPaise: 150000,
          earnedLabourPaise: 150000,
          adjustmentCreditsPaise: 0,
          adjustmentDebitsPaise: 0,
          regularPaymentsPaise: 0,
          advancePaymentsPaise: 0,
          advanceRefundsPaise: 0,
          netPaidToWorkerPaise: 0,
          netBalancePaise: 150000,
          outstandingPayablePaise: 150000,
          advanceCreditBalancePaise: 0,
        ),
      ],
      cashBalancePaise: 50000,
      bankBalancePaise: 40000,
    );
    expect(plan.hasLiquidityShortfall, isTrue);
    expect(plan.shortfallPaise, 60000);

    const cashSmart = CashbookSmartCalculator();
    final elec = cashSmart.suggestFromText('Torrent light bill');
    expect(elec?.category, ExpenseCategory.electricity);
    expect(elec?.paymentMode, PaymentMode.upi);

    final recurring = cashSmart.detectDueRecurringCategories(
      expenses: const [
        WorkshopExpenseEntity(
          id: 'e1',
          category: ExpenseCategory.rent,
          title: 'Shop Rent',
          amountPaise: 1500000,
          paymentStatus: ExpensePaymentStatus.paid,
          transactionAt: nowUtc - (32 * dayMs),
          recordedAt: nowUtc,
          createdAt: nowUtc,
          updatedAt: nowUtc,
        ),
      ],
      nowUtcMillis: nowUtc,
    );
    expect(recurring, [ExpenseCategory.rent]);
  });

  test('NotificationPlanCalculator plans smart anomaly categories 1007-1009', () {
    const calc = NotificationPlanCalculator();
    final plan = calc.computePlan(
      settings: const NotificationSettings(),
      nowUtcMillis: nowUtc,
      localeCode: 'en',
      isAppLockEnabled: true,
      openIssues: const [],
      workerFinancials: const [],
      hasActivityToday: false,
      todayIssuedQty: 0,
      todayReturnedGoodQty: 0,
      totalDamagedQty: 0,
      lastBackupExportUtcMillis: nowUtc,
      hasDefectSpike: true,
      hasCashLowVsPayable: true,
      staleUnsyncedCount: 4,
    );
    expect(
      plan.planned.map((p) => p.category),
      containsAll([
        NotificationCategory.defectSpike,
        NotificationCategory.cashLow,
        NotificationCategory.staleSync,
      ]),
    );
  });

  test('RbacContextSanitizer strips restricted financials and GeminiApiClient parses response', () async {
    const sanitizer = RbacContextSanitizer();
    final snap = sampleSnapshot();

    final qcCtx = sanitizer.buildContext(
      role: BusinessRole.qcInspector,
      snapshot: snap,
    );
    expect(qcCtx.workerOutstandingPayablePaise, isNull);
    expect(qcCtx.partyReceivablePaise, isNull);
    expect(qcCtx.cashPlusBankBalancePaise, isNull);

    final ownerCtx = sanitizer.buildContext(
      role: BusinessRole.owner,
      snapshot: snap,
    );
    expect(ownerCtx.workerOutstandingPayablePaise, 200000);
    expect(ownerCtx.partyReceivablePaise, 450000);

    final offlineGu = sanitizer.answerOffline(
      question: 'બાકી કામ ક્યાં છે?',
      role: BusinessRole.owner,
      snapshot: snap,
      localeCode: 'gu',
      isOffline: true,
    );
    expect(offlineGu.text, contains('Stitching'));

    final mockHttp = MockClient((req) async {
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Stitching has 140 pcs pending.'},
                ],
              },
            },
          ],
        }),
        200,
      );
    });
    final client = GeminiApiClient(httpClient: mockHttp);
    final reply = await client.generateAnswer(
      apiKey: 'test-key',
      question: 'Where is bottleneck?',
      context: ownerCtx,
      localeCode: 'en',
    );
    expect(reply, 'Stitching has 140 pcs pending.');
  });
}
