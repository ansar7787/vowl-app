import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/games/presentation/widgets/games_quick_launcher_pair.dart';

void main() {
  const user = UserEntity(id: 'u1', email: 'u@vowl.app');

  testWidgets('renders compact 2-up Blitz + Arena launcher with real 3 Rounds label', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: GamesQuickLauncherPair(user: user, onHaptic: () {}),
        ),
      ),
    );
    expect(find.text('3 Rounds'), findsOneWidget);
    expect(find.text('1v1 Live'), findsOneWidget);
    expect(find.text('Daily Blitz ›'), findsOneWidget);
    expect(find.text('Enter Arena ›'), findsOneWidget);
    expect(find.textContaining('~2 min'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stacks cleanly at 320px @ 2.0x text scale without overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(2.0),
        ),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: GamesQuickLauncherPair(user: user, onHaptic: () {}),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
