import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shape.dart';
import '../../theme/app_type.dart';
import 'brutal_box.dart';

/// Warm Brutal 36dp pill chip inside an accessible 48dp min hit target.
/// Selected: `oliveTint` fill, 1.5dp border, `(2, 2)` hard shadow.
/// Unselected: `paper` fill, 1.5dp border, no shadow.
class BrutalChip extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? leading;
  final Color? dotColor;
  final String? semanticsLabel;

  const BrutalChip({
    super.key,
    required this.label,
    this.selected = false,
    required this.onTap,
    this.icon,
    this.leading,
    this.dotColor,
    this.semanticsLabel,
  });

  @override
  State<BrutalChip> createState() => _BrutalChipState();
}

class _BrutalChipState extends State<BrutalChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final enabled = widget.onTap != null;

    return Semantics(
      button: true,
      selected: widget.selected,
      enabled: enabled,
      label: widget.semanticsLabel ?? widget.label,
      child: Listener(
        onPointerDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  widget.onTap?.call();
                }
              : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Center(
              widthFactor: 1.0,
              child: BrutalBox(
                height: 36,
                radius: AppShape.radiusPill,
                borderWidth: AppShape.borderThin,
                fill: widget.selected ? c.oliveTint : c.paper,
                shadowOffset:
                    widget.selected ? AppShape.shadowSmall : Offset.zero,
                pressed: _pressed,
                padding: const EdgeInsets.symmetric(horizontal: AppShape.s12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.leading != null) ...[
                      widget.leading!,
                      const SizedBox(width: 6),
                    ] else if (widget.dotColor != null) ...[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: widget.dotColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.border, width: 1),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ] else if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        size: 15,
                        color: widget.selected ? c.oliveDark : c.textSoft,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      widget.label,
                      style: AppType.caption(
                        color: widget.selected ? c.text : c.textSoft,
                      ).copyWith(
                        fontWeight:
                            widget.selected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
