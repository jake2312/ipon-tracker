import 'dart:math';

import 'package:ipon_tracker/core/utils/date_utils.dart';

class BulkAllocationInput {
  const BulkAllocationInput({
    required this.amount,
    required this.dailyGoalAmount,
    required this.startDate,
    required this.existingTotalsByDateKey,
    this.endDate,
    this.maxDays = 3650,
  });

  final double amount;
  final double dailyGoalAmount;
  final DateTime startDate;
  final DateTime? endDate;
  final Map<String, double> existingTotalsByDateKey;
  final int maxDays;
}

class PlannedAllocation {
  const PlannedAllocation({
    required this.date,
    required this.amount,
  });

  final DateTime date;
  final double amount;
}

class BulkAllocationResult {
  const BulkAllocationResult({
    required this.allocations,
    required this.unallocatedAmount,
  });

  final List<PlannedAllocation> allocations;
  final double unallocatedAmount;
}

class BulkAllocator {
  const BulkAllocator();

  BulkAllocationResult allocate(BulkAllocationInput input) {
    final normalizedStart = normalizeDate(input.startDate);
    final normalizedEnd = input.endDate != null ? normalizeDate(input.endDate!) : null;
    final dailyGoal = input.dailyGoalAmount;
    var remaining = max(0, input.amount);
    if (remaining == 0) {
      return const BulkAllocationResult(allocations: [], unallocatedAmount: 0);
    }

    if (dailyGoal <= 0) {
      return BulkAllocationResult(
        allocations: [PlannedAllocation(date: normalizedStart, amount: remaining)],
        unallocatedAmount: 0,
      );
    }

    final workingTotals = Map<String, double>.from(input.existingTotalsByDateKey);
    final plan = <PlannedAllocation>[];
    var cursor = normalizedStart;
    var traversed = 0;

    // Deterministic forward pass: always allocate earliest date first.
    while (remaining > 0) {
      if (normalizedEnd != null && cursor.isAfter(normalizedEnd)) {
        break;
      }
      if (traversed >= input.maxDays) {
        break;
      }

      final key = dateToKey(cursor);
      final existingTotal = workingTotals[key] ?? 0;
      // Only fill what this day still needs to hit the daily goal.
      final needed = max(0, dailyGoal - existingTotal);

      if (needed > 0) {
        final allocationAmount = min(needed, remaining);
        plan.add(PlannedAllocation(date: cursor, amount: allocationAmount));
        workingTotals[key] = existingTotal + allocationAmount;
        remaining -= allocationAmount;
      }

      cursor = cursor.add(const Duration(days: 1));
      traversed++;
    }

    return BulkAllocationResult(
      allocations: plan,
      unallocatedAmount: remaining,
    );
  }
}
