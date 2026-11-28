import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_features.dart';
import '../l10n/app_strings.dart';
import '../providers/finance_provider.dart';
import '../screens/allocation_screen.dart';
import '../theme/app_theme.dart';
import 'pressable_scale.dart';

enum GuideTopic { beranda, alokasi, riwayat, autoCatat }

enum GuideAction { swipeThesy }

/// Data-driven spotlight guide step shared by the initial tour, replay from
/// Sarang Thesy, and per-topic mini-tours in Pengaturan -> Bantuan.
class GuideStep {
  final String id;
  final int tab; // 0 Beranda, 1 Alokasi, 2 Riwayat
  final GlobalKey targetKey;
  final String text;
  final double borderRadius;
  final GuideAction? waitFor;

  const GuideStep({
    required this.id,
    required this.tab,
    required this.targetKey,
    required this.text,
    this.borderRadius = 22,
    this.waitFor,
  });
}

/// Concise bottom-sheet guide for Auto-Catat & Home Screen Widget (GuideTopic.autoCatat)
/// with a direct 1-tap button to open Auto-Catat permission settings.
void showAutoCatatWidgetGuideSheet(
  BuildContext context,
  FinanceProvider provider,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final pal = ctx.palette;
      final s = provider.strings;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: pal.borderStrong,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Image.asset(
                      'assets/mascot/mascot_guard.png',
                      width: 46,
                      height: 46,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            kAutoCaptureSupported
                                ? s.autoGuideTitle
                                : s.guideWidgetOnlyTitle,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: pal.textPrimary,
                            ),
                          ),
                          Text(
                            s.autoGuideSubtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: pal.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (kAutoCaptureSupported) ...[
                  _QuickHelpBullet(
                    icon: Icons.notifications_active_rounded,
                    title: s.autoGuideBullet1Title,
                    body: s.autoGuideBullet1Body,
                  ),
                  const SizedBox(height: 12),
                  _QuickHelpBullet(
                    icon: Icons.widgets_rounded,
                    title: s.autoGuideBullet2Title,
                    body: s.autoGuideBullet2Body,
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      showAutoCaptureSettingsSheet(context, provider);
                    },
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                    ),
                    label: Text(s.openAutoLogSettingsBtn),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(s.close),
                  ),
                ] else ...[
                  _QuickHelpBullet(
                    icon: Icons.widgets_rounded,
                    title: s.widgetOnlyBulletTitle,
                    body: s.widgetOnlyBulletBody,
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(s.close),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _QuickHelpBullet extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _QuickHelpBullet({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pal.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: pal.oliveTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: pal.oliveDark),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: pal.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.42,
                    color: pal.textSecondary,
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

/// Interactive spotlight tour narrated by Thesy:
/// - Ink #1C1D1A 72% dim scrim + crisp 2dp cream ring (never muddy grey)
/// - Smooth 300ms RRect.lerp travel between spotlight targets
/// - Calls Scrollable.ensureVisible before measuring target bounds
/// - PopScope maps Android Back button to Skip/Close
/// - During replay: label becomes "Tutup" & interactive step also shows "Lanjut"
class FirstRunGuideOverlay extends StatefulWidget {
  final List<GuideStep> steps;
  final bool replay;
  final VoidCallback onComplete;
  final ValueChanged<int> onSkip;
  final Future<void> Function()? onInteractiveSwipeThesy;

  const FirstRunGuideOverlay({
    super.key,
    required this.steps,
    this.replay = false,
    required this.onComplete,
    required this.onSkip,
    this.onInteractiveSwipeThesy,
  });

  @override
  State<FirstRunGuideOverlay> createState() => _FirstRunGuideOverlayState();
}

class _FirstRunGuideOverlayState extends State<FirstRunGuideOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _fadeCtrl;
  late final AnimationController _moveCtrl;

  List<GuideStep> _activeSteps = [];
  int _index = 0;
  RRect? _fromHole;
  RRect? _toHole;
  bool _resolving = true;
  bool _handlingSwipe = false;
  double _swipeDragDx = 0;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _moveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _activeSteps = widget.steps
          .where((s) => s.targetKey.currentContext != null)
          .toList();
      if (_activeSteps.isEmpty) {
        widget.onComplete();
        return;
      }
      if (context.reduceMotion) {
        _fadeCtrl.value = 1;
        _moveCtrl.value = 1;
      } else {
        _fadeCtrl.forward();
      }
      _focusStep(0, animateTravel: false);
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _moveCtrl.dispose();
    super.dispose();
  }

  Future<void> _focusStep(int nextIndex, {required bool animateTravel}) async {
    if (!mounted) return;
    if (nextIndex >= _activeSteps.length) {
      await _finish(skipped: false);
      return;
    }

    setState(() => _resolving = true);
    final spec = _activeSteps[nextIndex];
    final targetCtx = spec.targetKey.currentContext;
    if (targetCtx == null) {
      await _focusStep(nextIndex + 1, animateTravel: animateTravel);
      return;
    }

    if (Scrollable.maybeOf(targetCtx) != null) {
      await Scrollable.ensureVisible(
        targetCtx,
        duration: context.motion(const Duration(milliseconds: 260)),
        curve: AppMotion.easeOut,
        alignment: 0.32,
      );
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;

    final box = spec.targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      await _focusStep(nextIndex + 1, animateTravel: animateTravel);
      return;
    }

    final topLeft = box.localToGlobal(Offset.zero);
    final rect = topLeft & box.size;
    final nextHole = RRect.fromRectAndRadius(
      rect,
      Radius.circular(spec.borderRadius),
    );

    setState(() {
      _index = nextIndex;
      _fromHole = _toHole ?? nextHole;
      _toHole = nextHole;
      _resolving = false;
      _swipeDragDx = 0;
    });

    if (animateTravel && !context.reduceMotion) {
      _moveCtrl.forward(from: 0);
    } else {
      _moveCtrl.value = 1;
    }
  }

  Future<void> _finish({required bool skipped}) async {
    if (!context.reduceMotion) {
      await _fadeCtrl.reverse();
    }
    if (!mounted) return;
    if (skipped) {
      widget.onSkip(_index);
    } else {
      widget.onComplete();
    }
  }

  Future<void> _handleInteractiveSwipeComplete() async {
    if (_handlingSwipe) return;
    _handlingSwipe = true;
    HapticFeedback.lightImpact();
    if (widget.onInteractiveSwipeThesy != null) {
      await widget.onInteractiveSwipeThesy!();
    }
    _handlingSwipe = false;
    if (!mounted) return;
    await _focusStep(_index + 1, animateTravel: true);
  }

  @override
  Widget build(BuildContext context) {
    if (_activeSteps.isEmpty || _toHole == null) {
      return const SizedBox.shrink();
    }

    final s = context.s;
    final spec = _activeSteps[_index];
    final isLast = _index == _activeSteps.length - 1;
    final isSwipeStep = spec.waitFor == GuideAction.swipeThesy;
    // On replay, returning users can either swipe Thesy OR tap Next immediately
    final showNextButton = !isSwipeStep || widget.replay;
    final dismissLabel = widget.replay ? s.close : s.skip;

    final screen = MediaQuery.sizeOf(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _finish(skipped: true);
        }
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_fadeCtrl, _moveCtrl]),
        builder: (context, _) {
          final t = _fadeCtrl.value;
          final travel = AppMotion.easeOut.transform(_moveCtrl.value);
          final hole = RRect.lerp(_fromHole ?? _toHole!, _toHole!, travel)!;
          final holeCenterY = hole.outerRect.center.dy;
          final placeCardBelow = holeCenterY < screen.height * 0.52;

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: CustomPaint(
                    painter: SpotlightPainter(hole, t),
                  ),
                ),
              ),

              if (isSwipeStep && !_resolving)
                Positioned.fromRect(
                  rect: hole.outerRect.inflate(18),
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragUpdate: (d) {
                      setState(() {
                        _swipeDragDx =
                            (_swipeDragDx + d.delta.dx).clamp(-100.0, 0.0);
                      });
                    },
                    onHorizontalDragEnd: (d) {
                      final swiped = _swipeDragDx < -36 ||
                          (d.primaryVelocity ?? 0) < -280;
                      setState(() => _swipeDragDx = 0);
                      if (swiped) {
                        _handleInteractiveSwipeComplete();
                      }
                    },
                    onHorizontalDragCancel: () =>
                        setState(() => _swipeDragDx = 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Transform.translate(
                        offset: Offset(_swipeDragDx * 0.35, 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.cream,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.west_rounded,
                                size: 13,
                                color: AppTheme.ink,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                s.swipeTag,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              Positioned(
                left: 20,
                right: 20,
                top: placeCardBelow
                    ? (hole.outerRect.bottom + 18).clamp(
                        safeTop + 16,
                        screen.height - 220,
                      )
                    : null,
                bottom: placeCardBelow
                    ? null
                    : (screen.height - hole.outerRect.top + 18).clamp(
                        safeBottom + 16,
                        screen.height - 220,
                      ),
                child: Opacity(
                  opacity: t,
                  child: Material(
                    color: AppTheme.cream,
                    borderRadius: BorderRadius.circular(22),
                    elevation: 10,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppTheme.ink, width: 1.2),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/mascot/mascot_peek_talk.png',
                                width: 42,
                                height: 30,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  spec.text,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              for (var i = 0; i < _activeSteps.length; i++)
                                Container(
                                  width: i == _index ? 16 : 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(right: 5),
                                  decoration: BoxDecoration(
                                    color: i == _index
                                        ? AppTheme.ink
                                        : AppTheme.borderStrong,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                              const Spacer(),
                              TextButton(
                                onPressed: () => _finish(skipped: true),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppTheme.textSecondary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                child: Text(
                                  dismissLabel,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (showNextButton) ...[
                                const SizedBox(width: 4),
                                PressableScale(
                                  onTap: () => _focusStep(
                                    _index + 1,
                                    animateTravel: true,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.ink,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      isLast ? s.done : s.next,
                                      style: const TextStyle(
                                        color: AppTheme.cream,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class SpotlightPainter extends CustomPainter {
  final RRect hole;
  final double t;

  const SpotlightPainter(this.hole, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final cut = hole.inflate(6);
    final dim = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(cut),
    );
    canvas.drawPath(
      dim,
      Paint()..color = AppTheme.ink.withValues(alpha: 0.72 * t),
    );
    canvas.drawRRect(
      cut,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppTheme.cream.withValues(alpha: t),
    );
  }

  @override
  bool shouldRepaint(SpotlightPainter old) => old.hole != hole || old.t != t;
}
