import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shape.dart';
import '../../theme/app_type.dart';
import 'brutal_box.dart';

enum BrutalButtonVariant { primary, dark, ghost, danger }

/// Warm Brutal tactile button (52dp height, >= 48dp accessible hit area).
/// On pointer down, shifts (3, 3) into its shadow with light haptic feedback.
class BrutalButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final BrutalButtonVariant variant;
  final IconData? icon;
  final Widget? leading;
  final bool loading;
  final bool expand;
  final String? semanticsLabel;

  const BrutalButton({
    super.key,
    required this.label,
    required this.onTap,
    this.variant = BrutalButtonVariant.primary,
    this.icon,
    this.leading,
    this.loading = false,
    this.expand = true,
    this.semanticsLabel,
  });

  const BrutalButton.primary({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.loading = false,
    this.expand = true,
    this.semanticsLabel,
  }) : variant = BrutalButtonVariant.primary;

  const BrutalButton.dark({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.loading = false,
    this.expand = true,
    this.semanticsLabel,
  }) : variant = BrutalButtonVariant.dark;

  const BrutalButton.ghost({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.loading = false,
    this.expand = true,
    this.semanticsLabel,
  }) : variant = BrutalButtonVariant.ghost;

  const BrutalButton.danger({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.loading = false,
    this.expand = true,
    this.semanticsLabel,
  }) : variant = BrutalButtonVariant.danger;

  @override
  State<BrutalButton> createState() => _BrutalButtonState();
}

class _BrutalButtonState extends State<BrutalButton> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null && !widget.loading;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    final (Color fill, Color fg, Color border) = switch (widget.variant) {
      BrutalButtonVariant.primary => (c.olive, AppColors.ink, c.border),
      BrutalButtonVariant.dark => (
          c.isDark ? AppColors.cream : AppColors.ink,
          c.isDark ? AppColors.ink : AppColors.cream,
          c.border,
        ),
      BrutalButtonVariant.ghost => (c.paper, c.text, c.border),
      BrutalButtonVariant.danger => (c.terracottaTint, c.terracotta, c.border),
    };

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticsLabel ?? widget.label,
      child: Opacity(
        opacity: _enabled ? 1.0 : 0.48,
        child: Listener(
          onPointerDown: _enabled ? (_) => _setPressed(true) : null,
          onPointerUp: (_) => _setPressed(false),
          onPointerCancel: (_) => _setPressed(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _enabled
                ? () {
                    HapticFeedback.selectionClick();
                    widget.onTap?.call();
                  }
                : null,
            child: BrutalBox(
              width: widget.expand ? double.infinity : null,
              height: 52,
              fill: fill,
              borderColor: border,
              radius: AppShape.radiusButton,
              shadowOffset: _enabled ? AppShape.shadow : Offset.zero,
              pressed: _pressed,
              padding: const EdgeInsets.symmetric(horizontal: AppShape.s20),
              child: Row(
                mainAxisSize:
                    widget.expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.loading)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: fg,
                      ),
                    )
                  else ...[
                    if (widget.leading != null) ...[
                      widget.leading!,
                      const SizedBox(width: AppShape.s8),
                    ] else if (widget.icon != null) ...[
                      Icon(widget.icon, size: 18, color: fg),
                      const SizedBox(width: AppShape.s8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.bodyStrong(color: fg),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
