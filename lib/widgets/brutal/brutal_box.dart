import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Foundational Warm Brutal container: 2dp border + zero-blur hard shadow.
/// When [pressed] is true, translates along [shadowOffset] while dropping its
/// shadow to 0 so the box visibly presses inward (90ms easeOut).
class BrutalBox extends StatelessWidget {
  final Widget child;
  final Color? fill;
  final Color? borderColor;
  final double borderWidth;
  final Color? shadowColor;
  final Offset shadowOffset;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool pressed;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;

  const BrutalBox({
    super.key,
    required this.child,
    this.fill,
    this.borderColor,
    this.borderWidth = AppShape.border,
    this.shadowColor,
    this.shadowOffset = AppShape.shadow,
    this.radius = AppShape.radiusCard,
    this.padding = const EdgeInsets.all(AppShape.s16),
    this.pressed = false,
    this.width,
    this.height,
    this.constraints,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final resolvedFill = fill ?? c.paper;
    final resolvedBorder = borderColor ?? c.border;
    final resolvedShadow = shadowColor ?? c.shadow;
    final duration = context.motion(AppMotion.press);
    final activeOffset = pressed ? Offset.zero : shadowOffset;
    final translate = pressed ? shadowOffset : Offset.zero;

    return AnimatedContainer(
      duration: duration,
      curve: AppMotion.easeOut,
      width: width,
      height: height,
      constraints: constraints,
      transform: Matrix4.translationValues(translate.dx, translate.dy, 0),
      padding: padding,
      decoration: BoxDecoration(
        color: resolvedFill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: resolvedBorder, width: borderWidth),
        boxShadow: AppShape.hardShadow(resolvedShadow, offset: activeOffset),
      ),
      child: child,
    );
  }
}
