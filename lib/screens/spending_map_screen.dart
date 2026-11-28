import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/finance_provider.dart';
import '../services/spending_map_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/brutal/brutal.dart';
import '../widgets/month_pill.dart';
import '../widgets/spending_treemap.dart';

/// Flagship 2.0 screen: **Peta Pengeluaran** (4 interactive drill-down sections).
/// Connected directly to Tab 1 ("Peta") in HomeShell's Warm Brutal dock.
class SpendingMapScreen extends StatefulWidget {
  final VoidCallback onAddExpense;
  final VoidCallback onOpenUncategorized;

  const SpendingMapScreen({
    super.key,
    required this.onAddExpense,
    required this.onOpenUncategorized,
  });

  @override
  State<SpendingMapScreen> createState() => _SpendingMapScreenState();
}

class _SpendingMapScreenState extends State<SpendingMapScreen> {
  bool _comparePrev = false;

  void _openBucketDetail(BuildContext context, BucketSpend bucket) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BucketDetailScreen(bucketSpend: bucket),
      ),
    );
  }

  void _openDayTransactionsSheet(
    BuildContext context,
    FinanceProvider provider,
    DaySpend day,
  ) {
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final txs = provider.monthlyTransactions
        .where(
          (t) =>
              SpendingMapService.isCountableExpense(t) &&
              t.date.year == day.date.year &&
              t.date.month == day.date.month &&
              t.date.day == day.date.day,
        )
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.border.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(AppShape.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: AppShape.s12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppFormatters.shortDate(day.date, isEn: isEn),
                    style: AppType.section(color: c.text),
                  ),
                  Text(
                    AppFormatters.rupiahOrMasked(
                      day.spent,
                      hidden: provider.hideAmounts,
                    ),
                    style: AppType.amount(size: 16, color: c.terracotta),
                  ),
                ],
              ),
              const SizedBox(height: AppShape.s12),
              if (txs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    s.noTxThisDay,
                    textAlign: TextAlign.center,
                    style: AppType.caption(color: c.textSoft),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: txs.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1.5,
                      thickness: AppShape.borderThin,
                      color: c.border.withValues(alpha: 0.15),
                    ),
                    itemBuilder: (_, i) {
                      final tx = txs[i];
                      final b = provider.bucketById(tx.bucketId);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          tx.title,
                          style: AppType.bodyStrong(color: c.text),
                        ),
                        subtitle: Text(
                          b?.name ?? s.noBucket,
                          style: AppType.caption(color: c.textSoft),
                        ),
                        trailing: Text(
                          provider.hideAmounts
                              ? '-Rp ••••••'
                              : '-${AppFormatters.rupiah(tx.amount)}',
                          style: AppType.amount(size: 14, color: c.text),
                        ),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => AddTransactionSheet(existing: tx),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openMerchantTransactionsSheet(
    BuildContext context,
    FinanceProvider provider,
    String key,
    String label,
    double totalSpent,
  ) {
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final txs = provider.monthlyTransactions
        .where((t) {
          if (!SpendingMapService.isCountableExpense(t)) return false;
          final k = merchantKey(t.title);
          if (key == '__others__') return k.length < 2;
          return k == key;
        })
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.border.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(AppShape.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: AppShape.s12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '$label · ${txs.length}x',
                      style: AppType.section(color: c.text),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppShape.s8),
                  Text(
                    AppFormatters.rupiahOrMasked(
                      totalSpent,
                      hidden: provider.hideAmounts,
                    ),
                    style: AppType.amount(size: 16, color: c.text),
                  ),
                ],
              ),
              const SizedBox(height: AppShape.s12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: txs.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1.5,
                    thickness: AppShape.borderThin,
                    color: c.border.withValues(alpha: 0.15),
                  ),
                  itemBuilder: (_, i) {
                    final tx = txs[i];
                    final b = provider.bucketById(tx.bucketId);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        tx.title,
                        style: AppType.bodyStrong(color: c.text),
                      ),
                      subtitle: Text(
                        '${b?.name ?? s.noBucket} · ${AppFormatters.shortDate(tx.date, isEn: isEn)}',
                        style: AppType.caption(color: c.textSoft),
                      ),
                      trailing: Text(
                        provider.hideAmounts
                            ? '-Rp ••••••'
                            : '-${AppFormatters.rupiah(tx.amount)}',
                        style: AppType.amount(size: 14, color: c.text),
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => AddTransactionSheet(existing: tx),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _maskHeadlineIfHidden(String raw, bool hidden) {
    if (!hidden) return raw;
    return raw.replaceAll(RegExp(r'Rp\s?[0-9.,]+'), 'Rp ••••••');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final hidden = provider.hideAmounts;
    final map = provider.spendingMap;

    final bottomPadding =
        64.0 + 16.0 + 32.0 + MediaQuery.paddingOf(context).bottom;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: c.cream,
          surfaceTintColor: Colors.transparent,
          titleSpacing: AppShape.s16,
          title: Text(
            s.spendingMapTitle,
            style: AppType.title(color: c.text),
          ),
          actions: [
            MonthPill(provider: provider),
            const SizedBox(width: AppShape.s16),
          ],
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppShape.s16,
            AppShape.s8,
            AppShape.s16,
            bottomPadding,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate(
              map.total <= 0
                  ? [
                      const SizedBox(height: AppShape.s12),
                      BrutalBox(
                        fill: c.paper,
                        padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
                        child: Column(
                          children: [
                            const ThesySprite(
                              asset: 'assets/mascot/thesy_map.png',
                              size: 140,
                            ),
                            const SizedBox(height: AppShape.s16),
                            Text(
                              s.emptyMapBody,
                              textAlign: TextAlign.center,
                              style: AppType.body(color: c.text)
                                  .copyWith(height: 1.45),
                            ),
                            const SizedBox(height: AppShape.s20),
                            BrutalButton.primary(
                              label: s.logExpenseBtn,
                              onTap: widget.onAddExpense,
                            ),
                          ],
                        ),
                      ),
                    ]
                  : [
                      // B1. Insight Card + Period Comparison Toggle
                      BrutalBox(
                        fill: c.goldTint,
                        padding: const EdgeInsets.all(AppShape.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const ThesySprite(
                                  asset: 'assets/mascot/thesy_map.png',
                                  size: 56,
                                ),
                                const SizedBox(width: AppShape.s12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _maskHeadlineIfHidden(
                                          map.headline?.message ?? '',
                                          hidden,
                                        ),
                                        style: AppType.bodyStrong(color: c.text),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${s.expense}: ${AppFormatters.rupiahOrMasked(map.total, hidden: hidden)}',
                                        style: AppType.caption(color: c.textSoft),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppShape.s12),
                            BrutalSegmented<bool>(
                              height: 40,
                              value: _comparePrev,
                              options: [
                                (false, s.periodThis),
                                (true, s.periodVsPrev),
                              ],
                              onChanged: (v) => setState(() => _comparePrev = v),
                            ),
                          ],
                        ),
                      ),

                      // B2. Section 1: "Ke mana uangmu pergi" (Squarified Treemap)
                      const SizedBox(height: AppShape.s24),
                      SectionHeader(title: s.whereMoneyWent),
                      const SizedBox(height: AppShape.s8),
                      SpendingTreemap(
                        height: 280,
                        compact: false,
                        hideAmounts: hidden,
                        showDelta: _comparePrev,
                        isEnglish: isEn,
                        othersLabel: s.othersLabel,
                        overStickerLabel: s.overSticker,
                        saveStickerLabel: s.saveSticker,
                        items: [
                          for (final b in map.buckets)
                            TreemapBlockData(
                              id: '${b.bucketId ?? 'uncat'}_${b.name}',
                              label: b.name,
                              value: b.spent,
                              baseColor: Color(b.colorValue),
                              usage: b.usage,
                              isSaving: b.isSaving,
                              deltaPercent: b.deltaPercent,
                              onTap: () => _openBucketDetail(context, b),
                            ),
                        ],
                      ),

                      // B3. Section 2: "Rencana vs kenyataan"
                      const SizedBox(height: AppShape.s24),
                      SectionHeader(title: s.planVsActual),
                      const SizedBox(height: AppShape.s8),
                      BrutalBox(
                        fill: c.paper,
                        padding: const EdgeInsets.all(AppShape.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < map.plannedBuckets.length; i++) ...[
                              _PlanVsActualRow(
                                bucket: map.plannedBuckets[i],
                                hidden: hidden,
                                isEn: isEn,
                                showDelta: _comparePrev,
                                onTap: () => _openBucketDetail(
                                  context,
                                  map.plannedBuckets[i],
                                ),
                              ),
                              if (i < map.plannedBuckets.length - 1)
                                const SizedBox(height: AppShape.s16),
                            ],
                            if (map.uncategorizedSpent > 0 ||
                                map.adminFeeSpent > 0) ...[
                              if (map.plannedBuckets.isNotEmpty) ...[
                                const SizedBox(height: AppShape.s16),
                                Divider(
                                  height: 1.5,
                                  thickness: AppShape.borderThin,
                                  color: c.border.withValues(alpha: 0.15),
                                ),
                                const SizedBox(height: AppShape.s12),
                              ],
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${s.noBucket} ${AppFormatters.compactOrMasked(map.uncategorizedSpent, hidden: hidden, isEn: isEn)}'
                                      ' · ${s.adminFeeBucketName} ${AppFormatters.compactOrMasked(map.adminFeeSpent, hidden: hidden, isEn: isEn)}',
                                      style: AppType.caption(color: c.textSoft),
                                    ),
                                  ),
                                  if (map.uncategorizedSpent > 0)
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: widget.onOpenUncategorized,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                          horizontal: 4,
                                        ),
                                        child: Text(
                                          s.manageArrow,
                                          style: AppType.caption(
                                            color: c.oliveDark,
                                          ).copyWith(fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      // B4. Section 3: "Peta waktu" (Quantile Heatmap Calendar)
                      const SizedBox(height: AppShape.s24),
                      SectionHeader(title: s.timeMapTitle),
                      const SizedBox(height: AppShape.s8),
                      _TimeHeatmapCard(
                        days: map.days,
                        totalSpent: map.total,
                        today: provider.now,
                        weekdays: s.weekdays,
                        legendLabel: s.lessToMore,
                        onTapDay: (d) =>
                            _openDayTransactionsSheet(context, provider, d),
                      ),

                      // B5. Section 4: "Tempat & kebiasaan"
                      const SizedBox(height: AppShape.s24),
                      SectionHeader(title: s.placesAndHabitsTitle),
                      const SizedBox(height: AppShape.s8),
                      if (map.habits.isNotEmpty) ...[
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: map.habits.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: AppShape.s12),
                            itemBuilder: (_, i) {
                              final h = map.habits[i];
                              return GestureDetector(
                                onTap: () => _openMerchantTransactionsSheet(
                                  context,
                                  provider,
                                  h.key,
                                  h.label,
                                  h.spent,
                                ),
                                child: BrutalBox(
                                  width: 248,
                                  fill: c.oliveTint,
                                  shadowOffset: AppShape.shadowSmall,
                                  padding: const EdgeInsets.all(AppShape.s12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${h.label} · ${h.count}x · ${AppFormatters.rupiahOrMasked(h.spent, hidden: hidden)}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppType.bodyStrong(color: c.text)
                                            .copyWith(fontSize: 13),
                                      ),
                                      Text(
                                        s.habitHalfSaving(
                                          AppFormatters.rupiahOrMasked(
                                            h.halfSaving,
                                            hidden: hidden,
                                          ),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppType.caption(
                                          color: c.oliveDark,
                                        ).copyWith(fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: AppShape.s12),
                      ],
                      BrutalBox(
                        fill: c.paper,
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < map.topMerchants.length; i++) ...[
                              _MerchantRow(
                                merchant: map.topMerchants[i],
                                bucketName: provider
                                        .bucketById(
                                          map.topMerchants[i].dominantBucketId,
                                        )
                                        ?.name ??
                                    s.noBucket,
                                hidden: hidden,
                                onTap: () => _openMerchantTransactionsSheet(
                                  context,
                                  provider,
                                  map.topMerchants[i].key,
                                  map.topMerchants[i].label,
                                  map.topMerchants[i].spent,
                                ),
                              ),
                              if (i < map.topMerchants.length - 1)
                                Divider(
                                  height: 1.5,
                                  thickness: AppShape.borderThin,
                                  color: c.border.withValues(alpha: 0.15),
                                  indent: AppShape.s16,
                                  endIndent: AppShape.s16,
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanVsActualRow extends StatelessWidget {
  final BucketSpend bucket;
  final bool hidden;
  final bool isEn;
  final bool showDelta;
  final VoidCallback onTap;

  const _PlanVsActualRow({
    required this.bucket,
    required this.hidden,
    required this.isEn,
    required this.showDelta,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fillColor = bucket.isSaving
        ? c.olive
        : BrutalProgressBar.fillColorForRatio(bucket.usage, c);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        bucket.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.bodyStrong(color: c.text),
                      ),
                    ),
                    if (showDelta && bucket.deltaPercent != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '${bucket.deltaPercent! >= 0 ? '▲' : '▼'} ${bucket.deltaPercent!.abs().round()}%',
                        style: AppType.caption(
                          color: bucket.deltaPercent! >= 0
                              ? c.terracotta
                              : c.oliveDark,
                        ).copyWith(fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppShape.s8),
              Text(
                '${AppFormatters.compactOrMasked(bucket.spent, hidden: hidden, isEn: isEn)} / ${AppFormatters.compactOrMasked(bucket.allocated, hidden: hidden, isEn: isEn)}',
                style: AppType.caption(
                  color: bucket.usage >= 1.0 && !bucket.isSaving
                      ? c.terracotta
                      : c.textSoft,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _DualPlanBar(
            spent: bucket.spent,
            allocated: bucket.allocated,
            fillColor: fillColor,
            terracotta: c.terracotta,
            terracottaTint: c.terracottaTint,
            borderColor: c.border,
            paperColor: c.paper,
          ),
        ],
      ),
    );
  }
}

/// Dual bar: ink outline box = allocated budget; fill = spent.
/// When `spent > allocated`, the excess protrudes PAST the right edge of the
/// outline box with diagonal terracotta stripes!
class _DualPlanBar extends StatelessWidget {
  final double spent;
  final double allocated;
  final Color fillColor;
  final Color terracotta;
  final Color terracottaTint;
  final Color borderColor;
  final Color paperColor;

  const _DualPlanBar({
    required this.spent,
    required this.allocated,
    required this.fillColor,
    required this.terracotta,
    required this.terracottaTint,
    required this.borderColor,
    required this.paperColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      width: double.infinity,
      child: CustomPaint(
        painter: _DualPlanBarPainter(
          spent: spent,
          allocated: allocated,
          fillColor: fillColor,
          terracotta: terracotta,
          terracottaTint: terracottaTint,
          borderColor: borderColor,
          paperColor: paperColor,
        ),
      ),
    );
  }
}

class _DualPlanBarPainter extends CustomPainter {
  final double spent;
  final double allocated;
  final Color fillColor;
  final Color terracotta;
  final Color terracottaTint;
  final Color borderColor;
  final Color paperColor;

  const _DualPlanBarPainter({
    required this.spent,
    required this.allocated,
    required this.fillColor,
    required this.terracotta,
    required this.terracottaTint,
    required this.borderColor,
    required this.paperColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final isOver = allocated > 0 && spent > allocated;
    final maxRef = isOver
        ? math.min(spent, allocated * 1.55)
        : (allocated > 0 ? allocated : math.max(spent, 1.0));
    final planW = allocated > 0
        ? (allocated / maxRef).clamp(0.45, 1.0) * size.width
        : size.width;
    final fillW = allocated > 0
        ? (spent / allocated).clamp(0.0, 1.0) * planW
        : (spent > 0 ? size.width : 0.0);

    // 1. If over budget, draw protruding diagonal-striped overflow past planW
    if (isOver) {
      final overW = (size.width - planW).clamp(8.0, size.width * 0.55);
      final overRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(planW - 4, 1, overW + 4, size.height - 2),
        topRight: radius,
        bottomRight: radius,
      );
      canvas.save();
      canvas.clipRRect(overRect);
      canvas.drawRect(overRect.outerRect, Paint()..color = terracottaTint);
      final stripePaint = Paint()
        ..color = terracotta
        ..strokeWidth = 2.4;
      for (double x = overRect.left - size.height;
          x < overRect.right + size.height;
          x += 7.0) {
        canvas.drawLine(
          Offset(x, overRect.bottom),
          Offset(x + size.height, overRect.top),
          stripePaint,
        );
      }
      canvas.restore();
      canvas.drawRRect(
        overRect,
        Paint()
          ..color = terracotta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // 2. Plan outline box (track + progress fill inside)
    final planRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.75, 0.75, math.max(0, planW - 1.5), size.height - 1.5),
      radius,
    );
    canvas.save();
    canvas.clipRRect(planRRect);
    canvas.drawRect(planRRect.outerRect, Paint()..color = paperColor);
    if (fillW > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, fillW, size.height),
        Paint()..color = fillColor,
      );
    }
    canvas.restore();

    canvas.drawRRect(
      planRRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(_DualPlanBarPainter old) =>
      old.spent != spent ||
      old.allocated != allocated ||
      old.fillColor != fillColor ||
      old.borderColor != borderColor;
}

class _TimeHeatmapCard extends StatelessWidget {
  final List<DaySpend> days;
  final double totalSpent;
  final DateTime today;
  final List<String> weekdays;
  final String legendLabel;
  final ValueChanged<DaySpend> onTapDay;

  const _TimeHeatmapCard({
    required this.days,
    required this.totalSpent,
    required this.today,
    required this.weekdays,
    required this.legendLabel,
    required this.onTapDay,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    if (days.isEmpty) return const SizedBox.shrink();

    final nonZero = days.where((d) => d.spent > 0).map((d) => d.spent).toList()
      ..sort();
    double q(double p) {
      if (nonZero.isEmpty) return 0;
      final idx = ((nonZero.length - 1) * p).round().clamp(0, nonZero.length - 1);
      return nonZero[idx];
    }

    final q25 = q(0.25);
    final q50 = q(0.50);
    final q75 = q(0.75);
    final avgDaily = totalSpent / days.length;
    final spikeThreshold = avgDaily * 3.0;

    final level1 = c.oliveTint;
    final level2 = Color.lerp(c.oliveTint, c.olive, 0.35)!;
    final level3 = Color.lerp(c.oliveTint, c.olive, 0.68)!;
    final level4 = c.olive;

    final leadingBlanks = days.first.date.weekday - 1; // Mon=1 -> 0 blanks
    final totalCells = leadingBlanks + days.length;
    final rows = (totalCells / 7).ceil();

    Color colorForDay(DaySpend d) {
      if (d.spent <= 0) return c.paper;
      if (avgDaily > 0 && d.spent > spikeThreshold) return c.gold;
      if (d.spent <= q25) return level1;
      if (d.spent <= q50) return level2;
      if (d.spent <= q75) return level3;
      return level4;
    }

    return RepaintBoundary(
      child: BrutalBox(
        fill: c.paper,
        padding: const EdgeInsets.all(AppShape.s16),
        child: Column(
          children: [
            Row(
              children: [
                for (final w in weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: AppType.caption(color: c.textSoft)
                            .copyWith(fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppShape.s8),
            for (var r = 0; r < rows; r++) ...[
              Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(2.5),
                        child: _buildDayCell(
                          index: r * 7 + col - leadingBlanks,
                          c: c,
                          colorForDay: colorForDay,
                          avgDaily: avgDaily,
                          spikeThreshold: spikeThreshold,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppShape.s12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  legendLabel,
                  style: AppType.caption(color: c.textSoft)
                      .copyWith(fontSize: 11),
                ),
                const SizedBox(width: AppShape.s8),
                for (final swatch in [c.paper, level1, level2, level3, level4, c.gold])
                  Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.only(left: 4),
                    decoration: BoxDecoration(
                      color: swatch,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: c.border,
                        width: 1.2,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCell({
    required int index,
    required AppColorsData c,
    required Color Function(DaySpend) colorForDay,
    required double avgDaily,
    required double spikeThreshold,
  }) {
    if (index < 0 || index >= days.length) {
      return const SizedBox(height: 36);
    }
    final d = days[index];
    final isToday = d.date.year == today.year &&
        d.date.month == today.month &&
        d.date.day == today.day;
    final isSpike = avgDaily > 0 && d.spent > spikeThreshold;
    final bg = colorForDay(d);
    final fg = (bg == c.olive || bg == c.gold) ? AppColors.ink : c.text;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTapDay(d);
      },
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppShape.radiusSm),
          border: Border.all(
            color: (isToday || isSpike)
                ? c.border
                : c.border.withValues(alpha: 0.25),
            width: isToday
                ? 2.4
                : isSpike
                    ? AppShape.border
                    : 1.0,
          ),
        ),
        child: Center(
          child: Text(
            '${d.date.day}',
            style: AppType.caption(color: fg).copyWith(
              fontWeight:
                  (isToday || d.spent > 0) ? FontWeight.w800 : FontWeight.w500,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _MerchantRow extends StatelessWidget {
  final MerchantSpend merchant;
  final String bucketName;
  final bool hidden;
  final VoidCallback onTap;

  const _MerchantRow({
    required this.merchant,
    required this.bucketName,
    required this.hidden,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppShape.s16,
          vertical: AppShape.s12,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    merchant.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.bodyStrong(color: c.text),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        '${merchant.count}x',
                        style: AppType.caption(color: c.textSoft),
                      ),
                      const SizedBox(width: AppShape.s8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.oliveTint,
                          borderRadius:
                              BorderRadius.circular(AppShape.radiusPill),
                          border: Border.all(
                            color: c.border,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          bucketName,
                          style: AppType.caption(color: c.text)
                              .copyWith(fontSize: 10.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppShape.s8),
            Text(
              AppFormatters.rupiahOrMasked(merchant.spent, hidden: hidden),
              style: AppType.amount(size: 14, color: c.text),
            ),
          ],
        ),
      ),
    );
  }
}

/// B6. Drill-down screen for a single budget bucket tapped from the Treemap or
/// Plan vs Actual section.
class BucketDetailScreen extends StatelessWidget {
  final BucketSpend bucketSpend;

  const BucketDetailScreen({super.key, required this.bucketSpend});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final hidden = provider.hideAmounts;

    // Resolve live BucketSpend for the current period in case user edits a tx
    final liveBucket = provider.spendingMap.buckets
            .where((b) => b.bucketId == bucketSpend.bucketId)
            .firstOrNull ??
        bucketSpend;
    final bucketColor = Color(liveBucket.colorValue);
    final headerTint = Color.lerp(c.paper, bucketColor, 0.22)!;

    final history4 = provider.bucketHistoryLast4Periods(liveBucket.bucketId);
    final txs = provider.monthlyTransactions
        .where(
          (t) =>
              SpendingMapService.isCountableExpense(t) &&
              t.bucketId == liveBucket.bucketId,
        )
        .toList();

    return Scaffold(
      backgroundColor: c.cream,
      appBar: AppBar(
        backgroundColor: headerTint,
        surfaceTintColor: Colors.transparent,
        title: Text(
          liveBucket.name,
          style: AppType.title(color: c.text),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(AppShape.border),
          child: Container(height: AppShape.border, color: c.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppShape.s16,
          AppShape.s16,
          AppShape.s16,
          AppShape.s32,
        ),
        children: [
          // Progress summary card
          BrutalBox(
            fill: headerTint,
            padding: const EdgeInsets.all(AppShape.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppFormatters.rupiahOrMasked(liveBucket.spent, hidden: hidden),
                  style: AppType.display(size: 30, color: c.text),
                ),
                const SizedBox(height: 4),
                Text(
                  liveBucket.allocated > 0
                      ? s.bucketDetailOf(
                          AppFormatters.compactOrMasked(
                            liveBucket.spent,
                            hidden: hidden,
                            isEn: isEn,
                          ),
                          AppFormatters.compactOrMasked(
                            liveBucket.allocated,
                            hidden: hidden,
                            isEn: isEn,
                          ),
                        )
                      : provider.selectedPeriodLabel,
                  style: AppType.caption(color: c.textSoft),
                ),
                if (liveBucket.allocated > 0) ...[
                  const SizedBox(height: AppShape.s12),
                  BrutalProgressBar(
                    value: liveBucket.usage,
                    height: 16,
                    overrideFill: liveBucket.isSaving ? c.olive : null,
                  ),
                ],
              ],
            ),
          ),

          // Merchant treemap inside this bucket
          if (liveBucket.merchants.isNotEmpty) ...[
            const SizedBox(height: AppShape.s24),
            SectionHeader(title: s.merchantsInBucket),
            const SizedBox(height: AppShape.s8),
            SpendingTreemap(
              height: 200,
              hideAmounts: hidden,
              isEnglish: isEn,
              othersLabel: s.othersLabel,
              items: [
                for (var i = 0; i < liveBucket.merchants.length; i++)
                  TreemapBlockData(
                    id: liveBucket.merchants[i].key,
                    label: liveBucket.merchants[i].label,
                    value: liveBucket.merchants[i].spent,
                    baseColor: AppFormatters
                        .paletteColors[i % AppFormatters.paletteColors.length],
                  ),
              ],
            ),
          ],

          // 4-period brutal bar chart
          const SizedBox(height: AppShape.s24),
          SectionHeader(title: s.last4Periods),
          const SizedBox(height: AppShape.s8),
          _Brutal4PeriodChart(
            points: history4,
            barColor: bucketColor,
            hidden: hidden,
            isEn: isEn,
          ),

          // Transactions list in this bucket
          const SizedBox(height: AppShape.s24),
          SectionHeader(title: s.recentTransactions),
          const SizedBox(height: AppShape.s8),
          BrutalBox(
            fill: c.paper,
            padding: EdgeInsets.zero,
            child: txs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppShape.s20),
                    child: Text(
                      s.noTxThisPeriod,
                      textAlign: TextAlign.center,
                      style: AppType.caption(color: c.textSoft),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < txs.length; i++) ...[
                        ListTile(
                          title: Text(
                            txs[i].title,
                            style: AppType.bodyStrong(color: c.text),
                          ),
                          subtitle: Text(
                            AppFormatters.shortDate(txs[i].date, isEn: isEn),
                            style: AppType.caption(color: c.textSoft),
                          ),
                          trailing: Text(
                            hidden
                                ? '-Rp ••••••'
                                : '-${AppFormatters.rupiah(txs[i].amount)}',
                            style: AppType.amount(size: 14, color: c.text),
                          ),
                          onTap: () => showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) =>
                                AddTransactionSheet(existing: txs[i]),
                          ),
                        ),
                        if (i < txs.length - 1)
                          Divider(
                            height: 1.5,
                            thickness: AppShape.borderThin,
                            color: c.border.withValues(alpha: 0.15),
                            indent: AppShape.s16,
                            endIndent: AppShape.s16,
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Brutal4PeriodChart extends StatelessWidget {
  final List<({String label, double spent})> points;
  final Color barColor;
  final bool hidden;
  final bool isEn;

  const _Brutal4PeriodChart({
    required this.points,
    required this.barColor,
    required this.hidden,
    required this.isEn,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final maxVal = points.fold<double>(
      1.0,
      (m, p) => p.spent > m ? p.spent : m,
    );

    return BrutalBox(
      fill: c.paper,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      child: SizedBox(
        height: 148,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < points.length; i++) ...[
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      points[i].spent > 0
                          ? AppFormatters.compactOrMasked(
                              points[i].spent,
                              hidden: hidden,
                              isEn: isEn,
                            )
                          : '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.caption(color: c.text).copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 38,
                      height: points[i].spent > 0
                          ? math.max(12.0, (points[i].spent / maxVal) * 86.0)
                          : 6.0,
                      decoration: BoxDecoration(
                        color: i == points.length - 1
                            ? c.olive
                            : Color.lerp(c.paper, barColor, 0.35),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                        border: Border.all(
                          color: c.border,
                          width: AppShape.border,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      points[i].label,
                      style: AppType.caption(
                        color: i == points.length - 1 ? c.text : c.textSoft,
                      ).copyWith(
                        fontWeight: i == points.length - 1
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
