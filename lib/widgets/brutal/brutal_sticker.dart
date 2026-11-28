import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_shape.dart';
import '../../theme/app_type.dart';

enum BrutalStickerTone { olive, gold, terracotta }

/// Small -4° tilted status badge ("JEBOL", "AMAN", "BARU", "100% OFFLINE").
/// Use sparingly: at most one per card.
class BrutalSticker extends StatelessWidget {
  final String label;
  final BrutalStickerTone tone;
  final double angleDegrees;

  const BrutalSticker({
    super.key,
    required this.label,
    this.tone = BrutalStickerTone.olive,
    this.angleDegrees = -4,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (Color fill, Color fg) = switch (tone) {
      BrutalStickerTone.olive => (c.olive, AppColors.ink),
      BrutalStickerTone.gold => (c.gold, AppColors.ink),
      BrutalStickerTone.terracotta => (AppColors.terracotta, AppColors.cream),
    };

    return Transform.rotate(
      angle: angleDegrees * math.pi / 180.0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppShape.radiusSm),
          border: Border.all(
            color: AppColors.ink,
            width: AppShape.borderThin,
          ),
        ),
        child: Text(
          label.toUpperCase(),
          style: AppType.caption(color: fg).copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
