import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_shape.dart';
import 'app_type.dart';

export 'app_colors.dart';
export 'app_shape.dart';
export 'app_type.dart';

class AppMotion {
  /// Strong ease-out curve (cubic-bezier(0.23, 1, 0.32, 1))
  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);

  /// Sheet / drawer curve (cubic-bezier(0.32, 0.72, 0, 1))
  static const Curve easeDrawer = Cubic(0.32, 0.72, 0, 1);

  static const Duration press = Duration(milliseconds: 90);
  static const Duration quick = Duration(milliseconds: 160);
  static const Duration base = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 400);

  // Backwards-compatible aliases for legacy widgets
  static const Duration pressFeedback = press;
  static const Duration uiTransition = quick;
}

extension MotionX on BuildContext {
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
  Duration motion(Duration d) => reduceMotion ? Duration.zero : d;
}

/// Semantic adaptive color tokens for Light & Dark modes.
/// Dark mode uses a warm dark charcoal canvas (#262722) lighter than ink
/// (#1C1D1A) so Thesy never blends into the background, plus an inverted
/// Warm Cream hero chest card for crisp hierarchy.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color canvas;
  final Color cardSurface;
  final Color oatmeal;
  final Color surface;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color olive;
  final Color oliveDark;
  final Color oliveCardText;
  final Color oliveTint;
  final Color oliveBorder;
  final Color expense;
  final Color expenseTint;
  final Color expenseBorder;
  final Color income;
  final Color warning;

  // Hero Chest Card surface tokens (Dark Ink in Light Mode; Warm Cream in Dark Mode)
  final Color heroBg;
  final Color heroPrimary;
  final Color heroSecondary;
  final Color heroMuted;
  final Color heroOlive;
  final Color heroOliveBg;
  final Color heroWarning;
  final Color heroWarningBg;
  final Color heroAlert;
  final Color heroAlertBg;
  final Color heroDivider;

  // Floating dock active pill tokens
  final Color dockActiveBg;
  final Color dockActiveFg;

  const AppPalette({
    required this.canvas,
    required this.cardSurface,
    required this.oatmeal,
    required this.surface,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.olive,
    required this.oliveDark,
    required this.oliveCardText,
    required this.oliveTint,
    required this.oliveBorder,
    required this.expense,
    required this.expenseTint,
    required this.expenseBorder,
    required this.income,
    required this.warning,
    required this.heroBg,
    required this.heroPrimary,
    required this.heroSecondary,
    required this.heroMuted,
    required this.heroOlive,
    required this.heroOliveBg,
    required this.heroWarning,
    required this.heroWarningBg,
    required this.heroAlert,
    required this.heroAlertBg,
    required this.heroDivider,
    required this.dockActiveBg,
    required this.dockActiveFg,
  });

  static const AppPalette light = AppPalette(
    canvas: AppTheme.cream,
    cardSurface: AppTheme.cardSurface,
    oatmeal: AppTheme.oatmeal,
    surface: AppTheme.surface,
    border: AppTheme.border,
    borderStrong: AppTheme.borderStrong,
    textPrimary: AppTheme.textPrimary,
    textSecondary: AppTheme.textSecondary,
    textMuted: AppTheme.textMuted,
    olive: AppTheme.olive,
    oliveDark: AppTheme.oliveDark,
    oliveCardText: AppTheme.oliveCardText,
    oliveTint: AppTheme.oliveTint,
    oliveBorder: AppTheme.oliveBorder,
    expense: AppTheme.expense,
    expenseTint: AppTheme.expenseTint,
    expenseBorder: AppTheme.expenseBorder,
    income: AppTheme.income,
    warning: AppTheme.warning,
    heroBg: AppTheme.ink,
    heroPrimary: AppTheme.onInkPrimary,
    heroSecondary: AppTheme.onInkSecondary,
    heroMuted: AppTheme.onInkMuted,
    heroOlive: AppTheme.onInkOlive,
    heroOliveBg: AppTheme.onInkOliveBg,
    heroWarning: AppTheme.onInkWarning,
    heroWarningBg: AppTheme.onInkWarningBg,
    heroAlert: AppTheme.onInkAlert,
    heroAlertBg: AppTheme.onInkAlertBg,
    heroDivider: Color(0x24FFFFFF),
    dockActiveBg: AppTheme.ink,
    dockActiveFg: AppTheme.cream,
  );

  static const AppPalette dark = AppPalette(
    canvas: Color(0xFF262722),
    cardSurface: Color(0xFF2F302A),
    oatmeal: Color(0xFF3B3D35),
    surface: Color(0xFF33352E),
    border: Color(0xFF45473E),
    borderStrong: Color(0xFF5B5D52),
    textPrimary: Color(0xFFF5F2E9),
    textSecondary: Color(0xFFC8C5BA),
    textMuted: Color(0xFFA3A094),
    olive: Color(0xFF9AB567),
    oliveDark: Color(0xFFC5DC97),
    oliveCardText: Color(0xFFC5DC97),
    oliveTint: Color(0xFF2E3624),
    oliveBorder: Color(0xFF485736),
    expense: Color(0xFFE58676),
    expenseTint: Color(0xFF3C2824),
    expenseBorder: Color(0xFF694039),
    income: Color(0xFFBBD488),
    warning: Color(0xFFE7B668),
    // Inverted Warm Cream hero card so it stands out dramatically in Dark Mode
    heroBg: Color(0xFFF3EDE0),
    heroPrimary: AppTheme.ink,
    heroSecondary: Color(0xFF4D4C45),
    heroMuted: Color(0xFF605E56),
    heroOlive: Color(0xFF3A4D1C),
    heroOliveBg: Color(0x338FA85E),
    heroWarning: Color(0xFF8C500C),
    heroWarningBg: Color(0x33D99B26),
    heroAlert: Color(0xFF9C3B2C),
    heroAlertBg: Color(0x2EA84A3B),
    heroDivider: Color(0x221C1D1A),
    dockActiveBg: Color(0xFFF3EDE0),
    dockActiveFg: AppTheme.ink,
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? cardSurface,
    Color? oatmeal,
    Color? surface,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? olive,
    Color? oliveDark,
    Color? oliveCardText,
    Color? oliveTint,
    Color? oliveBorder,
    Color? expense,
    Color? expenseTint,
    Color? expenseBorder,
    Color? income,
    Color? warning,
    Color? heroBg,
    Color? heroPrimary,
    Color? heroSecondary,
    Color? heroMuted,
    Color? heroOlive,
    Color? heroOliveBg,
    Color? heroWarning,
    Color? heroWarningBg,
    Color? heroAlert,
    Color? heroAlertBg,
    Color? heroDivider,
    Color? dockActiveBg,
    Color? dockActiveFg,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      cardSurface: cardSurface ?? this.cardSurface,
      oatmeal: oatmeal ?? this.oatmeal,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      olive: olive ?? this.olive,
      oliveDark: oliveDark ?? this.oliveDark,
      oliveCardText: oliveCardText ?? this.oliveCardText,
      oliveTint: oliveTint ?? this.oliveTint,
      oliveBorder: oliveBorder ?? this.oliveBorder,
      expense: expense ?? this.expense,
      expenseTint: expenseTint ?? this.expenseTint,
      expenseBorder: expenseBorder ?? this.expenseBorder,
      income: income ?? this.income,
      warning: warning ?? this.warning,
      heroBg: heroBg ?? this.heroBg,
      heroPrimary: heroPrimary ?? this.heroPrimary,
      heroSecondary: heroSecondary ?? this.heroSecondary,
      heroMuted: heroMuted ?? this.heroMuted,
      heroOlive: heroOlive ?? this.heroOlive,
      heroOliveBg: heroOliveBg ?? this.heroOliveBg,
      heroWarning: heroWarning ?? this.heroWarning,
      heroWarningBg: heroWarningBg ?? this.heroWarningBg,
      heroAlert: heroAlert ?? this.heroAlert,
      heroAlertBg: heroAlertBg ?? this.heroAlertBg,
      heroDivider: heroDivider ?? this.heroDivider,
      dockActiveBg: dockActiveBg ?? this.dockActiveBg,
      dockActiveFg: dockActiveFg ?? this.dockActiveFg,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      oatmeal: Color.lerp(oatmeal, other.oatmeal, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      olive: Color.lerp(olive, other.olive, t)!,
      oliveDark: Color.lerp(oliveDark, other.oliveDark, t)!,
      oliveCardText: Color.lerp(oliveCardText, other.oliveCardText, t)!,
      oliveTint: Color.lerp(oliveTint, other.oliveTint, t)!,
      oliveBorder: Color.lerp(oliveBorder, other.oliveBorder, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseTint: Color.lerp(expenseTint, other.expenseTint, t)!,
      expenseBorder: Color.lerp(expenseBorder, other.expenseBorder, t)!,
      income: Color.lerp(income, other.income, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      heroBg: Color.lerp(heroBg, other.heroBg, t)!,
      heroPrimary: Color.lerp(heroPrimary, other.heroPrimary, t)!,
      heroSecondary: Color.lerp(heroSecondary, other.heroSecondary, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      heroOlive: Color.lerp(heroOlive, other.heroOlive, t)!,
      heroOliveBg: Color.lerp(heroOliveBg, other.heroOliveBg, t)!,
      heroWarning: Color.lerp(heroWarning, other.heroWarning, t)!,
      heroWarningBg: Color.lerp(heroWarningBg, other.heroWarningBg, t)!,
      heroAlert: Color.lerp(heroAlert, other.heroAlert, t)!,
      heroAlertBg: Color.lerp(heroAlertBg, other.heroAlertBg, t)!,
      heroDivider: Color.lerp(heroDivider, other.heroDivider, t)!,
      dockActiveBg: Color.lerp(dockActiveBg, other.dockActiveBg, t)!,
      dockActiveFg: Color.lerp(dockActiveFg, other.dockActiveFg, t)!,
    );
  }
}

extension AppThemeX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

class AppTheme {
  // 60% Warm Cream canvas & tonal card surfaces
  static const Color cream = Color(0xFFFBF8F1);
  static const Color cardSurface = Color(0xFFF6F1E7);
  static const Color oatmeal = Color(0xFFEDE6D8);
  static const Color surface = Colors.white; // Reserved for inputs, sheets & dock
  static const Color border = Color(0xFFE4DCCB);
  static const Color borderStrong = Color(0xFFD2C8B4);

  // 30% Deep Charcoal Ink & WCAG AA compliant text ramp
  static const Color ink = Color(0xFF1C1D1A);
  static const Color textPrimary = Color(0xFF1C1D1A);
  static const Color textSecondary = Color(0xFF56554E);
  static const Color textMuted = Color(0xFF626059); // >= 5.5:1 on cream & card

  // 10% Soft Olive + Gold & Warm Terracotta accents
  static const Color olive = Color(0xFF8FA85E);
  static const Color oliveDark = Color(0xFF425423);
  static const Color oliveCardText = Color(0xFF47572A);
  static const Color oliveTint = Color(0xFFEDF2E1);
  static const Color oliveBorder = Color(0xFFD1DDB4);
  static const Color gold = Color(0xFFF5B82E);
  static const Color goldBorder = Color(0xFFD97706);
  static const Color expense = Color(0xFFA84A3B);
  static const Color expenseTint = Color(0xFFF9ECE9);
  static const Color expenseBorder = Color(0xFFE3B9AF);
  static const Color income = Color(0xFF425423);
  static const Color warning = Color(0xFF9A5B13);

  // Semantic tokens on Dark Charcoal Ink surfaces (zero hardcoded hex in UI)
  static const Color onInkPrimary = cream;
  static const Color onInkSecondary = Color(0xFFC4C1B8);
  static const Color onInkMuted = Color(0xFFA8A59C);
  static const Color onInkOlive = Color(0xFFC8DC9F);
  static const Color onInkOliveBg = Color(0x338FA85E);
  static const Color onInkWarning = Color(0xFFF2CC8F);
  static const Color onInkWarningBg = Color(0x38D99B26);
  static const Color onInkAlert = Color(0xFFF2B8AA);
  static const Color onInkAlertBg = Color(0x40A84A3B);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: olive,
      primary: ink,
      secondary: olive,
      surface: surface,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppType.bodyFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.cream,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: const [AppPalette.light, AppColorsData.light],
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppType.title(color: AppColors.ink),
      ),
      cardTheme: CardThemeData(
        color: AppColors.paper,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusCard),
          side: const BorderSide(color: AppColors.ink, width: AppShape.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.ink.withValues(alpha: 0.15),
        thickness: 1.5,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paper,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusInput),
          borderSide: const BorderSide(color: AppColors.ink, width: AppShape.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusInput),
          borderSide: const BorderSide(color: AppColors.ink, width: AppShape.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusInput),
          borderSide: const BorderSide(color: AppColors.ink, width: AppShape.border),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppShape.s16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.cream,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppShape.radiusButton),
            side: const BorderSide(color: AppColors.ink, width: AppShape.border),
          ),
          textStyle: AppType.bodyStrong(),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppShape.radiusPanel),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paper,
        titleTextStyle: AppType.section(color: AppColors.ink),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusHero),
          side: const BorderSide(color: AppColors.ink, width: AppShape.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: AppType.caption(color: AppColors.cream),
        actionTextColor: AppColors.gold,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusInput),
        ),
        insetPadding: const EdgeInsets.fromLTRB(18, 0, 18, 96),
      ),
    );
  }

  static ThemeData get darkTheme {
    const p = AppPalette.dark;
    const dc = AppColorsData.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: dc.olive,
      primary: AppColors.cream,
      onPrimary: AppColors.ink,
      secondary: dc.olive,
      surface: dc.paper,
      onSurface: dc.text,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: AppType.bodyFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: dc.cream,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: const [AppPalette.dark, AppColorsData.dark],
      appBarTheme: AppBarTheme(
        backgroundColor: dc.cream,
        foregroundColor: dc.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppType.title(color: dc.text),
      ),
      cardTheme: CardThemeData(
        color: dc.paper,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusCard),
          side: BorderSide(color: dc.border, width: AppShape.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: dc.border.withValues(alpha: 0.18),
        thickness: 1.5,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dc.paper,
        labelStyle: TextStyle(color: dc.textSoft),
        hintStyle: TextStyle(color: p.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusInput),
          borderSide: BorderSide(color: dc.border, width: AppShape.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusInput),
          borderSide: BorderSide(color: dc.border, width: AppShape.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusInput),
          borderSide: BorderSide(color: dc.olive, width: AppShape.border),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppShape.s16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.cream,
          foregroundColor: AppColors.ink,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppShape.radiusButton),
            side: BorderSide(color: dc.border, width: AppShape.border),
          ),
          textStyle: AppType.bodyStrong(),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dc.paper,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppShape.radiusPanel),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dc.paper,
        titleTextStyle: AppType.section(color: dc.text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusHero),
          side: BorderSide(color: dc.border, width: AppShape.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.cream,
        contentTextStyle: AppType.caption(color: AppColors.ink),
        actionTextColor: AppColors.oliveDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShape.radiusInput),
        ),
        insetPadding: const EdgeInsets.fromLTRB(18, 0, 18, 96),
      ),
    );
  }
}
