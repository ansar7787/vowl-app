import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

void main() {
  Widget wrap({
    required Widget child,
    ThemeMode themeMode = ThemeMode.light,
    ThemeData? customTheme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection dir = TextDirection.ltr,
  }) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: dir,
          child: MaterialApp(
            theme: customTheme ?? AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: Scaffold(body: Center(child: child)),
          ),
        ),
      ),
    );
  }

  setUp(() => VowlMotion.lowAnimationModeOverride.value = true);
  tearDown(() => VowlMotion.lowAnimationModeOverride.value = false);

  testWidgets('VowlTactileCard renders matte surface, triggers tap, and has zero ellipsis/overflow', (tester) async {
    int taps = 0;
    await tester.pumpWidget(
      wrap(
        size: const Size(320, 568),
        textScale: 2.0,
        child: SizedBox(
          width: 280,
          child: VowlTactileCard(
            onTap: () => taps++,
            semanticsLabel: 'Quest Card',
            child: const Text('Tactile Card Title With Wrapping Support'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final textWidget = tester.widget<Text>(find.text('Tactile Card Title With Wrapping Support'));
    expect(textWidget.overflow, isNot(TextOverflow.ellipsis));

    await tester.tap(find.byType(VowlTactileCard));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('VowlTactileButton depresses cleanly across Light, Dark, and Midnight without FittedBox', (tester) async {
    int clicks = 0;
    for (final cfg in [
      (mode: ThemeMode.light, theme: AppTheme.lightTheme),
      (mode: ThemeMode.dark, theme: AppTheme.darkTheme),
      (mode: ThemeMode.light, theme: AppTheme.midnightTheme),
    ]) {
      await tester.pumpWidget(
        wrap(
          themeMode: cfg.mode,
          customTheme: cfg.theme,
          size: const Size(320, 568),
          textScale: 2.0,
          dir: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: VowlTactileButton(
              label: 'Start Lesson 4',
              icon: Icons.play_arrow_rounded,
              expandWidth: true,
              onTap: () => clicks++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(FittedBox), findsNothing);
      final btnText = tester.widget<Text>(find.text('Start Lesson 4'));
      expect(btnText.overflow, isNot(TextOverflow.ellipsis));
    }

    await tester.tap(find.byType(VowlTactileButton));
    await tester.pump();
    expect(clicks, 1);
  });

  test('AppColors.canvasLight preserves crisp #FFFFFF while Dark/Midnight stay grounded', () {
    expect(AppColors.canvasLight, const Color(0xFFFFFFFF));
    expect(AppColors.canvasDark, const Color(0xFF111318));
    expect(AppColors.midnightBase, const Color(0xFF000000));
  });
}
