import '../models/allocation_bucket.dart';
import '../models/transaction_item.dart';

/// Pure-Dart merchant normalization rule (Prompt 03 A2).
///
/// Unifies variations like:
/// `"Pembayaran QRIS di Kopi Kenangan 123456"` and `"KOPI KENANGAN"`
/// into the exact same key `"kopi kenangan"`.
String merchantKey(String title) {
  var s = title.toLowerCase().trim();
  s = s.replaceAll(RegExp(r'\d{3,}'), ''); // transaction/account numbers
  s = s.replaceAll(
    RegExp(r'\b(ke merchant|pembayaran|bayar|qris|di|ke|via)\b'),
    ' ',
  );
  s = s.replaceAll(RegExp(r'[^a-z0-9& ]'), ' ');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

enum SpendingInsightKind {
  overBudget,
  spike,
  habit,
  peakDay,
  onTrack,
}

class SpendingInsight {
  final SpendingInsightKind kind;
  final String message;

  const SpendingInsight({
    required this.kind,
    required this.message,
  });
}

class SpendingMap {
  final double total;
  final double previousTotal;
  final List<BucketSpend> buckets; // spent > 0, sorted descending by spent
  final List<BucketSpend> plannedBuckets; // active non-system buckets for Plan vs Actual
  final List<DaySpend> days; // one entry per calendar date in the period
  final List<MerchantSpend> topMerchants; // max 8, sorted descending by spent
  final List<HabitInsight> habits; // merchants appearing >= 3x
  final SpendingInsight? headline;
  final double uncategorizedSpent;
  final double adminFeeSpent;

  const SpendingMap({
    required this.total,
    required this.previousTotal,
    required this.buckets,
    required this.plannedBuckets,
    required this.days,
    required this.topMerchants,
    required this.habits,
    required this.headline,
    required this.uncategorizedSpent,
    required this.adminFeeSpent,
  });

  static const empty = SpendingMap(
    total: 0,
    previousTotal: 0,
    buckets: [],
    plannedBuckets: [],
    days: [],
    topMerchants: [],
    habits: [],
    headline: null,
    uncategorizedSpent: 0,
    adminFeeSpent: 0,
  );
}

class BucketSpend {
  final int? bucketId; // null = Tanpa Pos
  final String name;
  final int colorValue;
  final int iconCodePoint;
  final bool isSaving;
  final bool isSystem;
  final double spent;
  final double allocated; // 0 for Tanpa Pos / Biaya Admin
  final double previousSpent;
  final List<MerchantSpend> merchants;

  const BucketSpend({
    required this.bucketId,
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
    this.isSaving = false,
    this.isSystem = false,
    required this.spent,
    required this.allocated,
    required this.previousSpent,
    required this.merchants,
  });

  double get usage => allocated <= 0 ? 0.0 : spent / allocated;

  /// Percentage change vs previous period (`null` if previousSpent <= 0).
  double? get deltaPercent {
    if (previousSpent <= 0) return null;
    return ((spent - previousSpent) / previousSpent) * 100.0;
  }

  /// Positive means over-budget amount (used to sort Plan vs Actual).
  double get overage => spent - allocated;
}

class DaySpend {
  final DateTime date;
  final double spent;
  final int count;

  const DaySpend({
    required this.date,
    required this.spent,
    required this.count,
  });
}

class MerchantSpend {
  final String key;
  final String label;
  final double spent;
  final int count;
  final int? dominantBucketId;

  const MerchantSpend({
    required this.key,
    required this.label,
    required this.spent,
    required this.count,
    required this.dominantBucketId,
  });
}

class HabitInsight {
  final String key;
  final String label;
  final int count;
  final double spent;
  final double halfSaving;
  final int? dominantBucketId;

  const HabitInsight({
    required this.key,
    required this.label,
    required this.count,
    required this.spent,
    required this.halfSaving,
    required this.dominantBucketId,
  });
}

/// Pure-Dart service computing [SpendingMap] without Flutter or SQLite deps.
abstract final class SpendingMapService {
  static const int _uncategorizedColor = 0xFF5A6577;
  static const int _uncategorizedIcon = 0xe574; // Icons.category_rounded
  static const int _adminFeeColor = 0xFFD97706;
  static const int _adminFeeIcon = 0xe529; // Icons.receipt_long_rounded

  static const List<String> _shortMonthsId = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static const List<String> _shortMonthsEn = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Pure-Dart payday-cycle helpers matching `AppFormatters`.
  static DateTime periodStart(DateTime anchor, int startDay) {
    final d = startDay.clamp(1, 28);
    return DateTime(anchor.year, anchor.month, d);
  }

  static DateTime periodEnd(DateTime anchor, int startDay) {
    final d = startDay.clamp(1, 28);
    if (d <= 1) {
      return DateTime(anchor.year, anchor.month + 1, 0, 23, 59, 59, 999);
    }
    return DateTime(anchor.year, anchor.month + 1, d - 1, 23, 59, 59, 999);
  }

  static bool isDateInRange(DateTime date, DateTime start, DateTime end) {
    final d = DateTime(date.year, date.month, date.day);
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    return !d.isBefore(s) && !d.isAfter(e);
  }

  /// Filters all transactions down to those inside the payday period for [anchor].
  static List<TransactionItem> transactionsInPeriod(
    List<TransactionItem> allTransactions, {
    required DateTime periodAnchor,
    int periodStartDay = 1,
  }) {
    final start = periodStart(periodAnchor, periodStartDay);
    final end = periodEnd(periodAnchor, periodStartDay);
    return allTransactions
        .where((t) => isDateInRange(t.date, start, end))
        .toList(growable: false);
  }

  /// Checks whether a transaction counts as real spending for Peta Pengeluaran (A1).
  static bool isCountableExpense(TransactionItem t) {
    return t.type == TransactionType.expense &&
        !t.isOpening &&
        t.source != 'adjustment';
  }

  /// Computes a full [SpendingMap] for the given period and its predecessor.
  static SpendingMap compute({
    required List<TransactionItem> periodTransactions,
    required List<TransactionItem> previousPeriodTransactions,
    required List<AllocationBucket> periodBuckets,
    List<AllocationBucket>? allBuckets,
    required double effectiveCapital,
    required DateTime periodStart,
    required DateTime periodEnd,
    bool isEnglish = false,
  }) {
    final lookup = <int, AllocationBucket>{};
    for (final b in (allBuckets ?? periodBuckets)) {
      if (b.id != null) lookup[b.id!] = b;
    }
    for (final b in periodBuckets) {
      if (b.id != null) lookup[b.id!] = b;
    }

    final effectivePeriodMap = <int, AllocationBucket>{
      for (final b in periodBuckets)
        if (b.id != null) b.id!: b,
    };

    final noBucketName = isEnglish ? 'No Bucket' : 'Tanpa Pos';
    final othersName = isEnglish ? 'Others' : 'Lainnya';

    // Filter countable expenses inside [periodStart, periodEnd]
    final expenses = periodTransactions
        .where(
          (t) =>
              isCountableExpense(t) &&
              isDateInRange(t.date, periodStart, periodEnd),
        )
        .toList(growable: false);

    final prevExpenses = previousPeriodTransactions
        .where(isCountableExpense)
        .toList(growable: false);

    // Previous period totals per bucketId (null = Tanpa Pos)
    final prevByBucket = <int?, double>{};
    double prevTotal = 0;
    for (final t in prevExpenses) {
      prevTotal += t.amount;
      prevByBucket[t.bucketId] = (prevByBucket[t.bucketId] ?? 0) + t.amount;
    }

    // Current period aggregation
    double total = 0;
    double uncatSpent = 0;
    double adminFeeSpent = 0;
    final spentByBucket = <int?, double>{};
    final txByBucket = <int?, List<TransactionItem>>{};
    final daySpent = <String, double>{};
    final dayCount = <String, int>{};

    for (final t in expenses) {
      total += t.amount;
      final bId = t.bucketId;
      spentByBucket[bId] = (spentByBucket[bId] ?? 0) + t.amount;
      (txByBucket[bId] ??= <TransactionItem>[]).add(t);

      if (bId == null) {
        uncatSpent += t.amount;
      } else {
        final b = lookup[bId];
        if (b != null && _isAdminFeeBucket(b)) {
          adminFeeSpent += t.amount;
        }
      }

      final dk = _dayKey(t.date);
      daySpent[dk] = (daySpent[dk] ?? 0) + t.amount;
      dayCount[dk] = (dayCount[dk] ?? 0) + 1;
    }

    // Build daily series covering EVERY calendar date in [periodStart, periodEnd]
    final startDate = DateTime(periodStart.year, periodStart.month, periodStart.day);
    final endDate = DateTime(periodEnd.year, periodEnd.month, periodEnd.day);
    final days = <DaySpend>[];
    var cursor = startDate;
    while (!cursor.isAfter(endDate)) {
      final dk = _dayKey(cursor);
      days.add(
        DaySpend(
          date: cursor,
          spent: daySpent[dk] ?? 0,
          count: dayCount[dk] ?? 0,
        ),
      );
      cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
    }

    // Helper to build MerchantSpend list from a subset of expenses
    List<MerchantSpend> buildMerchants(List<TransactionItem> list) {
      final grouped = <String, _MerchantAcc>{};
      for (final t in list) {
        final rawKey = merchantKey(t.title);
        final isGeneric = rawKey.length < 2;
        final key = isGeneric ? '__others__' : rawKey;
        final acc = grouped.putIfAbsent(key, () => _MerchantAcc(key, isGeneric));
        acc.spent += t.amount;
        acc.count += 1;
        final trimmed = t.title.trim();
        if (!isGeneric && trimmed.isNotEmpty) {
          acc.labelCounts[trimmed] = (acc.labelCounts[trimmed] ?? 0) + 1;
        }
        acc.bucketSpends[t.bucketId] =
            (acc.bucketSpends[t.bucketId] ?? 0) + t.amount;
      }

      final result = grouped.values.map((acc) {
        String label = othersName;
        if (!acc.isGeneric && acc.labelCounts.isNotEmpty) {
          var bestCount = -1;
          for (final entry in acc.labelCounts.entries) {
            if (entry.value > bestCount ||
                (entry.value == bestCount && entry.key.length < label.length)) {
              bestCount = entry.value;
              label = entry.key;
            }
          }
        }

        int? dominantBucket;
        double dominantSpend = -1;
        for (final entry in acc.bucketSpends.entries) {
          if (entry.value > dominantSpend) {
            dominantSpend = entry.value;
            dominantBucket = entry.key;
          }
        }

        return MerchantSpend(
          key: acc.key,
          label: label,
          spent: acc.spent,
          count: acc.count,
          dominantBucketId: dominantBucket,
        );
      }).toList();

      result.sort((a, b) {
        final cmp = b.spent.compareTo(a.spent);
        if (cmp != 0) return cmp;
        return b.count.compareTo(a.count);
      });
      return result;
    }

    // Build BucketSpend list for every bucket that had spending
    final bucketSpends = <BucketSpend>[];
    for (final entry in spentByBucket.entries) {
      final bId = entry.key;
      final spent = entry.value;
      if (spent <= 0) continue;

      final b = bId != null ? lookup[bId] : null;
      final effective = bId != null ? effectivePeriodMap[bId] : null;
      final isSystem = b != null && _isAdminFeeBucket(b);
      final allocated = (effective != null && !isSystem)
          ? effective.allocatedAmount(effectiveCapital)
          : 0.0;

      bucketSpends.add(
        BucketSpend(
          bucketId: bId,
          name: b?.name ?? noBucketName,
          colorValue: b?.colorValue ??
              (isSystem ? _adminFeeColor : _uncategorizedColor),
          iconCodePoint: b?.iconCodePoint ??
              (isSystem ? _adminFeeIcon : _uncategorizedIcon),
          isSaving: b?.isSaving ?? false,
          isSystem: isSystem,
          spent: spent,
          allocated: allocated,
          previousSpent: prevByBucket[bId] ?? 0,
          merchants: buildMerchants(txByBucket[bId] ?? const []),
        ),
      );
    }
    bucketSpends.sort((a, b) => b.spent.compareTo(a.spent));

    // Build plannedBuckets (all active non-system period buckets for Plan vs Actual,
    // sorted by largest overage / variance descending)
    final plannedBuckets = <BucketSpend>[];
    for (final b in periodBuckets) {
      if (_isAdminFeeBucket(b)) continue;
      final bId = b.id;
      final spent = spentByBucket[bId] ?? 0.0;
      plannedBuckets.add(
        BucketSpend(
          bucketId: bId,
          name: b.name,
          colorValue: b.colorValue,
          iconCodePoint: b.iconCodePoint,
          isSaving: b.isSaving,
          isSystem: false,
          spent: spent,
          allocated: b.allocatedAmount(effectiveCapital),
          previousSpent: prevByBucket[bId] ?? 0.0,
          merchants: buildMerchants(txByBucket[bId] ?? const []),
        ),
      );
    }
    plannedBuckets.sort((a, b) {
      final cmp = b.overage.compareTo(a.overage);
      if (cmp != 0) return cmp;
      return b.spent.compareTo(a.spent);
    });

    // Global merchants & habits
    final allMerchants = buildMerchants(expenses);
    final topMerchants = allMerchants.take(8).toList(growable: false);

    final habits = allMerchants
        .where((m) => m.key != '__others__' && m.count >= 3)
        .map(
          (m) => HabitInsight(
            key: m.key,
            label: m.label,
            count: m.count,
            spent: m.spent,
            halfSaving: m.spent / 2.0,
            dominantBucketId: m.dominantBucketId,
          ),
        )
        .toList(growable: false);

    final headline = total <= 0
        ? null
        : _buildHeadline(
            total: total,
            buckets: bucketSpends,
            days: days,
            habits: habits,
            isEnglish: isEnglish,
          );

    return SpendingMap(
      total: total,
      previousTotal: prevTotal,
      buckets: List.unmodifiable(bucketSpends),
      plannedBuckets: List.unmodifiable(plannedBuckets),
      days: List.unmodifiable(days),
      topMerchants: List.unmodifiable(topMerchants),
      habits: List.unmodifiable(habits),
      headline: headline,
      uncategorizedSpent: uncatSpent,
      adminFeeSpent: adminFeeSpent,
    );
  }

  static bool _isAdminFeeBucket(AllocationBucket b) {
    return b.isSystem || b.name.toLowerCase() == 'biaya admin';
  }

  /// Prioritized 5-rule headline selector (Prompt 03 A4).
  static SpendingInsight _buildHeadline({
    required double total,
    required List<BucketSpend> buckets,
    required List<DaySpend> days,
    required List<HabitInsight> habits,
    required bool isEnglish,
  }) {
    // Rule 1: Any bucket with allocated > 0 and usage >= 1.0
    final overBuckets = buckets
        .where((b) => !b.isSaving && !b.isSystem && b.allocated > 0 && b.usage >= 1.0)
        .toList()
      ..sort((a, b) => b.usage.compareTo(a.usage));
    if (overBuckets.isNotEmpty) {
      final top = overBuckets.first;
      final overPct = ((top.usage - 1.0) * 100).round();
      final msg = isEnglish
          ? '${top.name} is $overPct% over budget.'
          : 'Pos ${top.name} sudah lewat jatah $overPct%.';
      return SpendingInsight(kind: SpendingInsightKind.overBudget, message: msg);
    }

    // Rule 2: Any bucket up >= 30% vs previous period (where previousSpent > 0)
    final spiked = buckets
        .where((b) =>
            !b.isSaving &&
            b.previousSpent > 0 &&
            ((b.spent - b.previousSpent) / b.previousSpent) >= 0.30)
        .toList()
      ..sort((a, b) => (b.deltaPercent ?? 0).compareTo(a.deltaPercent ?? 0));
    if (spiked.isNotEmpty) {
      final top = spiked.first;
      final risePct = (top.deltaPercent ?? 0).round();
      final msg = isEnglish
          ? '${top.name} is up $risePct% from last period.'
          : '${top.name} naik $risePct% dari periode lalu.';
      return SpendingInsight(kind: SpendingInsightKind.spike, message: msg);
    }

    // Rule 3: Any habit with count >= 5
    final frequentHabits = habits.where((h) => h.count >= 5).toList()
      ..sort((a, b) {
        final c = b.count.compareTo(a.count);
        if (c != 0) return c;
        return b.spent.compareTo(a.spent);
      });
    if (frequentHabits.isNotEmpty) {
      final top = frequentHabits.first;
      final amt = _formatRupiahPure(top.spent);
      final msg = isEnglish
          ? '${top.label} already ${top.count}x this period, total $amt.'
          : '${top.label} sudah ${top.count}x periode ini, total $amt.';
      return SpendingInsight(kind: SpendingInsightKind.habit, message: msg);
    }

    // Rule 4: Peak day > 3x daily average across the period
    if (days.isNotEmpty) {
      final avg = total / days.length;
      DaySpend? peak;
      for (final d in days) {
        if (peak == null || d.spent > peak.spent) {
          peak = d;
        }
      }
      if (peak != null && avg > 0 && peak.spent > avg * 3.0) {
        final months = isEnglish ? _shortMonthsEn : _shortMonthsId;
        final dateLabel = '${peak.date.day} ${months[peak.date.month - 1]}';
        final amt = _formatRupiahPure(peak.spent);
        final msg = isEnglish
            ? '$dateLabel was your highest spend day: $amt.'
            : '$dateLabel jadi hari paling boros: $amt.';
        return SpendingInsight(kind: SpendingInsightKind.peakDay, message: msg);
      }
    }

    // Rule 5: On track
    final msg = isEnglish
        ? 'Your spending this period is still on plan.'
        : 'Pengeluaranmu periode ini masih sesuai rencana.';
    return SpendingInsight(kind: SpendingInsightKind.onTrack, message: msg);
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _formatRupiahPure(double amount) {
    final abs = amount.abs().round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < abs.length; i++) {
      if (i > 0 && (abs.length - i) % 3 == 0) buf.write('.');
      buf.write(abs[i]);
    }
    return amount < 0 ? '-Rp $buf' : 'Rp $buf';
  }
}

class _MerchantAcc {
  final String key;
  final bool isGeneric;
  double spent = 0;
  int count = 0;
  final Map<String, int> labelCounts = {};
  final Map<int?, double> bucketSpends = {};

  _MerchantAcc(this.key, this.isGeneric);
}
