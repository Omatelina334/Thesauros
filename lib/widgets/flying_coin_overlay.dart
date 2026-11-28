import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Launches a brief (520ms) golden coin arcing along a quadratic bezier from
/// [from] (e.g. the '+' FAB) to [to] (e.g. the Pengeluaran counter) when an
/// expense is saved. Respects Android "Remove Animations".
class FlyingCoinOverlay {
  static void launch(
    BuildContext context, {
    required Offset from,
    required Offset to,
  }) {
    if (context.reduceMotion) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyingCoinWidget(
        from: from,
        to: to,
        onComplete: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }
}

class _FlyingCoinWidget extends StatefulWidget {
  final Offset from;
  final Offset to;
  final VoidCallback onComplete;

  const _FlyingCoinWidget({
    required this.from,
    required this.to,
    required this.onComplete,
  });

  @override
  State<_FlyingCoinWidget> createState() => _FlyingCoinWidgetState();
}

class _FlyingCoinWidgetState extends State<_FlyingCoinWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.easeOut,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onComplete();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Offset _quadraticBezier(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1 - t;
    return Offset(
      u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final midX = (widget.from.dx + widget.to.dx) / 2 - 42;
    final midY = (widget.from.dy < widget.to.dy ? widget.from.dy : widget.to.dy) - 64;
    final control = Offset(midX, midY);

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _progress,
        builder: (_, _) {
          final t = _progress.value;
          final pos = _quadraticBezier(widget.from, control, widget.to, t);
          final size = 20.0 - (9.0 * t); // 20dp -> 11dp
          final opacity = t > 0.82 ? ((1.0 - t) / 0.18).clamp(0.0, 1.0) : 1.0;

          return Stack(
            children: [
              Positioned(
                left: pos.dx - size / 2,
                top: pos.dy - size / 2,
                child: Opacity(
                  opacity: opacity,
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: AppTheme.gold,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.goldBorder,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gold.withValues(alpha: 0.45),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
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
