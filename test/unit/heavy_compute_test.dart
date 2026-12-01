import 'package:business_manager/core/platform/heavy_compute.dart';
import 'package:business_manager/features/reports/domain/calculators/reports_analytics_calculator.dart';
import 'package:business_manager/features/reports/domain/entities/advanced_report_entities.dart';
import 'package:business_manager/features/reports/domain/entities/report_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('runHeavyCompute', () {
    test('runs small work inline (same isolate, no copy)', () async {
      final marker = Object();
      // Identity survives only when no isolate copy happens.
      final result = await runHeavyCompute(10, () => marker);
      expect(identical(result, marker), isTrue);
    });

    test('runs large work on a background isolate', () async {
      final marker = Object();
      final result = await runHeavyCompute(10, () => marker, threshold: 1);
      // Sent back from another isolate, so it is a copy.
      expect(identical(result, marker), isFalse);
    });

    test('reports analytics inputs and results can cross isolates', () async {
      const filter = ReportFilter();
      final bundle = await runHeavyCompute(
        10,
        () => const ReportsAnalyticsCalculator().compute(
          filter: filter,
          businessNameEn: 'Test',
          businessNameGu: 'ટેસ્ટ',
          lots: const [],
          designs: const [],
          colours: const [],
          processes: const [],
          workers: const [],
          allMovements: const [],
          allLabourEntries: const [],
          allPayments: const [],
          allAdjustments: const [],
        ),
        threshold: 1,
      );
      expect(bundle, isA<AdvancedReportsBundle>());
    });
  });
}
