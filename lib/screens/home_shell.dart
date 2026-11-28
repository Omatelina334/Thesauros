import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/transaction_item.dart';
import '../providers/finance_provider.dart';
import '../services/widget_sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/brutal/brutal.dart';
import '../widgets/first_run_guide.dart';
import '../widgets/flying_coin_overlay.dart';
import '../widgets/thesy_nest_sheet.dart';
import 'allocation_screen.dart';
import 'dashboard_screen.dart';
import 'onboarding_screen.dart';
import 'spending_map_screen.dart';
import 'transactions_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  // 0 = Beranda, 1 = Peta, 2 = Alokasi, 3 = Riwayat
  int _selectedIndex = 0;
  bool _isAppResumed = true;
  bool _showGuide = false;
  bool _activeGuideReplay = false;
  List<GuideStep> _activeGuideSteps = const [];
  int _guideRunId = 0;
  bool _autoGuideScheduled = false;
  double _thesyNudgeDx = 0;
  Timer? _nudgeResetTimer;

  // Beranda & Dock spotlight keys
  final GlobalKey _fabKey = GlobalKey();
  final GlobalKey _expenseAmountKey = GlobalKey();
  final GlobalKey _heroCardKey = GlobalKey();
  final GlobalKey _safeDailyKey = GlobalKey();
  final GlobalKey _thesyKey = GlobalKey();
  final GlobalKey _allocationTabKey = GlobalKey();

  // Alokasi spotlight keys (GuideTopic.alokasi -> tab 2)
  final GlobalKey _allocCapitalKey = GlobalKey();
  final GlobalKey _allocPresetKey = GlobalKey();
  final GlobalKey _allocAddKey = GlobalKey();

  // Riwayat spotlight keys (GuideTopic.riwayat -> tab 3)
  final GlobalKey _txFilterKey = GlobalKey();
  final GlobalKey _txCalendarKey = GlobalKey();

  StreamSubscription<FinanceEvent>? _eventSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetSyncService.setOpenPeriodHandler((periodKey) {
      if (!mounted) return;
      setState(() => _selectedIndex = 0);
      context.read<FinanceProvider>().jumpToPeriodKey(periodKey);
    });
    WidgetSyncService.setAutoCaptureUpdatedHandler(() {
      if (!mounted) return;
      context.read<FinanceProvider>().refreshFromStorage();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = context.read<FinanceProvider>();
      _eventSub = provider.events.listen(_onFinanceEvent);

      final initialPeriod = await WidgetSyncService.consumeInitialOpenPeriod();
      if (initialPeriod != null && mounted) {
        setState(() => _selectedIndex = 0);
        await provider.jumpToPeriodKey(initialPeriod);
      }
    });
  }

  @override
  void dispose() {
    _nudgeResetTimer?.cancel();
    _eventSub?.cancel();
    WidgetSyncService.setOpenPeriodHandler(null);
    WidgetSyncService.setAutoCaptureUpdatedHandler(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) {
      context.read<FinanceProvider>().onPlatformLocaleChanged();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isAppResumed != resumed && mounted) {
      setState(() => _isAppResumed = resumed);
    }
    if (resumed && mounted) {
      context.read<FinanceProvider>().refreshFromStorage();
    }
  }

  List<GuideStep> _stepsForTopic(GuideTopic topic, FinanceProvider provider) {
    final s = provider.strings;
    switch (topic) {
      case GuideTopic.beranda:
        return [
          GuideStep(
            id: 'hero',
            tab: 0,
            targetKey: _heroCardKey,
            text: s.guideStepHero,
            borderRadius: 24,
          ),
          if (provider.effectiveCapital > 0)
            GuideStep(
              id: 'safe_daily',
              tab: 0,
              targetKey: _safeDailyKey,
              text: s.guideStepSafeDaily,
              borderRadius: 20,
            ),
          GuideStep(
            id: 'fab',
            tab: 0,
            targetKey: _fabKey,
            text: s.guideStepFab,
            borderRadius: 32,
          ),
          if (provider.thesyMotionMode != 'hidden')
            GuideStep(
              id: 'thesy_swipe',
              tab: 0,
              targetKey: _thesyKey,
              text: s.guideStepThesySwipe,
              borderRadius: 24,
              waitFor: GuideAction.swipeThesy,
            ),
          GuideStep(
            id: 'allocation',
            tab: 0,
            targetKey: _allocationTabKey,
            text: s.guideStepAllocTab,
            borderRadius: 99,
          ),
        ];
      case GuideTopic.alokasi:
        return [
          GuideStep(
            id: 'alloc_capital',
            tab: 2,
            targetKey: _allocCapitalKey,
            text: s.guideStepAllocCapital,
            borderRadius: 24,
          ),
          GuideStep(
            id: 'alloc_preset',
            tab: 2,
            targetKey: _allocPresetKey,
            text: s.guideStepAllocPreset,
            borderRadius: 20,
          ),
          GuideStep(
            id: 'alloc_add',
            tab: 2,
            targetKey: _allocAddKey,
            text: s.guideStepAllocAdd,
            borderRadius: 99,
          ),
        ];
      case GuideTopic.riwayat:
        return [
          GuideStep(
            id: 'tx_filter',
            tab: 3,
            targetKey: _txFilterKey,
            text: s.guideStepTxFilter,
            borderRadius: 20,
          ),
          GuideStep(
            id: 'tx_calendar',
            tab: 3,
            targetKey: _txCalendarKey,
            text: s.guideStepTxCalendar,
            borderRadius: 99,
          ),
        ];
      case GuideTopic.autoCatat:
        return const [];
    }
  }

  /// Unified data-driven guide launcher: closes active sheets/routes first,
  /// switches to the topic's tab, waits for the next frame, then runs the tour.
  Future<void> _startGuide(GuideTopic topic, {bool replay = false}) async {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);

    final provider = context.read<FinanceProvider>();
    if (topic == GuideTopic.autoCatat) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      showAutoCatatWidgetGuideSheet(context, provider);
      return;
    }

    final steps = _stepsForTopic(topic, provider);
    if (steps.isEmpty) return;

    final targetTab = steps.first.tab;
    if (_selectedIndex != targetTab) {
      setState(() => _selectedIndex = targetTab);
    }
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    setState(() {
      _guideRunId++;
      _activeGuideSteps = steps;
      _activeGuideReplay = replay;
      _showGuide = true;
    });
  }

  void _maybeScheduleFirstRunGuide(FinanceProvider provider) {
    if (_autoGuideScheduled || _showGuide) return;
    if (!provider.shouldShowFirstRunGuide || _selectedIndex != 0) return;
    _autoGuideScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (provider.shouldShowFirstRunGuide && _selectedIndex == 0) {
        _startGuide(GuideTopic.beranda, replay: false);
      }
    });
  }

  void _triggerThesyPushNudge() {
    if (!mounted || context.reduceMotion) return;
    _nudgeResetTimer?.cancel();
    setState(() => _thesyNudgeDx = -24);
    _nudgeResetTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _thesyNudgeDx = 0);
    });
  }

  Future<void> _openSarangThesy({bool countVisit = true}) async {
    if (!mounted) return;
    _triggerThesyPushNudge();
    await showThesyNestSheet(
      context,
      onStartGuide: (topic, {bool replay = true}) =>
          _startGuide(topic, replay: replay),
      countVisit: countVisit,
    );
  }

  Future<void> _peekSarangForInteractiveGuide() async {
    if (!mounted) return;
    final nav = Navigator.of(context);
    final peekFuture = showThesyNestSheet(
      context,
      onStartGuide: (topic, {bool replay = true}) =>
          _startGuide(topic, replay: replay),
      countVisit: !_activeGuideReplay,
    );
    await Future<void>.delayed(const Duration(milliseconds: 950));
    if (mounted && nav.canPop()) {
      nav.pop();
    }
    await peekFuture;
  }

  void _onFinanceEvent(FinanceEvent event) {
    if (!mounted) return;
    if (event is ExpenseAddedEvent) {
      if (_selectedIndex == 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final fabBox =
              _fabKey.currentContext?.findRenderObject() as RenderBox?;
          final targetBox = _expenseAmountKey.currentContext?.findRenderObject()
              as RenderBox?;
          if (fabBox != null && targetBox != null) {
            final from = fabBox.localToGlobal(
              fabBox.size.center(Offset.zero),
            );
            final to = targetBox.localToGlobal(
              targetBox.size.center(Offset.zero),
            );
            FlyingCoinOverlay.launch(context, from: from, to: to);
          }
        });
      }

      final s = context.read<FinanceProvider>().strings;
      if (event.crossed100 && event.bucketName != null) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(s.bucketReached100(event.bucketName!)),
            ),
          );
      } else if (event.crossed80 && event.bucketName != null) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                s.bucketRemainingPct(
                  event.bucketName!,
                  event.remainingPercent ?? 0,
                ),
              ),
            ),
          );
      }
    }
  }

  void _openAddTransaction({
    TransactionType initialType = TransactionType.expense,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddTransactionSheet(initialType: initialType),
    );
  }

  void _showQuickTypeMenu() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final c = AppColors.of(ctx);
        final s = ctx.read<FinanceProvider>().strings;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
                const SizedBox(height: 14),
                Text(
                  s.chooseTxType,
                  style: AppType.section(color: c.text),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: BrutalButton.dark(
                        label: '↑ ${s.filterExpense}',
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _openAddTransaction(
                            initialType: TransactionType.expense,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: BrutalButton.primary(
                        label: '↓ ${s.filterIncome}',
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _openAddTransaction(
                            initialType: TransactionType.income,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: BrutalButton.ghost(
                        label: '⇄ ${s.transfer}',
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _openAddTransaction(
                            initialType: TransactionType.transfer,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final c = AppColors.of(context);

    if (provider.isLoading) {
      return Scaffold(
        backgroundColor: c.cream,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: c.text),
              const SizedBox(height: 12),
              Text(
                s.loadingApp,
                style: AppType.bodyStrong(color: c.text),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.errorMessage != null) {
      return Scaffold(
        backgroundColor: c.cream,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ThesySprite(
                  asset: 'assets/mascot/thesy_empty_chest.png',
                  size: 100,
                ),
                const SizedBox(height: 14),
                Text(
                  s.chestOpenFailed,
                  style: AppType.section(color: c.text),
                ),
                const SizedBox(height: 6),
                Text(
                  provider.errorMessage!,
                  textAlign: TextAlign.center,
                  style: AppType.caption(color: c.textSoft),
                ),
                const SizedBox(height: 18),
                BrutalButton.primary(
                  label: s.retry,
                  expand: false,
                  onTap: provider.initialize,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!provider.onboardingDone) {
      _autoGuideScheduled = false;
      return const OnboardingScreen();
    }

    _maybeScheduleFirstRunGuide(provider);

    final screens = [
      DashboardScreen(
        isActive: _selectedIndex == 0 && _isAppResumed,
        expenseAmountKey: _expenseAmountKey,
        heroCardKey: _heroCardKey,
        safeDailyKey: _safeDailyKey,
        thesyKey: _thesyKey,
        thesyExternalOffsetDx: _thesyNudgeDx,
        onOpenMap: () => setState(() => _selectedIndex = 1),
        onOpenAllocation: () => setState(() => _selectedIndex = 2),
        onOpenTransactions: () => setState(() => _selectedIndex = 3),
        onOpenNest: () => _openSarangThesy(),
      ),
      SpendingMapScreen(
        onAddExpense: () =>
            _openAddTransaction(initialType: TransactionType.expense),
        onOpenUncategorized: () => setState(() => _selectedIndex = 0),
      ),
      AllocationScreen(
        capitalCardKey: _allocCapitalKey,
        presetBarKey: _allocPresetKey,
        addBucketBtnKey: _allocAddKey,
      ),
      TransactionsScreen(
        filterBarKey: _txFilterKey,
        calendarToggleKey: _txCalendarKey,
      ),
    ];

    return Scaffold(
      backgroundColor: c.cream,
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: screens,
          ),
          // Unified Warm Brutal 4-tab pill dock with protruding center '+' button
          Positioned(
            left: AppShape.s16,
            right: AppShape.s16,
            bottom: AppShape.s16,
            child: SafeArea(
              top: false,
              child: _WarmBrutalDock(
                selectedIndex: _selectedIndex,
                fabKey: _fabKey,
                allocationTabKey: _allocationTabKey,
                homeLabel: s.tabHome,
                mapLabel: s.tabMap,
                allocationLabel: s.tabAllocation,
                historyLabel: s.tabHistory,
                fabSemantics: s.fabSemantics,
                onSelectTab: (idx) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedIndex = idx);
                },
                onTapAdd: () => _openAddTransaction(),
                onLongPressAdd: _showQuickTypeMenu,
              ),
            ),
          ),
          // Unified Multi-Topic Interactive Guide Overlay
          if (_showGuide && _activeGuideSteps.isNotEmpty)
            Positioned.fill(
              child: FirstRunGuideOverlay(
                key: ValueKey('guide_$_guideRunId'),
                steps: _activeGuideSteps,
                replay: _activeGuideReplay,
                onInteractiveSwipeThesy: _peekSarangForInteractiveGuide,
                onComplete: () {
                  final wasReplay = _activeGuideReplay;
                  setState(() => _showGuide = false);
                  if (!wasReplay) {
                    provider.markGuideCompleted(skippedEarly: false);
                  }
                },
                onSkip: (skippedAtIndex) {
                  final wasReplay = _activeGuideReplay;
                  setState(() => _showGuide = false);
                  if (!wasReplay) {
                    provider.markGuideCompleted(
                      skippedEarly: skippedAtIndex < 2,
                    );
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _WarmBrutalDock extends StatefulWidget {
  final int selectedIndex;
  final GlobalKey fabKey;
  final GlobalKey allocationTabKey;
  final String homeLabel;
  final String mapLabel;
  final String allocationLabel;
  final String historyLabel;
  final String fabSemantics;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapAdd;
  final VoidCallback onLongPressAdd;

  const _WarmBrutalDock({
    required this.selectedIndex,
    required this.fabKey,
    required this.allocationTabKey,
    required this.homeLabel,
    required this.mapLabel,
    required this.allocationLabel,
    required this.historyLabel,
    required this.fabSemantics,
    required this.onSelectTab,
    required this.onTapAdd,
    required this.onLongPressAdd,
  });

  @override
  State<_WarmBrutalDock> createState() => _WarmBrutalDockState();
}

class _WarmBrutalDockState extends State<_WarmBrutalDock> {
  static const double _dockHeight = 64;
  static const double _centerGap = 64;
  static const double _pad = 5;
  bool _fabPressed = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final activeBg = c.isDark ? AppColors.cream : AppColors.ink;
    final activeFg = c.isDark ? AppColors.ink : AppColors.cream;
    final duration = context.motion(AppMotion.base);

    return SizedBox(
      height: _dockHeight + 8, // 8dp headroom for protruding center '+' button
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          BrutalBox(
            height: _dockHeight,
            fill: c.paper,
            borderColor: c.border,
            borderWidth: AppShape.border,
            radius: AppShape.radiusPill,
            shadowOffset: AppShape.shadow,
            padding: const EdgeInsets.all(_pad),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final innerW = constraints.maxWidth;
                final tabW = (innerW - _centerGap) / 4;
                final indicatorLeft = switch (widget.selectedIndex) {
                  0 => 0.0,
                  1 => tabW,
                  2 => tabW * 2 + _centerGap,
                  _ => tabW * 3 + _centerGap,
                };

                return Stack(
                  children: [
                    // Sliding active pill indicator (240ms)
                    AnimatedPositioned(
                      duration: duration,
                      curve: AppMotion.easeOut,
                      left: indicatorLeft,
                      top: 0,
                      bottom: 0,
                      width: tabW,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: activeBg,
                          borderRadius:
                              BorderRadius.circular(AppShape.radiusPill),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _DockSlot(
                          width: tabW,
                          icon: Icons.home_rounded,
                          label: widget.homeLabel,
                          selected: widget.selectedIndex == 0,
                          activeFg: activeFg,
                          onTap: () => widget.onSelectTab(0),
                        ),
                        _DockSlot(
                          width: tabW,
                          icon: Icons.grid_view_rounded,
                          label: widget.mapLabel,
                          selected: widget.selectedIndex == 1,
                          activeFg: activeFg,
                          onTap: () => widget.onSelectTab(1),
                        ),
                        const SizedBox(width: _centerGap),
                        _DockSlot(
                          tabKey: widget.allocationTabKey,
                          width: tabW,
                          icon: Icons.pie_chart_rounded,
                          label: widget.allocationLabel,
                          selected: widget.selectedIndex == 2,
                          activeFg: activeFg,
                          onTap: () => widget.onSelectTab(2),
                        ),
                        _DockSlot(
                          width: tabW,
                          icon: Icons.receipt_long_rounded,
                          label: widget.historyLabel,
                          selected: widget.selectedIndex == 3,
                          activeFg: activeFg,
                          onTap: () => widget.onSelectTab(3),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),

          // Protruding center 56dp olive '+' button (8dp above dock top edge)
          Positioned(
            top: 0,
            child: Semantics(
              button: true,
              label: widget.fabSemantics,
              child: Listener(
                onPointerDown: (_) => setState(() => _fabPressed = true),
                onPointerUp: (_) => setState(() => _fabPressed = false),
                onPointerCancel: (_) => setState(() => _fabPressed = false),
                child: GestureDetector(
                  key: widget.fabKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onTapAdd();
                  },
                  onLongPress: widget.onLongPressAdd,
                  child: BrutalBox(
                    width: 56,
                    height: 56,
                    fill: c.olive,
                    borderColor: c.border,
                    borderWidth: AppShape.border,
                    radius: AppShape.radiusPill,
                    shadowOffset: AppShape.shadow,
                    pressed: _fabPressed,
                    padding: EdgeInsets.zero,
                    child: const Center(
                      child: Icon(
                        Icons.add_rounded,
                        color: AppColors.ink,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DockSlot extends StatelessWidget {
  final GlobalKey? tabKey;
  final double width;
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeFg;
  final VoidCallback onTap;

  const _DockSlot({
    this.tabKey,
    required this.width,
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = selected ? activeFg : c.textSoft;
    return SizedBox(
      width: width,
      height: double.infinity,
      child: Semantics(
        button: true,
        selected: selected,
        label: 'Tab $label',
        child: GestureDetector(
          key: tabKey,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: fg),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.caption(color: fg).copyWith(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
