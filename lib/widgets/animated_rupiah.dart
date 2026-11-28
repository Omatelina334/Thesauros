import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Smoothly rolls Rupiah values only when [value] changes (never animates on
/// first paint) using tabular figures so digits never jitter horizontally.
/// When [obscure] is true (privacy mode), displays `Rp ••••••`.
class AnimatedRupiah extends StatelessWidget {
  final double value;
  final TextStyle style;
  final Duration duration;
  final bool showSign;
  final bool obscure;

  const AnimatedRupiah(
    this.value, {
    super.key,
    required this.style,
    this.duration = const Duration(milliseconds: 480),
    this.showSign = false,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    final tabularStyle = style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (obscure) {
      return Text('Rp ••••••', style: tabularStyle);
    }

    final effectiveDuration = context.motion(duration);

    if (effectiveDuration == Duration.zero) {
      return Text(
        AppFormatters.rupiah(value, showSign: showSign),
        style: tabularStyle,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: effectiveDuration,
      curve: AppMotion.easeOut,
      builder: (_, animatedValue, _) {
        return Text(
          AppFormatters.rupiah(animatedValue, showSign: showSign),
          style: tabularStyle,
        );
      },
    );
  }
}
