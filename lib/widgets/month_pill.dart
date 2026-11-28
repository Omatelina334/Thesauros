import 'package:flutter/material.dart';

import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'brutal/brutal.dart';
import 'pressable_scale.dart';

/// Warm Brutal period selector pill (`paper` fill, 2dp border, zero shadow).
class MonthPill extends StatelessWidget {
  final FinanceProvider provider;
  final Color? backgroundColor;

  const MonthPill({
    super.key,
    required this.provider,
    this.backgroundColor,
  });

  void _openPeriodPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PeriodPickerSheet(provider: provider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final s = provider.strings;
    return BrutalBox(
      height: 36,
      fill: backgroundColor ?? c.paper,
      borderColor: c.border,
      borderWidth: AppShape.border,
      radius: AppShape.radiusPill,
      shadowOffset: Offset.zero,
      padding: EdgeInsets.zero,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: s.prevPeriodTooltip,
            icon: Icon(
              Icons.chevron_left_rounded,
              size: 18,
              color: c.text,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            constraints: const BoxConstraints(minWidth: 28, minHeight: 34),
            onPressed: () => provider.changeMonth(-1),
          ),
          PressableScale(
            semanticsLabel: s.pickPeriodSemantics(provider.selectedPeriodLabel),
            onTap: () => _openPeriodPicker(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    provider.selectedPeriodLabel,
                    style: AppType.caption(color: c.text).copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 15,
                    color: c.textSoft,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: s.nextPeriodTooltip,
            icon: Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: c.text,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            constraints: const BoxConstraints(minWidth: 28, minHeight: 34),
            onPressed: () => provider.changeMonth(1),
          ),
        ],
      ),
    );
  }
}

class _PeriodPickerSheet extends StatefulWidget {
  final FinanceProvider provider;
  const _PeriodPickerSheet({required this.provider});

  @override
  State<_PeriodPickerSheet> createState() => _PeriodPickerSheetState();
}

class _PeriodPickerSheetState extends State<_PeriodPickerSheet> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.provider.selectedMonth.year;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final provider = widget.provider;
    final s = provider.strings;
    final months = AppFormatters.shortMonths(isEn: provider.isEnglish);
    final selectedKey = provider.selectedPeriodKey;
    final currentKey = provider.currentPeriodKey;
    final activeKeys = provider.periodKeysWithTransactions;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(AppShape.radiusPill),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                IconButton(
                  tooltip: s.prevYearTooltip,
                  onPressed: () => setState(() => _year--),
                  icon: Icon(Icons.chevron_left_rounded, color: c.text),
                ),
                Text(
                  '$_year',
                  style: AppType.section(color: c.text),
                ),
                IconButton(
                  tooltip: s.nextYearTooltip,
                  onPressed: () => setState(() => _year++),
                  icon: Icon(Icons.chevron_right_rounded, color: c.text),
                ),
                const Spacer(),
                BrutalChip(
                  label: s.thisPeriod,
                  selected: selectedKey == currentKey,
                  onTap: () {
                    provider.jumpToPeriodKey(currentKey);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            if (provider.periodStartDay > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  s.activeCycleStart(provider.periodStartDay),
                  style: AppType.caption(color: c.textSoft),
                ),
              ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.65,
              ),
              itemBuilder: (ctx, i) {
                final monthNum = i + 1;
                final key = AppFormatters.monthKey(DateTime(_year, monthNum, 1));
                final isSelected = key == selectedKey;
                final isCurrent = key == currentKey;
                final hasData = activeKeys.contains(key);

                final activeFill = c.isDark ? AppColors.cream : AppColors.ink;
                final activeFg = c.isDark ? AppColors.ink : AppColors.cream;

                return PressableScale(
                  onTap: () {
                    provider.jumpToPeriodKey(key);
                    Navigator.of(context).pop();
                  },
                  child: BrutalBox(
                    fill: isSelected
                        ? activeFill
                        : isCurrent
                            ? c.oliveTint
                            : c.paper,
                    borderColor: c.border,
                    borderWidth: isSelected || isCurrent
                        ? AppShape.border
                        : AppShape.borderThin,
                    radius: AppShape.radiusInput,
                    shadowOffset: isSelected
                        ? AppShape.shadowSmall
                        : Offset.zero,
                    padding: EdgeInsets.zero,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          months[i],
                          style: AppType.bodyStrong(
                            color: isSelected ? activeFg : c.text,
                          ).copyWith(fontSize: 13),
                        ),
                        if (hasData) ...[
                          const SizedBox(height: 3),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSelected ? c.olive : c.oliveDark,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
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
