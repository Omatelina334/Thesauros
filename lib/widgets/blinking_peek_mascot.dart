import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import 'thesy_tap_controller.dart';

/// Organic blinking, mood-reactive, swipeable Thesy peeking over the Hero Chest Card.
/// - 1 tap: talks + contextual advice bubble (4.5s)
/// - 2–3 taps (within 3s): gentle wiggle keeping same bubble
/// - 4–6 taps: annoyed expression + quip
/// - >=7 taps: angry 4s sulk, then returns to normal with a forgiving blink
/// - Swipe left / Long-press / Tap chevron / Semantic action: opens Sarang Thesy
class BlinkingPeekMascot extends StatefulWidget {
  final double width;
  final double height;
  final bool active;
  final ThesyTapController controller;
  final VoidCallback onOpenNest;
  final bool showHintChevron;
  final bool shouldNudgeOnce;
  final bool reducedMotion;
  final bool bubbleEnabled;
  final GlobalKey? targetKey;
  final double externalOffsetDx;

  const BlinkingPeekMascot({
    super.key,
    this.width = 88,
    this.height = 62,
    this.active = true,
    required this.controller,
    required this.onOpenNest,
    this.showHintChevron = true,
    this.shouldNudgeOnce = false,
    this.reducedMotion = false,
    this.bubbleEnabled = true,
    this.targetKey,
    this.externalOffsetDx = 0,
  });

  @override
  State<BlinkingPeekMascot> createState() => _BlinkingPeekMascotState();
}

class _BlinkingPeekMascotState extends State<BlinkingPeekMascot> {
  // 0=open, 1=half, 2=closed, 3=talk, 4=annoyed, 5=angry, 6=happy
  static const _frames = [
    'assets/mascot/mascot_peek_open.png',
    'assets/mascot/mascot_peek_half.png',
    'assets/mascot/mascot_peek_closed.png',
    'assets/mascot/mascot_peek_talk.png',
    'assets/mascot/mascot_peek_annoyed.png',
    'assets/mascot/mascot_peek_angry.png',
    'assets/mascot/mascot_peek_happy.png',
  ];

  static bool _nudgedThisSession = false;

  final _rng = Random();
  Timer? _blinkTimer;
  Timer? _motionTimer;
  Timer? _nudgeTimer;
  StreamSubscription<FinanceEvent>? _eventSub;

  int _blinkFrame = 0; // 0=open, 1=half, 2=closed
  Offset _animOffset = Offset.zero;
  double _dragDx = 0;
  int _lastTalkBounceTick = 0;
  int _lastSulkShakeTick = 0;
  int _lastForgiveTick = 0;

  bool get _suppressMotion => widget.reducedMotion || context.reduceMotion;

