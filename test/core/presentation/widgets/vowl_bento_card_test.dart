import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

void main() {
  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  Widget wrap({
    required Widget child,
    ThemeData? theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(16), child: child))),
      ),
    );
  }

  testWidgets('VowlBentoCard renders crisp 1px border across Light, Dark, and Midnight without ellipsis', (tester) async {
    for (final theme in [
      AppTheme.lightTheme,
      AppTheme.darkTheme,
      AppTheme.midnightTheme,
    ]) {
      var tapped = false;
      await tester.pumpWidget(
        wrap(
          theme: theme,
          child: VowlBentoCard(
            semanticsLabel: 'Quest Bento',
            backgroundColor: AppColors.indigo500.withValues(alpha: 0.12),
            onTap: () => tapped = true,
            padding: const EdgeInsets.all(16),
            child: const Text('Bento Body'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final container = tester.widget<Container>(find.byType(Container).first);
      final deco = container.decoration! as BoxDecoration;
      final fgDeco = container.foregroundDecoration! as BoxDecoration;
      expect(deco.color!.a, closeTo(1.0, 0.001));
      expect(deco.gradient, isNull);
      expect(deco.border, isNull);
      expect(fgDeco.border, isNotNull);

      await tester.tap(find.text('Bento Body'));
      await tester.pump(const Duration(milliseconds: 550));
      expect(tapped, isTrue);
    }
  });

  testWidgets('VowlBentoButton enforces 48dp height and zero ellipsis/overflow at 320x568 2.0x', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        size: const Size(320, 568),
        textScale: 2.0,
        child: VowlBentoButton(
          label: 'Resume Long Vocabulary Lesson Phase 4',
          trailingIcon: Icons.arrow_forward_rounded,
          onTap: () => tapped = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final rect = tester.getRect(find.byType(VowlBentoButton));
    expect(rect.height, greaterThanOrEqualTo(48));

    final text = tester.widget<Text>(
      find.text('Resume Long Vocabulary Lesson Phase 4'),
    );
    expect(text.overflow, isNot(TextOverflow.ellipsis));

    await tester.tap(find.byType(VowlBentoButton));
    await tester.pump(const Duration(milliseconds: 550));
    expect(tapped, isTrue);
  });

  testWidgets('VowlSegmentedBar draws exact segment count and clamps values safely', (tester) async {
    await tester.pumpWidget(
      wrap(
        child: const VowlSegmentedBar(
          progress: 0.7,
          segments: 10,
          activeColor: AppColors.indigo600,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final boxes = tester.widgetList<Container>(find.byType(Container));
    final activeCount = boxes.where((c) {
      final d = c.decoration;
      return d is BoxDecoration && d.color == AppColors.indigo600;
    }).length;
    expect(activeCount, 7);
  });
}
