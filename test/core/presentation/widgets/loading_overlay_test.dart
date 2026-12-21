import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/presentation/widgets/loading_overlay.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

void main() {
  setUp(() => VowlMotion.lowAnimationModeOverride.value = true);
  tearDown(() => VowlMotion.lowAnimationModeOverride.value = false);

  testWidgets(
    'LoadingOverlay blocks child and renders Swiss Bento card across Light/Dark/Midnight/320x568/2.0x',
    (tester) async {
      for (final theme in [
        AppTheme.lightTheme,
        AppTheme.darkTheme,
        AppTheme.midnightTheme,
      ]) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MaterialApp(
              theme: theme,
              home: const LoadingOverlay(
                isLoading: true,
                message: 'Syncing League Data',
                child: Scaffold(body: Center(child: Text('Underlying Body'))),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Syncing League Data'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoadingOverlay(
            isLoading: false,
            child: Scaffold(body: Center(child: Text('Underlying Body'))),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Synchronizing'), findsNothing);
      expect(find.text('Underlying Body'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