  @override
  void initState() {
    super.initState();
    _lastTalkBounceTick = widget.controller.talkBounceTick;
    _lastSulkShakeTick = widget.controller.sulkShakeTick;
    _lastForgiveTick = widget.controller.forgiveBlinkTick;
    widget.controller.addListener(_onControllerChanged);
    if (widget.active) {
      _scheduleNextBlink();
      _maybeScheduleSessionNudge();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<FinanceProvider>();
      _eventSub = provider.events.listen(_handleFinanceEvent);
    });
  }

  @override
  void didUpdateWidget(covariant BlinkingPeekMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _lastTalkBounceTick = widget.controller.talkBounceTick;
      _lastSulkShakeTick = widget.controller.sulkShakeTick;
      _lastForgiveTick = widget.controller.forgiveBlinkTick;
      widget.controller.addListener(_onControllerChanged);
    }
    if (widget.active && !oldWidget.active) {
      _scheduleNextBlink();
      _maybeScheduleSessionNudge();
    } else if (!widget.active && oldWidget.active) {
      _blinkTimer?.cancel();
      _motionTimer?.cancel();
      _nudgeTimer?.cancel();
      _setBlinkFrame(0);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _blinkTimer?.cancel();
    _motionTimer?.cancel();
    _nudgeTimer?.cancel();
    _eventSub?.cancel();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final bTick = widget.controller.talkBounceTick;
    if (bTick != _lastTalkBounceTick) {
      _lastTalkBounceTick = bTick;
      _playOffset(const Offset(0, -0.06), const Duration(milliseconds: 160));
    }
    final sTick = widget.controller.sulkShakeTick;
    if (sTick != _lastSulkShakeTick) {
      _lastSulkShakeTick = sTick;
      _playWiggle();
    }
    final fTick = widget.controller.forgiveBlinkTick;
    if (fTick != _lastForgiveTick) {
      _lastForgiveTick = fTick;
      triggerForgiveBlink();
    }
    if (widget.controller.mood == ThesyMood.angry && sTick == _lastSulkShakeTick) {
      _playShake();
    }
    setState(() {});
  }

  /// Exposed via callback or forgiving blink after angry sulk finishes.
  void triggerForgiveBlink() {
    if (!mounted || _suppressMotion) return;
    _runBlinkSequence(closedMs: 110, doubleBlink: false);
  }

  void _maybeScheduleSessionNudge() {
    if (!widget.shouldNudgeOnce || _nudgedThisSession) return;
    _nudgeTimer?.cancel();
    _nudgeTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted || !widget.active || _suppressMotion || !widget.shouldNudgeOnce) {
        return;
      }
      _nudgedThisSession = true;
      // Gentle 10dp left-and-back invitation twice
      final dxFrac = -10.0 / widget.width;
      setState(() => _animOffset = Offset(dxFrac, 0));
      _nudgeTimer = Timer(const Duration(milliseconds: 220), () {
        if (!mounted) return;
        setState(() => _animOffset = Offset.zero);
        _nudgeTimer = Timer(const Duration(milliseconds: 240), () {
          if (!mounted) return;
          setState(() => _animOffset = Offset(dxFrac, 0));
          _nudgeTimer = Timer(const Duration(milliseconds: 220), () {
            if (mounted) setState(() => _animOffset = Offset.zero);
          });
        });
      });
    });
  }

  void _playWiggle() {
    if (_suppressMotion) return;
    _motionTimer?.cancel();
    setState(() => _animOffset = const Offset(-0.05, 0));
    _motionTimer = Timer(const Duration(milliseconds: 80), () {
      if (!mounted) return;
      setState(() => _animOffset = const Offset(0.05, 0));
      _motionTimer = Timer(const Duration(milliseconds: 80), () {
        if (mounted) setState(() => _animOffset = Offset.zero);
      });
    });
  }

  void _playShake() {
    if (_suppressMotion) return;
    _motionTimer?.cancel();
    setState(() => _animOffset = const Offset(-0.08, 0.03));
    _motionTimer = Timer(const Duration(milliseconds: 70), () {
      if (!mounted) return;
      setState(() => _animOffset = const Offset(0.08, 0.03));
      _motionTimer = Timer(const Duration(milliseconds: 70), () {
        if (!mounted) return;
        setState(() => _animOffset = const Offset(-0.05, 0));
        _motionTimer = Timer(const Duration(milliseconds: 70), () {
          if (mounted) setState(() => _animOffset = Offset.zero);
        });
      });
    });
  }

  void _handleFinanceEvent(FinanceEvent event) {
    if (!mounted || !widget.active) return;
    switch (event) {
      case ExpenseAddedEvent(crossed100: true):
        HapticFeedback.mediumImpact();
        _playOffset(const Offset(0, 0.08), const Duration(milliseconds: 260));
        _runBlinkSequence(closedMs: 170, doubleBlink: false);
      case ExpenseAddedEvent(crossed80: true):
        HapticFeedback.mediumImpact();
        _playOffset(const Offset(0, 0.05), const Duration(milliseconds: 200));
        _runBlinkSequence(closedMs: 130, doubleBlink: false);
      case ExpenseAddedEvent():
        HapticFeedback.lightImpact();
        _runBlinkSequence(closedMs: 110, doubleBlink: false);
      case IncomeAddedEvent():
        HapticFeedback.lightImpact();
        widget.controller.showHappyReaction(durationMs: 1400);
        _playOffset(const Offset(0, -0.07), const Duration(milliseconds: 220));
    }
  }

  void _playOffset(Offset offset, Duration hold) {
    if (_suppressMotion) return;
    _motionTimer?.cancel();
    setState(() => _animOffset = offset);
    _motionTimer = Timer(hold, () {
      if (mounted) setState(() => _animOffset = Offset.zero);
    });
  }

  void _scheduleNextBlink() {
    _blinkTimer?.cancel();
    if (!widget.active) return;
    final delayMs = 4000 + _rng.nextInt(3500);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || !widget.active) return;
      if (_suppressMotion || widget.controller.mood != ThesyMood.idle) {
        _scheduleNextBlink();
        return;
      }
      final doubleBlink = _rng.nextInt(4) == 0;
      _runBlinkSequence(doubleBlink: doubleBlink);
    });
  }

  void _runBlinkSequence({int closedMs = 95, bool doubleBlink = false}) {
    if (!mounted) return;
    if (_suppressMotion) {
      _setBlinkFrame(0);
      return;
    }
    _blinkTimer?.cancel();
    _setBlinkFrame(1); // half
    _blinkTimer = Timer(const Duration(milliseconds: 50), () {
      if (!mounted) return;
      _setBlinkFrame(2); // closed
      _blinkTimer = Timer(Duration(milliseconds: closedMs), () {
        if (!mounted) return;
        _setBlinkFrame(1); // half
        _blinkTimer = Timer(const Duration(milliseconds: 50), () {
          if (!mounted) return;
          _setBlinkFrame(0); // open
          if (doubleBlink) {
            _blinkTimer = Timer(const Duration(milliseconds: 120), () {
              if (!mounted) return;
              _runBlinkSequence(closedMs: 80, doubleBlink: false);
            });
          } else {
            _scheduleNextBlink();
          }
        });
      });
    });
  }

  void _setBlinkFrame(int index) {
    if (_blinkFrame == index || !mounted) return;
    setState(() => _blinkFrame = index);
  }

  int get _activeFrameIndex {
    return switch (widget.controller.mood) {
      ThesyMood.talking => 3,
      ThesyMood.annoyed => 4,
      ThesyMood.angry => 5,
      ThesyMood.happy => 6,
      ThesyMood.idle => _blinkFrame,
    };
  }

  void _handleTap() {
    final provider = context.read<FinanceProvider>();
    widget.controller.onTap(provider, bubbleEnabled: widget.bubbleEnabled);
  }

  Widget _buildSpriteStack(BuildContext context, int index) {
    final c = AppColors.of(context);
    final isDark = c.isDark;
    final core = IndexedStack(
      index: index,
      children: [
        for (final asset in _frames)
          Image.asset(
            asset,
            width: widget.width,
            height: widget.height,
            fit: BoxFit.contain,
            gaplessPlayback: true,
          ),
      ],
    );

    final activeAsset = _frames[index];
    final hardShadow = Transform.translate(
      offset: const Offset(3, 3),
      child: Image.asset(
        activeAsset,
        width: widget.width,
        height: widget.height,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        color: c.shadow,
        colorBlendMode: BlendMode.srcIn,
      ),
    );

    if (!isDark) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          hardShadow,
          core,
        ],
      );
    }

    // Crisp thin cream rim outline in Dark Mode so Thesy never blends into dark canvas
    Widget rimCopy(double dx, double dy) => Transform.translate(
          offset: Offset(dx, dy),
          child: Image.asset(
            activeAsset,
            width: widget.width,
            height: widget.height,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            color: AppColors.cream.withValues(alpha: 0.94),
            colorBlendMode: BlendMode.srcIn,
          ),
        );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        hardShadow,
        rimCopy(-1.3, 0),
        rimCopy(1.3, 0),
        rimCopy(0, -1.3),
        rimCopy(0, 1.3),
        rimCopy(-1.0, -1.0),
        rimCopy(1.0, -1.0),
        rimCopy(-1.0, 1.0),
        rimCopy(1.0, 1.0),
        core,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = AppColors.of(context);
    final isDragging = _dragDx != 0;
    final totalOffset = Offset(
      _animOffset.dx + ((_dragDx + widget.externalOffsetDx) / widget.width),
      _animOffset.dy,
    );
    final chevronColor = c.text.withValues(alpha: 0.6);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Progressive-disclosure chevron ‹ (fades away permanently after 3 nest opens)
        AnimatedOpacity(
          opacity: widget.showHintChevron ? 1.0 : 0.0,
          duration: context.motion(const Duration(milliseconds: 280)),
          child: IgnorePointer(
            ignoring: !widget.showHintChevron,
            child: Semantics(
              button: true,
              label: s.openNestSemantics,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.lightImpact();
                  widget.onOpenNest();
                },
                child: Padding(
                  padding: const EdgeInsets.only(left: 4, right: 2, top: 6, bottom: 6),
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 16,
                    color: chevronColor,
                  ),
                ),
              ),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: s.thesySemantics,
          customSemanticsActions: {
            CustomSemanticsAction(label: s.openNestSemantics): widget.onOpenNest,
          },
          child: GestureDetector(
            key: widget.targetKey,
            behavior: HitTestBehavior.opaque,
            onTap: _handleTap,
            onLongPress: () {
              HapticFeedback.lightImpact();
              widget.onOpenNest();
            },
            onHorizontalDragUpdate: (details) {
              setState(() {
                _dragDx = (_dragDx + details.delta.dx * 0.6).clamp(-120.0, 0.0);
              });
            },
            onHorizontalDragEnd: (details) {
              final shouldOpen =
                  _dragDx < -56 || (details.primaryVelocity ?? 0) < -500;
              setState(() => _dragDx = 0);
              if (shouldOpen) {
                HapticFeedback.lightImpact();
                widget.onOpenNest();
              }
            },
            onHorizontalDragCancel: () => setState(() => _dragDx = 0),
            child: AnimatedSlide(
              offset: totalOffset,
              duration: isDragging
                  ? Duration.zero
                  : context.motion(const Duration(milliseconds: 220)),
              curve: AppMotion.easeOut,
              child: SizedBox(
                width: widget.width,
                height: widget.height,
                child: _buildSpriteStack(context, _activeFrameIndex),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact speech bubble positioned to the left of Thesy with a right-pointing
/// triangle tail, 180ms scale-in from bottom-right tail, max 220dp width, max 2 lines,
/// cream fill + 1px ink border (terracotta #A84A3B border when angry).
class ThesySpeechBubble extends StatelessWidget {
  final String? text;
  final ThesyMood mood;
  final VoidCallback onDismiss;

  const ThesySpeechBubble({
    super.key,
    required this.text,
    required this.mood,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final visible = text != null && text!.isNotEmpty;
    final isAngry = mood == ThesyMood.angry;
    final borderColor = isAngry ? c.terracotta : AppColors.ink;
    final duration = context.motion(const Duration(milliseconds: 180));

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: AppMotion.easeOut,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: animation,
          alignment: Alignment.bottomRight,
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: !visible
            ? const SizedBox.shrink(key: ValueKey('bubble_empty'))
            : Semantics(
                key: ValueKey('bubble_${text!}_${mood.name}'),
                liveRegion: true,
                label: context.s.thesySaysSemantics(text!),
                child: GestureDetector(
                  onTap: onDismiss,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: borderColor,
                              width: AppShape.border,
                            ),
                            boxShadow: AppShape.hardShadow(
                              isAngry ? c.terracotta : c.shadow,
                              offset: AppShape.shadowSmall,
                            ),
                          ),
                          child: Text(
                            text!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.caption(color: AppColors.ink)
                                .copyWith(height: 1.25),
                          ),
                        ),
                      ),
                      CustomPaint(
                        size: const Size(8, 12),
                        painter: _BubbleTailPainter(
                          fillColor: AppColors.cream,
                          borderColor: borderColor,
                          strokeWidth: AppShape.border,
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

class _BubbleTailPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;
  final double strokeWidth;

  const _BubbleTailPainter({
    required this.fillColor,
    required this.borderColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Overlap 1.5px into bubble left edge so border joins seamlessly
    final fillPath = Path()
      ..moveTo(-1.5, 1)
      ..lineTo(size.width, size.height * 0.5)
      ..lineTo(-1.5, size.height - 1)
      ..close();
    canvas.drawPath(fillPath, Paint()..color = fillColor);

    final strokePath = Path()
      ..moveTo(0, 1)
      ..lineTo(size.width, size.height * 0.5)
      ..lineTo(0, size.height - 1);
    canvas.drawPath(
      strokePath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BubbleTailPainter old) =>
      old.fillColor != fillColor ||
      old.borderColor != borderColor ||
      old.strokeWidth != strokeWidth;
}
