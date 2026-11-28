import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thesauros/theme/app_theme.dart';
import 'package:thesauros/widgets/brutal/brutal.dart';

void main() {
  group('Warm Brutal Design System (Prompt 01)', () {
    testWidgets('BrutalButton press offset changes on pointer down', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: BrutalButton.primary(
                label: 'Simpan',
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      final boxFinder = find.byType(BrutalBox);
      expect(boxFinder, findsOneWidget);
      expect(tester.widget<BrutalBox>(boxFinder).pressed, isFalse);

      final center = tester.getCenter(find.byType(BrutalButton));
      final gesture = await tester.startGesture(center);
      await tester.pump();

      expect(tester.widget<BrutalBox>(boxFinder).pressed, isTrue);

      final animated = tester.widget<AnimatedContainer>(
        find.descendant(of: boxFinder, matching: find.byType(AnimatedContainer)),
      );
      expect(
        animated.transform,
        Matrix4.translationValues(AppShape.shadow.dx, AppShape.shadow.dy, 0),
      );

      await gesture.up();
      await tester.pumpAndSettle();

      expect(tester.widget<BrutalBox>(boxFinder).pressed, isFalse);
      expect(tapped, isTrue);
    });

    testWidgets('BrutalProgressBar changes color at <80%, 80-99%, and >=100%', (tester) async {
      const light = AppColorsData.light;
      expect(BrutalProgressBar.fillColorForRatio(0.0, light), light.olive);
      expect(BrutalProgressBar.fillColorForRatio(0.79, light), light.olive);
      expect(BrutalProgressBar.fillColorForRatio(0.80, light), light.gold);
      expect(BrutalProgressBar.fillColorForRatio(0.99, light), light.gold);
      expect(BrutalProgressBar.fillColorForRatio(1.00, light), light.terracotta);
      expect(BrutalProgressBar.fillColorForRatio(1.45, light), light.terracotta);

      for (final entry in <(double, Color)>[
        (0.5, light.olive),
        (0.85, light.gold),
        (1.1, light.terracotta),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SizedBox(
                width: 200,
                child: BrutalProgressBar(value: entry.$1),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final fillContainer = tester.widgetList<Container>(
          find.descendant(
            of: find.byType(BrutalProgressBar),
            matching: find.byType(Container),
          ),
        );
        expect(
          fillContainer.any((c) => c.color == entry.$2),
          isTrue,
          reason: 'Expected fill ${entry.$2} for value ${entry.$1}',
        );
      }
    });

    testWidgets('AppColors.of in dark mode uses cream border and oliveDark shadow', (tester) async {
      late AppColorsData darkColors;
      late AppColorsData lightColors;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (context) {
              darkColors = AppColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.light,
          home: Builder(
            builder: (context) {
              lightColors = AppColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(darkColors.isDark, isTrue);
      expect(darkColors.border, AppColors.cream);
      expect(darkColors.shadow, AppColors.oliveDark);
      expect(darkColors.heroShadow, AppColors.gold);

      expect(lightColors.isDark, isFalse);
      expect(lightColors.border, AppColors.ink);
      expect(lightColors.shadow, AppColors.ink);
      expect(lightColors.heroShadow, AppColors.gold);
    });
  });
}
