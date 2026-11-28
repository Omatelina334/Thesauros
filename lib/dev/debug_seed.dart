import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode;

import '../models/transaction_item.dart';
import '../providers/finance_provider.dart';

/// Debug-only performance stress seeder (Prompt 03 B8): inserts [count] dummy
/// expenses (default 2,000) spread across the selected period to verify smooth
/// 60 fps scrolling on Peta Pengeluaran (target: Samsung Galaxy M22).
Future<void> seedDebugSpendingMapTransactions(
  FinanceProvider provider, {
  int count = 2000,
}) async {
  if (!kDebugMode) return;
  final rng = Random(2026);
  final buckets = provider.selectableBuckets;
  if (buckets.isEmpty) return;

  final start = provider.selectedPeriodStart;
  final end = provider.selectedPeriodEnd;
  final spanDays = end.difference(start).inDays.clamp(1, 31);

  const merchants = [
    'Kopi Kenangan',
    'Pembayaran QRIS di Kopi Kenangan 884210',
    'Indomaret',
    'Alfamart',
    'Warung Padang Sederhana',
    'GrabFood',
    'GoRide',
    'Pertamina',
    'Tokopedia',
    'Bakso Malang',
    'Sate Taichan',
    'Netflix',
  ];

  // Record a matching opening balance so safeDailySpend stays realistic
  if (provider.effectiveCapital <= 0) {
    await provider.recordOpeningBalance(50000000);
  }

  for (var i = 0; i < count; i++) {
    final dayOffset = rng.nextInt(spanDays);
    final date = DateTime(
      start.year,
      start.month,
      start.day + dayOffset,
      8 + rng.nextInt(14),
      rng.nextInt(60),
    );
    final bucket = buckets[rng.nextInt(buckets.length)];
    final title = merchants[rng.nextInt(merchants.length)];
    final amount = (5 + rng.nextInt(45)) * 1000.0;
    await provider.addTransaction(
      TransactionItem(
        type: TransactionType.expense,
        amount: amount,
        walletId: provider.primaryWalletId,
        bucketId: bucket.id,
        title: title,
        date: date,
      ),
    );
  }
}
