import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/premium_lock_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';

void main() {
  testWidgets('PremiumLockCard renders Clean Swiss Bento card without GlassTile & wires callbacks across themes', (
    tester,
  ) async {
    var adTapped = false;
    var proTapped = false;

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme, AppTheme.midnightTheme]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PremiumLockCard(
                onTap: () => adTapped = true,
                onPremiumTap: () => proTapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(GlassTile), findsNothing);
      expect(find.byType(VowlBentoCard), findsOneWidget);
      expect(find.text('Translation Limit Reached'), findsOneWidget);
    }

    await tester.tap(find.text('Get Vowl Premium'));
    await tester.tap(find.text('Watch Ad (3 Translations)'));
    expect(proTapped, isTrue);
    expect(adTapped, isTrue);

    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(size: Size(320, 568), textScaler: TextScaler.linear(2.0)),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PremiumLockCard(onTap: () {}, onPremiumTap: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
