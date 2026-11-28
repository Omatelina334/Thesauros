import 'package:flutter/material.dart';

/// Adaptive Warm Brutal color set resolved by [AppColors.of].
///
/// Light mode uses `#FBF8F1` cream canvas, `#FFFDF8` paper surfaces, and
/// `#1C1D1A` charcoal borders & hard shadows.
/// Dark mode uses `#22231F` canvas, `#2C2D28` paper, `#FBF8F1` cream borders &
/// text, and `oliveDark` (`#4A5D28`) for hard shadows so shadows remain crisp
/// against the dark canvas (never `#1C1D1A` which has only 1.07:1 contrast).
@immutable
class AppColorsData extends ThemeExtension<AppColorsData> {
  final Color cream;
  final Color paper;
  final Color ink;
  final Color inkSoft;
  final Color olive;
  final Color oliveDark;
  final Color oliveTint;
  final Color gold;
  final Color goldDeep;
  final Color goldTint;
  final Color terracotta;
  final Color terracottaTint;

  // Semantic adaptive aliases
  final Color border;
  final Color shadow;
  final Color text;
  final Color textSoft;
  final Color heroBg;
  final Color heroText;
  final Color heroTextSoft;
  final Color heroShadow;
  final bool isDark;

  const AppColorsData({
    required this.cream,
    required this.paper,
    required this.ink,
    required this.inkSoft,
    required this.olive,
    required this.oliveDark,
    required this.oliveTint,
    required this.gold,
    required this.goldDeep,
    required this.goldTint,
    required this.terracotta,
    required this.terracottaTint,
    required this.border,
    required this.shadow,
    required this.text,
    required this.textSoft,
    required this.heroBg,
    required this.heroText,
    required this.heroTextSoft,
    required this.heroShadow,
    required this.isDark,
  });

  static const AppColorsData light = AppColorsData(
    cream: AppColors.cream,
    paper: AppColors.paper,
    ink: AppColors.ink,
    inkSoft: AppColors.inkSoft,
    olive: AppColors.olive,
    oliveDark: AppColors.oliveDark,
    oliveTint: AppColors.oliveTint,
    gold: AppColors.gold,
    goldDeep: AppColors.goldDeep,
    goldTint: AppColors.goldTint,
    terracotta: AppColors.terracotta,
    terracottaTint: AppColors.terracottaTint,
    border: AppColors.ink,
    shadow: AppColors.ink,
    text: AppColors.ink,
    textSoft: AppColors.inkSoft,
    heroBg: AppColors.ink,
    heroText: AppColors.cream,
    heroTextSoft: Color(0xB3FBF8F1), // cream 70%
    heroShadow: AppColors.gold,
    isDark: false,
  );

  static const AppColorsData dark = AppColorsData(
    cream: Color(0xFF22231F),
    paper: Color(0xFF2C2D28),
    ink: AppColors.cream, // borders & primary text in dark mode are cream
    inkSoft: Color(0xFFC8C5BA),
    olive: AppColors.olive,
    oliveDark: Color(0xFFC5DC97), // high-contrast readable olive text on dark
    oliveTint: Color(0xFF2E3624),
    gold: AppColors.gold,
    goldDeep: AppColors.goldDeep,
    goldTint: Color(0xFF39311D),
    terracotta: Color(0xFFE07A6A),
    terracottaTint: Color(0xFF3C2622),
    border: AppColors.cream,
    shadow: AppColors.oliveDark, // #4A5D28 hard shadow on dark canvas
    text: AppColors.cream,
    textSoft: Color(0xFFC8C5BA),
    heroBg: AppColors.ink, // signature charcoal hero card with gold shadow
    heroText: AppColors.cream,
    heroTextSoft: Color(0xB3FBF8F1),
    heroShadow: AppColors.gold,
    isDark: true,
  );

  @override
  AppColorsData copyWith({
    Color? cream,
    Color? paper,
    Color? ink,
    Color? inkSoft,
    Color? olive,
    Color? oliveDark,
    Color? oliveTint,
    Color? gold,
    Color? goldDeep,
    Color? goldTint,
    Color? terracotta,
    Color? terracottaTint,
    Color? border,
    Color? shadow,
    Color? text,
    Color? textSoft,
    Color? heroBg,
    Color? heroText,
    Color? heroTextSoft,
    Color? heroShadow,
    bool? isDark,
  }) {
    return AppColorsData(
      cream: cream ?? this.cream,
      paper: paper ?? this.paper,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      olive: olive ?? this.olive,
      oliveDark: oliveDark ?? this.oliveDark,
      oliveTint: oliveTint ?? this.oliveTint,
      gold: gold ?? this.gold,
      goldDeep: goldDeep ?? this.goldDeep,
      goldTint: goldTint ?? this.goldTint,
      terracotta: terracotta ?? this.terracotta,
      terracottaTint: terracottaTint ?? this.terracottaTint,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      text: text ?? this.text,
      textSoft: textSoft ?? this.textSoft,
      heroBg: heroBg ?? this.heroBg,
      heroText: heroText ?? this.heroText,
      heroTextSoft: heroTextSoft ?? this.heroTextSoft,
      heroShadow: heroShadow ?? this.heroShadow,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppColorsData lerp(ThemeExtension<AppColorsData>? other, double t) {
    if (other is! AppColorsData) return this;
    return AppColorsData(
      cream: Color.lerp(cream, other.cream, t)!,
      paper: Color.lerp(paper, other.paper, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      olive: Color.lerp(olive, other.olive, t)!,
      oliveDark: Color.lerp(oliveDark, other.oliveDark, t)!,
      oliveTint: Color.lerp(oliveTint, other.oliveTint, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldDeep: Color.lerp(goldDeep, other.goldDeep, t)!,
      goldTint: Color.lerp(goldTint, other.goldTint, t)!,
      terracotta: Color.lerp(terracotta, other.terracotta, t)!,
      terracottaTint: Color.lerp(terracottaTint, other.terracottaTint, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSoft: Color.lerp(textSoft, other.textSoft, t)!,
      heroBg: Color.lerp(heroBg, other.heroBg, t)!,
      heroText: Color.lerp(heroText, other.heroText, t)!,
      heroTextSoft: Color.lerp(heroTextSoft, other.heroTextSoft, t)!,
      heroShadow: Color.lerp(heroShadow, other.heroShadow, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// Core Warm Brutal color tokens for Thesauros 2.0.
abstract final class AppColors {
  static const Color cream = Color(0xFFFBF8F1);
  static const Color paper = Color(0xFFFFFDF8);
  static const Color ink = Color(0xFF1C1D1A);
  static const Color inkSoft = Color(0xFF4A4A44);
  static const Color olive = Color(0xFF8FA85E);
  static const Color oliveDark = Color(0xFF4A5D28);
  static const Color oliveTint = Color(0xFFEDF2E1);
  static const Color gold = Color(0xFFF5B82E);
  static const Color goldDeep = Color(0xFFD97706);
  static const Color goldTint = Color(0xFFFCF1D6);
  static const Color terracotta = Color(0xFFA84A3B);
  static const Color terracottaTint = Color(0xFFF6E3DF);

  /// Resolves the active Warm Brutal palette (Light or Dark) from [context].
  static AppColorsData of(BuildContext context) {
    final ext = Theme.of(context).extension<AppColorsData>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark
        ? AppColorsData.dark
        : AppColorsData.light;
  }
}
