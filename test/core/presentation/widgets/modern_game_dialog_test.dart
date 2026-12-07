import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/theme/app_colors.dart';

void main() {
  Widget buildHarness({
    required ThemeData theme,
    Size viewport = const Size(390, 844),
    double textScale = 1.0,
    bool isRescueLife = false,
    bool isExitConfirmation = false,
    String? adButtonText,
  }) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (context, _) => MediaQuery(
        data: MediaQueryData(
          size: viewport,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Center(
              child: ModernGameDialog(
                title: 'Level Complete!',
                description: 'You earned 10 Coins & 40 XP.',
                buttonText: 'CONTINUE',
                onButtonPressed: () {},
                onAdAction: () {},
                adButtonText: adButtonText,
                isSuccess: !isRescueLife && !isExitConfirmation,
                isRescueLife: isRescueLife,
                isExitConfirmation: isExitConfirmation,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'TRIPLE COINS button renders crisp white text and icon on warm amber gradient across light and dark themes',
    (tester) async {
      for (final theme in [ThemeData.light(), ThemeData.dark()]) {
        await tester.pumpWidget(buildHarness(theme: theme));
        await tester.pump(const Duration(milliseconds: 500));

        final labelFinder = find.text('TRIPLE COINS');
        final iconFinder = find.byIcon(Icons.play_circle_fill_rounded);
        expect(labelFinder, findsOneWidget);
        expect(iconFinder, findsOneWidget);

        final textWidget = tester.widget<Text>(labelFinder);
        final iconWidget = tester.widget<Icon>(iconFinder);
        expect(textWidget.style?.color, Colors.white);
        expect(iconWidget.color, Colors.white);

        final gradientContainer = tester.widget<Container>(
          find
              .ancestor(of: labelFinder, matching: find.byType(Container))
              .first,
        );
        final decoration = gradientContainer.decoration as BoxDecoration;
        final gradient = decoration.gradient as LinearGradient;
        expect(gradient.colors, const [
          AppColors.amber500,
          AppColors.amber600,
        ]);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'renders without overflow on compact 320x568 viewport with 1.3x text scaling',
    (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        buildHarness(
          theme: ThemeData.light(),
          viewport: const Size(320, 568),
          textScale: 1.3,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('TRIPLE COINS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
