import 'package:flutter/material.dart';

/// Offline typography scale for Thesauros 2.0 ("Warm Brutal").
/// - Headings & large numbers: bundled Bricolage Grotesque (`Bricolage`)
/// - Body & UI copy: bundled Plus Jakarta Sans (`Jakarta`)
abstract final class AppType {
  static const String displayFamily = 'Bricolage';
  static const String bodyFamily = 'Jakarta';

  static TextStyle display({Color? color, double size = 34}) => TextStyle(
        fontFamily: displayFamily,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.12,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle title({Color? color}) => TextStyle(
        fontFamily: displayFamily,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.2,
        color: color,
      );

  static TextStyle section({Color? color}) => TextStyle(
        fontFamily: displayFamily,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.25,
        color: color,
      );

  static TextStyle body({Color? color}) => TextStyle(
        fontFamily: bodyFamily,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: color,
      );

  static TextStyle bodyStrong({Color? color}) => TextStyle(
        fontFamily: bodyFamily,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: color,
      );

  static TextStyle caption({Color? color}) => TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: color,
      );

  /// Rupiah figures always use Bricolage Grotesque + tabular numerals.
  static TextStyle amount({
    double size = 20,
    FontWeight weight = FontWeight.w800,
    Color? color,
    double letterSpacing = -0.4,
  }) =>
      TextStyle(
        fontFamily: displayFamily,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
