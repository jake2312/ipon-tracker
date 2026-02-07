import 'package:flutter_test/flutter_test.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/domain/services/bulk_allocator.dart';

void main() {
  group('BulkAllocator', () {
    const allocator = BulkAllocator();

    test('distributes to incomplete days first in order', () {
      final start = DateTime(2026, 2, 1);
      final result = allocator.allocate(
        BulkAllocationInput(
          amount: 130,
          dailyGoalAmount: 100,
          startDate: start,
          existingTotalsByDateKey: {
            dateToKey(start): 50,
          },
        ),
      );

      expect(result.unallocatedAmount, 0);
      expect(result.allocations.length, 2);
      expect(result.allocations[0].date, start);
      expect(result.allocations[0].amount, 50);
      expect(result.allocations[1].date, start.add(const Duration(days: 1)));
      expect(result.allocations[1].amount, 80);
    });

    test('keeps remainder as unallocated when end date is reached', () {
      final start = DateTime(2026, 2, 1);
      final end = DateTime(2026, 2, 2);
      final result = allocator.allocate(
        BulkAllocationInput(
          amount: 250,
          dailyGoalAmount: 80,
          startDate: start,
          endDate: end,
          existingTotalsByDateKey: const {},
        ),
      );

      expect(result.allocations.length, 2);
      expect(result.allocations[0].amount, 80);
      expect(result.allocations[1].amount, 80);
      expect(result.unallocatedAmount, 90);
    });

    test('is deterministic for same input', () {
      final input = BulkAllocationInput(
        amount: 200,
        dailyGoalAmount: 80,
        startDate: DateTime(2026, 3, 1),
        existingTotalsByDateKey: const {
          '2026-03-01': 20,
          '2026-03-02': 80,
        },
      );

      final first = allocator.allocate(input);
      final second = allocator.allocate(input);

      expect(
        first.allocations.map((item) => '${dateToKey(item.date)}:${item.amount}').toList(),
        second.allocations.map((item) => '${dateToKey(item.date)}:${item.amount}').toList(),
      );
      expect(first.unallocatedAmount, second.unallocatedAmount);
    });

    test('allocates full amount in one day when daily goal is zero', () {
      final start = DateTime(2026, 1, 10);
      final result = allocator.allocate(
        BulkAllocationInput(
          amount: 300,
          dailyGoalAmount: 0,
          startDate: start,
          existingTotalsByDateKey: const {},
        ),
      );

      expect(result.unallocatedAmount, 0);
      expect(result.allocations.length, 1);
      expect(result.allocations.first.date, start);
      expect(result.allocations.first.amount, 300);
    });
  });
}
