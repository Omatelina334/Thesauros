import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/transaction_item.dart';
import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/month_pill.dart';
import '../widgets/period_calendar_card.dart';
import '../widgets/pressable_scale.dart';

class TransactionsScreen extends StatefulWidget {
  final GlobalKey? filterBarKey;
  final GlobalKey? calendarToggleKey;

  const TransactionsScreen({
    super.key,
    this.filterBarKey,
    this.calendarToggleKey,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  TransactionType? _filterType;
  bool _calendarView = false;
  DateTime? _selectedDate;
  String? _lastPeriodKey;

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final pal = context.palette;
    final hidden = provider.hideAmounts;

    if (_lastPeriodKey != provider.selectedPeriodKey) {
      _lastPeriodKey = provider.selectedPeriodKey;
      _selectedDate = null;
    }

    final items = provider.monthlyTransactions.where((t) {
      if (_filterType != null && t.type != _filterType) return false;
      if (_calendarView &&
          _selectedDate != null &&
          !_sameDay(t.date, _selectedDate!)) {
        return false;
      }
      return true;
    }).toList();

    final breakdown = provider.spendingBreakdown;
    final totalExpense = provider.monthlyExpense;
    final topItem = provider.topExpenseItem;

    final selectedDayExpense = _selectedDate == null
        ? 0.0
        : items
            .where((t) => t.type == TransactionType.expense)
            .fold(0.0, (s, t) => s + t.amount);

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: pal.canvas,
          title: Text(s.tabHistory),
          actions: [
            MonthPill(provider: provider),
            const SizedBox(width: 14),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 120),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      key: widget.filterBarKey,
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterPill(
                            label: s.filterAll,
                            selected: _filterType == null,
                            onTap: () => setState(() => _filterType = null),
                          ),
                          const SizedBox(width: 6),
                          _FilterPill(
                            label: s.filterExpense,
                            selected: _filterType == TransactionType.expense,
                            onTap: () => setState(
                              () => _filterType = TransactionType.expense,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _FilterPill(
                            label: s.filterIncome,
                            selected: _filterType == TransactionType.income,
                            onTap: () => setState(
                              () => _filterType = TransactionType.income,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    key: widget.calendarToggleKey,
                    height: 36,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: pal.oatmeal,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ViewModeIcon(
                          icon: Icons.view_list_rounded,
                          tooltip: s.listViewTooltip,
                          selected: !_calendarView,
                          onTap: () => setState(() {
                            _calendarView = false;
                            _selectedDate = null;
                          }),
                        ),
                        _ViewModeIcon(
                          icon: Icons.calendar_month_rounded,
                          tooltip: s.calendarViewTooltip,
                          selected: _calendarView,
                          onTap: () => setState(() => _calendarView = true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_calendarView) ...[
                PeriodCalendarCard(
                  periodStart: provider.selectedPeriodStart,
                  periodEnd: provider.selectedPeriodEnd,
                  today: provider.now,
                  selectedDate: _selectedDate,
                  transactions: provider.monthlyTransactions,
                  hideAmounts: hidden,
                  onSelectDate: (d) => setState(() => _selectedDate = d),
                ),
                const SizedBox(height: 12),
                if (_selectedDate != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: pal.oliveTint,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: pal.oliveBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppFormatters.shortDate(
                                  _selectedDate!,
                                  isEn: isEn,
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: pal.textPrimary,
                                ),
                              ),
                              Text(
                                selectedDayExpense > 0
                                    ? s.spentAmt(
                                        AppFormatters.rupiahOrMasked(
                                          selectedDayExpense,
                                          hidden: hidden,
                                        ),
                                      )
                                    : s.txCount(items.length),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: pal.oliveCardText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PressableScale(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              builder: (_) => AddTransactionSheet(
                                initialDate: _selectedDate,
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: pal.dockActiveBg,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              s.addQuickBtn,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: pal.dockActiveFg,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        PressableScale(
                          onTap: () => setState(() => _selectedDate = null),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: pal.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ] else if (breakdown.isNotEmpty && totalExpense > 0) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              s.spendByBucket,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: pal.textSecondary,
                              ),
                            ),
                            Text(
                              'Total ${AppFormatters.compactOrMasked(totalExpense, hidden: hidden, isEn: isEn)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: pal.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (var i = 0; i < breakdown.length; i++) ...[
                          _HorizontalSpendBar(
                            name: breakdown[i].name,
                            spent: breakdown[i].spent,
                            total: totalExpense,
                            color: breakdown[i].color,
                            hidden: hidden,
                          ),
                          if (i < breakdown.length - 1)
                            const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (items.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    child: Column(
                      children: [
                        Image.asset(
                          'assets/mascot/mascot_empty.png',
                          height: 84,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _selectedDate != null
                              ? s.noTxOnDate(
                                  AppFormatters.shortDate(
                                    _selectedDate!,
                                    isEn: isEn,
                                  ),
                                )
                              : s.noTxThisPeriod,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: pal.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.chestReadyHint,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: pal.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...items.map((item) {
                  final isIncome = item.type == TransactionType.income;
                  final bucket = provider.bucketById(item.bucketId);
                  final autoSource = item.autoSourceName;
                  final dateLabel = AppFormatters.shortDate(
                    item.date,
                    isEn: isEn,
                  );
                  final subtitle = isIncome
                      ? '${item.isOpening ? s.openingBalance : s.income} · $dateLabel'
                      : '${bucket?.name ?? s.noBucket}${autoSource != null ? ' · Auto $autoSource' : ''} · $dateLabel';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Dismissible(
                      key: ValueKey('tx_${item.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: pal.expense,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                        ),
                      ),
                      onDismissed: (_) {
                        provider.removeTransaction(item);
                        final messenger = ScaffoldMessenger.of(context);
                        messenger.clearSnackBars();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(s.deletedSnack(item.title)),
                            action: SnackBarAction(
                              label: s.undo,
                              onPressed: () {
                                provider.restoreTransaction(item);
                              },
                            ),
                          ),
                        );
                      },
                      child: GestureDetector(
                        onLongPress: item.isOpening
                            ? null
                            : () async {
                                HapticFeedback.mediumImpact();
                                final repeat = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(s.repeatTxTitle),
                                    content: Text(
                                      s.repeatTxBody(
                                        item.title,
                                        AppFormatters.rupiahOrMasked(
                                          item.amount,
                                          hidden: hidden,
                                        ),
                                        AppFormatters.shortDate(
                                          provider.defaultDateForSelectedPeriod,
                                          isEn: isEn,
                                        ),
                                      ),
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        height: 1.45,
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(false),
                                        child: Text(s.cancel),
                                      ),
                                      ElevatedButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(true),
                                        child: Text(s.repeatTxBtn),
                                      ),
                                    ],
                                  ),
                                );
                                if (repeat == true && context.mounted) {
                                  await provider.repeatTransactionToday(item);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                      ..clearSnackBars()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            s.repeatTxSnack(item.title),
                                          ),
                                        ),
                                      );
                                  }
                                }
                              },
                        child: PressableScale(
                          semanticsLabel: s.editTxSemantics(item.title),
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              builder: (_) =>
                                  AddTransactionSheet(existing: item),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isIncome ? pal.oliveTint : pal.cardSurface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isIncome ? pal.oliveBorder : pal.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: pal.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitle,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: isIncome
                                              ? pal.oliveDark
                                              : pal.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  hidden
                                      ? '${isIncome ? '+' : '-'}Rp ••••••'
                                      : '${isIncome ? '+' : '-'}${AppFormatters.rupiah(item.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: isIncome ? pal.income : pal.expense,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              if (!_calendarView && topItem != null && totalExpense > 0) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: pal.oatmeal,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: pal.border),
                  ),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/mascot/mascot_fly.png',
                        width: 52,
                        height: 42,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.birdNoteTitle,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                color: pal.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.birdNoteBody(
                                topItem.name,
                                ((topItem.spent / totalExpense) * 100).round(),
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: pal.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ]),
          ),
        ),
      ],
    );
  }
}

class _ViewModeIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _ViewModeIcon({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return PressableScale(
      semanticsLabel: tooltip,
      onTap: onTap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.uiTransition),
        curve: AppMotion.easeOut,
        width: 32,
        height: 30,
        decoration: BoxDecoration(
          color: selected ? pal.dockActiveBg : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Icon(
          icon,
          size: 17,
          color: selected ? pal.dockActiveFg : pal.textSecondary,
        ),
      ),
    );
  }
}

class _HorizontalSpendBar extends StatelessWidget {
  final String name;
  final double spent;
  final double total;
  final Color color;
  final bool hidden;

  const _HorizontalSpendBar({
    required this.name,
    required this.spent,
    required this.total,
    required this.color,
    this.hidden = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final ratio = total > 0 ? (spent / total).clamp(0.0, 1.0) : 0.0;
    final pct = (ratio * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: pal.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${AppFormatters.rupiahOrMasked(spent, hidden: hidden)} · $pct%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: pal.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: pal.oatmeal,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.uiTransition),
        curve: AppMotion.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? pal.dockActiveBg : pal.oatmeal,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? pal.dockActiveFg : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}
