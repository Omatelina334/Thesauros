import 'package:flutter/material.dart';

/// Warm Brutal geometry, border, hard-shadow, radius, and spacing tokens.
/// Zero blur shadows anywhere in Thesauros 2.0.
abstract final class AppShape {
  // Border widths
  static const double border = 2.0;
  static const double borderThin = 1.5;

  // Hard shadow offsets (blurRadius ALWAYS 0)
  static const Offset shadowSmall = Offset(2, 2);
  static const Offset shadow = Offset(3, 3);
  static const Offset shadowLarge = Offset(4, 4);
  static const Offset shadowLeftLarge = Offset(-4, 4);

  // Corner radii
  static const double radiusSm = 8.0;
  static const double radiusBadge = 10.0;
  static const double radiusInput = 14.0;
  static const double radiusButton = 16.0;
  static const double radiusCard = 20.0;
  static const double radiusHero = 24.0;
  static const double radiusPanel = 28.0;
  static const double radiusPill = 999.0;

  // 4dp spacing scale
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
  static const double s32 = 32.0;

  /// Hard neo-brutal shadow with zero blur.
  static List<BoxShadow> hardShadow(
    Color color, {
    Offset offset = shadow,
  }) {
    if (offset == Offset.zero) return const [];
    return [
      BoxShadow(
        color: color,
        offset: offset,
        blurRadius: 0,
        spreadRadius: 0,
      ),
    ];
  }
}
