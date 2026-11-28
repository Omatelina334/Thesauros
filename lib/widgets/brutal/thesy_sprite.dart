import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shape.dart';

/// Wraps any transparent Thesy PNG (or custom child) with a crisp zero-blur
/// silhouette shadow drawn behind it via `ColorFiltered(BlendMode.srcIn)` so
/// Thesy shares the exact hard-shadow visual language of Warm Brutal cards.
class ThesySprite extends StatelessWidget {
  final String? asset;
  final Widget? child;
  final double size;
  final double? width;
  final double? height;
  final bool withShadow;
  final Offset shadowOffset;
  final Color? shadowColor;
  final BoxFit fit;

  const ThesySprite({
    super.key,
    required String this.asset,
    this.size = 64,
    this.width,
    this.height,
    this.withShadow = true,
    this.shadowOffset = AppShape.shadow,
    this.shadowColor,
    this.fit = BoxFit.contain,
  }) : child = null;

  /// Wraps an interactive or animated widget (such as `BlinkingPeekMascot`).
  const ThesySprite.wrap({
    super.key,
    required Widget this.child,
    this.size = 64,
    this.width,
    this.height,
    this.withShadow = true,
    this.shadowOffset = AppShape.shadow,
    this.shadowColor,
    this.fit = BoxFit.contain,
  }) : asset = null;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final w = width ?? size;
    final h = height ?? size;
    final resolvedShadow = shadowColor ?? c.shadow;

    final Widget foreground = child ??
        Image.asset(
          asset!,
          width: w,
          height: h,
          fit: fit,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              color: c.oliveTint,
              borderRadius: BorderRadius.circular(AppShape.radiusInput),
              border: Border.all(color: c.border, width: AppShape.borderThin),
            ),
          ),
        );

    if (!withShadow) return foreground;

    final Widget silhouette = child != null
        ? IgnorePointer(
            child: ExcludeSemantics(
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(resolvedShadow, BlendMode.srcIn),
                child: child!,
              ),
            ),
          )
        : Image.asset(
            asset!,
            width: w,
            height: h,
            fit: fit,
            gaplessPlayback: true,
            color: resolvedShadow,
            colorBlendMode: BlendMode.srcIn,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: shadowOffset,
          child: silhouette,
        ),
        foreground,
      ],
    );
  }
}
