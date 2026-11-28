import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/transaction_item.dart';
import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/animated_rupiah.dart';
import '../widgets/blinking_peek_mascot.dart';
import '../widgets/brutal/brutal.dart';
import '../widgets/month_pill.dart';
import '../widgets/pressable_scale.dart';
import '../widgets/spending_treemap.dart';
import '../widgets/thesy_tap_controller.dart';

class DashboardScreen extends StatefulWidget {
  final bool isActive;
  final GlobalKey? expenseAmountKey;
  final GlobalKey? heroCardKey;
  final GlobalKey? safeDailyKey;
  final GlobalKey? thesyKey;
  final double thesyExternalOffsetDx;
  final VoidCallback onOpenMap;
  final VoidCallback onOpenAllocation;
  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenNest;

  const DashboardScreen({
    super.key,
    this.isActive = true,
    this.expenseAmountKey,
    this.heroCardKey,
    this.safeDailyKey,
    this.thesyKey,
    this.thesyExternalOffsetDx = 0,
    required this.onOpenMap,
    required this.onOpenAllocation,
    required this.onOpenTransactions,
    required this.onOpenNest,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  static bool _entrancePlayed = false;

  late final ThesyTapController _thesyController;
  late final AnimationController _entranceCtrl;

  @override
  void initState() {
    super.initState();
    _thesyController = ThesyTapController();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: AppMotion.slow,
      value: _entrancePlayed ? 1.0 : 0.0,
    );
    if (!_entrancePlayed) {
      _entrancePlayed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (context.reduceMotion) {
          _entranceCtrl.value = 1.0;
        } else {
          _entranceCtrl.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _thesyController.dispose();
    super.dispose();
  }

  void _openAddSheet(BuildContext context, TransactionType type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddTransactionSheet(initialType: type),
    );
  }

  /// Session-once staggered entrance: fade + slide up 12dp, 40ms per card, <= 400ms total.
  Widget _stagger(int index, Widget child) {
    final start = (index * 0.10).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
    final curve = CurvedAnimation(
      parent: _entranceCtrl,
      curve: Interval(start, end, curve: AppMotion.easeOut),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (_, c) {
        final v = curve.value;
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, 12 * (1.0 - v)),
            child: c,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final c = AppColors.of(context);
    final recent = provider.monthlyTransactions.take(4).toList();
    final progressList = provider.bucketProgressList;
    final recap = provider.visiblePreviousPeriodRecap;
    final uncatExpenses = provider.uncategorizedPeriodExpenses;
    final completelyEmpty = recent.isEmpty &&
        provider.effectiveCapital <= 0 &&
        provider.totalBalance == 0;

    // Dock height (64) + dock bottom margin (16) + 32dp breathing room + safe area
    final bottomPadding = 64.0 + 16.0 + 32.0 + MediaQuery.paddingOf(context).bottom;

    var cardIdx = 0;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _thesyController.dismissBubble,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: c.cream,
            surfaceTintColor: Colors.transparent,
            titleSpacing: AppShape.s16,
            title: PressableScale(
              semanticsLabel: s.nestMenuSemantics,
              onTap: widget.onOpenNest,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BrutalBox(
                    width: 34,
                    height: 34,
                    fill: c.paper,
                    borderColor: c.border,
                    borderWidth: AppShape.borderThin,
                    radius: 10,
                    shadowOffset: Offset.zero,
                    padding: const EdgeInsets.all(2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Image.asset(
                        'assets/logo/thesauros_emblem.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppShape.s12),
                  Text(
                    'Thesauros',
                    style: AppType.title(color: c.text),
                  ),
                ],
              ),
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
              delegate: SliverChildListDelegate([
                // a. Kartu Hero Saldo (charcoal card with gold hard shadow)
                _stagger(
                  cardIdx++,
                  _HeroChestCard(
                    provider: provider,
                    isActive: widget.isActive,
                    expenseAmountKey: widget.expenseAmountKey,
                    heroCardKey: widget.heroCardKey,
                    thesyKey: widget.thesyKey,
                    thesyExternalOffsetDx: widget.thesyExternalOffsetDx,
                    thesyController: _thesyController,
                    onOpenNest: widget.onOpenNest,
                  ),
                ),

                if (completelyEmpty) ...[
                  const SizedBox(height: AppShape.s16),
                  _stagger(
                    cardIdx++,
                    _UnifiedEmptyCard(
                      onAddIncome: () =>
                          _openAddSheet(context, TransactionType.income),
                      onOpenAllocation: widget.onOpenAllocation,
                    ),
                  ),
                ] else ...[
                  // b. Kartu "Aman dibelanjakan hari ini"
                  if (provider.effectiveCapital > 0) ...[
                    const SizedBox(height: AppShape.s16),
                    _stagger(
                      cardIdx++,
                      _SafeDailySpendCard(
                        key: widget.safeDailyKey,
                        provider: provider,
                        onTap: widget.onOpenAllocation,
                      ),
                    ),
                  ],

                  // c. Antrean "Belum dialokasikan"
                  if (uncatExpenses.isNotEmpty &&
                      provider.selectableBuckets.isNotEmpty) ...[
                    const SizedBox(height: AppShape.s16),
                    _stagger(
                      cardIdx++,
                      _UncategorizedQueueCard(
                        items: uncatExpenses,
                        provider: provider,
                      ),
                    ),
                  ],

                  // d. Mini Peta (shown when spending exists; opens Tab Peta)
                  if (provider.spendingMap.total > 0) ...[
                    const SizedBox(height: AppShape.s24),
                    _stagger(
                      cardIdx++,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: s.whereMoneyWent,
                            actionLabel: s.openMapArrow,
                            onAction: widget.onOpenMap,
                            actionSemantics: s.openMapSemantics,
                          ),
                          const SizedBox(height: AppShape.s8),
                          _MiniMapCard(
                            provider: provider,
                            progressList: progressList,
                            onTap: widget.onOpenMap,
                            onOpenAllocation: widget.onOpenAllocation,
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Alokasi Modal summary showing ALL active buckets (including 5+ custom)
                  if (provider.effectiveCapital > 0 &&
                      progressList.isNotEmpty) ...[
                    const SizedBox(height: AppShape.s24),
                    _stagger(
                      cardIdx++,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: s.allocationTitle,
                            actionLabel: s.manageArrow,
                            onAction: widget.onOpenAllocation,
                            actionSemantics: s.manageAllocationSemantics,
                          ),
                          const SizedBox(height: AppShape.s8),
                          BrutalBox(
                            fill: c.paper,
                            padding: const EdgeInsets.all(AppShape.s16),
                            child: Column(
                              children: [
                                for (var i = 0; i < progressList.length; i++) ...[
                                  _BucketMiniBar(
                                    progress: progressList[i],
                                    hidden: provider.hideAmounts,
                                  ),
                                  if (i < progressList.length - 1)
                                    const SizedBox(height: AppShape.s12),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (provider.effectiveCapital <= 0) ...[
                    const SizedBox(height: AppShape.s24),
                    _stagger(
                      cardIdx++,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: s.allocationTitle,
                            actionLabel: s.manageArrow,
                            onAction: widget.onOpenAllocation,
                            actionSemantics: s.manageAllocationSemantics,
                          ),
                          const SizedBox(height: AppShape.s8),
                          PressableScale(
                            semanticsLabel: s.manageAllocationSemantics,
                            onTap: widget.onOpenAllocation,
                            child: BrutalBox(
                              fill: c.paper,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppShape.s16,
                                vertical: AppShape.s12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.capitalUnsetPrompt,
                                      style: AppType.caption(color: c.textSoft),
                                    ),
                                  ),
                                  const SizedBox(width: AppShape.s8),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: c.oliveDark,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // e. Transaksi terbaru
                  const SizedBox(height: AppShape.s24),
                  _stagger(
                    cardIdx++,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionHeader(
                          title: s.recentTransactions,
                          actionLabel: s.seeAllArrow,
                          onAction: widget.onOpenTransactions,
                          actionSemantics: s.seeAllTxSemantics,
                        ),
                        const SizedBox(height: AppShape.s8),
                        if (recent.isEmpty)
                          BrutalBox(
                            fill: c.paper,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppShape.s20,
                              vertical: AppShape.s20,
                            ),
                            child: Column(
                              children: [
                                const ThesySprite(
                                  asset: 'assets/mascot/thesy_empty_chest.png',
                                  size: 84,
                                ),
                                const SizedBox(height: AppShape.s8),
                                Text(
                                  s.noTxThisPeriod,
                                  style: AppType.bodyStrong(color: c.text),
                                ),
                                const SizedBox(height: AppShape.s4),
                                Text(
                                  s.tapPlusHint,
                                  textAlign: TextAlign.center,
                                  style: AppType.caption(color: c.textSoft),
                                ),
                              ],
                            ),
                          )
                        else
                          BrutalBox(
                            fill: c.paper,
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                for (var i = 0; i < recent.length; i++) ...[
                                  _RecentTxTile(
                                    item: recent[i],
                                    provider: provider,
                                  ),
                                  if (i < recent.length - 1)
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

                  // f. Kartu rekap periode lalu
                  if (recap != null) ...[
                    const SizedBox(height: AppShape.s16),
                    _stagger(
                      cardIdx++,
                      _PreviousPeriodRecapCard(
                        recap: recap,
                        hidden: provider.hideAmounts,
                        onViewPeriod: () =>
                            provider.jumpToPeriodKey(recap.periodKey),
                        onDismiss: provider.dismissPreviousPeriodRecap,
                      ),
                    ),
                  ],
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMapCard extends StatelessWidget {
  final FinanceProvider provider;
  final List<BucketProgress> progressList;
  final VoidCallback onTap;
  final VoidCallback onOpenAllocation;

  const _MiniMapCard({
    required this.provider,
    required this.progressList,
    required this.onTap,
    required this.onOpenAllocation,
  });

  @override
  Widget build(BuildContext context) {
    final s = provider.strings;
    final map = provider.spendingMap;

    return Semantics(
      button: true,
      label: s.openMapSemantics,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SpendingTreemap(
          height: 120,
          compact: true,
          hideAmounts: provider.hideAmounts,
          isEnglish: provider.isEnglish,
          othersLabel: s.othersLabel,
          overStickerLabel: s.overSticker,
          saveStickerLabel: s.saveSticker,
          onTapOthers: onTap,
          items: [
            for (final b in map.buckets)
              TreemapBlockData(
                id: '${b.bucketId ?? 'uncat'}_${b.name}',
                label: b.name,
                value: b.spent,
                baseColor: Color(b.colorValue),
                usage: b.usage,
                isSaving: b.isSaving,
                onTap: onTap,
              ),
          ],
        ),
      ),
    );
  }
}

class _UncategorizedQueueCard extends StatelessWidget {
  final List<TransactionItem> items;
  final FinanceProvider provider;

  const _UncategorizedQueueCard({
    required this.items,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final first = items.first;
    final source = first.autoSourceName;
    final dup = provider.findPossibleDuplicate(first);
    final buckets = provider.selectableBuckets;

    return BrutalBox(
      fill: c.terracottaTint,
      padding: const EdgeInsets.all(AppShape.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrutalSticker(
                label: s.needsSortSticker,
                tone: BrutalStickerTone.terracotta,
              ),
              const SizedBox(width: AppShape.s8),
              Expanded(
                child: Text(
                  s.uncatCountLabel(items.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.caption(color: c.terracotta).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              PressableScale(
                semanticsLabel: s.deleteUncatSemantics,
                onTap: () {
                  provider.removeTransaction(first);
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(s.deletedSnack(first.title)),
                        action: SnackBarAction(
                          label: s.undo,
                          onPressed: () => provider.restoreTransaction(first),
                        ),
                      ),
                    );
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: c.textSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppShape.s12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      first.title,
                      style: AppType.bodyStrong(color: c.text),
                    ),
                    Text(
                      source != null
                          ? s.autoFromDate(
                              source,
                              AppFormatters.shortDate(first.date, isEn: isEn),
                            )
                          : s.noBucketDate(
                              AppFormatters.shortDate(first.date, isEn: isEn),
                            ),
                      style: AppType.caption(color: c.textSoft),
                    ),
                  ],
                ),
              ),
              Text(
                provider.hideAmounts
                    ? '-Rp ••••••'
                    : '-${AppFormatters.rupiah(first.amount)}',
                style: AppType.amount(size: 15, color: c.terracotta),
              ),
            ],
          ),
          if (dup != null) ...[
            const SizedBox(height: AppShape.s8),
            PressableScale(
              semanticsLabel: s.deleteDuplicateSemantics,
              onTap: () {
                provider.removeTransaction(first);
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(s.duplicateDeletedSnack(first.title)),
                      action: SnackBarAction(
                        label: s.undo,
                        onPressed: () => provider.restoreTransaction(first),
                      ),
                    ),
                  );
              },
              child: BrutalBox(
                fill: c.paper,
                borderColor: c.terracotta,
                borderWidth: AppShape.borderThin,
                radius: AppShape.radiusInput,
                shadowOffset: Offset.zero,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: c.terracotta,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.similarDupHint(
                          dup.title,
                          first.date.difference(dup.date).inMinutes.abs(),
                        ),
                        style: AppType.caption(color: c.text),
                      ),
                    ),
                    Text(
                      s.deleteDuplicate,
                      style: AppType.caption(color: c.terracotta).copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppShape.s12),
          Text(
            s.tapBucketToAssign,
            style: AppType.caption(color: c.textSoft),
          ),
          const SizedBox(height: AppShape.s8),
          Wrap(
            spacing: AppShape.s8,
            runSpacing: AppShape.s8,
            children: [
              ...buckets.map((b) {
                return BrutalChip(
                  label: b.name,
                  dotColor: Color(b.colorValue),
                  semanticsLabel: s.assignToBucketSemantics(first.title, b.name),
                  onTap: () async {
                    if (b.id == null) return;
                    HapticFeedback.lightImpact();
                    await provider.assignBucketToTransaction(first, b.id!);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              s.assignedToBucketSnack(first.title, b.name),
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                    }
                  },
                );
              }),
              if (first.isAutoCaptured)
                BrutalChip(
                  label: s.moveToMyAccount,
                  icon: Icons.swap_horiz_rounded,
                  selected: false,
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    await provider.convertAutoExpenseToTransfer(first);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(s.movedToTransferSnack(first.title)),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviousPeriodRecapCard extends StatelessWidget {
  final PeriodRecap recap;
  final bool hidden;
  final VoidCallback onViewPeriod;
  final VoidCallback onDismiss;

  const _PreviousPeriodRecapCard({
    required this.recap,
    required this.hidden,
    required this.onViewPeriod,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final s = context.s;
    final isEn = s.isEn;
    final isPositive = recap.savedAmount > 0;
    final isDeficit = recap.savedAmount < 0;
    final pct = recap.savingsRate.round();
    final headline = isPositive
        ? s.recapSaved(
            AppFormatters.rupiahOrMasked(recap.savedAmount, hidden: hidden),
            pct,
          )
        : isDeficit
            ? s.recapDeficit(
                AppFormatters.rupiahOrMasked(
                  recap.savedAmount.abs(),
                  hidden: hidden,
                ),
              )
            : s.recapExact;

    return BrutalBox(
      fill: isDeficit ? c.terracottaTint : c.oliveTint,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ThesySprite(
            asset: isDeficit
                ? 'assets/mascot/thesy_fly_coin.png'
                : 'assets/mascot/thesy_happy.png',
            size: 54,
          ),
          const SizedBox(width: AppShape.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.recapTitle(recap.periodLabel),
                        style: AppType.caption(
                          color: isDeficit ? c.terracotta : c.oliveDark,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    PressableScale(
                      semanticsLabel: s.dismissRecapSemantics,
                      onTap: onDismiss,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: c.textSoft,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  headline,
                  style: AppType.bodyStrong(
                    color: isDeficit ? c.terracotta : c.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.recapSub(
                    recap.usedManualCapital,
                    AppFormatters.compactOrMasked(
                      recap.baseAmount,
                      hidden: hidden,
                      isEn: isEn,
                    ),
                    AppFormatters.compactOrMasked(
                      recap.expense,
                      hidden: hidden,
                      isEn: isEn,
                    ),
                  ),
                  style: AppType.caption(color: c.textSoft),
                ),
                const SizedBox(height: AppShape.s8),
                PressableScale(
                  semanticsLabel: s.viewPrevPeriodSemantics,
                  onTap: onViewPeriod,
                  child: Text(
                    s.viewPeriodArrow(recap.periodLabel),
                    style: AppType.caption(
                      color: isDeficit ? c.terracotta : c.oliveDark,
                    ).copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UnifiedEmptyCard extends StatelessWidget {
  final VoidCallback onAddIncome;
  final VoidCallback onOpenAllocation;

  const _UnifiedEmptyCard({
    required this.onAddIncome,
    required this.onOpenAllocation,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final s = context.s;
    return BrutalBox(
      fill: c.paper,
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      child: Column(
        children: [
          const ThesySprite(
            asset: 'assets/mascot/thesy_empty_chest.png',
            size: 120,
          ),
          const SizedBox(height: AppShape.s16),
          Text(
            s.emptyChestTitle,
            style: AppType.section(color: c.text),
          ),
          const SizedBox(height: AppShape.s8),
          Text(
            s.emptyChestBody,
            textAlign: TextAlign.center,
            style: AppType.caption(color: c.textSoft).copyWith(height: 1.45),
          ),
          const SizedBox(height: AppShape.s20),
          BrutalButton.primary(
            label: s.logFirstIncome,
            onTap: onAddIncome,
          ),
          const SizedBox(height: AppShape.s12),
          PressableScale(
            semanticsLabel: s.setCapitalSemantics,
            onTap: onOpenAllocation,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
              child: Text(
                s.orSetManualCapital,
                style: AppType.caption(color: c.oliveDark).copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SafeDailySpendCard extends StatelessWidget {
  final FinanceProvider provider;
  final VoidCallback onTap;

  const _SafeDailySpendCard({
    super.key,
    required this.provider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final hidden = provider.hideAmounts;
    final isPast = provider.isPastPeriod;
    final noRealFunds =
        !isPast && provider.totalBalance <= 0 && provider.effectiveCapital > 0;
    final overCap = provider.monthlyExpense > provider.effectiveCapital;
    final alertStyle = overCap || (provider.totalBalance < 0);

    String subtitle;
    if (isPast) {
      subtitle = s.safeDailyPastSub(
        AppFormatters.compactOrMasked(
          provider.monthlyExpense,
          hidden: hidden,
          isEn: isEn,
        ),
        AppFormatters.compactOrMasked(
          provider.effectiveCapital,
          hidden: hidden,
          isEn: isEn,
        ),
      );
    } else if (noRealFunds) {
      subtitle = s.safeDailyNoFundsSub(
        AppFormatters.rupiahOrMasked(provider.totalBalance, hidden: hidden),
      );
    } else if (overCap) {
      subtitle = s.safeDailyOverCapSub(
        AppFormatters.compactOrMasked(
          provider.monthlyExpense - provider.effectiveCapital,
          hidden: hidden,
          isEn: isEn,
        ),
      );
    } else {
      subtitle = s.safeDailyNormalSub(
        AppFormatters.compactOrMasked(
          provider.remainingSpendableBudget,
          hidden: hidden,
          isEn: isEn,
        ),
        provider.remainingDaysInPeriod,
        provider.hasSavingBucket,
      );
    }

    return PressableScale(
      semanticsLabel: s.safeDailySemantics,
      onTap: onTap,
      child: BrutalBox(
        fill: alertStyle ? c.terracottaTint : c.goldTint,
        padding: const EdgeInsets.symmetric(
          horizontal: AppShape.s16,
          vertical: AppShape.s12 + 2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPast
                        ? s.pastPeriodRemainingTitle(
                            provider.selectedPeriodLabel,
                          )
                        : s.safeDailyTitle,
                    style: AppType.caption(
                      color: alertStyle ? c.terracotta : c.textSoft,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      AnimatedRupiah(
                        isPast
                            ? provider.effectiveCapital -
                                provider.monthlyExpense
                            : provider.safeDailySpend,
                        obscure: hidden,
                        style: AppType.amount(
                          size: 22,
                          color: alertStyle ? c.terracotta : c.text,
                        ),
                      ),
                      if (!isPast) ...[
                        const SizedBox(width: 4),
                        Text(
                          s.perDay,
                          style: AppType.caption(color: c.textSoft),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppType.caption(color: c.textSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppShape.s12),
            Image.asset(
              'assets/icons/icon_coin.png',
              width: 40,
              height: 40,
              fit: BoxFit.contain,
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroChestCard extends StatelessWidget {
  final FinanceProvider provider;
  final bool isActive;
  final GlobalKey? expenseAmountKey;
  final GlobalKey? heroCardKey;
  final GlobalKey? thesyKey;
  final double thesyExternalOffsetDx;
  final ThesyTapController thesyController;
  final VoidCallback onOpenNest;

  const _HeroChestCard({
    required this.provider,
    required this.isActive,
    this.expenseAmountKey,
    this.heroCardKey,
    this.thesyKey,
    this.thesyExternalOffsetDx = 0,
    required this.thesyController,
    required this.onOpenNest,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final mood = provider.heroMood;
    final unrecordedGap = provider.unrecordedCapitalGap;
    final showThesy = provider.thesyMotionMode != 'hidden';
    final hidden = provider.hideAmounts;

    final (String moodText, BrutalStickerTone moodTone) = switch (mood) {
      HeroMood.negativeBalance => (s.moodNegative, BrutalStickerTone.terracotta),
      HeroMood.overBudget => (s.moodOverBudget, BrutalStickerTone.terracotta),
      HeroMood.runningLow => (s.moodRunningLow, BrutalStickerTone.gold),
      HeroMood.empty => (s.moodEmpty, BrutalStickerTone.olive),
      HeroMood.safe => (s.moodSafe, BrutalStickerTone.olive),
    };

    final heroLabel = s.heroSemantics(
      AppFormatters.rupiahOrMasked(provider.totalBalance, hidden: hidden),
      AppFormatters.rupiahOrMasked(provider.monthlyIncome, hidden: hidden),
      AppFormatters.rupiahOrMasked(provider.monthlyExpense, hidden: hidden),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(top: showThesy ? 44 : 8),
          child: Semantics(
            label: heroLabel,
            child: GestureDetector(
              key: heroCardKey,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -250) {
                  HapticFeedback.selectionClick();
                  provider.changeMonth(1);
                } else if (velocity > 250) {
                  HapticFeedback.selectionClick();
                  provider.changeMonth(-1);
                }
              },
              child: BrutalBox(
                fill: c.heroBg,
                borderColor: c.border,
                borderWidth: AppShape.border,
                radius: AppShape.radiusHero,
                shadowColor: c.heroShadow,
                shadowOffset: AppShape.shadowLarge,
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.currentBalance,
                              style: AppType.caption(
                                color: AppColors.cream.withValues(alpha: 0.70),
                              ),
                            ),
                            if (hidden) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.visibility_off_rounded,
                                size: 13,
                                color: AppColors.cream.withValues(alpha: 0.70),
                              ),
                            ],
                          ],
                        ),
                        AnimatedSwitcher(
                          duration: context.motion(AppMotion.base),
                          child: KeyedSubtree(
                            key: ValueKey(moodText),
                            child: BrutalSticker(
                              label: moodText,
                              tone: moodTone,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppShape.s8),
                    GestureDetector(
                      onTap: hidden
                          ? () {
                              HapticFeedback.selectionClick();
                              provider.toggleHideAmounts();
                            }
                          : null,
                      child: AnimatedRupiah(
                        provider.totalBalance,
                        obscure: hidden,
                        style: AppType.display(
                          color: provider.totalBalance < 0
                              ? AppColorsData.dark.terracotta
                              : AppColors.cream,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppShape.s16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '↓ ${s.income}',
                                style: AppType.caption(
                                  color:
                                      AppColors.cream.withValues(alpha: 0.65),
                                ).copyWith(fontSize: 11),
                              ),
                              const SizedBox(height: 2),
                              AnimatedRupiah(
                                provider.monthlyIncome,
                                obscure: hidden,
                                style: AppType.amount(
                                  size: 16,
                                  color: AppColors.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: AppShape.borderThin,
                          height: 30,
                          color: AppColors.cream.withValues(alpha: 0.20),
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '↑ ${s.expense}',
                                style: AppType.caption(
                                  color:
                                      AppColors.cream.withValues(alpha: 0.65),
                                ).copyWith(fontSize: 11),
                              ),
                              const SizedBox(height: 2),
                              KeyedSubtree(
                                key: expenseAmountKey,
                                child: AnimatedRupiah(
                                  provider.monthlyExpense,
                                  obscure: hidden,
                                  style: AppType.amount(
                                    size: 16,
                                    color: AppColors.cream,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (unrecordedGap > 0) ...[
                      const SizedBox(height: AppShape.s12 + 2),
                      PressableScale(
                        semanticsLabel: s.recordUnrecordedSemantics,
                        onTap: () async {
                          await provider.recordOpeningBalance(unrecordedGap);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    s.openingRecordedSnack(
                                      AppFormatters.rupiah(unrecordedGap),
                                    ),
                                  ),
                                ),
                              );
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.olive.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.olive,
                              width: AppShape.borderThin,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.unrecordedGapText(
                                    AppFormatters.compactOrMasked(
                                      unrecordedGap,
                                      hidden: hidden,
                                      isEn: isEn,
                                    ),
                                  ),
                                  style: AppType.caption(
                                    color: AppColors.cream,
                                  ),
                                ),
                              ),
                              Text(
                                s.recordArrow,
                                style: AppType.caption(
                                  color: AppColors.gold,
                                ).copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),

        // Speech bubble fills available width to the LEFT of Thesy cleanly
        if (showThesy)
          Positioned(
            top: -6,
            left: 0,
            right: 110,
            child: Align(
              alignment: Alignment.centerRight,
              child: ListenableBuilder(
                listenable: thesyController,
                builder: (_, _) => ThesySpeechBubble(
                  text: thesyController.bubble,
                  mood: thesyController.mood,
                  onDismiss: thesyController.dismissBubble,
                ),
              ),
            ),
          ),

        // Swipeable, blinking, mood-reactive Thesy peeking over top-right edge
        if (showThesy)
          Positioned(
            top: -8,
            right: 18,
            child: BlinkingPeekMascot(
              width: 88,
              height: 62,
              active: isActive,
              controller: thesyController,
              onOpenNest: onOpenNest,
              showHintChevron: provider.nestOpenCount < 3,
              shouldNudgeOnce: provider.nestOpenCount == 0,
              reducedMotion: provider.thesyMotionMode == 'reduced',
              bubbleEnabled: provider.thesyBubbleEnabled,
              targetKey: thesyKey,
              externalOffsetDx: thesyExternalOffsetDx,
            ),
          ),
      ],
    );
  }
}

class _BucketMiniBar extends StatelessWidget {
  final BucketProgress progress;
  final bool hidden;
  const _BucketMiniBar({required this.progress, required this.hidden});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final s = context.s;
    final isEn = s.isEn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '${progress.bucket.name} · ${AppFormatters.percent(progress.bucket.percentage)}',
                style: AppType.bodyStrong(color: c.text).copyWith(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppShape.s8),
            Text(
              progress.bucket.isSaving
                  ? s.savingSetAsideProgress(
                      AppFormatters.compactOrMasked(
                        progress.spent,
                        hidden: hidden,
                        isEn: isEn,
                      ),
                      AppFormatters.compactOrMasked(
                        progress.allocated,
                        hidden: hidden,
                        isEn: isEn,
                      ),
                    )
                  : progress.isOverBudget
                      ? s.overByAmount(
                          AppFormatters.compactOrMasked(
                            progress.spent - progress.allocated,
                            hidden: hidden,
                            isEn: isEn,
                          ),
                        )
                      : progress.isDepleted
                          ? s.depleted100
                          : s.leftAmount(
                              AppFormatters.compactOrMasked(
                                progress.remaining,
                                hidden: hidden,
                                isEn: isEn,
                              ),
                            ),
              style: AppType.caption(
                color: progress.bucket.isSaving
                    ? c.oliveDark
                    : progress.isDepleted
                        ? c.terracotta
                        : progress.isRunningLow
                            ? AppColors.goldDeep
                            : c.oliveDark,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 6),
        BrutalProgressBar(
          value: progress.usageRatio,
          overrideFill: progress.bucket.isSaving ? c.olive : null,
        ),
      ],
    );
  }
}

class _RecentTxTile extends StatelessWidget {
  final TransactionItem item;
  final FinanceProvider provider;

  const _RecentTxTile({required this.item, required this.provider});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final isIncome = item.type == TransactionType.income;
    final isTransfer = item.type == TransactionType.transfer;
    final isAdjustment = item.source == 'adjustment';
    final bucket = provider.bucketById(item.bucketId);

    final subtitle = isTransfer
        ? '${s.transferFunds} · ${AppFormatters.shortDate(item.date, isEn: isEn)}'
        : isIncome
            ? '${item.isOpening ? s.openingBalance : s.income} · ${AppFormatters.shortDate(item.date, isEn: isEn)}'
            : '${bucket?.name ?? s.noBucket} · ${AppFormatters.shortDate(item.date, isEn: isEn)}';

    final baseColor = isTransfer
        ? c.gold
        : isIncome
            ? c.olive
            : (bucket != null ? Color(bucket.colorValue) : c.textSoft);
    final iconFill = Color.lerp(c.paper, baseColor, 0.22)!;
    final iconData = isTransfer
        ? Icons.swap_horiz_rounded
        : isIncome
            ? Icons.south_west_rounded
            : bucket != null
                ? AppFormatters.iconFromCodePoint(bucket.iconCodePoint)
                : Icons.receipt_long_rounded;

    final amountText = provider.hideAmounts
        ? (isTransfer
            ? 'Rp ••••••'
            : '${isIncome ? '+' : '-'}Rp ••••••')
        : isTransfer
            ? AppFormatters.rupiah(item.amount)
            : '${isIncome ? '+' : '-'}${AppFormatters.rupiah(item.amount)}';

    final amountColor = isTransfer || isAdjustment
        ? c.textSoft
        : isIncome
            ? c.oliveDark
            : c.text;

    return InkWell(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => AddTransactionSheet(existing: item),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppShape.s16,
          vertical: AppShape.s12,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconFill,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: c.border,
                  width: AppShape.borderThin,
                ),
              ),
              child: Icon(iconData, size: 18, color: c.text),
            ),
            const SizedBox(width: AppShape.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.bodyStrong(color: c.text),
                        ),
                      ),
                      if (item.isAutoCaptured) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: c.gold,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: c.border,
                              width: 1,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.caption(color: c.textSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppShape.s8),
            Text(
              amountText,
              style: AppType.amount(size: 14, color: amountColor),
            ),
          ],
        ),
      ),
    );
  }
}
