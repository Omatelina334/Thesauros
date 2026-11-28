import 'dart:math';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:thesauros/models/allocation_bucket.dart';
import 'package:thesauros/models/transaction_item.dart';
import 'package:thesauros/services/spending_map_service.dart';
import 'package:thesauros/utils/squarify.dart';

void main() {
  final foodBucket = const AllocationBucket(
    id: 1,
    name: 'Makan & Minum',
    percentage: 30,
    colorValue: 0xFF7B9449,
    iconCodePoint: 0xe532,
  );
  final transportBucket = const AllocationBucket(
    id: 2,
    name: 'Transportasi',
    percentage: 20,
    colorValue: 0xFF8C6239,
    iconCodePoint: 0xe1d7,
  );
  final savingBucket = const AllocationBucket(
    id: 3,
    name: 'Tabungan',
    percentage: 50,
    colorValue: 0xFF3E635B,
    iconCodePoint: 0xe55d,
    isSaving: true,
  );

  final novStart = DateTime(2026, 11, 1);
  final novEnd = DateTime(2026, 11, 30, 23, 59, 59);

  TransactionItem tx({
    required double amount,
    required String title,
    required DateTime date,
    TransactionType type = TransactionType.expense,
    int? bucketId = 1,
    bool isOpening = false,
    String source = 'manual',
  }) {
    return TransactionItem(
      type: type,
      amount: amount,
      walletId: 1,
      toWalletId: type == TransactionType.transfer ? 1 : null,
      bucketId: bucketId,
      title: title,
      date: date,
      isOpening: isOpening,
      source: source,
    );
  }

  group('Prompt 03 Part A · SpendingMapService & Squarify', () {
    test('Adjustment, transfer, and Saldo Awal are excluded from spending', () {
      final map = SpendingMapService.compute(
        periodTransactions: [
          tx(amount: 500000, title: 'Saldo Awal', date: DateTime(2026, 11, 1), type: TransactionType.income, isOpening: true, source: 'opening'),
          tx(amount: 200000, title: 'Koreksi Saldo', date: DateTime(2026, 11, 2), source: 'adjustment', bucketId: null),
          tx(amount: 300000, title: 'BCA → GoPay', date: DateTime(2026, 11, 3), type: TransactionType.transfer, bucketId: null),
          tx(amount: 50000, title: 'Kopi Pagi', date: DateTime(2026, 11, 4), bucketId: 1),
          tx(amount: 25000, title: 'Parkir', date: DateTime(2026, 11, 5), bucketId: null),
        ],
        previousPeriodTransactions: const [],
        periodBuckets: [foodBucket, transportBucket, savingBucket],
        effectiveCapital: 1000000,
        periodStart: novStart,
        periodEnd: novEnd,
      );

      expect(map.total, 75000);
      expect(map.buckets.length, 2);
      expect(map.buckets.first.name, 'Makan & Minum');
      expect(map.buckets.first.spent, 50000);
      expect(map.buckets.last.name, 'Tanpa Pos');
      expect(map.buckets.last.spent, 25000);
      expect(map.uncategorizedSpent, 25000);
    });

    test('merchantKey normalizes QRIS prefixes, case, and reference numbers', () {
      expect(
        merchantKey('Pembayaran QRIS di Kopi Kenangan 123456'),
        merchantKey('KOPI KENANGAN'),
      );
      expect(
        merchantKey('Pembayaran QRIS di Kopi Kenangan 123456'),
        'kopi kenangan',
      );
      expect(
        merchantKey('Bayar ke merchant Indomaret 987654321'),
        merchantKey('Indomaret'),
      );
    });

    test('Habits only appear when count >= 3 and halfSaving == spent / 2', () {
      final map = SpendingMapService.compute(
        periodTransactions: [
          tx(amount: 20000, title: 'Kopi Kenangan', date: DateTime(2026, 11, 1)),
          tx(amount: 20000, title: 'KOPI KENANGAN', date: DateTime(2026, 11, 3)),
          tx(amount: 20000, title: 'Pembayaran QRIS di Kopi Kenangan 112233', date: DateTime(2026, 11, 5)),
          // Only 2x -> must NOT appear in habits
          tx(amount: 45000, title: 'Nasi Padang', date: DateTime(2026, 11, 6)),
          tx(amount: 45000, title: 'Nasi Padang', date: DateTime(2026, 11, 8)),
        ],
        previousPeriodTransactions: const [],
        periodBuckets: [foodBucket, transportBucket],
        effectiveCapital: 2000000,
        periodStart: novStart,
        periodEnd: novEnd,
      );

      expect(map.habits.length, 1);
      expect(map.habits.first.count, 3);
      expect(map.habits.first.spent, 60000);
      expect(map.habits.first.halfSaving, 30000);
    });

    group('Headline follows A4 priority rules (1 -> 2 -> 3 -> 4 -> 5)', () {
      test('Rule 1: overBudget beats spike, habit, and peakDay', () {
        final map = SpendingMapService.compute(
          periodTransactions: [
            for (var i = 1; i <= 6; i++)
              tx(amount: 60000, title: 'Kopi Kenangan', date: DateTime(2026, 11, i), bucketId: 1),
          ],
          previousPeriodTransactions: [
            tx(amount: 100000, title: 'Makan', date: DateTime(2026, 10, 5), bucketId: 1),
          ],
          periodBuckets: [foodBucket], // 30% of 1.000.000 = 300.000; spent 360.000 = 120% (+20%)
          effectiveCapital: 1000000,
          periodStart: novStart,
          periodEnd: novEnd,
        );
        expect(map.headline?.kind, SpendingInsightKind.overBudget);
        expect(map.headline?.message, contains('Makan & Minum'));
        expect(map.headline?.message, contains('20%'));
      });

      test('Rule 2: spike >= 30% beats habit and peakDay when not over budget', () {
        final map = SpendingMapService.compute(
          periodTransactions: [
            for (var i = 1; i <= 6; i++)
              tx(amount: 25000, title: 'Kopi Kenangan', date: DateTime(2026, 11, i), bucketId: 1),
          ], // total 150.000 (50% of 300.000), prev 100.000 -> +50% spike!
          previousPeriodTransactions: [
            tx(amount: 100000, title: 'Makan', date: DateTime(2026, 10, 5), bucketId: 1),
          ],
          periodBuckets: [foodBucket],
          effectiveCapital: 1000000,
          periodStart: novStart,
          periodEnd: novEnd,
        );
        expect(map.headline?.kind, SpendingInsightKind.spike);
        expect(map.headline?.message, contains('50%'));
      });

      test('Rule 3: habit count >= 5 beats peakDay', () {
        final map = SpendingMapService.compute(
          periodTransactions: [
            for (var i = 1; i <= 5; i++)
              tx(amount: 20000, title: 'Kopi Kenangan', date: DateTime(2026, 11, 1), bucketId: 1),
          ], // 100.000 on 1 day (peak > 3x avg), prev 100.000 (0% spike), under budget
          previousPeriodTransactions: [
            tx(amount: 100000, title: 'Makan', date: DateTime(2026, 10, 5), bucketId: 1),
          ],
          periodBuckets: [foodBucket],
          effectiveCapital: 1000000,
          periodStart: novStart,
          periodEnd: novEnd,
        );
        expect(map.headline?.kind, SpendingInsightKind.habit);
        expect(map.headline?.message, contains('5x'));
      });

      test('Rule 4: peakDay > 3x daily average triggers when no overBudget/spike/habit>=5', () {
        final map = SpendingMapService.compute(
          periodTransactions: [
            tx(amount: 200000, title: 'Belanja Bulanan', date: DateTime(2026, 11, 12), bucketId: 1),
          ], // 30 days -> avg 6.667, peak 200.000 > 20.000
          previousPeriodTransactions: [
            tx(amount: 200000, title: 'Belanja', date: DateTime(2026, 10, 5), bucketId: 1),
          ],
          periodBuckets: [foodBucket],
          effectiveCapital: 2000000, // food budget 600.000
          periodStart: novStart,
          periodEnd: novEnd,
        );
        expect(map.headline?.kind, SpendingInsightKind.peakDay);
        expect(map.headline?.message, contains('12 Nov'));
      });

      test('Rule 5: onTrack fallback when spending is spread calmly', () {
        final map = SpendingMapService.compute(
          periodTransactions: [
            for (var d = 1; d <= 20; d++)
              tx(amount: 10000, title: 'Item $d', date: DateTime(2026, 11, d), bucketId: 1),
          ], // avg 6.667, max day 10.000 (< 3x avg = 20.000), unique titles
          previousPeriodTransactions: const [],
          periodBuckets: [foodBucket],
          effectiveCapital: 2000000,
          periodStart: novStart,
          periodEnd: novEnd,
        );
        expect(map.headline?.kind, SpendingInsightKind.onTrack);
        expect(
          map.headline?.message,
          'Pengeluaranmu periode ini masih sesuai rencana.',
        );
      });
    });

    test('squarify conserves area within 1%, zero overlap, avg aspect ratio < 3', () {
      const bounds = Rect.fromLTWH(0, 0, 360, 280);
      final rng = Random(42);
      final values = List<double>.generate(8, (_) => 10 + rng.nextDouble() * 500);

      final rects = squarify(values, bounds);
      expect(rects.length, values.length);

      // Area conservation within 1%
      final totalRectArea = rects.fold<double>(0, (s, r) => s + r.width * r.height);
      final boundsArea = bounds.width * bounds.height;
      expect((totalRectArea - boundsArea).abs() / boundsArea, lessThan(0.01));

      // Zero overlap between any pair
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          final inter = rects[i].intersect(rects[j]);
          final interArea =
              (inter.width > 0 && inter.height > 0) ? inter.width * inter.height : 0.0;
          expect(interArea, lessThan(1e-3), reason: 'Rects $i and $j overlap');
        }
      }

      // Average aspect ratio < 3
      final avgAspect = rects.fold<double>(0, (s, r) {
        final ratio = max(r.width / r.height, r.height / r.width);
        return s + ratio;
      }) / rects.length;
      expect(avgAspect, lessThan(3.0));
    });

    test('Payday cycle (start day 25) captures 25 Nov to 24 Dec accurately', () {
      final anchor = DateTime(2026, 11, 1);
      final start = SpendingMapService.periodStart(anchor, 25);
      final end = SpendingMapService.periodEnd(anchor, 25);
      expect(start, DateTime(2026, 11, 25));
      expect(end.year, 2026);
      expect(end.month, 12);
      expect(end.day, 24);

      final all = [
        tx(amount: 10000, title: 'Before', date: DateTime(2026, 11, 24)),
        tx(amount: 20000, title: 'Start Day', date: DateTime(2026, 11, 25)),
        tx(amount: 30000, title: 'Mid Cycle', date: DateTime(2026, 12, 10)),
        tx(amount: 40000, title: 'End Day', date: DateTime(2026, 12, 24)),
        tx(amount: 50000, title: 'Next Cycle', date: DateTime(2026, 12, 25)),
      ];

      final filtered = SpendingMapService.transactionsInPeriod(
        all,
        periodAnchor: anchor,
        periodStartDay: 25,
      );
      final map = SpendingMapService.compute(
        periodTransactions: filtered,
        previousPeriodTransactions: const [],
        periodBuckets: [foodBucket],
        effectiveCapital: 1000000,
        periodStart: start,
        periodEnd: end,
      );

      expect(map.total, 90000); // 20k + 30k + 40k
      expect(map.days.length, 30); // Nov 25..30 (6) + Dec 1..24 (24) = 30 days
      expect(map.days.first.date, DateTime(2026, 11, 25));
      expect(map.days.first.spent, 20000);
      expect(map.days.last.date, DateTime(2026, 12, 24));
      expect(map.days.last.spent, 40000);
    });
  });
}
