import 'package:business_manager/features/accounting/domain/entities/accounting_entities.dart';
import 'package:business_manager/features/cashbook/domain/entities/cashbook_entities.dart';

final class ExpenseSmartSuggestion {
  const ExpenseSmartSuggestion({
    required this.category,
    required this.paymentMode,
    required this.fromHabitMemory,
  });

  final ExpenseCategory category;
  final PaymentMode paymentMode;
  final bool fromHabitMemory;
}

/// Pure-Dart keyword categorizer and recurring/runway alert helper for Cashbook.
final class CashbookSmartCalculator {
  const CashbookSmartCalculator();

  static const int _millisPerDay = 86400000;

  ExpenseSmartSuggestion? suggestFromText(
    String titleOrPayee, {
    ({String categoryDbValue, String paymentModeDbValue})? learnedPattern,
  }) {
    if (learnedPattern != null) {
      try {
        return ExpenseSmartSuggestion(
          category: ExpenseCategory.fromDbValue(learnedPattern.categoryDbValue),
          paymentMode: PaymentMode.fromDbValue(learnedPattern.paymentModeDbValue),
          fromHabitMemory: true,
        );
      } catch (_) {
        // Fall through to deterministic keyword heuristics.
      }
    }

    final q = titleOrPayee.trim().toLowerCase();
    if (q.length < 2) return null;

    if (_hasAny(q, ['rent', 'bhada', 'ભાડ'])) {
      return const ExpenseSmartSuggestion(
        category: ExpenseCategory.rent,
        paymentMode: PaymentMode.bankTransfer,
        fromHabitMemory: false,
      );
    }
    if (_hasAny(q, ['light', 'electric', 'bijli', 'power', 'વીજળી', 'લાઈટ'])) {
      return const ExpenseSmartSuggestion(
        category: ExpenseCategory.electricity,
        paymentMode: PaymentMode.upi,
        fromHabitMemory: false,
      );
    }
    if (_hasAny(q, ['machine', 'repair', 'needle', 'oil', 'service', 'મશીન', 'રિપેર'])) {
      return const ExpenseSmartSuggestion(
        category: ExpenseCategory.machineRepair,
        paymentMode: PaymentMode.cash,
        fromHabitMemory: false,
      );
    }
    if (_hasAny(q, ['salary', 'staff', 'helper', 'પગાર', 'સ્ટાફ'])) {
      return const ExpenseSmartSuggestion(
        category: ExpenseCategory.staffSalary,
        paymentMode: PaymentMode.cash,
        fromHabitMemory: false,
      );
    }
    if (_hasAny(q, ['chai', 'tea', 'coffee', 'water', 'nashta', 'snack', 'ચા', 'નાસ્તો'])) {
      return const ExpenseSmartSuggestion(
        category: ExpenseCategory.refreshments,
        paymentMode: PaymentMode.cash,
        fromHabitMemory: false,
      );
    }
    if (_hasAny(q, ['tempo', 'auto', 'rickshaw', 'courier', 'freight', 'transport', 'ભાડું', 'ટેમ્પો'])) {
      return const ExpenseSmartSuggestion(
        category: ExpenseCategory.transport,
        paymentMode: PaymentMode.cash,
        fromHabitMemory: false,
      );
    }
    if (_hasAny(q, ['thread', 'bobbin', 'poly', 'bag', 'tape', 'stationery', 'દોરા', 'પેકિંગ'])) {
      return const ExpenseSmartSuggestion(
        category: ExpenseCategory.supplies,
        paymentMode: PaymentMode.cash,
        fromHabitMemory: false,
      );
    }
    return null;
  }

  /// Checks if recurring monthly categories (`RENT`, `ELECTRICITY`) were logged
  /// in the previous 35 days (`> 25` days ago) and are missing in the last 25 days.
  List<ExpenseCategory> detectDueRecurringCategories({
    required List<WorkshopExpenseEntity> expenses,
    required int nowUtcMillis,
  }) {
    final due = <ExpenseCategory>[];
    for (final cat in const [ExpenseCategory.rent, ExpenseCategory.electricity]) {
      final matching = expenses
          .where((e) => e.category == cat && e.reversesExpenseId == null)
          .toList();
      if (matching.isEmpty) continue;
      final latestAt = matching.fold<int>(
        0,
        (maxAt, e) => e.transactionAt > maxAt ? e.transactionAt : maxAt,
      );
      final daysAgo = (nowUtcMillis - latestAt) ~/ _millisPerDay;
      if (daysAgo >= 26 && daysAgo <= 65) {
        due.add(cat);
      }
    }
    return due;
  }

  static bool _hasAny(String q, List<String> keywords) {
    for (final k in keywords) {
      final isAscii = k.codeUnits.every((c) => c < 128);
      if (isAscii) {
        if (RegExp('\\b${RegExp.escape(k)}').hasMatch(q)) return true;
      } else if (q.contains(k)) {
        return true;
      }
    }
    return false;
  }
}
