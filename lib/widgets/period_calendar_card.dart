import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'pressable_scale.dart';

class _DayTotals {
  double expense = 0;
  double income = 0;
}

/// Interactive daily calendar card for the selected period (supports both
/// standard calendar months and custom payday ranges like 25 Nov – 24 Des).
class PeriodCalendarCard extends StatelessWidget {
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime today;
  final DateTime? selectedDate;
  final List<TransactionItem> transactions;
  final ValueChanged<DateTime?> onSelectDate;
  final bool hideAmounts;

  const PeriodCalendarCard({
    super.key,
    required this.periodStart,
    required this.periodEnd,
    required this.today,
    required this.selectedDate,
    required this.transactions,
    required this.onSelectDate,
    this.hideAmounts = false,
  });

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _microAmount(double amount, {required bool isEn}) {
    if (hideAmounts) return '•••';
    if (amount >= 1e6) {
      final numStr = isEn
          ? (amount / 1e6).toStringAsFixed(1)
          : (amount / 1e6).toStringAsFixed(1).replaceAll('.', ',');
      return '$numStr${isEn ? 'M' : 'jt'}';
    }
    if (amount >= 1e3) {
      return '${(amount / 1e3).round()}${isEn ? 'K' : 'rb'}';
    }
    return '${amount.round()}';
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final s = context.s;
    final isEn = s.isEn;
    final startOnly =
        DateTime(periodStart.year, periodStart.month, periodStart.day);
    final endOnly = DateTime(periodEnd.year, periodEnd.month, periodEnd.day);
    final totalDays = endOnly.difference(startOnly).inDays + 1;

    final totalsByDay = <String, _DayTotals>{};
    for (final t in transactions) {
      final k = _dayKey(t.date);
      final agg = totalsByDay.putIfAbsent(k, _DayTotals.new);
      if (t.type == TransactionType.expense) {
        agg.expense += t.amount;
      } else if (t.type == TransactionType.income && !t.isOpening) {
        agg.income += t.amount;
      }
    }

    final leadingBlanks = startOnly.weekday - 1;
    final cells = <DateTime?>[
      for (var i = 0; i < leadingBlanks; i++) null,
      for (var i = 0; i < totalDays; i++) startOnly.add(Duration(days: i)),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final weekdays = s.weekdays;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        child: Column(
          children: [
            Row(
              children: [
                for (final wd in weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        wd,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: pal.textMuted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cells.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 2,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (ctx, index) {
                final day = cells[index];
                if (day == null) return const SizedBox.shrink();

                final isSelected =
                    selectedDate != null && _sameDay(day, selectedDate!);
                final isToday = _sameDay(day, today);
                final agg = totalsByDay[_dayKey(day)];
                final hasExpense = (agg?.expense ?? 0) > 0;
                final hasIncome = (agg?.income ?? 0) > 0;

                return PressableScale(
                  semanticsLabel: AppFormatters.shortDate(day, isEn: isEn),
                  onTap: () {
                    if (isSelected) {
                      onSelectDate(null);
                    } else {
                      onSelectDate(day);
                    }
                  },
                  child: AnimatedContainer(
                    duration: context.motion(const Duration(milliseconds: 160)),
                    curve: AppMotion.easeOut,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? pal.dockActiveBg
                          : isToday
                              ? pal.oliveTint
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: isToday && !isSelected
                          ? Border.all(color: pal.olive, width: 1.4)
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? pal.dockActiveFg
                                : pal.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (hasExpense)
                          Text(
                            _microAmount(agg!.expense, isEn: isEn),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? pal.heroAlert : pal.expense,
                            ),
                          )
                        else if (hasIncome)
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSelected ? pal.heroOlive : pal.income,
                              shape: BoxShape.circle,
                            ),
                          )
                        else
                          const SizedBox(height: 10),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
