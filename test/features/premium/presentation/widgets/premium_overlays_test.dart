import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_failure_overlay.dart';
import 'package:vowl/features/premium/presentation/widgets/premium_success_overlay.dart';

void main() {
  Widget wrap(Widget child, ThemeData theme, {Size size = const Size(375, 812), double scale = 1.0}) {
    return MaterialApp(
      theme: theme,
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
        child: Scaffold(body: Stack(children: [child])),
      ),
    );
  }

  testWidgets('PremiumSuccessOverlay renders across Light, Dark, Midnight & 320x568@2.0x without overflow', (
    tester,
  ) async {
    var tapped = false;
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme, AppTheme.midnightTheme]) {
      await tester.pumpWidget(
        wrap(
          PremiumSuccessOverlay(transactionId: 'pay_ABC123', onBeginAdventure: () => tapped = true),
          theme,
        ),
      );
      await tester.pump();
      expect(find.text('UPGRADE SUCCESSFUL'), findsOneWidget);
      expect(find.text('Ref: pay_ABC123'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.text('Continue Learning'));
    expect(tapped, isTrue);

    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      wrap(
        PremiumSuccessOverlay(transactionId: 'pay_SMALL', onBeginAdventure: () {}),
        AppTheme.lightTheme,
        size: const Size(320, 568),
        scale: 2.0,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('PremiumFailureOverlay switches cleanly between error retry and verifying notice mode', (
    tester,
  ) async {
    var retried = false;
    var cancelled = false;
    await tester.pumpWidget(
      wrap(
        PremiumFailureOverlay(
          errorMessage: 'Card declined',
          onRetry: () => retried = true,
          onCancel: () => cancelled = true,
        ),
        AppTheme.darkTheme,
      ),
    );
    await tester.pump();
    expect(find.text('Checkout Interrupted'), findsOneWidget);
    await tester.tap(find.text('Try Again'));
    expect(retried, isTrue);
    await tester.tap(find.text('Close'));
    expect(cancelled, isTrue);

    await tester.pumpWidget(
      wrap(
        PremiumFailureOverlay(
          errorMessage: 'Bank confirmed, syncing...',
          isVerifyingNotice: true,
          transactionId: 'pay_PEND99',
          onRetry: () {},
          onCancel: () {},
        ),
        AppTheme.midnightTheme,
      ),
    );
    await tester.pump();
    expect(find.text('Payment Received'), findsOneWidget);
    expect(find.text('Try Again'), findsNothing);
    expect(find.text('Got It'), findsOneWidget);
    expect(find.text('Ref: pay_PEND99'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
