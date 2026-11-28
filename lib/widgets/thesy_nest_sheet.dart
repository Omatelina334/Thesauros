import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/app_features.dart';
import '../models/transaction_item.dart';
import '../providers/finance_provider.dart';
import '../screens/allocation_screen.dart';
import '../screens/settings_screen.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'add_transaction_sheet.dart';
import 'brutal/brutal.dart';
import 'first_run_guide.dart';

/// Opens Warm Brutal **Sarang Thesy** right-side drawer panel (Prompt 05):
/// - 88% width, full height, 2dp left border, radius 28 left, hard shadow `(-4, 4)`
/// - Scrim `ink` 45%, 280ms `easeOut` slide-in from right
/// - Dismissible via swipe right, tap scrim, or system back button.
Future<void> showThesyNestSheet(
  BuildContext context, {
  required void Function(GuideTopic topic, {bool replay}) onStartGuide,
  bool countVisit = true,
}) async {
  final provider = context.read<FinanceProvider>();
  if (countVisit) {
    provider.incrementNestOpenCount();
  }

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: provider.strings.closeNest,
    barrierColor: AppColors.ink.withValues(alpha: 0.45),
    transitionDuration: context.motion(const Duration(milliseconds: 280)),
    pageBuilder: (dialogContext, _, _) => _ThesyNestPanel(
      rootContext: context,
      onStartGuide: onStartGuide,
    ),
    transitionBuilder: (ctx, animation, _, child) {
      if (ctx.reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.easeOut,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}

class _ThesyNestPanel extends StatefulWidget {
  final BuildContext rootContext;
  final void Function(GuideTopic topic, {bool replay}) onStartGuide;

  const _ThesyNestPanel({
    required this.rootContext,
    required this.onStartGuide,
  });

  @override
  State<_ThesyNestPanel> createState() => _ThesyNestPanelState();
}

class _ThesyNestPanelState extends State<_ThesyNestPanel>
    with SingleTickerProviderStateMixin {
  double _dragRight = 0;
  late final AnimationController _gridCtrl;

  @override
  void initState() {
    super.initState();
    _gridCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.reduceMotion) {
        _gridCtrl.value = 1.0;
      } else {
        _gridCtrl.forward();
      }
    });
  }

  @override
  void dispose() {
    _gridCtrl.dispose();
    super.dispose();
  }

  String _nestGreeting(FinanceProvider provider) {
    final s = provider.strings;
    final nick = provider.nickname.trim();
    if (nick.isEmpty) return s.nestDefaultGreeting;
    final h = provider.now.hour;
    final base = provider.isEnglish
        ? (h >= 5 && h < 10
            ? 'Good morning'
            : h >= 10 && h < 15
                ? 'Good day'
                : h >= 15 && h < 18
                    ? 'Good afternoon'
                    : 'Good evening')
        : (h >= 5 && h < 10
            ? 'Selamat pagi'
            : h >= 10 && h < 15
                ? 'Selamat siang'
                : h >= 15 && h < 18
                    ? 'Selamat sore'
                    : 'Selamat malam');
    return '$base, $nick';
  }

  void _cycleTheme(FinanceProvider provider) {
    HapticFeedback.selectionClick();
    final next = switch (provider.themeMode) {
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
      ThemeMode.system => ThemeMode.light,
    };
    provider.setThemeMode(next);
  }

  void _closeThen(VoidCallback action) {
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.rootContext.mounted) {
        action();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final c = AppColors.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final panelWidth = math.min(screenW * 0.88, 400.0);

    final txCount = provider.monthlyTransactions.length;
    final savingCompact =
        provider.hasSavingBucket && provider.savingAllocatedAmount > 0
            ? AppFormatters.compactOrMasked(
                provider.savingAllocatedAmount,
                hidden: provider.hideAmounts,
                isEn: isEn,
              )
            : null;

    final (IconData themeIcon, String themeLabel) = switch (provider.themeMode) {
      ThemeMode.light => (Icons.dark_mode_rounded, s.darkModePill),
      ThemeMode.dark => (Icons.brightness_auto_rounded, s.themeSystem),
      ThemeMode.system => (Icons.light_mode_rounded, s.lightModePill),
    };

    final gridItems = <_NestMenuItem>[
      _NestMenuItem(
        iconAsset: 'assets/icons/icon_settings.png',
        label: s.settingsTileTitle,
        description: s.settingsTileSub,
        onTap: () => _closeThen(() {
          Navigator.of(widget.rootContext).push(
            MaterialPageRoute<void>(
              builder: (_) => SettingsScreen(
                onStartGuide: widget.onStartGuide,
              ),
            ),
          );
        }),
      ),
      _NestMenuItem(
        iconAsset: 'assets/icons/icon_backup.png',
        label: s.backupTileTitle,
        description: s.backupTileSub,
        onTap: () => _closeThen(
          () => exportThesaurosCsv(widget.rootContext, provider),
        ),
      ),
      _NestMenuItem(
        iconAsset: 'assets/icons/icon_autocatat.png',
        label: kAutoCaptureSupported ? s.autoLogTileTitle : s.guideWidgetOnlyTitle,
        description: kAutoCaptureSupported
            ? (provider.autoCaptureEnabled
                ? s.autoLogActiveSub
                : s.autoLogIdleSub)
            : s.guideWidgetOnlySub,
        accent: kAutoCaptureSupported && provider.autoCaptureEnabled,
        onTap: () => _closeThen(() {
          if (kAutoCaptureSupported) {
            showAutoCaptureSettingsSheet(widget.rootContext, provider);
          } else {
            showAutoCatatWidgetGuideSheet(widget.rootContext, provider);
          }
        }),
      ),
      _NestMenuItem(
        iconAsset: 'assets/icons/icon_fee.png',
        label: s.feeTileTitle,
        description: s.feeTileSub,
        onTap: () => _closeThen(() {
          showModalBottomSheet<void>(
            context: widget.rootContext,
            isScrollControlled: true,
            builder: (_) => const AddTransactionSheet(
              initialType: TransactionType.transfer,
            ),
          );
        }),
      ),
      _NestMenuItem(
        iconAsset: 'assets/icons/icon_guide.png',
        label: s.guideTileTitle,
        description: s.guideTileSub,
        onTap: () {
          Navigator.of(context).pop();
          widget.onStartGuide(GuideTopic.beranda, replay: true);
        },
      ),
      _NestMenuItem(
        iconAsset: 'assets/icons/icon_privacy.png',
        label: s.aboutPrivacyTileTitle,
        description: s.aboutPrivacyTileSub,
        onTap: () => _closeThen(
          () => showThesaurosAboutDialog(widget.rootContext),
        ),
      ),
    ];

    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        onHorizontalDragUpdate: (d) {
          if (d.delta.dx > 0 || _dragRight > 0) {
            setState(
              () => _dragRight =
                  (_dragRight + d.delta.dx).clamp(0.0, panelWidth),
            );
          }
        },
        onHorizontalDragEnd: (d) {
          final close = _dragRight > 72 || (d.primaryVelocity ?? 0) > 480;
          if (close) {
            Navigator.of(context).pop();
          } else {
            setState(() => _dragRight = 0);
          }
        },
        onHorizontalDragCancel: () => setState(() => _dragRight = 0),
        child: Transform.translate(
          offset: Offset(_dragRight, 0),
          child: Container(
            width: panelWidth,
            height: double.infinity,
            decoration: BoxDecoration(
              color: c.isDark ? c.paper : c.cream,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(AppShape.radiusPanel),
              ),
              border: Border(
                left: BorderSide(color: c.border, width: AppShape.border),
                top: BorderSide(color: c.border, width: AppShape.border),
                bottom: BorderSide(color: c.border, width: AppShape.border),
              ),
              boxShadow: AppShape.hardShadow(
                c.shadow,
                offset: AppShape.shadowLeftLarge,
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(AppShape.radiusPanel - 2),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // a. Kepala Sarang (thesy_nest.png 96dp sitting on divider line)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const ThesySprite(
                              asset: 'assets/mascot/thesy_nest.png',
                              size: 96,
                            ),
                            const SizedBox(width: AppShape.s12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            s.thesyNest,
                                            style: AppType.caption(
                                              color: c.oliveDark,
                                            ).copyWith(
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: s.closeNest,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 36,
                                            minHeight: 36,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).pop(),
                                          icon: Icon(
                                            Icons.close_rounded,
                                            size: 20,
                                            color: c.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      _nestGreeting(provider),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppType.section(color: c.text),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      s.nestSummary(txCount, savingCompact),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppType.caption(color: c.textSoft),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: AppShape.border,
                        color: c.border,
                      ),

                      const SizedBox(height: AppShape.s16),

                      // b. Two quick toggles side-by-side (BrutalBox 64dp)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppShape.s16,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _QuickBrutalToggle(
                                icon: provider.hideAmounts
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                label: provider.hideAmounts
                                    ? s.amountsHiddenPill
                                    : s.hideAmountsPill,
                                active: provider.hideAmounts,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  provider.toggleHideAmounts();
                                },
                              ),
                            ),
                            const SizedBox(width: AppShape.s12),
                            Expanded(
                              child: _QuickBrutalToggle(
                                icon: themeIcon,
                                topCaption: s.themeCycleLabel,
                                label: themeLabel,
                                active: provider.themeMode == ThemeMode.dark,
                                onTap: () => _cycleTheme(provider),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppShape.s16),

                      // c. 6-item 2-column Warm Brutal action grid (staggered 30ms)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppShape.s16,
                          ),
                          child: GridView.builder(
                            itemCount: gridItems.length,
                            physics: const BouncingScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: AppShape.s12,
                              crossAxisSpacing: AppShape.s12,
                              mainAxisExtent: 108,
                            ),
                            itemBuilder: (_, index) {
                              final item = gridItems[index];
                              final start = (index * 0.12).clamp(0.0, 0.60);
                              final end = (start + 0.40).clamp(0.0, 1.0);
                              final anim = CurvedAnimation(
                                parent: _gridCtrl,
                                curve: Interval(
                                  start,
                                  end,
                                  curve: AppMotion.easeOut,
                                ),
                              );
                              return AnimatedBuilder(
                                animation: anim,
                                builder: (_, child) => Opacity(
                                  opacity: anim.value,
                                  child: Transform.translate(
                                    offset: Offset(0, 8 * (1 - anim.value)),
                                    child: child,
                                  ),
                                ),
                                child: _NestBrutalGridTile(item: item),
                              );
                            },
                          ),
                        ),
                      ),

                      // d. Kaki Sarang: 100% OFFLINE sticker + reassurance + version
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppShape.s16,
                          AppShape.s8,
                          AppShape.s16,
                          AppShape.s16,
                        ),
                        child: BrutalBox(
                          fill: c.paper,
                          shadowOffset: AppShape.shadowSmall,
                          padding: const EdgeInsets.all(AppShape.s12),
                          child: Row(
                            children: [
                              BrutalSticker(
                                label: s.offlineSticker,
                                tone: BrutalStickerTone.olive,
                              ),
                              const SizedBox(width: AppShape.s8),
                              Expanded(
                                child: Text(
                                  s.offlineNestSub,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppType.caption(color: c.textSoft)
                                      .copyWith(fontSize: 11),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'v2.0.0',
                                style: AppType.caption(color: c.textSoft)
                                    .copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickBrutalToggle extends StatefulWidget {
  final IconData icon;
  final String? topCaption;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _QuickBrutalToggle({
    required this.icon,
    this.topCaption,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  State<_QuickBrutalToggle> createState() => _QuickBrutalToggleState();
}

class _QuickBrutalToggleState extends State<_QuickBrutalToggle> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fill = widget.active
        ? (c.isDark ? AppColors.cream : AppColors.ink)
        : c.paper;
    final fg = widget.active
        ? (c.isDark ? AppColors.ink : AppColors.cream)
        : c.text;

    return Semantics(
      button: true,
      toggled: widget.active,
      label: widget.topCaption != null
          ? '${widget.topCaption}. ${widget.label}'
          : widget.label,
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: BrutalBox(
            height: 64,
            fill: fill,
            shadowOffset: AppShape.shadowSmall,
            pressed: _pressed,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, size: 20, color: fg),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.topCaption != null)
                        Text(
                          widget.topCaption!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.caption(
                            color: fg.withValues(alpha: 0.72),
                          ).copyWith(fontSize: 10),
                        ),
                      Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.caption(color: fg).copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NestMenuItem {
  final String iconAsset;
  final String label;
  final String description;
  final VoidCallback onTap;
  final bool accent;

  const _NestMenuItem({
    required this.iconAsset,
    required this.label,
    required this.description,
    required this.onTap,
    this.accent = false,
  });
}

class _NestBrutalGridTile extends StatefulWidget {
  final _NestMenuItem item;
  const _NestBrutalGridTile({required this.item});

  @override
  State<_NestBrutalGridTile> createState() => _NestBrutalGridTileState();
}

class _NestBrutalGridTileState extends State<_NestBrutalGridTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final item = widget.item;

    return Semantics(
      button: true,
      label: '${item.label}. ${item.description}',
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            item.onTap();
          },
          child: BrutalBox(
            height: 108,
            fill: item.accent ? c.oliveTint : c.paper,
            shadowOffset: AppShape.shadowSmall,
            pressed: _pressed,
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Image.asset(
                  item.iconAsset,
                  width: 40,
                  height: 40,
                  fit: BoxFit.contain,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.bodyStrong(color: c.text)
                          .copyWith(fontSize: 13),
                    ),
                    Text(
                      item.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.caption(color: c.textSoft)
                          .copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
