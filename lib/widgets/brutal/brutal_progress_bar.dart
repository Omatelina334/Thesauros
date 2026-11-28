import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// 12dp tall Warm Brutal progress bar (1.5dp border, `paper` track).
/// Fill transitions cleanly by threshold:
/// - `< 0.80`: `olive`
/// - `0.80 .. < 1.00`: `gold`
/// - `>= 1.00`: `terracotta`
class BrutalProgressBar extends StatelessWidget {
  final double value; // 0.0 .. unbounded (clamped visually to 0..1)
  final double height;
  final Color? overrideFill;

  const BrutalProgressBar({
    super.key,
    required this.value,
    this.height = 12,
    this.overrideFill,
  });

  static Color fillColorForRatio(double ratio, AppColorsData colors) {
    if (ratio >= 1.0) return colors.terracotta;
    if (ratio >= 0.8) return colors.gold;
    return colors.olive;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fill = overrideFill ?? fillColorForRatio(value, c);
    final clamped = value.clamp(0.0, 1.0);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: BorderRadius.circular(AppShape.radiusPill),
        border: Border.all(color: c.border, width: AppShape.borderThin),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Align(
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: clamped),
              duration: context.motion(AppMotion.slow),
              curve: AppMotion.easeOut,
              builder: (_, v, _) {
                final w = constraints.maxWidth * v;
                return Container(
                  width: w,
                  height: double.infinity,
                  color: fill,
                );
              },
            ),
          );
        },
      ),
    );
  }
}
